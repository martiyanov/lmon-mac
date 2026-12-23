#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
VERSION="v1.57.3"
DIR="ThirdParty/lmon-$VERSION"
BASE="https://github.com/martiyanov/lmon/releases/download/$VERSION"
mkdir -p "$DIR"
if [ ! -f "$DIR/checksums.txt" ]; then
  curl -fsSL --retry 3 -o "$DIR/checksums.txt" "$BASE/checksums.txt"
fi
for ARCH in arm64 amd64; do
  ARCHIVE="$DIR/lmon_darwin_$ARCH.tar.gz"
  BIN="$DIR/lmon_darwin_$ARCH/lmon"
  if [ ! -x "$BIN" ]; then
    curl -fsSL --retry 3 -o "$ARCHIVE" "$BASE/lmon_darwin_$ARCH.tar.gz"
    EXPECTED=$(awk -v name="lmon_darwin_$ARCH.tar.gz" '$2==name {print $1}' "$DIR/checksums.txt")
    ACTUAL=$(shasum -a 256 "$ARCHIVE" | awk '{print $1}')
    if [ -z "$EXPECTED" ] || [ "$ACTUAL" != "$EXPECTED" ]; then
      echo "lmon $ARCH archive checksum mismatch" >&2
      exit 1
    fi
    mkdir -p "$DIR/lmon_darwin_$ARCH"
    tar -xzf "$ARCHIVE" -C "$DIR/lmon_darwin_$ARCH"
  fi
done
