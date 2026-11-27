#!/usr/bin/env bash
# Gera capturas de ecrã e um vídeo para a página da loja, no simulador iOS.
# Uso: scripts/store_screenshots.sh [UDID do simulador]
set -euo pipefail
cd "$(dirname "$0")/.."

UDID="${1:-$(xcrun simctl list devices booted | grep -Eo '[0-9A-F-]{36}' | head -1)}"
mkdir -p store_assets/ios
rm -f store_assets/ios/*.png store_assets/ios/*.mp4

# Barra de estado "limpa" (9:41, bateria cheia, rede completa).
xcrun simctl status_bar "$UDID" override --time "9:41" --batteryState charged --batteryLevel 100 \
  --cellularMode active --cellularBars 4 --wifiBars 3 --dataNetwork wifi

# Compila e instala primeiro, para o vídeo não apanhar o tempo de compilação.
flutter build ios --simulator --debug --target integration_test/store_screenshots_test.dart >/dev/null

xcrun simctl io "$UDID" recordVideo --codec h264 --force store_assets/ios/demo.mp4 &
REC=$!

flutter drive -d "$UDID" \
  --driver test_driver/integration_test.dart \
  --target integration_test/store_screenshots_test.dart 2>&1 |
while IFS= read -r line; do
  echo "$line"
  if [[ "$line" =~ SHOT:([A-Za-z0-9_]+) ]]; then
    name="${BASH_REMATCH[1]}"
    [[ "$name" == "DONE" ]] && continue
    xcrun simctl io "$UDID" screenshot "store_assets/ios/$name.png" >/dev/null 2>&1 && echo ">> captura: $name"
  fi
done

kill -INT "$REC" 2>/dev/null || true
wait "$REC" 2>/dev/null || true
xcrun simctl status_bar "$UDID" clear
echo "Pronto: store_assets/ios"
