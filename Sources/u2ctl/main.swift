// 命令列工具:列出裝置、查詢、備份、還原。
import Foundation
import U2Core

func fail(_ msg: String) -> Never {
    FileHandle.standardError.write((msg + "\n").data(using: .utf8)!)
    exit(1)
}

func openPad() -> (Controller, HIDChannel, HIDDeviceInfo) {
    do {
        guard let (ch, info) = try HID.openConfigChannel() else {
            let bt = HID.list().contains { $0.isBluetooth }
            fail(bt ? "手掣目前用藍牙連接,藍牙沒有設定通道:請改用 USB 線或 2.4G 接收器。"
                    : "找不到 8BitDo 的設定介面(手掣有沒有插線/接收器、有沒有開機?)")
        }
        return (Controller(channel: ch), ch, info)
    } catch { fail(error.localizedDescription) }
}

func summary(_ rec: ConfigRecord) {
    let modes: [UInt16: String] = [0: "Switch", 1: "Android", 3: "Windows/XInput"]
    print("模式: \(modes[rec.gamepadMode] ?? String(rec.gamepadMode))   目前設定檔: \(rec.currentSlot < 3 ? String(rec.currentSlot + 1) : "預設")")
    for s in 0..<3 {
        guard rec.isSlotEnabled(s) else { print("設定檔 \(s + 1): 未啟用"); continue }
        let st = rec.effectiveRanges(.sticks, s), tr = rec.effectiveRanges(.triggers, s), ru = rec.effectiveRumble(s)
        print("設定檔 \(s + 1): 「\(rec.name(s))」")
        print("  搖桿 左 \(st.leftStart)-\(st.leftEnd) 右 \(st.rightStart)-\(st.rightEnd)   扳機 LT \(tr.leftStart)-\(tr.leftEnd) RT \(tr.rightStart)-\(tr.rightEnd)"
              + String(format: "   震動 左 %.0f%% 右 %.0f%%", ru.left * 100, ru.right * 100))
        let defaults = ConfigRecord.defaultMapping(mode: rec.gamepadMode)
        let changed = PadButton.allCases.filter { rec.effectiveMapping(s, $0) != defaults[$0.rawValue] }
            .map { "\($0.key)→\(KeyCode.name(rec.effectiveMapping(s, $0)))" }
        print("  映射改動: \(changed.isEmpty ? "無" : changed.joined(separator: " "))")
    }
}

let args = Array(CommandLine.arguments.dropFirst())
do {
    switch args.first {
    case "list":
        let devs = HID.list()
        if devs.isEmpty { print("沒有偵測到 8BitDo 的 HID 裝置") }
        for d in devs {
            print(String(format: "2dc8:%04x  %@  [%@]  usage pages: %@%@", d.productID, d.product, d.transport,
                         d.usagePages.map { String(format: "0x%04X", $0) }.joined(separator: " "),
                         d.isConfigInterface ? "  ← 設定介面" : ""))
        }
    case "info":
        let (pad, ch, dev) = openPad()
        defer { ch.close() }
        guard let info = try pad.info() else { fail(DeviceError.noAnswer("查詢韌體").localizedDescription) }
        // 只有經接收器連接時,手掣本身才會回應電量查詢
        let st = try pad.padStatus()
        print("連接: \(st != nil ? "2.4G 接收器" : "USB 線")(\(dev.product))")
        print(String(format: "韌體: %@   PID: 0x%04x", info.firmwareText, info.devicePID))
        if let st { print("手掣電量: \(st.battery)%") }
        summary(try pad.readConfig())
    case "backup":
        guard args.count == 2 else { fail("用法: u2ctl backup <檔案>") }
        let (pad, ch, _) = openPad()
        defer { ch.close() }
        let rec = try pad.readConfig()
        try Data(rec.bytes).write(to: URL(fileURLWithPath: args[1]))
        print("已備份 \(rec.bytes.count) bytes 到 \(args[1])")
    case "show":
        guard args.count == 2 else { fail("用法: u2ctl show <備份檔>") }
        summary(try ConfigRecord(bytes: [UInt8](try Data(contentsOf: URL(fileURLWithPath: args[1])))))
    case "restore":
        guard args.count == 3, args[2] == "--yes" else { fail("用法: u2ctl restore <備份檔> --yes   (會覆寫手掣上的全部設定)") }
        let rec = try ConfigRecord(bytes: [UInt8](try Data(contentsOf: URL(fileURLWithPath: args[1]))))
        let (pad, ch, _) = openPad()
        defer { ch.close() }
        _ = try pad.writeAndVerify(rec)
        print("已還原並驗證")
    case "writetest":
        // 原樣寫入:把 gamepad_mode 和 cur_slot 這 4 個 bytes 照現有的值寫回去並存入 flash,內容不變
        let (pad, ch, _) = openPad()
        defer { ch.close() }
        let before = try pad.readConfig()
        let after = try pad.writeAndVerify(before, range: 16..<20)
        print(after == before ? "原樣寫入成功:存入 flash 後讀回的 \(after.bytes.count) bytes 與寫入前完全相同"
                              : "寫入完成,但讀回的內容與寫入前不同")
        if after != before { exit(2) }
    default:
        print("""
        u2ctl list                    列出 8BitDo 的 HID 裝置
        u2ctl info                    韌體、電量、各設定檔摘要(只讀)
        u2ctl backup <檔案>           把手掣的設定存成檔案(只讀)
        u2ctl show <備份檔>           顯示備份檔的內容
        u2ctl restore <備份檔> --yes  把備份寫回手掣
        """)
    }
} catch { fail(error.localizedDescription) }
