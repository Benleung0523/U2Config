// macOS 的 HID 連接層(IOKit):找出 8BitDo 的設定介面,收發 64-byte report。
import Foundation
import IOKit
import IOKit.hid

public struct HIDDeviceInfo: Identifiable, Equatable {
    public let id: UInt64              // IORegistry entry ID
    public let productID: Int
    public let product: String
    public let transport: String       // "USB"、"Bluetooth"、"Bluetooth Low Energy"…
    public let usagePages: [Int]
    public var isConfigInterface: Bool { !U2.configUsagePages.isDisjoint(with: usagePages) }
    public var isBluetooth: Bool { transport.lowercased().contains("bluetooth") }
    public var viaDongle: Bool { productID == U2.pidDongle || usagePages.contains(0xFFA0) }
}

public enum HIDError: Error, LocalizedError {
    case open(IOReturn)
    case send(IOReturn)
    case gone
    public var errorDescription: String? {
        switch self {
        case .open(let r): return "無法開啟手掣的設定介面(IOReturn 0x\(String(UInt32(bitPattern: r), radix: 16)))"
        case .send(let r): return "送出資料失敗(IOReturn 0x\(String(UInt32(bitPattern: r), radix: 16)))"
        case .gone: return "手掣已中斷連接"
        }
    }
}

public enum HID {
    static func manager() -> IOHIDManager {
        let m = IOHIDManagerCreate(kCFAllocatorDefault, IOOptionBits(kIOHIDOptionsTypeNone))
        IOHIDManagerSetDeviceMatching(m, [kIOHIDVendorIDKey: U2.vendorID] as CFDictionary)
        return m
    }

    static func describe(_ d: IOHIDDevice) -> HIDDeviceInfo {
        func prop(_ key: String) -> Any? { IOHIDDeviceGetProperty(d, key as CFString) }
        var pages = Set<Int>()
        if let p = prop(kIOHIDPrimaryUsagePageKey) as? Int { pages.insert(p) }
        if let pairs = prop(kIOHIDDeviceUsagePairsKey) as? [[String: Any]] {
            for pair in pairs { if let p = pair[kIOHIDDeviceUsagePageKey] as? Int { pages.insert(p) } }
        }
        var entry: UInt64 = 0
        IORegistryEntryGetRegistryEntryID(IOHIDDeviceGetService(d), &entry)
        return HIDDeviceInfo(id: entry,
                             productID: prop(kIOHIDProductIDKey) as? Int ?? 0,
                             product: prop(kIOHIDProductKey) as? String ?? "",
                             transport: prop(kIOHIDTransportKey) as? String ?? "",
                             usagePages: pages.sorted())
    }

    static func devices() -> [(IOHIDDevice, HIDDeviceInfo)] {
        let m = manager()
        guard let set = IOHIDManagerCopyDevices(m) as? Set<IOHIDDevice> else { return [] }
        return set.map { ($0, describe($0)) }.sorted { $0.1.id < $1.1.id }
    }

    /// 所有 8BitDo 的 HID 介面(每個 USB 介面在 macOS 是獨立的一項)
    public static func list() -> [HIDDeviceInfo] { devices().map { $0.1 } }

    /// 開啟第一個設定介面;沒有就回 nil
    public static func openConfigChannel() throws -> (HIDChannel, HIDDeviceInfo)? {
        guard let (dev, info) = devices().first(where: { $0.1.isConfigInterface }) else { return nil }
        return (try HIDChannel(device: dev), info)
    }
}

public final class HIDChannel: ReportChannel {
    let device: IOHIDDevice
    let buffer: UnsafeMutablePointer<UInt8>
    let bufferSize: Int
    let cond = NSCondition()
    var inbox: [[UInt8]] = []
    var removed = false
    var runLoop: CFRunLoop?
    var closed = false

