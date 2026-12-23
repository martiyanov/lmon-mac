#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
swift build -c release
APP="dist/lmon.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS"
cp .build/release/LmonMac "$APP/Contents/MacOS/LmonMac"
cat > "$APP/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleDisplayName</key><string>lmon</string>
<key>CFBundleName</key><string>lmon</string>
<key>CFBundleExecutable</key><string>LmonMac</string>
<key>CFBundleIdentifier</key><string>com.martiyanov.lmon</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleShortVersionString</key><string>0.1.0</string>
<key>CFBundleVersion</key><string>1</string>
<key>LSMinimumSystemVersion</key><string>14.0</string>
<key>LSUIElement</key><true/>
<key>NSHighResolutionCapable</key><true/>
<key>NSHumanReadableCopyright</key><string>MIT © martiyanov</string>
</dict></plist>
PLIST
codesign --force --deep --sign - "$APP"
echo "Built $APP"
