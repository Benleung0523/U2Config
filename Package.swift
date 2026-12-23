// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "U2Config",
    platforms: [.macOS(.v13)],
    targets: [
        // 協定、設定紀錄、HID 傳輸:不依賴任何介面
        .target(name: "U2Core"),
        .executableTarget(name: "u2ctl", dependencies: ["U2Core"]),
        .executableTarget(name: "U2Config", dependencies: ["U2Core"]),
        .executableTarget(name: "u2selftest", dependencies: ["U2Core"]),
    ]
)
