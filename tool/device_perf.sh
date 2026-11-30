#!/bin/bash
# Haqiqiy iPhone'da surish unumdorligi va 375 pt dizayn rasmlari (PROFILE rejimi):
# integration_test/perf_device_scroll_test.dart (soxta ma'lumot, tarmoq yo'q, telefondagi
# haqiqiy sessiya/sozlamalarga tegmaydi).
#
#   tool/device_perf.sh <UDID> [natija_papkasi] [flutter drive qo'shimcha argumentlari...]
#   masalan: tool/device_perf.sh 00008030-00015D8A2291802E build/device_perf/akhmad
#            tool/device_perf.sh <UDID> build/device_perf/home --dart-define=DEVPERF_ONLY=c_home,s_home
#
# Diqqat:
# - `flutter drive` `--keep-app-running` siz ilovani telefondan O'CHIRIB yuboradi (ma'lumoti
#   yo'qoladi) — shuning uchun doim `--keep-app-running` (ilova ustidan o'rnatiladi, ma'lumot qoladi).
# - Oxirida telefonda sinov ilovasi qoladi — skript oddiy RELEASE ilovani qayta o'rnatib, ochadi
#   (NO_REINSTALL=1 — o'rnatmaslik). Telefon ochiq (qulfsiz) va ulangan bo'lsin.
# - Boshqa agent Xcode/Gradle build qilayotgan bo'lsa — tugashini kuting.
set -u
UDID="${1:?UDID kerak (xcrun devicectl list devices)}"
shift
OUT="build/device_perf/$(date +%Y%m%d_%H%M)"
if [ $# -gt 0 ] && [ "${1#-}" = "$1" ]; then OUT="$1"; shift; fi
cd "$(dirname "$0")/.."
mkdir -p "$OUT"

state=$(xcrun devicectl list devices 2>/dev/null | grep "$UDID")
if ! echo "$state" | grep -qwE "connected|available"; then
  echo "Telefon ulanmagan: $state"; exit 1
fi
if pgrep -x xcodebuild >/dev/null; then echo "Diqqat: boshqa xcodebuild ishlayapti — tugashini kuting."; exit 1; fi

echo "1/3 o'lchov (profile, ~10 daqiqa) → $OUT/drive.log"
flutter drive --profile --keep-app-running -d "$UDID" \
  --driver test_driver/perf_device_driver.dart \
  --target integration_test/perf_device_scroll_test.dart \
  --dart-define=API_BASE=http://127.0.0.1:9 --dart-define=WS_BASE=ws://127.0.0.1:9 \
  --dart-define=LIVEKIT_URL=ws://127.0.0.1:9 --dart-define=WEB_BASE=http://127.0.0.1:9 \
  --dart-define=HOME_TOUR=false --dart-define=SCREEN_PRIVACY=false \
  "$@" > "$OUT/drive.log" 2>&1
echo "   drive: $(grep -E 'All tests passed|Some tests failed|Failed to build' "$OUT/drive.log" | head -1)"

echo "2/3 natijalar va rasmlar → $OUT/files"
rm -rf "$OUT/files"
xcrun devicectl device copy from --device "$UDID" --domain-type appDataContainer \
  --domain-identifier uz.tezkorhimoya.tezkorHimoyaApp --source Library/Caches/device_perf \
  --destination "$OUT/files" > "$OUT/copy.log" 2>&1
python3 - "$OUT/files/devperf.log" <<'EOF' | tee "$OUT/summary.txt"
import json, sys
try:
    lines = open(sys.argv[1], encoding='utf-8', errors='replace').read().splitlines()
except OSError:
    sys.exit('devperf.log topilmadi')
for line in lines:
    if line.startswith(('DEVPERF_DEVICE', 'DEVPERF_PREFS', 'FLUTTER_ERROR', 'DEVPERF_ERROR')):
        print(line)
print(f"{'ssenariy':26s} kadr  >16ms >33ms  build p50/p90/p99/max      raster p50/p90/p99/max")
for line in lines:
    if line.startswith('DEVPERF {'):
        d = json.loads(line[8:])
        b, r = d['build'], d['raster']
        print(f"{d['name']:26s} {d['frames']:4d}  {d['over16']:5d} {d['over33']:5d}  "
              f"{b['p50']:4.1f}/{b['p90']:4.1f}/{b['p99']:5.1f}/{b['max']:5.1f}   "
              f"{r['p50']:4.1f}/{r['p90']:4.1f}/{r['p99']:5.1f}/{r['max']:5.1f}")
EOF

if [ "${NO_REINSTALL:-}" = "1" ]; then echo "3/3 o'tkazildi (NO_REINSTALL=1) — telefonda SINOV ilovasi qoldi!"; exit 0; fi
echo "3/3 oddiy (release) ilovani qayta o'rnatish"
flutter build ios --release > "$OUT/release_build.log" 2>&1 || { echo "release build xato: $OUT/release_build.log"; exit 1; }
xcrun devicectl device install app --device "$UDID" build/ios/iphoneos/Runner.app > "$OUT/install.log" 2>&1 \
  && echo "   o'rnatildi" || echo "   o'rnatish xato: $OUT/install.log"
xcrun devicectl device process launch --device "$UDID" --terminate-existing uz.tezkorhimoya.tezkorHimoyaApp \
  > "$OUT/launch.log" 2>&1 && echo "   ochildi" || echo "   ochilmadi (telefon qulfda bo'lsa — ilova baribir o'rnatilgan)"
