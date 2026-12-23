// 設定紀錄(1592 bytes,官方 app 的 custom_config_record_t_u2):三個設定檔。
// 這裡直接在原始 bytes 上讀寫各欄位,沒碰過的位元組原封不動保留。
// 位移見 MiguelSanzBr/8bitdo-ultimate2-linux 的 docs/PROTOCOL.md。
import Foundation

public enum Flag {
    public static let enabled: UInt32 = 0x2020_0911
    public static let disabled: UInt32 = 0x2019_0000
}

/// 實體按鍵,順序即 mapping 區的順序。P1 = PR、P2 = PL(背鍵),P3 = L4、P4 = R4(肩鍵旁的小鍵)。
public enum PadButton: Int, CaseIterable, Identifiable {
    case a, b, x, y, lb, rb, lt, rt, l3, r3, select, start, star, home, up, down, left, right, p1, p2, p3, p4
    public var id: Int { rawValue }
    /// 參考工具(u2ctl)用的名字
    public var key: String {
        ["A", "B", "X", "Y", "LB", "RB", "LT", "RT", "L3", "R3", "Select", "Start", "Star", "Home",
         "Up", "Down", "Left", "Right", "P1", "P2", "P3", "P4"][rawValue]
    }
}

/// 按鍵可以指定的功能碼
public enum KeyCode {
    public static let table: [(code: UInt32, name: String)] = [
        (0, "None"), (0x1, "Start"), (0x2, "L3"), (0x4, "R3"), (0x8, "Select"), (0x10, "X"), (0x20, "Y"),
        (0x40, "Right"), (0x80, "Left"), (0x100, "Down"), (0x200, "Up"), (0x400, "LB"), (0x800, "RB"),
        (0x1000, "B"), (0x2000, "A"), (0x4000, "LT"), (0x8000, "RT"), (0x10000, "Menu"), (0x20000, "Home"),
        (0x100000, "P5"), (0x200000, "P3"), (0x400000, "Screenshot"), (0x800000, "TurboSingle"),
        (0x1000000, "TurboAuto"), (0x2000000, "P1"), (0x4000000, "P2"), (0x40000000, "P4"),
        (0x0800_0001, "RS_Up"), (0x0800_0002, "RS_Down"), (0x0800_0004, "RS_Left"), (0x0800_0008, "RS_Right"),
        (0x0800_0010, "LS_Up"), (0x0800_0020, "LS_Down"), (0x0800_0040, "LS_Left"), (0x0800_0080, "LS_Right"),
    ]
    /// 可以同時送出的輸出(單一 bit),寫成 "A+B"
    static let comboOrder = ["A", "B", "X", "Y", "LB", "RB", "LT", "RT", "L3", "R3", "Select", "Start",
                             "Up", "Down", "Left", "Right"]

    public static func code(named name: String) -> UInt32? { table.first { $0.name == name }?.code }

    /// 與參考工具相同的顯示名:已知碼、"A+B" 組合、否則 0x........
    public static func name(_ code: UInt32) -> String {
        if let n = table.first(where: { $0.code == code })?.name { return n }
        let parts = comboOrder.filter { code & (KeyCode.code(named: $0) ?? 0) != 0 }
        if parts.count > 1, parts.reduce(UInt32(0), { $0 | KeyCode.code(named: $1)! }) == code {
            return parts.joined(separator: "+")
        }
        return String(format: "0x%08x", code)
    }
}

public struct Feature: OptionSet {
    public let rawValue: UInt32
    public init(rawValue: UInt32) { self.rawValue = rawValue }
    public static let invertLSX = Feature(rawValue: 0x1)
    public static let invertLSY = Feature(rawValue: 0x2)
    public static let invertRSX = Feature(rawValue: 0x4)
    public static let invertRSY = Feature(rawValue: 0x8)
    public static let swapSticks = Feature(rawValue: 0x10)
    public static let swapTriggers = Feature(rawValue: 0x80)
    public static let swapLSDpad = Feature(rawValue: 0x100)
    public static let triggerRumble = Feature(rawValue: 0x8000)
}

/// 帶 4-byte flag 加四個 u8 的區段:搖桿、扳機、扳機震動範圍
public enum RangeSection {
    case sticks, triggers, triggerRumble
    var base: Int {
        switch self {
        case .sticks: return 152
        case .triggers: return 176
        case .triggerRumble: return 1148
        }
    }
}

