#!/bin/bash
# Собирает и подписывает WinTab.app из готового бинарника: bundle.sh <бинарник> <куда.app>
set -euo pipefail
cd "$(dirname "$0")/.."
binary=$1 app=$2
rm -rf "$app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp "$binary" "$app/Contents/MacOS/WinTab"
cp Info.plist "$app/Contents/"
cp Icon/AppIcon.icns LICENSE "$app/Contents/Resources/"
# Постоянная подпись нужна, чтобы разрешения не слетали после пересборки и обновления.
identity="${CODESIGN_IDENTITY:-SoundMonitorControl Local Dev}"
security find-identity -v -p codesigning | grep -q "$identity" || identity="-"
codesign --force --sign "$identity" --options runtime "$app"