    init(device: IOHIDDevice) throws {
        self.device = device
        let maxIn = IOHIDDeviceGetProperty(device, kIOHIDMaxInputReportSizeKey as CFString) as? Int ?? U2.reportSize
        bufferSize = max(maxIn, U2.reportSize)
        buffer = .allocate(capacity: bufferSize)
        let r = IOHIDDeviceOpen(device, IOOptionBits(kIOHIDOptionsTypeNone))
        guard r == kIOReturnSuccess else {
            buffer.deallocate()
            throw HIDError.open(r)
        }
        let ctx = Unmanaged.passUnretained(self).toOpaque()
        IOHIDDeviceRegisterInputReportCallback(device, buffer, bufferSize, { ctx, _, _, _, reportID, report, length in
            guard let ctx else { return }
            let me = Unmanaged<HIDChannel>.fromOpaque(ctx).takeUnretainedValue()
            var bytes = Array(UnsafeBufferPointer(start: report, count: length))
            // 統一成「第一個 byte 是 report ID」
            if reportID != 0, bytes.first != UInt8(truncatingIfNeeded: reportID) || length < U2.reportSize {
                bytes.insert(UInt8(truncatingIfNeeded: reportID), at: 0)
            }
            me.cond.lock()
            me.inbox.append(bytes)
            if me.inbox.count > 256 { me.inbox.removeFirst(me.inbox.count - 256) }
            me.cond.signal()
            me.cond.unlock()
        }, ctx)
        IOHIDDeviceRegisterRemovalCallback(device, { ctx, _, _ in
            guard let ctx else { return }
            let me = Unmanaged<HIDChannel>.fromOpaque(ctx).takeUnretainedValue()
            me.cond.lock(); me.removed = true; me.cond.broadcast(); me.cond.unlock()
        }, ctx)

        // 回呼要在一條跑著 run loop 的執行緒上派送
        let ready = DispatchSemaphore(value: 0)
        let thread = Thread { [device] in
            let rl = CFRunLoopGetCurrent()
            self.cond.lock(); self.runLoop = rl; self.cond.unlock()
            IOHIDDeviceScheduleWithRunLoop(device, rl!, CFRunLoopMode.defaultMode.rawValue)
            ready.signal()
            while true {
                self.cond.lock(); let stop = self.closed; self.cond.unlock()
                if stop { break }
                CFRunLoopRunInMode(.defaultMode, 0.25, false)
            }
            IOHIDDeviceUnscheduleFromRunLoop(device, rl!, CFRunLoopMode.defaultMode.rawValue)
            ready.signal()
        }
        thread.name = "u2.hid"
        self.thread = thread
        self.done = ready
        thread.start()
        ready.wait()
    }

    var thread: Thread?
    var done: DispatchSemaphore?

    public var isRemoved: Bool { cond.lock(); defer { cond.unlock() }; return removed }

    public func send(_ report: [UInt8]) throws {
        if isRemoved { throw HIDError.gone }
        let r = report.withUnsafeBufferPointer {
            IOHIDDeviceSetReport(device, kIOHIDReportTypeOutput, CFIndex(report[0]), $0.baseAddress!, report.count)
        }
        guard r == kIOReturnSuccess else { throw HIDError.send(r) }
    }

    public func receive(timeout: TimeInterval) -> [UInt8]? {
        let end = Date().addingTimeInterval(timeout)
        cond.lock(); defer { cond.unlock() }
        while inbox.isEmpty {
            if removed || !cond.wait(until: end) { return inbox.isEmpty ? nil : inbox.removeFirst() }
        }
        return inbox.removeFirst()
    }

    public func close() {
        cond.lock()
        if closed { cond.unlock(); return }
        closed = true
        let rl = runLoop
        cond.unlock()
        if let rl { CFRunLoopStop(rl) }
        done?.wait()
        IOHIDDeviceClose(device, IOOptionBits(kIOHIDOptionsTypeNone))
        buffer.deallocate()
    }

    deinit { close() }
}