public struct Ranges: Equatable {
    public var leftStart: UInt8, leftEnd: UInt8, rightStart: UInt8, rightEnd: UInt8
    public init(_ a: UInt8, _ b: UInt8, _ c: UInt8, _ d: UInt8) {
        leftStart = a; leftEnd = b; rightStart = c; rightEnd = d
    }
}

public struct ConfigRecord: Equatable {
    public private(set) var bytes: [UInt8]

    public enum RecordError: Error, LocalizedError {
        case badSize(Int)
        public var errorDescription: String? {
            if case .badSize(let n) = self { return "設定紀錄應該是 \(U2.configSize) bytes,實際是 \(n) bytes" }
            return nil
        }
    }

    public init(bytes: [UInt8]) throws {
        guard bytes.count == U2.configSize else { throw RecordError.badSize(bytes.count) }
        self.bytes = bytes
    }

    // MARK: 原始讀寫

    public func u8(_ o: Int) -> UInt8 { bytes[o] }
    public func u16(_ o: Int) -> UInt16 { UInt16(bytes[o]) | UInt16(bytes[o + 1]) << 8 }
    public func u32(_ o: Int) -> UInt32 {
        UInt32(bytes[o]) | UInt32(bytes[o + 1]) << 8 | UInt32(bytes[o + 2]) << 16 | UInt32(bytes[o + 3]) << 24
    }
    public func f32(_ o: Int) -> Float { Float(bitPattern: u32(o)) }

    public mutating func setU8(_ o: Int, _ v: UInt8) { bytes[o] = v }
    public mutating func setU16(_ o: Int, _ v: UInt16) {
        bytes[o] = UInt8(v & 0xFF); bytes[o + 1] = UInt8(v >> 8)
    }
    public mutating func setU32(_ o: Int, _ v: UInt32) {
        for i in 0..<4 { bytes[o + i] = UInt8((v >> (8 * UInt32(i))) & 0xFF) }
    }
    public mutating func setF32(_ o: Int, _ v: Float) { setU32(o, v.bitPattern) }

    /// UTF-16BE、最多 16 字、以 0x0000 結尾;含 0xFF 即未寫過的 flash,當作空字串
    func string32(_ o: Int) -> String {
        let raw = Array(bytes[o..<o + 32])
        if raw.contains(0xFF) { return "" }
        var units: [UInt16] = []
        for i in stride(from: 0, to: 32, by: 2) {
            let u = UInt16(raw[i]) << 8 | UInt16(raw[i + 1])
            if u == 0 { break }
            units.append(u)
        }
        return String(decoding: units, as: UTF16.self)
    }

    mutating func setString32(_ o: Int, _ s: String) {
        // 與參考工具一致:讀出來已經相同就不動(未寫過的 flash 讀作空字串,保持原狀);
        // 否則取前 16 個字元再編碼,最多寫 32 bytes
        if string32(o) == s { return }
        var out: [UInt8] = []
        for scalar in s.unicodeScalars.prefix(16) {
            for u in String(scalar).utf16 where out.count + 2 <= 32 {
                out.append(UInt8(u >> 8)); out.append(UInt8(u & 0xFF))
            }
        }
        out += [UInt8](repeating: 0, count: 32 - out.count)
        bytes.replaceSubrange(o..<o + 32, with: out)
    }

    // MARK: 檔頭

    public var crcValue: UInt32 { u32(12) }
    /// 0 Switch、1 Android、3 Windows/XInput
    public var gamepadMode: UInt16 { u16(16) }
    /// 手掣目前使用的設定檔(0-2;3 以上 = 預設,沒有套用自訂設定檔)
    public var currentSlot: UInt16 {
        get { u16(18) }
        set { setU16(18, newValue) }
    }

    /// 與官方 app 相同的算法:整份紀錄(舊 crc 仍在裡面)的 CRC-16
    public mutating func refreshCRC() { setU32(12, UInt32(crc16(bytes))) }

    // MARK: 設定檔

    public func slotFlag(_ s: Int) -> UInt32 { u32(4 * s) }
    public mutating func setSlotFlag(_ s: Int, _ v: UInt32) { setU32(4 * s, v) }
    public func isSlotEnabled(_ s: Int) -> Bool { slotFlag(s) == Flag.enabled }

