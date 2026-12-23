// 介面狀態與手掣 I/O 的協調:偵測連接、讀取、寫入前自動備份、寫入後讀回驗證。
import AppKit
import SwiftUI
import U2Core

private func onMain(_ f: @escaping @MainActor () -> Void) { Task { @MainActor in f() } }

@MainActor
final class AppModel: ObservableObject {
    enum Link { case none, bluetooth, connected }

    @Published var link: Link = .none
    @Published var connection = ""
    @Published var firmware = ""
    @Published var battery: Int?
    @Published var base: ConfigRecord?          // 手掣上的內容
    @Published var edited: ConfigRecord?        // 介面上改過的內容
    @Published var slot = 0
    @Published var tab = 0
    @Published var page = "settings"            // 側邊欄選了哪一項:"settings" 或說明的章節 id
    @Published var query = ""                   // 說明的搜尋字串(這台機沒有 Xcode,用不了 @State)
    @Published var hoverPin: String?            // 說明的標註圖上,游標指著哪個標籤("圖的 id/標籤 id")
    @Published var busy = false
    @Published var progress: Double = 0
    @Published var status = ""
    @Published var error: String?

    private let io = DispatchQueue(label: "u2.io", qos: .userInitiated)
    private var timer: Timer?
    private var lastBackedUp: [UInt8]?

    var dirty: Bool { base != nil && edited != base }

    static let backupDir: URL = {
        let d = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("U2Config/backups", isDirectory: true)
        try? FileManager.default.createDirectory(at: d, withIntermediateDirectories: true)
        return d
    }()

    init() {
        timer = Timer.scheduledTimer(withTimeInterval: 1.5, repeats: true) { [weak self] _ in
            onMain { self?.poll() }
        }
        poll()
        if let dir = ProcessInfo.processInfo.environment["U2_SNAPSHOT_DIR"] { snapshotTour(dir: dir) }
    }

