#!/usr/bin/env bash
# Build mcx.dylib for Zombie High School (arm64, iOS). Needs the iOS SDK:
#   - macOS with Xcode / Command Line Tools, OR
#   - Linux/WSL with an iOS toolchain exposing `xcrun` (theos) — see Makefile.
set -euo pipefail
cd "$(dirname "$0")"

SDK="$(xcrun --sdk iphoneos --show-sdk-path)"
MINVER=15.0
OUT=mcx.dylib

clang++ -arch arm64 -isysroot "$SDK" -miphoneos-version-min="$MINVER" \
  -dynamiclib -fobjc-arc -std=c++17 -O2 -Wall -Wno-deprecated-declarations \
  -install_name @executable_path/Frameworks/mcx.dylib \
  -framework UIKit -framework Foundation \
  -o "$OUT" \
  src/entry.mm src/features.mm src/overlay.mm

echo "built $OUT"
otool -L "$OUT" | sed -n '1,8p'
echo "install name:"; otool -D "$OUT"