    public func name(_ s: Int) -> String { string32(20 + 32 * s) }
    public mutating func setName(_ s: Int, _ v: String) { setString32(20 + 32 * s, v) }

    // 震動:flag、float 左、float 右(0...1)
    func rumbleBase(_ s: Int) -> Int { 116 + 12 * s }
    public func rumbleFlag(_ s: Int) -> UInt32 { u32(rumbleBase(s)) }
    public func rumble(_ s: Int) -> (left: Float, right: Float) {
        (f32(rumbleBase(s) + 4), f32(rumbleBase(s) + 8))
    }
    public mutating func setRumble(_ s: Int, left: Float, right: Float) {
        setF32(rumbleBase(s) + 4, left); setF32(rumbleBase(s) + 8, right)
    }
    public mutating func setRumbleFlag(_ s: Int, _ v: UInt32) { setU32(rumbleBase(s), v) }

    // 搖桿 / 扳機 / 扳機震動範圍
    public func rangeFlag(_ sec: RangeSection, _ s: Int) -> UInt32 { u32(sec.base + 8 * s) }
    public mutating func setRangeFlag(_ sec: RangeSection, _ s: Int, _ v: UInt32) { setU32(sec.base + 8 * s, v) }
    public func ranges(_ sec: RangeSection, _ s: Int) -> Ranges {
        let o = sec.base + 8 * s + 4
        return Ranges(bytes[o], bytes[o + 1], bytes[o + 2], bytes[o + 3])
    }
    public mutating func setRanges(_ sec: RangeSection, _ s: Int, _ r: Ranges) {
        let o = sec.base + 8 * s + 4
        bytes[o] = r.leftStart; bytes[o + 1] = r.leftEnd; bytes[o + 2] = r.rightStart; bytes[o + 3] = r.rightEnd
    }

    // 特殊功能:flag、bit 遮罩
    func specialBase(_ s: Int) -> Int { 200 + 8 * s }
    public func specialFlag(_ s: Int) -> UInt32 { u32(specialBase(s)) }
    public mutating func setSpecialFlag(_ s: Int, _ v: UInt32) { setU32(specialBase(s), v) }
    public func features(_ s: Int) -> UInt32 { u32(specialBase(s) + 4) }
    public mutating func setFeatures(_ s: Int, _ v: UInt32) { setU32(specialBase(s) + 4, v) }

    // 按鍵映射:flag、22 × u32 功能碼
    func mappingBase(_ s: Int) -> Int { 224 + 92 * s }
    public func mappingFlag(_ s: Int) -> UInt32 { u32(mappingBase(s)) }
    public mutating func setMappingFlag(_ s: Int, _ v: UInt32) { setU32(mappingBase(s), v) }
    public func mapping(_ s: Int, _ b: PadButton) -> UInt32 { u32(mappingBase(s) + 4 + 4 * b.rawValue) }
    public mutating func setMapping(_ s: Int, _ b: PadButton, _ code: UInt32) {
        setU32(mappingBase(s) + 4 + 4 * b.rawValue, code)
    }

    /// 新設定檔的預設映射(與 Windows app 一致)
    public static func defaultMapping(mode: UInt16) -> [UInt32] {
        let face = mode == 0 ? ["B", "A", "Y", "X"] : ["A", "B", "X", "Y"]
        let names = face + ["LB", "RB", "LT", "RT", "L3", "R3", "Select", "Start",
                            mode == 0 ? "Screenshot" : "Menu", "Home", "Up", "Down", "Left", "Right",
                            "None", "None", "None", "None"]
        return names.map { KeyCode.code(named: $0)! }
    }

    public static func defaultRanges(_ sec: RangeSection, mode: UInt16) -> Ranges {
        switch sec {
        case .sticks: return Ranges(17, 128, 17, 128)
        case .triggers: return Ranges(mode == 0 ? 77 : 0, 255, mode == 0 ? 77 : 0, 255)
        case .triggerRumble: return Ranges(1, 100, 1, 100)
        }
    }

