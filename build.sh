#!/bin/bash
# Сборка для себя: ставит приложение в /Applications. Для раздачи — release.sh.
set -euo pipefail
cd "$(dirname "$0")"
swift build -c release
scripts/bundle.sh .build/release/WinTab WinTab.app
# Разрешения выдаются копии в /Applications.
pkill -x WinTab || true
rm -rf /Applications/WinTab.app
# Переносим, а не копируем: две копии с одним ID путают список разрешений.
mv WinTab.app /Applications/WinTab.app
echo "Готово: /Applications/WinTab.app"
