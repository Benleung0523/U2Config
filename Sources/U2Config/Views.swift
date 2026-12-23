import SwiftUI
import U2Core

@main
struct U2ConfigApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var delegate
    @StateObject private var model = AppModel()

    var body: some Scene {
        WindowGroup("Ultimate 2 設定") {
            RootView()
                .environmentObject(model)
                .frame(minWidth: 940, minHeight: 640)
        }
        .windowResizability(.contentMinSize)
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.regular)
        NSApp.activate(ignoringOtherApps: true)
    }

    /// 開發用:把視窗內容存成 PNG(不需要螢幕錄製權限)
    static func snapshot(to path: String) {
        guard let view = NSApp.windows.first(where: { $0.isVisible })?.contentView,
              let rep = view.bitmapImageRepForCachingDisplay(in: view.bounds) else { return }
        view.cacheDisplay(in: view.bounds, to: rep)
        // 視窗底色不屬於 contentView,自己補上,否則深色模式下的白字會看不見
        let img = NSImage(size: view.bounds.size)
        img.lockFocus()
        view.effectiveAppearance.performAsCurrentDrawingAppearance {
            NSColor.windowBackgroundColor.setFill()
            NSRect(origin: .zero, size: view.bounds.size).fill()
        }
        rep.draw(in: NSRect(origin: .zero, size: view.bounds.size))
        img.unlockFocus()
        guard let tiff = img.tiffRepresentation, let out = NSBitmapImageRep(data: tiff) else { return }
        try? out.representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: path))
    }
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }
}

// MARK: 名稱

enum Labels {
    static func button(_ b: PadButton) -> String {
        switch b {
        case .l3: return "L3(按下左搖桿)"
        case .r3: return "R3(按下右搖桿)"
        case .select: return "−(Select)"
        case .start: return "+(Start)"
        case .star: return "★ 星鍵"
        case .up: return "十字鍵 ↑"
        case .down: return "十字鍵 ↓"
        case .left: return "十字鍵 ←"
        case .right: return "十字鍵 →"
        case .p1: return "PR(右背鍵)"
        case .p2: return "PL(左背鍵)"
        case .p3: return "L4"
        case .p4: return "R4"
        default: return b.key
        }
    }

    static let functions: [String: String] = [
        "None": "無(停用)", "L3": "L3(按下左搖桿)", "R3": "R3(按下右搖桿)", "Select": "−(Select)",
        "Start": "+(Start)", "Menu": "★ 星鍵(Menu)", "Screenshot": "截圖", "Up": "十字鍵 ↑", "Down": "十字鍵 ↓",
        "Left": "十字鍵 ←", "Right": "十字鍵 →", "TurboSingle": "連發(按住)", "TurboAuto": "自動連發",
        "P1": "PR 本身", "P2": "PL 本身", "P3": "L4 本身", "P4": "R4 本身", "P5": "P5",
        "RS_Up": "右搖桿 ↑", "RS_Down": "右搖桿 ↓", "RS_Left": "右搖桿 ←", "RS_Right": "右搖桿 →",
        "LS_Up": "左搖桿 ↑", "LS_Down": "左搖桿 ↓", "LS_Left": "左搖桿 ←", "LS_Right": "左搖桿 →",
    ]

    static func function(_ code: UInt32) -> String {
        let n = KeyCode.name(code)
        return functions[n] ?? n
    }

    /// 選單裡的順序:常用的在前
    static let menu: [[String]] = [
        ["None"],
        ["A", "B", "X", "Y", "LB", "RB", "LT", "RT", "L3", "R3"],
        ["Up", "Down", "Left", "Right", "Select", "Start", "Menu", "Home", "Screenshot"],
        ["LS_Up", "LS_Down", "LS_Left", "LS_Right", "RS_Up", "RS_Down", "RS_Left", "RS_Right"],
        ["TurboSingle", "TurboAuto", "P1", "P2", "P3", "P4", "P5"],
    ]
}

// MARK: 側邊欄:手掣設定 + 使用說明各章

struct RootView: View {
    @EnvironmentObject var model: AppModel

