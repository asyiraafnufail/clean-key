#!/usr/bin/env bash
set -euo pipefail

mkdir -p CleanLock.app/Contents/MacOS CleanLock.app/Contents/Resources

swift -module-cache-path /tmp/clang-module-cache scripts/generate_icon.swift
plutil -lint CleanLock.app/Contents/Info.plist

swiftc Sources/*.swift -target x86_64-apple-macos12.0 -o /tmp/CleanLock-x86_64 -framework Cocoa -O -module-cache-path /tmp/clang-module-cache
swiftc Sources/*.swift -target arm64-apple-macos12.0 -o /tmp/CleanLock-arm64 -framework Cocoa -O -module-cache-path /tmp/clang-module-cache
lipo -create /tmp/CleanLock-x86_64 /tmp/CleanLock-arm64 -output CleanLock.app/Contents/MacOS/CleanLock
rm -f /tmp/CleanLock-x86_64 /tmp/CleanLock-arm64

chmod +x CleanLock.app/Contents/MacOS/CleanLock
codesign --force --deep --sign - CleanLock.app
touch CleanLock.app
/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister -f CleanLock.app >/dev/null 2>&1 || true

file CleanLock.app/Contents/Resources/AppIcon.icns
lipo -info CleanLock.app/Contents/MacOS/CleanLock
file CleanLock.app/Contents/MacOS/CleanLock
codesign --verify --deep --strict --verbose=2 CleanLock.app
