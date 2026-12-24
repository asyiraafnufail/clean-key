#!/usr/bin/env bash
set -euo pipefail

VERSION=$(/usr/libexec/PlistBuddy -c "Print :CFBundleShortVersionString" CleanLock.app/Contents/Info.plist)
ZIP_NAME="CleanLock-${VERSION}-universal.zip"
DMG_NAME="CleanLock-${VERSION}-universal.dmg"
DMG_STAGE="/tmp/CleanLock-dmg"

bash scripts/build.sh

rm -rf dist "$DMG_STAGE"
mkdir -p dist "$DMG_STAGE"

ditto -c -k --sequesterRsrc --keepParent CleanLock.app "dist/${ZIP_NAME}"

cp -R CleanLock.app "$DMG_STAGE/"
ln -s /Applications "$DMG_STAGE/Applications"
hdiutil create -volname "CleanLock ${VERSION}" -srcfolder "$DMG_STAGE" -ov -format UDZO "dist/${DMG_NAME}"
rm -rf "$DMG_STAGE"

(cd dist && shasum -a 256 CleanLock-* > SHA256SUMS.txt)

ls -lh dist
cat dist/SHA256SUMS.txt