    var body: some View {
        NavigationSplitView {
            List(selection: $model.page) {
                Section("手掣") {
                    Label("設定", systemImage: "slider.horizontal.3").tag("settings")
                }
                Section("使用說明") {
                    ForEach(Manual.shared.sections) { s in
                        Label(s.title, systemImage: s.icon).tag(s.id)
                    }
                }
            }
            .navigationSplitViewColumnWidth(min: 200, ideal: 220, max: 280)
        } detail: {
            let q = model.query.trimmingCharacters(in: .whitespaces)
            if !q.isEmpty {
                ManualSearchView(query: q) { section in
                    model.query = ""
                    model.page = section.id
                }
            } else if let section = Manual.shared.sections.first(where: { $0.id == model.page }) {
                ManualSectionView(section: section).id(section.id)
            } else {
                ContentView()
            }
        }
        .searchable(text: $model.query, placement: .sidebar, prompt: "搜尋說明")
    }
}

// MARK: 主畫面

struct ContentView: View {
    @EnvironmentObject var model: AppModel

    var body: some View {
        VStack(spacing: 0) {
            HeaderView()
            Divider()
            if model.edited != nil {
                EditorView()
            } else {
                PlaceholderView()
            }
            Divider()
            FooterView()
        }
        .alert("出錯了", isPresented: Binding(get: { model.error != nil }, set: { if !$0 { model.error = nil } })) {
            Button("好") { model.error = nil }
        } message: {
            Text(model.error ?? "")
        }
    }
}

struct HeaderView: View {
    @EnvironmentObject var model: AppModel

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "gamecontroller.fill")
                .font(.system(size: 28))
                .foregroundStyle(model.base != nil ? Color.accentColor : Color.secondary)
            VStack(alignment: .leading, spacing: 2) {
                Text("8BitDo Ultimate 2 Wireless").font(.headline)
                Text(subtitle).font(.subheadline).foregroundStyle(.secondary)
            }
            Spacer()
            if model.base != nil {
                Menu("備份") {
                    Button("把手掣上的設定存成檔案…") { model.exportBackup() }
                    Button("從備份檔載入…") { model.importBackup() }
                    Divider()
                    Button("打開自動備份資料夾") { model.revealBackups() }
                }
                .fixedSize()
                .disabled(model.busy)
                Button("重新讀取") { model.reload() }.disabled(model.busy)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
    }

    var subtitle: String {
        guard let base = model.base else {
            switch model.link {
            case .none: return "未連接"
            case .bluetooth: return "已用藍牙連接(不能改設定)"
            case .connected: return model.busy ? "正在讀取…" : "已連接,但讀不到設定"
            }
        }
        var parts = [model.connection, "韌體 \(model.firmware)"]
        if let b = model.battery { parts.append("電量 \(b)%") }
        parts.append("手掣正在使用:" + (base.currentSlot < 3 ? "設定檔 \(base.currentSlot + 1)" : "原廠預設"))
        return parts.joined(separator: " · ")
    }
}

struct PlaceholderView: View {
    @EnvironmentObject var model: AppModel

    var body: some View {
        VStack(spacing: 12) {
            Spacer()
            Image(systemName: icon).font(.system(size: 44)).foregroundStyle(.secondary)
            Text(title).font(.title3)
            Text(detail).foregroundStyle(.secondary).multilineTextAlignment(.center).frame(maxWidth: 440)
            if model.link == .connected && !model.busy {
                Button("再試一次") { model.reload() }
            }
            Button("忘了怎樣連接?看使用說明") { model.page = "connect" }
                .buttonStyle(.link)
                .padding(.top, 4)
            Spacer()
        }
        .frame(maxWidth: .infinity)
        .padding()
    }

    var icon: String { model.link == .bluetooth ? "antenna.radiowaves.left.and.right.slash" : "cable.connector" }
    var title: String {
        switch model.link {
        case .none: return "請接上手掣"
        case .bluetooth: return "藍牙連接不能改設定"
        case .connected: return model.busy ? "正在讀取手掣…" : "讀不到手掣的設定"
        }
    }
    var detail: String {
        switch model.link {
        case .none: return "用 USB 線把手掣接到 Mac,或插上 2.4G 接收器並開啟手掣。接上後會自動讀取。"
        case .bluetooth: return "手掣只在 USB 線或 2.4G 接收器上提供設定通道。請改用其中一種方式連接;設定寫入後會存在手掣裡。"
        case .connected: return "請確認手掣已開機。如果一直讀不到,重新插拔 USB 線或接收器再試。"
        }
    }
}

