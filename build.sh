#!/bin/bash
set -euo pipefail
cd -- "$(dirname -- "$0")"
# Always build into a fresh directory. Never replace an existing app.
OUT="$(mktemp -d "$PWD/build.XXXXXXXX")"
APP="$OUT/Kext Monitor.app"
mkdir -p "$APP/Contents/MacOS"
/usr/bin/xcrun swiftc -swift-version 5 -target x86_64-apple-macos14.0 -O \
  KextParser.swift KextMonitor.swift -framework AppKit -o "$APP/Contents/MacOS/KextMonitor"
/bin/cp Info.plist "$APP/Contents/Info.plist"
/usr/bin/codesign --sign - "$APP"
printf 'Built: %s\n' "$APP"
