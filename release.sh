#!/bin/bash
# Файл для скачивания: dist/WinTab-<версия>.dmg (Apple Silicon и Intel). Установленную копию не трогает.
set -euo pipefail
cd "$(dirname "$0")"
version=$(/usr/libexec/PlistBuddy -c 'Print CFBundleShortVersionString' Info.plist)
swift test
swift build -c release --arch arm64 --arch x86_64
stage=$(mktemp -d)
trap 'rm -rf "$stage"' EXIT
scripts/bundle.sh .build/apple/Products/Release/WinTab "$stage/WinTab.app"
ln -s /Applications "$stage/Applications"
cp docs/INSTALL.txt "$stage/Как установить.txt"
mkdir -p dist
dmg="dist/WinTab-$version.dmg"
hdiutil create -quiet -volname "WinTab $version" -srcfolder "$stage" -ov -format UDZO "$dmg"
(cd dist && shasum -a 256 "WinTab-$version.dmg" > "WinTab-$version.dmg.sha256")
echo "Готово: $dmg"
