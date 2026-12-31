#!/bin/sh
# Exports the macOS app, keeps the Apple silicon half and signs it for this Mac.
set -e
cd "$(dirname "$0")/.."
APP="build/London Street Culture.app"
rm -rf "$APP"; mkdir -p build
"${GODOT:-godot}" --headless --path . --export-release macOS "$APP"
BIN=$(find "$APP/Contents/MacOS" -type f | head -1)
if lipo -archs "$BIN" | grep -q x86_64; then lipo "$BIN" -thin arm64 -output "$BIN.tmp"; mv "$BIN.tmp" "$BIN"; chmod +x "$BIN"; fi
codesign --force --deep -s - "$APP"
codesign --verify --deep "$APP" && du -sh "$APP"
