// 8BitDo Ultimate 2 Wireless 的設定通道協定。
// 依據 MiguelSanzBr/8bitdo-ultimate2-linux (MIT) 的 docs/PROTOCOL.md 重新實作。
//
// 每個 report 64 bytes(含 report ID)。全部 little endian。
//   請求: 81 04 | u16 cmd | u16 sub | u16 len | u16 crc | u32 total | u32 offset | data[len] (≤45)
//   回應: 02 04 | u16 4   | u16 cmd | u16 len | u16 crc | u32 total | u32 offset | data[len]
import Foundation

public enum U2 {
    public static let vendorID = 0x2DC8
    /// 設定通道所在的 vendor usage page:手掣本身(USB 線)和 2.4G 接收器
    public static let configUsagePages: Set<Int> = [0xFF7A, 0xFFA0]
    public static let pidWired = 0x310B
    public static let pidDongle = 0x6013

    public static let configSize = 1592
    public static let chunk = 45
    public static let reportSize = 64

    public static let cmdWrite: UInt16 = 1
    public static let cmdRead: UInt16 = 2
    public static let cmdCommit: UInt16 = 6
    public static let cmdReport: UInt16 = 7
    public static let cmdInfo: UInt16 = 0x0100
    public static let commitKey: UInt16 = 0x123

    /// 經接收器查詢手掣本身:回應 byte 18 = 電量 %,19-20 = 韌體 ×100
    public static let queryPad: [UInt8] = [0x81, 0x04, 0x21, 0x01, 0x00, 0x00, 0x06]
    public static let answerPad: [UInt8] = [0x02, 0x04, 0x04, 0x00, 0x21, 0x01]
    public static let queryInfo: [UInt8] = [0x81, 0x04, 0x00, 0x01]
    public static let answerInfo: [UInt8] = [0x02, 0x04, 0x04, 0x00, 0x00, 0x01]
}

/// CRC-16/MODBUS(反射多項式 0xA001,初值 0xFFFF)
public func crc16<S: Sequence>(_ data: S) -> UInt16 where S.Element == UInt8 {
    var c: UInt16 = 0xFFFF
    for byte in data {
        c ^= UInt16(byte)
        for _ in 0..<8 {
            c = (c & 1) != 0 ? (c >> 1) ^ 0xA001 : c >> 1
        }
    }
    return c
}

func putLE<T: FixedWidthInteger>(_ value: T, into bytes: inout [UInt8]) {
    var v = value.littleEndian
    withUnsafeBytes(of: &v) { bytes.append(contentsOf: $0) }
}

/// 64-byte 請求。`length` 會把 data 補零到指定長度(讀取時送全零的資料區)。
public func buildRequest(cmd: UInt16, sub: UInt16 = 0, data: [UInt8] = [], total: UInt32 = 0,
                         offset: UInt32 = 0, length: Int? = nil, withCRC: Bool = true) -> [UInt8] {
    var payload = data
    let n = length ?? data.count
    if payload.count < n { payload += [UInt8](repeating: 0, count: n - payload.count) }
    precondition(payload.count <= U2.chunk, "payload too large")
    var pkt: [UInt8] = [0x81, 0x04]
    putLE(cmd, into: &pkt)
    putLE(sub, into: &pkt)
    putLE(UInt16(n), into: &pkt)
    putLE(withCRC ? crc16(payload) : 0, into: &pkt)
    putLE(total, into: &pkt)
    putLE(offset, into: &pkt)
    pkt += payload
    pkt += [UInt8](repeating: 0, count: U2.reportSize - pkt.count)
    return pkt
}

public struct Reply: Equatable {
    public let length: Int
    public let data: [UInt8]
}

/// `report` 是否為 `cmd` 的回應;是的話取出長度和資料。
public func parseReply(_ report: [UInt8], cmd: UInt16) -> Reply? {
    guard report.count >= 18, report[0] == 2, report[1] == 4,
          report[2] == 4, report[3] == 0,
          UInt16(report[4]) | UInt16(report[5]) << 8 == cmd else { return nil }
    let n = Int(report[6]) | Int(report[7]) << 8
    let end = min(18 + n, report.count)
    return Reply(length: n, data: Array(report[18..<end]))
}