struct FooterView: View {
    @EnvironmentObject var model: AppModel

    var body: some View {
        HStack(spacing: 12) {
            if model.busy {
                ProgressView(value: model.progress).frame(width: 120)
            }
            Text(model.dirty && !model.busy ? "有改動尚未寫入手掣" : model.status)
                .font(.callout)
                .foregroundStyle(model.dirty && !model.busy ? Color.orange : Color.secondary)
                .lineLimit(1)
            Spacer()
            Button("捨棄改動") { model.discard() }
                .disabled(!model.dirty || model.busy)
            Button("寫入手掣") { model.write() }
                .buttonStyle(.borderedProminent)
                .keyboardShortcut("s", modifiers: .command)
                .disabled(!model.dirty || model.busy)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
    }
}

// MARK: 編輯

struct EditorView: View {
    @EnvironmentObject var model: AppModel

    var body: some View {
        let rec = model.edited!
        VStack(spacing: 0) {
            Picker("", selection: $model.slot) {
                ForEach(0..<3, id: \.self) { s in
                    Text(slotTitle(rec, s)).tag(s)
                }
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .padding(.horizontal, 16)
            .padding(.vertical, 10)

            if rec.isSlotEnabled(model.slot) {
                TabView(selection: $model.tab) {
                    MappingTab().tabItem { Text("按鍵") }.tag(0)
                    SticksTab().tabItem { Text("搖桿") }.tag(1)
                    TriggersTab().tabItem { Text("扳機") }.tag(2)
                    RumbleTab().tabItem { Text("震動與名稱") }.tag(3)
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 12)
                .disabled(model.busy)
            } else {
                VStack(spacing: 12) {
                    Spacer()
                    Text("設定檔 \(model.slot + 1) 尚未啟用").font(.title3)
                    Text("建立後會填入原廠預設值,四個額外按鍵(PR、PL、L4、R4)預設沒有功能。\n之後用手掣上的設定檔鍵切換到這個設定檔。")
                        .foregroundStyle(.secondary).multilineTextAlignment(.center)
                    HStack {
                        // 停用過的設定檔內容還在,可以原樣啟用
                        if rec.slotFlag(model.slot) == Flag.disabled {
                            Button("重新啟用(保留原有內容)") { model.enableSlot() }
                        }
                        Button(rec.slotFlag(model.slot) == Flag.disabled ? "以預設值重建" : "建立設定檔 \(model.slot + 1)") { model.createSlot() }
                    }
                    .controlSize(.large)
                    .disabled(model.busy)
                    Spacer()
                }
                .frame(maxWidth: .infinity)
            }
        }
    }

    func slotTitle(_ rec: ConfigRecord, _ s: Int) -> String {
        var t = "設定檔 \(s + 1)"
        if rec.isSlotEnabled(s), !rec.name(s).isEmpty, rec.name(s) != t { t += ":\(rec.name(s))" }
        if !rec.isSlotEnabled(s) { t += "(未啟用)" }
        if model.base?.currentSlot == UInt16(s) { t = "● " + t }
        return t
    }
}

struct MappingTab: View {
    @EnvironmentObject var model: AppModel
    let extra: [PadButton] = [.p1, .p2, .p3, .p4]
    let columns = [GridItem(.flexible(), spacing: 24), GridItem(.flexible())]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                GroupBox("背鍵與額外按鍵") {
                    LazyVGrid(columns: columns, spacing: 8) {
                        ForEach(extra) { MappingRow(button: $0) }
                    }
                    .padding(6)
                }
                GroupBox("一般按鍵") {
                    LazyVGrid(columns: columns, spacing: 8) {
                        ForEach(PadButton.allCases.filter { !extra.contains($0) }) { MappingRow(button: $0) }
                    }
                    .padding(6)
                }
                HStack {
                    Text("橙色圓點 = 與原廠預設不同").font(.caption).foregroundStyle(.secondary)
                    Spacer()
                    Button("全部還原為預設映射") { model.resetMapping() }
                }
            }
            .padding(12)
        }
    }
}

