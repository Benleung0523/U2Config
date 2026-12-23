// 不需要手掣的自我測試:協定封包、與參考工具(Python/Rust)逐位元組對照、假手掣上的讀寫流程。
// 用法: u2selftest <Fixtures 目錄>
import Foundation
import U2Core

var failures = 0
func check(_ ok: Bool, _ what: String) {
    print(ok ? "  ok   \(what)" : "  FAIL \(what)")
    if !ok { failures += 1 }
}

let dir = URL(fileURLWithPath: CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "Fixtures")
func load(_ name: String) -> [UInt8] { [UInt8](try! Data(contentsOf: dir.appendingPathComponent(name))) }

print("協定")
check(crc16(Array("123456789".utf8)) == 0x4B37, "CRC-16/MODBUS 標準測試值")
let readReq = buildRequest(cmd: U2.cmdRead, total: 1592, offset: 45, length: 45)
check(readReq.count == 64 && Array(readReq[0..<18]) ==
      [0x81, 0x04, 0x02, 0x00, 0x00, 0x00, 0x2D, 0x00] + { let c = crc16([UInt8](repeating: 0, count: 45)); return [UInt8(c & 0xFF), UInt8(c >> 8)] }()
      + [0x38, 0x06, 0, 0, 0x2D, 0, 0, 0], "讀取請求的檔頭")
let commit = buildRequest(cmd: U2.cmdCommit, sub: U2.commitKey, withCRC: false)
check(Array(commit[0..<10]) == [0x81, 0x04, 0x06, 0x00, 0x23, 0x01, 0, 0, 0, 0], "commit 請求")
check(Array(buildRequest(cmd: U2.cmdInfo, withCRC: false)[0..<4]) == U2.queryInfo, "info 請求與固定查詢一致")

print("解碼:與參考工具的 a.json 對照")
let a = try! ConfigRecord(bytes: load("a.bin"))
let json = try! JSONSerialization.jsonObject(with: Data(contentsOf: dir.appendingPathComponent("a.json"))) as! [String: Any]
check(Int(a.crcValue) == json["crc_value"] as! Int, "crc_value")
check(Int(a.gamepadMode) == json["gamepad_mode"] as! Int, "gamepad_mode")
check(Int(a.currentSlot) == json["cur_slot"] as! Int, "cur_slot")
func flagName(_ v: UInt32) -> String {
    v == Flag.enabled ? "enabled" : v == Flag.disabled ? "disabled" : v == 0 ? "off" : String(format: "0x%08x", v)
}
let featureNames: [(UInt32, String)] = [(0x1, "invert_LS_X"), (0x2, "invert_LS_Y"), (0x4, "invert_RS_X"), (0x8, "invert_RS_Y"),
                                        (0x10, "swap_sticks"), (0x80, "swap_triggers"), (0x100, "swap_LS_dpad"), (0x8000, "trigger_rumble")]
let slots = json["slots"] as! [[String: Any]]
for s in 0..<3 {
    let j = slots[s]
    var ok = flagName(a.slotFlag(s)) == j["flag"] as! String
    func sec(_ k: String) -> [String: Any] { j[k] as! [String: Any] }
    for (name, kind) in [("sticks", RangeSection.sticks), ("triggers", .triggers), ("xinput_rumble", .triggerRumble)] {
        let r = a.ranges(kind, s), d = sec(name)
        ok = ok && flagName(a.rangeFlag(kind, s)) == d["flag"] as! String
            && Int(r.leftStart) == d["left_start"] as! Int && Int(r.leftEnd) == d["left_end"] as! Int
            && Int(r.rightStart) == d["right_start"] as! Int && Int(r.rightEnd) == d["right_end"] as! Int
    }
    check(ok, "設定檔 \(s):flag、搖桿、扳機、扳機震動範圍")

    let rum = sec("rumble"), rv = a.rumble(s)
    func same(_ f: Float, _ any: Any?) -> Bool {
        guard let n = any as? Double else { return !f.isFinite }     // null = NaN(未寫過的 flash)
        return abs(Double(f) - n) <= max(abs(n) * 1e-3, 1e-4)
    }
    check(flagName(a.rumbleFlag(s)) == rum["flag"] as! String && same(rv.left, rum["left"]) && same(rv.right, rum["right"]),
          "設定檔 \(s):震動")

    let map = sec("mapping")
    var mapOK = flagName(a.mappingFlag(s)) == map["flag"] as! String
    for b in PadButton.allCases { mapOK = mapOK && KeyCode.name(a.mapping(s, b)) == map[b.key] as! String }
    check(mapOK, "設定檔 \(s):22 個按鍵映射")

    let f = a.features(s)
    var names = featureNames.filter { f & $0.0 != 0 }.map { $0.1 }
    let rest = f & ~featureNames.reduce(UInt32(0)) { $0 | $1.0 }
    if rest != 0 { names.append(String(format: "0x%08x", rest)) }
    let want = sec("special")["features"]
    check(flagName(a.specialFlag(s)) == sec("special")["flag"] as! String
          && ((want as? [String]) == names || (want as? String) == "0xffffffff" && f == 0xFFFF_FFFF), "設定檔 \(s):特殊功能")
    check(a.name(s) == j["name"] as! String, "設定檔 \(s):名稱")
}