    /// 開發用(設了 U2_SNAPSHOT_DIR 才會跑):逐頁截圖檢查版面。只改介面上的內容,不寫入手掣。
    func snapshotTour(dir: String) {
        Task { @MainActor in
            NSApp.appearance = NSAppearance(named: .aqua)   // 淺色下截圖,文字才看得見
            func shot(_ name: String) async {
                try? await Task.sleep(nanoseconds: 700_000_000)
                AppDelegate.snapshot(to: "\(dir)/\(name).png")
            }
            for _ in 0..<8 where base == nil { try? await Task.sleep(nanoseconds: 250_000_000) }
            await shot("0-start")
            if base != nil {
                if edited?.isSlotEnabled(slot) != true { createSlot() }
                edited?.editMapping(slot, .p1, KeyCode.code(named: "A")!)
                for (i, name) in ["1-mapping", "2-sticks", "3-triggers", "4-rumble"].enumerated() {
                    tab = i
                    await shot(name)
                }
            }
            for id in ["quick", "layout", "connect", "extra", "lights", "battery", "advanced"] {
                page = id
                await shot("m-" + id)
            }
            // 整章不捲動地畫成一張長圖,方便檢查畫面下方的內容
            for section in Manual.shared.sections {
                let page = VStack(alignment: .leading, spacing: 14) {
                    ForEach(Array(section.blocks.enumerated()), id: \.offset) { _, block in ManualBlockView(block: block) }
                }
                .padding(24).frame(width: 720).background(Color.white).environmentObject(self)
                .environment(\.colorScheme, .light)
                let renderer = ImageRenderer(content: page)
                renderer.scale = 2
                if let tiff = renderer.nsImage?.tiffRepresentation, let rep = NSBitmapImageRep(data: tiff) {
                    try? rep.representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: "\(dir)/full-\(section.id).png"))
                }
            }
            query = "連發"
            try? await Task.sleep(nanoseconds: 1_500_000_000)
            await shot("m-search")
            NSApp.terminate(nil)
        }
    }

    // MARK: 偵測

    func poll() {
        guard !busy else { return }
        io.async {
            let devs = HID.list()
            let hasConfig = devs.contains { $0.isConfigInterface }
            let bluetooth = devs.contains { $0.isBluetooth }
            onMain {
                guard !self.busy else { return }
                if hasConfig {
                    if self.link != .connected { self.reload() }
                } else {
                    if self.link == .connected { self.status = "手掣已中斷連接" }
                    self.link = bluetooth ? .bluetooth : .none
                    self.base = nil
                    self.edited = nil
                    self.battery = nil
                }
            }
        }
    }

    /// 在背景開啟設定介面執行 `work`;結束後回到主執行緒
    private func withPad<T>(_ label: String, _ work: @escaping (Controller) throws -> T,
                            done: @escaping @MainActor (T) -> Void) {
        guard !busy else { return }
        busy = true
        progress = 0
        status = label
        error = nil
        io.async {
            let result: Result<T, Error>
            do {
                guard let (ch, _) = try HID.openConfigChannel() else { throw HIDError.gone }
                defer { ch.close() }
                result = .success(try work(Controller(channel: ch)))
            } catch let e {
                result = .failure(e)
            }
            onMain {
                self.busy = false
                switch result {
                case .success(let v): done(v)
                case .failure(let e):
                    self.error = e.localizedDescription
                    self.status = "\(label)失敗"
                }
            }
        }
    }

    private func setProgress(_ p: Double) { onMain { self.progress = p } }

    // MARK: 讀取

    func reload() {
        link = .connected
        withPad("正在讀取手掣…", { pad -> (ControllerInfo?, PadStatus?, ConfigRecord) in
            let info = try pad.info()
            let st = try pad.padStatus()
            let rec = try pad.readConfig { p in onMain { self.progress = p } }
            return (info, st, rec)
        }, done: { info, st, rec in
            self.firmware = info?.firmwareText ?? "?"
            // 只有經接收器連接時,手掣本身才會回應電量查詢
            self.connection = st != nil ? "2.4G 接收器" : "USB 線"
            self.battery = st?.battery
            self.base = rec
            self.edited = rec
            if rec.currentSlot < 3 { self.slot = Int(rec.currentSlot) }
            self.status = "已讀取手掣上的設定"
        })
    }

    // MARK: 寫入

    private func autoBackup(_ rec: ConfigRecord) throws {
        guard lastBackedUp != rec.bytes else { return }
        let f = DateFormatter()
        f.dateFormat = "yyyyMMdd-HHmmss"
        try Data(rec.bytes).write(to: Self.backupDir.appendingPathComponent("auto-\(f.string(from: Date())).bin"))
        lastBackedUp = rec.bytes
    }

    func write() {
        guard let base, let target = edited, target != base else { return }
        do { try autoBackup(base) } catch {
            self.error = "寫入前無法自動備份,已取消寫入:\(error.localizedDescription)"
            return
        }
        withPad("正在寫入手掣…", { pad -> ConfigRecord in
            var rec = target
            // 讀取之後可能按過手掣上的設定檔鍵:寫入範圍若涵蓋 cur_slot,用手掣目前的值
            if let cur = try pad.currentSlot() { rec.currentSlot = UInt16(cur) }
            guard let span = rec.changedSpan(from: base) else { return base }
            rec.refreshCRC()
            return try pad.writeAndVerify(rec, range: span) { p in onMain { self.progress = p } }
        }, done: { back in
            self.base = back
            self.edited = back
            self.status = "已寫入手掣並驗證"
        })
    }

    func discard() {
        edited = base
        status = "已捨棄改動"
    }

    // MARK: 備份 / 還原

    func exportBackup() {
        guard let base else { return }
        let panel = NSSavePanel()
        panel.nameFieldStringValue = "ultimate2-backup.bin"
        panel.message = "儲存的是手掣上目前的設定(不含尚未寫入的改動)"
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do {
            try Data(base.bytes).write(to: url)
            status = "已備份到 \(url.lastPathComponent)"
        } catch { self.error = error.localizedDescription }
    }

    func importBackup() {
        let panel = NSOpenPanel()
        panel.directoryURL = Self.backupDir
        panel.message = "選擇備份檔。內容會先載入介面,按「寫入手掣」才會生效。"
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do {
            let rec = try ConfigRecord(bytes: [UInt8](try Data(contentsOf: url)))
            edited = rec
            status = "已載入 \(url.lastPathComponent),尚未寫入手掣"
        } catch { self.error = error.localizedDescription }
    }

    func revealBackups() { NSWorkspace.shared.open(Self.backupDir) }

    // MARK: 編輯

    /// 綁定到 `edited` 的某個值
    func bind<T>(_ get: @escaping (ConfigRecord) -> T, _ set: @escaping (inout ConfigRecord, T) -> Void,
                 fallback: T) -> Binding<T> {
        Binding(get: { self.edited.map(get) ?? fallback },
                set: { v in
                    guard var r = self.edited else { return }
                    set(&r, v)
                    self.edited = r
                })
    }

    func createSlot() {
        guard var r = edited else { return }
        r.makeDefaultSlot(slot, name: "設定檔 \(slot + 1)")
        edited = r
    }

    func enableSlot() {
        guard var r = edited else { return }
        r.setSlotFlag(slot, Flag.enabled)
        edited = r
    }

    func disableSlot() {
        guard var r = edited else { return }
        r.setSlotFlag(slot, Flag.disabled)
        edited = r
    }

    func resetMapping() {
        guard var r = edited else { return }
        for (b, code) in zip(PadButton.allCases, ConfigRecord.defaultMapping(mode: r.gamepadMode)) {
            r.editMapping(slot, b, code)
        }
        edited = r
    }
}