struct MappingRow: View {
    @EnvironmentObject var model: AppModel
    let button: PadButton

    var body: some View {
        let slot = model.slot
        let current = model.edited?.effectiveMapping(slot, button) ?? 0
        let mode = model.edited?.gamepadMode ?? 3
        let isDefault = current == ConfigRecord.defaultMapping(mode: mode)[button.rawValue]
        HStack(spacing: 6) {
            Circle().fill(isDefault ? Color.clear : Color.orange).frame(width: 6, height: 6)
            Text(Labels.button(button)).frame(width: 118, alignment: .leading)
            Picker("", selection: model.bind({ $0.effectiveMapping(slot, button) },
                                             { $0.editMapping(slot, button, $1) }, fallback: 0)) {
                // 手掣上已有、但不在清單裡的值(例如組合鍵):照樣列出,免得一打開就被改掉
                if KeyCode.table.first(where: { $0.code == current }) == nil {
                    Text(Labels.function(current)).tag(current)
                    Divider()
                }
                ForEach(Array(Labels.menu.enumerated()), id: \.offset) { i, group in
                    if i > 0 { Divider() }
                    ForEach(group, id: \.self) { name in
                        Text(Labels.functions[name] ?? name).tag(KeyCode.code(named: name)!)
                    }
                }
            }
            .labelsHidden()
        }
    }
}

/// 帶數值顯示的整數滑桿
struct IntSlider: View {
    let title: String
    @Binding var value: UInt8
    let range: ClosedRange<Int>
    var suffix: (Int) -> String = { "\($0)" }

    var body: some View {
        HStack {
            Text(title).frame(width: 150, alignment: .leading)
            Slider(value: Binding(get: { Double(value) },
                                  set: { value = UInt8(min(max(Int($0.rounded()), range.lowerBound), range.upperBound)) }),
                   in: Double(range.lowerBound)...Double(range.upperBound))
            Text(suffix(Int(value))).monospacedDigit().frame(width: 70, alignment: .trailing)
        }
    }
}

struct FeatureToggle: View {
    @EnvironmentObject var model: AppModel
    let title: String
    let feature: Feature

    var body: some View {
        let slot = model.slot
        Toggle(title, isOn: model.bind({ $0.effectiveFeatures(slot).contains(feature) },
                                       { $0.editFeature(slot, feature, $1) }, fallback: false))
    }
}

struct RangeEditor: View {
    @EnvironmentObject var model: AppModel
    let section: RangeSection
    let left: Bool
    let maxValue: Int
    let startTitle: String
    let endTitle: String

    var body: some View {
        let slot = model.slot
        let pct: (Int) -> String = { "\($0 * 100 / maxValue)%" }
        // 起點一定要小於終點,拖動其中一個時把另一個推開
        let start = model.bind({ left ? $0.effectiveRanges(section, slot).leftStart : $0.effectiveRanges(section, slot).rightStart },
                               { rec, v in
                                   var r = rec.effectiveRanges(section, slot)
                                   let v = min(v, UInt8(maxValue - 1))
                                   if left { r.leftStart = v; r.leftEnd = max(r.leftEnd, v + 1) }
                                   else { r.rightStart = v; r.rightEnd = max(r.rightEnd, v + 1) }
                                   rec.editRanges(section, slot, r)
                               }, fallback: UInt8(0))
        let end = model.bind({ left ? $0.effectiveRanges(section, slot).leftEnd : $0.effectiveRanges(section, slot).rightEnd },
                             { rec, v in
                                 var r = rec.effectiveRanges(section, slot)
                                 let v = max(v, 1)
                                 if left { r.leftEnd = v; r.leftStart = min(r.leftStart, v - 1) }
                                 else { r.rightEnd = v; r.rightStart = min(r.rightStart, v - 1) }
                                 rec.editRanges(section, slot, r)
                             }, fallback: UInt8(maxValue))
        VStack(spacing: 8) {
            IntSlider(title: startTitle, value: start, range: 0...maxValue, suffix: pct)
            IntSlider(title: endTitle, value: end, range: 0...maxValue, suffix: pct)
        }
        .padding(6)
    }
}