print("編碼:重做參考工具的測試步驟,結果要與 b.bin 完全相同")
var e = a
e.makeDefaultSlot(1, name: "Linux")
e.setName(0, "Ünïcødé ✓ name that is long")
e.setFeatures(0, 0x41)                                   // invert_LS_X + 未知 bit 0x40
e.setMapping(0, .a, KeyCode.code(named: "B")!)
e.setMapping(0, .b, KeyCode.code(named: "LS_Up")!)
e.setMapping(0, .p1, 0x123)
e.setU32(1208 + 4, 0x123456)                             // 設定檔 0 的 led_dynamic 顏色
e.setF32(116 + 4, 0.5)                                   // 設定檔 0 的左震動
e.setU8(152 + 4, 5)                                      // 設定檔 0 的左搖桿內死區
e.currentSlot = 0
e.refreshCRC()
let b = load("b.bin")
let diff = (0..<b.count).filter { e.bytes[$0] != b[$0] }
check(diff.isEmpty, "與 b.bin 逐位元組相同" + (diff.isEmpty ? "" : "(不同的位置:\(diff.prefix(20)))"))

print("空白手掣(全新 flash)")
var blank = try! ConfigRecord(bytes: load("blank_config.bin"))
check(!blank.isSlotEnabled(0) && blank.name(0) == "" && blank.currentSlot == 3, "讀出為未啟用")
check(blank.effectiveRanges(.sticks, 0) == Ranges(17, 128, 17, 128) && blank.effectiveRumble(0) == (1, 1)
      && blank.effectiveMapping(0, .a) == 0x2000 && blank.effectiveFeatures(0) == [], "未啟用的區段顯示預設值")
blank.makeDefaultSlot(0, name: "測試")
check(blank.isSlotEnabled(0) && blank.name(0) == "測試" && blank.mapping(0, .p1) == 0 && blank.mapping(0, .star) == 0x10000,
      "建立預設設定檔")

print("假手掣:讀取、局部寫入、存入 flash、讀回驗證")
let fake = FakeChannel(record: load("a.bin"))
let pad = Controller(channel: fake)
let info = try! pad.info()
check(info?.firmwareText == "1.10" && info?.devicePID == 0x6012, "韌體與 PID")
check(try! pad.padStatus() == nil, "用線連接時沒有電量回應")
check(try! pad.currentSlot() == 1, "目前設定檔")
let read = try! pad.readConfig()
check(read == a, "讀出的紀錄與手掣內容相同")
var edited = read
edited.editMapping(1, .p1, KeyCode.code(named: "A")!)
edited.editRanges(.sticks, 1, Ranges(10, 120, 12, 128))
let span = edited.changedSpan(from: read)!
let back = try! pad.writeAndVerify(edited, range: span)
check(back.bytes == fake.flash && fake.flash[span] == edited.bytes[span], "改動已存入 flash")
let outside = (0..<1592).filter { !span.contains($0) }
check(outside.allSatisfy { fake.flash[$0] == a.bytes[$0] }, "範圍以外的位元組沒有被動到")
check(fake.reportsOn, "寫入後輸入 report 已開回")
check(fake.log.last == "commit" && fake.log.filter { $0.hasPrefix("write") }.count == (span.count + 44) / 45,
      "寫入分段數正確(\(span.count) bytes)")
let whole = try! pad.writeAndVerify(a)
check(whole == a, "整份還原")
check(edited.changedSpan(from: edited) == nil, "沒有改動時不寫入")

print(failures == 0 ? "\n全部通過" : "\n\(failures) 項失敗")
exit(failures == 0 ? 0 : 1)
