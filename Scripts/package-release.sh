#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
./Scripts/build-app.sh
VERSION=$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' dist/lmon.app/Contents/Info.plist)
ZIP="dist/lmon-$VERSION-macOS-universal.zip"
rm -f "$ZIP" "$ZIP.sha256"
ROOT=$(pwd)
(cd dist && zip -q -r -X "$ROOT/$ZIP" lmon.app)
(cd dist && shasum -a 256 "$(basename "$ZIP")" > "$(basename "$ZIP").sha256")
echo "$ZIP"
cat "$ZIP.sha256"
