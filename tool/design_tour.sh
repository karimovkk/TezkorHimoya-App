#!/bin/bash
# Dizayn sayohati: integratsion testni iOS simulyatorida ishga tushiradi va
# test chiqargan `SHOT:<papka/nom>` belgilarida ekran rasmini oladi
# (`REC:start|stop` — video, `HOME:n`/`APP:n` — ilovani fonga o'tkazish/qaytarish,
# `SHOTB:` — orol bilan rasm, `PULL:` — maketlarni olish).
#
#   tool/design_tour.sh integration_test/auth_tour_test.dart [img-live]
#
# Xavfsizlik: API_BASE/WS_BASE ulanib bo'lmaydigan manzilga qo'yiladi — testda
# soxtalashtirilmagan so'rov qolsa ham production'ga hech narsa ketmaydi.
# Hujjat namunasining ekran himoyasi sayohatlarda o'chiq (rasmlar bo'sh chiqmasin):
# `SCREEN_PRIVACY=true` bilan yoqiladi (`screen_privacy_tour_test` o'zi yoqadi).
set -u
TEST="$1"; OUT="${2:-img-live}"
UDID="${UDID:-$(xcrun simctl list devices booted | grep -oE '[0-9A-F-]{36}' | head -1)}"
[ -z "$UDID" ] && { echo "Simulyator yoqilmagan"; exit 1; }
mkdir -p "$OUT"
LOG="$(mktemp -t design_tour)"
xcrun simctl status_bar "$UDID" override --time 9:41 --batteryState charged --batteryLevel 100 --cellularBars 4 --wifiBars 3 >/dev/null 2>&1
flutter test "$TEST" -d "$UDID" \
  --dart-define=API_BASE=http://127.0.0.1:9 --dart-define=WS_BASE=ws://127.0.0.1:9 \
  --dart-define=HOME_TOUR="${HOME_TOUR:-false}" \
  --dart-define=SCREEN_PRIVACY="${SCREEN_PRIVACY:-false}" > "$LOG" 2>&1 &
TPID=$!
seen=" "; REC_PID=""
while kill -0 $TPID 2>/dev/null; do
  for m in $(grep -oE '(SHOT|SHOTB|REC|HOME|APP|PULL):[A-Za-z0-9_/-]+' "$LOG"); do
    case "$seen" in *" $m "*) continue;; esac
    seen="$seen$m "
    case $m in
      SHOT:*) f="$OUT/${m#SHOT:}.png"; mkdir -p "$(dirname "$f")"
              xcrun simctl io "$UDID" screenshot "$f" >/dev/null 2>&1 && echo "rasm: $f" ;;
      REC:start) xcrun simctl io "$UDID" recordVideo --codec=h264 --force "$OUT/tour.mp4" >/dev/null 2>&1 & REC_PID=$! ;;
      REC:stop) [ -n "$REC_PID" ] && kill -INT $REC_PID ;;
      # Ilovani fonga o'tkazish (Sozlamalar ochiladi) va qaytarish — Dynamic
      # Island'dagi Live Activity faqat ilova ekranda bo'lmaganda ko'rinadi.
      HOME:*) xcrun simctl launch "$UDID" com.apple.Preferences >/dev/null 2>&1 ;;
      APP:*) xcrun simctl launch "$UDID" uz.tezkorhimoya.tezkorHimoyaApp >/dev/null 2>&1 ;;
      # Ekran niqobi (kamera kesimi) qora — orol atrofi ham rasmga tushadi.
      SHOTB:*) f="$OUT/${m#SHOTB:}.png"; mkdir -p "$(dirname "$f")"
               xcrun simctl io "$UDID" screenshot --mask=black "$f" >/dev/null 2>&1 && echo "rasm: $f" ;;
      # Ilova vaqtinchalik papkasidagi rasmlarni olish (`tmp/la_previews`).
      PULL:*) d="$OUT/${m#PULL:}"; mkdir -p "$d"
              c="$(xcrun simctl get_app_container "$UDID" uz.tezkorhimoya.tezkorHimoyaApp data 2>/dev/null)"
              [ -n "$c" ] && cp "$c"/tmp/la_previews/*.png "$d"/ 2>/dev/null && echo "rasmlar: $d" ;;
    esac
  done
  sleep 0.3
done
[ -n "$REC_PID" ] && kill -INT $REC_PID 2>/dev/null
xcrun simctl status_bar "$UDID" clear >/dev/null 2>&1
echo "--- test natijasi ---"
grep -E "All tests passed|Some tests failed|EXCEPTION|Error:" "$LOG" | head -5
echo "log: $LOG"