struct SticksTab: View {
    @EnvironmentObject var model: AppModel

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                GroupBox("左搖桿") {
                    RangeEditor(section: .sticks, left: true, maxValue: 128, startTitle: "內死區", endTitle: "外圈(推到盡頭的位置)")
                    HStack(spacing: 24) {
                        FeatureToggle(title: "左右反轉", feature: .invertLSX)
                        FeatureToggle(title: "上下反轉", feature: .invertLSY)
                        Spacer()
                    }
                    .padding(6)
                }
                GroupBox("右搖桿") {
                    RangeEditor(section: .sticks, left: false, maxValue: 128, startTitle: "內死區", endTitle: "外圈(推到盡頭的位置)")
                    HStack(spacing: 24) {
                        FeatureToggle(title: "左右反轉", feature: .invertRSX)
                        FeatureToggle(title: "上下反轉", feature: .invertRSY)
                        Spacer()
                    }
                    .padding(6)
                }
                GroupBox("互換") {
                    VStack(alignment: .leading, spacing: 8) {
                        FeatureToggle(title: "左右搖桿互換", feature: .swapSticks)
                        FeatureToggle(title: "左搖桿與十字鍵互換", feature: .swapLSDpad)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(6)
                }
                Text("內死區:搖桿離開中心多遠才開始有反應,調大可以消除漂移。原廠預設 13%。")
                    .font(.caption).foregroundStyle(.secondary)
            }
            .padding(12)
        }
    }
}

struct TriggersTab: View {
    @EnvironmentObject var model: AppModel

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                GroupBox("LT(左扳機)") {
                    RangeEditor(section: .triggers, left: true, maxValue: 255, startTitle: "開始有反應的位置", endTitle: "算作按到底的位置")
                }
                GroupBox("RT(右扳機)") {
                    RangeEditor(section: .triggers, left: false, maxValue: 255, startTitle: "開始有反應的位置", endTitle: "算作按到底的位置")
                }
                GroupBox("其他") {
                    VStack(alignment: .leading, spacing: 8) {
                        FeatureToggle(title: "左右扳機互換", feature: .swapTriggers)
                        FeatureToggle(title: "扳機震動", feature: .triggerRumble)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(6)
                }
                Text("把「算作按到底的位置」調小,扳機就不用按到底,類似短鍵程。")
                    .font(.caption).foregroundStyle(.secondary)
            }
            .padding(12)
        }
    }
}

struct RumbleTab: View {
    @EnvironmentObject var model: AppModel

    func motor(_ left: Bool) -> Binding<UInt8> {
        let slot = model.slot
        return model.bind({ UInt8((left ? $0.effectiveRumble(slot).left : $0.effectiveRumble(slot).right) * 100 + 0.5) },
                          { rec, v in
                              var r = rec.effectiveRumble(slot)
                              if left { r.left = Float(v) / 100 } else { r.right = Float(v) / 100 }
                              rec.editRumble(slot, left: r.left, right: r.right)
                          }, fallback: UInt8(100))
    }

    var body: some View {
        let slot = model.slot
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                GroupBox("震動強度") {
                    VStack(spacing: 8) {
                        IntSlider(title: "左馬達", value: motor(true), range: 0...100, suffix: { "\($0)%" })
                        IntSlider(title: "右馬達", value: motor(false), range: 0...100, suffix: { "\($0)%" })
                    }
                    .padding(6)
                }
                GroupBox("設定檔") {
                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            Text("名稱").frame(width: 150, alignment: .leading)
                            TextField("最多 16 個字", text: model.bind({ $0.name(slot) },
                                                                 { $0.setName(slot, String($1.prefix(16))) }, fallback: ""))
                                .textFieldStyle(.roundedBorder)
                        }
                        HStack {
                            Text("停用後手掣上的設定檔鍵會跳過這個設定檔,內容仍然保留。")
                                .font(.caption).foregroundStyle(.secondary)
                            Spacer()
                            Button("停用這個設定檔") { model.disableSlot() }
                        }
                    }
                    .padding(6)
                }
            }
            .padding(12)
        }
    }
}
