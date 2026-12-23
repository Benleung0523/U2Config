// 手掣的高階操作:查詢、讀取、寫入並存入 flash。建在 ReportChannel 之上,方便用假裝置測試。
import Foundation

public protocol ReportChannel: AnyObject {
    /// 送出一個 64-byte report(第一個 byte 是 report ID)
    func send(_ report: [UInt8]) throws
    /// 等下一個輸入 report(第一個 byte 是 report ID);逾時回 nil
    func receive(timeout: TimeInterval) -> [UInt8]?
}

public enum DeviceError: Error, LocalizedError {
    case noAnswer(String)
    case verifyFailed
    public var errorDescription: String? {
        switch self {
        case .noAnswer(let what): return "手掣沒有回應(\(what))。請確認手掣已開機,必要時重新插拔。"
        case .verifyFailed: return "寫入後讀回的內容與寫入的不一致。"
        }
    }
}

public struct ControllerInfo: Equatable {
    public let firmware: Int      // ×100
    public let beta: Int
    public let devicePID: Int
    public var firmwareText: String { String(format: "%d.%02d", firmware / 100, firmware % 100) + (beta != 0 ? " beta" : "") }
}

public struct PadStatus: Equatable {
    public let battery: Int
    public let firmware: Int
}

public final class Controller {
    public static let retries = 30   // 官方 app 每一段的重試次數
    let ch: ReportChannel
    public var timeout: TimeInterval = 0.5
    public var commitTimeout: TimeInterval = 3.0

    public init(channel: ReportChannel) { ch = channel }

    func drain() { while ch.receive(timeout: 0.02) != nil {} }

    func recv(_ cmd: UInt16, timeout: TimeInterval? = nil) -> Reply? {
        let end = Date().addingTimeInterval(timeout ?? self.timeout)
        while true {
            let left = end.timeIntervalSinceNow
            guard left > 0, let report = ch.receive(timeout: left) else { return nil }
            if let r = parseReply(report, cmd: cmd) { return r }
        }
    }

    /// 送固定指令,回傳第一個以 `want` 開頭的 report
    func query(_ raw: [UInt8], want: [UInt8], timeout: TimeInterval = 0.5) throws -> [UInt8]? {
        drain()
        try ch.send(raw + [UInt8](repeating: 0, count: U2.reportSize - raw.count))
        let end = Date().addingTimeInterval(timeout)
        while true {
            let left = end.timeIntervalSinceNow
            guard left > 0, let r = ch.receive(timeout: left) else { return nil }
            if r.starts(with: want) { return r }
        }
    }

    public func info() throws -> ControllerInfo? {
        guard let r = try query(U2.queryInfo, want: U2.answerInfo), r.count >= 24 else { return nil }
        return ControllerInfo(firmware: Int(r[18]) | Int(r[19]) << 8, beta: Int(r[20]),
                              devicePID: Int(r[22]) | Int(r[23]) << 8)
    }

    /// 經 2.4G 接收器查詢手掣本身(電量、韌體);用線連接或手掣關機時沒有回應
    public func padStatus() throws -> PadStatus? {
        guard let r = try query(U2.queryPad, want: U2.answerPad, timeout: 0.25), r.count >= 21 else { return nil }
        return PadStatus(battery: Int(r[18]), firmware: Int(r[19]) | Int(r[20]) << 8)
    }

    /// 開關手掣的輸入 report(官方 app 在寫入前後會這樣做)
    func report(_ on: Bool) throws {
        try ch.send(buildRequest(cmd: U2.cmdReport, sub: on ? 1 : 0, withCRC: false))
        _ = recv(U2.cmdReport)
    }

    /// 只讀 20-byte 檔頭,取得手掣目前使用的設定檔
    public func currentSlot() throws -> Int? {
        try ch.send(buildRequest(cmd: U2.cmdRead, total: 20, offset: 0, length: 20))
        guard let r = recv(U2.cmdRead), r.length >= 20, r.data.count >= 20 else { return nil }
        return Int(r.data[18]) | Int(r.data[19]) << 8
    }

    public func readConfig(progress: ((Double) -> Void)? = nil) throws -> ConfigRecord {
        let size = U2.configSize
        var buf: [UInt8] = []
        var tries = 0
        while buf.count < size {
            let off = buf.count
            try ch.send(buildRequest(cmd: U2.cmdRead, total: UInt32(size), offset: UInt32(off),
                                     length: min(U2.chunk, size - off)))
            guard let r = recv(U2.cmdRead), r.length > 0, !r.data.isEmpty else {
                tries += 1
                if tries >= Self.retries { throw DeviceError.noAnswer("讀取位置 \(off)") }
                continue
            }
            tries = 0
            buf += r.data
            progress?(Double(min(buf.count, size)) / Double(size))
        }
        return try ConfigRecord(bytes: Array(buf.prefix(size)))
    }