    /// 把設定檔 `s` 填成 Windows app 建立新設定檔時的預設值。
    public mutating func makeDefaultSlot(_ s: Int, name: String) {
        let mode = gamepadMode
        let on = Flag.enabled
        setSlotFlag(s, on)
        setName(s, name)
        setRumbleFlag(s, on); setRumble(s, left: 1, right: 1)
        for sec in [RangeSection.sticks, .triggers, .triggerRumble] {
            setRangeFlag(sec, s, on); setRanges(sec, s, Self.defaultRanges(sec, mode: mode))
        }
        setSpecialFlag(s, on); setFeatures(s, 0)
        setMappingFlag(s, on)
        for (b, code) in zip(PadButton.allCases, Self.defaultMapping(mode: mode)) { setMapping(s, b, code) }
        // 巨集:啟用但數量為 0,四筆紀錄清空
        let m = 500 + 216 * s
        setU32(m, on); setU8(m + 4, 0)
        for r in 0..<4 {
            let ro = m + 8 + 52 * r
            setString32(ro, "")
            setU8(ro + 32, UInt8(truncatingIfNeeded: mode)); setU8(ro + 33, 0)
            setU16(ro + 34, 0); setU16(ro + 36, 0)
            setU32(ro + 40, 0); setU32(ro + 44, 0); setU32(ro + 48, 0)
        }
        // 體感:停用,只設靈敏度和死區補償
        let g = 1172 + 12 * s
        setU32(g, Flag.disabled); setU8(g + 9, 10); setU8(g + 10, 40)
        // 燈效
        let d = 1208 + 12 * s
        setU32(d, on); setU32(d + 4, 0x260032); setU32(d + 8, 0x084E50)
        let h = 1244 + 16 * s
        setU32(h, on); setU32(h + 4, 0xCC6200); setU32(h + 8, 0xCC0000); setU8(h + 12, 7)
        let l = 1292 + 100 * s
        setU32(l, on)
        for i in 0..<24 { setU32(l + 4 + 4 * i, 0x7E3200) }
    }

    // MARK: 編輯用:區段未啟用時先填預設值再改

    public func effectiveRanges(_ sec: RangeSection, _ s: Int) -> Ranges {
        rangeFlag(sec, s) == Flag.enabled ? ranges(sec, s) : Self.defaultRanges(sec, mode: gamepadMode)
    }
    public mutating func editRanges(_ sec: RangeSection, _ s: Int, _ r: Ranges) {
        setRangeFlag(sec, s, Flag.enabled); setRanges(sec, s, r)
    }

    public func effectiveRumble(_ s: Int) -> (left: Float, right: Float) {
        let r = rumble(s)
        guard rumbleFlag(s) == Flag.enabled, r.left.isFinite, r.right.isFinite else { return (1, 1) }
        return (min(max(r.left, 0), 1), min(max(r.right, 0), 1))
    }
    public mutating func editRumble(_ s: Int, left: Float, right: Float) {
        setRumbleFlag(s, Flag.enabled); setRumble(s, left: left, right: right)
    }

    public func effectiveFeatures(_ s: Int) -> Feature {
        specialFlag(s) == Flag.enabled ? Feature(rawValue: features(s)) : []
    }
    /// 只改 `feature` 這個 bit,其餘未知的 bit 保留
    public mutating func editFeature(_ s: Int, _ feature: Feature, _ on: Bool) {
        var f = effectiveFeatures(s)
        if on { f.insert(feature) } else { f.remove(feature) }
        setSpecialFlag(s, Flag.enabled); setFeatures(s, f.rawValue)
    }

    public func effectiveMapping(_ s: Int, _ b: PadButton) -> UInt32 {
        mappingFlag(s) == Flag.enabled ? mapping(s, b) : Self.defaultMapping(mode: gamepadMode)[b.rawValue]
    }
    public mutating func editMapping(_ s: Int, _ b: PadButton, _ code: UInt32) {
        if mappingFlag(s) != Flag.enabled {
            for (x, c) in zip(PadButton.allCases, Self.defaultMapping(mode: gamepadMode)) { setMapping(s, x, c) }
            setMappingFlag(s, Flag.enabled)
        }
        setMapping(s, b, code)
    }

    // MARK: 比較

    /// 與 `old` 不同的位元組範圍(不計 crc_value:官方 app 局部寫入時不更新它,韌體也不檢查)
    public func changedSpan(from old: ConfigRecord) -> Range<Int>? {
        var lo: Int?, hi = 0
        for i in 0..<bytes.count where bytes[i] != old.bytes[i] && !(12..<16).contains(i) {
            if lo == nil { lo = i }
            hi = i + 1
        }
        return lo.map { $0..<hi }
    }
}
