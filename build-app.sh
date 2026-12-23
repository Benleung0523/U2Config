#!/bin/bash
# 編譯並打包成 U2Config.app(放在專案目錄的 build/ 下)
set -euo pipefail
cd "$(dirname "$0")"
swift build -c release
APP="build/Ultimate 2 設定.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS"
cp .build/release/U2Config "$APP/Contents/MacOS/U2Config"
mkdir -p "$APP/Contents/Resources"
cp icon/AppIcon.icns "$APP/Contents/Resources/AppIcon.icns"
cp .build/release/u2ctl build/u2ctl
cat > "$APP/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleExecutable</key><string>U2Config</string>
    <key>CFBundleIdentifier</key><string>local.u2config</string>
    <key>CFBundleName</key><string>Ultimate 2 設定</string>
    <key>CFBundleDisplayName</key><string>Ultimate 2 設定</string>
    <key>CFBundleIconFile</key><string>AppIcon</string>
    <key>CFBundlePackageType</key><string>APPL</string>
    <key>CFBundleShortVersionString</key><string>0.1</string>
    <key>CFBundleVersion</key><string>1</string>
    <key>LSMinimumSystemVersion</key><string>13.0</string>
    <key>LSApplicationCategoryType</key><string>public.app-category.utilities</string>
    <key>NSHighResolutionCapable</key><true/>
</dict>
</plist>
PLIST
codesign --force --sign - "$APP" >/dev/null 2>&1
echo "已建立 $APP"
