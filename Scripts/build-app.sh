#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
./Scripts/fetch-lmon.sh
swift build -c release --triple arm64-apple-macosx14.0 --scratch-path .build/arm64
swift build -c release --triple x86_64-apple-macosx14.0 --scratch-path .build/x86_64
APP="dist/lmon.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
lipo -create .build/arm64/out/Products/Release/LmonMac .build/x86_64/out/Products/Release/LmonMac -output "$APP/Contents/MacOS/LmonMac"
chmod 755 "$APP/Contents/MacOS/LmonMac"
VENDOR="ThirdParty/lmon-v1.57.4"
lipo -create "$VENDOR/lmon_darwin_arm64/lmon" "$VENDOR/lmon_darwin_amd64/lmon" -output "$APP/Contents/Resources/lmon"
chmod 755 "$APP/Contents/Resources/lmon"
cp "$VENDOR/lmon_darwin_arm64/LICENSE" "$APP/Contents/Resources/LICENSE-lmon.txt"
cp Assets/AppIcon.icns "$APP/Contents/Resources/AppIcon.icns"
cat > "$APP/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleDisplayName</key><string>lmon</string>
<key>CFBundleName</key><string>lmon</string>
<key>CFBundleExecutable</key><string>LmonMac</string>
<key>CFBundleIdentifier</key><string>com.martiyanov.lmon</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleShortVersionString</key><string>0.2.0</string>
<key>CFBundleVersion</key><string>4</string>
<key>CFBundleIconFile</key><string>AppIcon</string>
<key>CFBundleInfoDictionaryVersion</key><string>6.0</string>
<key>LSMinimumSystemVersion</key><string>14.0</string>
<key>LSApplicationCategoryType</key><string>public.app-category.utilities</string>
<key>LSUIElement</key><true/>
<key>NSHighResolutionCapable</key><true/>
<key>NSHumanReadableCopyright</key><string>MIT © martiyanov</string>
</dict></plist>
PLIST
codesign --force --deep --sign - "$APP"
codesign --verify --deep --strict "$APP"
echo "Built $APP"