    /// 寫入紀錄的 `range` 範圍(預設整份)並存入 flash。
    public func writeConfig(_ record: ConfigRecord, range: Range<Int>? = nil,
                            progress: ((Double) -> Void)? = nil) throws {
        let size = U2.configSize
        let range = range ?? 0..<size
        precondition(!range.isEmpty && range.lowerBound >= 0 && range.upperBound <= size)
        let data = record.bytes
        try report(false)
        var committed = false
        defer { if !committed { try? report(true) } }   // 中途失敗也要把輸入 report 開回來
        var off = range.lowerBound
        var tries = 0
        while off < range.upperBound {
            let end = min(off + U2.chunk, range.upperBound)
            try ch.send(buildRequest(cmd: U2.cmdWrite, data: Array(data[off..<end]),
                                     total: UInt32(size), offset: UInt32(off)))
            guard let r = recv(U2.cmdWrite), r.length > 0 else {
                tries += 1
                if tries >= Self.retries { throw DeviceError.noAnswer("寫入位置 \(off)") }
                continue
            }
            tries = 0
            off += r.length
            progress?(Double(min(off, range.upperBound) - range.lowerBound) / Double(range.count))
        }
        Thread.sleep(forTimeInterval: 0.1)
        try ch.send(buildRequest(cmd: U2.cmdCommit, sub: U2.commitKey, withCRC: false))
        let ok = recv(U2.cmdCommit, timeout: commitTimeout) != nil
        committed = true
        try report(true)
        if !ok { throw DeviceError.noAnswer("存入 flash") }
    }

    /// 寫入後讀回比對;回傳手掣上的最新紀錄
    public func writeAndVerify(_ record: ConfigRecord, range: Range<Int>? = nil,
                               progress: ((Double) -> Void)? = nil) throws -> ConfigRecord {
        try writeConfig(record, range: range, progress: { progress?($0 * 0.5) })
        let back = try readConfig(progress: { progress?(0.5 + $0 * 0.5) })
        let r = range ?? 0..<U2.configSize
        guard back.bytes[r] == record.bytes[r] else { throw DeviceError.verifyFailed }
        return back
    }
}

/// 測試用的假手掣:在記憶體裡模擬韌體對設定通道的回應。
public final class FakeChannel: ReportChannel {
    public var ram: [UInt8]
    public var flash: [UInt8]
    public var reportsOn = true
    public var log: [String] = []
    var inbox: [[UInt8]] = []

    public init(record: [UInt8]) { ram = record; flash = record }

    func le16(_ r: [UInt8], _ o: Int) -> Int { Int(r[o]) | Int(r[o + 1]) << 8 }
    func le32(_ r: [UInt8], _ o: Int) -> Int { le16(r, o) | le16(r, o + 2) << 16 }

    func answer(cmd: Int, data: [UInt8] = [], length: Int? = nil) {
        var r: [UInt8] = [2, 4, 4, 0, UInt8(cmd & 0xFF), UInt8(cmd >> 8)]
        putLE(UInt16(length ?? data.count), into: &r)
        putLE(crc16(data), into: &r)
        r += [UInt8](repeating: 0, count: 8)
        r += data
        r += [UInt8](repeating: 0, count: max(0, U2.reportSize - r.count))
        inbox.append(r)
    }

    public func send(_ report: [UInt8]) throws {
        precondition(report.count == U2.reportSize && report[0] == 0x81)
        if report.starts(with: U2.queryPad) { return }           // 用線連接:沒有回應
        let cmd = le16(report, 2), sub = le16(report, 4), len = le16(report, 6)
        let crc = le16(report, 8), offset = le32(report, 14)
        let data = Array(report[18..<18 + len])
        switch UInt16(cmd) {
        case U2.cmdInfo:
            answer(cmd: cmd, data: [0x6E, 0x00, 0, 0, 0x12, 0x60])    // 韌體 1.10,PID 0x6012
        case U2.cmdRead:
            answer(cmd: cmd, data: Array(ram[offset..<offset + len]))
        case U2.cmdWrite:
            guard crc == Int(crc16(data)) else { log.append("bad crc @\(offset)"); return }
            ram.replaceSubrange(offset..<offset + len, with: data)
            log.append("write \(offset)+\(len)")
            answer(cmd: cmd, length: len)
        case U2.cmdCommit:
            guard sub == Int(U2.commitKey) else { return }
            flash = ram
            log.append("commit")
            answer(cmd: cmd)
        case U2.cmdReport:
            reportsOn = sub == 1
            answer(cmd: cmd)
        default:
            break
        }
    }

    public func receive(timeout: TimeInterval) -> [UInt8]? {
        inbox.isEmpty ? nil : inbox.removeFirst()
    }
}
