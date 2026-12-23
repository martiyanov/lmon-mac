#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
./Scripts/fetch-lmon.sh
swift build -c release
APP="dist/lmon.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS"
cp .build/release/LmonMac "$APP/Contents/MacOS/LmonMac"
mkdir -p "$APP/Contents/Resources"
VENDOR="ThirdParty/lmon-v1.57.3"
lipo -create "$VENDOR/lmon_darwin_arm64/lmon" "$VENDOR/lmon_darwin_amd64/lmon" -output "$APP/Contents/Resources/lmon"
chmod 755 "$APP/Contents/Resources/lmon"
cp "$VENDOR/lmon_darwin_arm64/LICENSE" "$APP/Contents/Resources/LICENSE-lmon.txt"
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
