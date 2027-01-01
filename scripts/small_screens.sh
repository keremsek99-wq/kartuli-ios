#!/bin/bash
# Screenshots on the smallest screen the app runs on: iPhone SE (375 x 667 points). An iPad runs an
# iPhone-only app in a window of the same shape, and that is where App Review tests it. Every step of
# lessons 1 and 6 in English and German (the longest texts), and the screens that do not scroll.
# Usage: scripts/small_screens.sh <path to Kartuli.app> <output folder>
set -euo pipefail
APP="$1"
OUT="$2"
BUNDLE=com.keremsekerci.kartuli
mkdir -p "$OUT"

DEVICE_TYPE=$(xcrun simctl list devicetypes | grep -E "iPhone SE \(3rd generation\)" | head -1 | sed -E 's/.*\((com\.apple[^)]*)\).*/\1/')
RUNTIME=$(xcrun simctl list runtimes | grep -E "^iOS" | tail -1 | sed -E 's/.* - (com\.apple[^ ]*).*/\1/')
echo "device type $DEVICE_TYPE, runtime $RUNTIME"
UDID=$(xcrun simctl create small "$DEVICE_TYPE" "$RUNTIME")
xcrun simctl boot "$UDID"
xcrun simctl bootstatus "$UDID" -b
xcrun simctl status_bar "$UDID" override --time 9:41 --batteryState charged --batteryLevel 100 --cellularBars 4 --wifiBars 3
xcrun simctl install "$UDID" "$APP"

shoot() {
  local name="$1" lang="$2" locale="$3"
  shift 3
  xcrun simctl terminate "$UDID" "$BUNDLE" 2>/dev/null || true
  xcrun simctl launch "$UDID" "$BUNDLE" -AppleLanguages "($lang)" -AppleLocale "$locale" -demoName Nino "$@" >/dev/null
  sleep 4
  xcrun simctl io "$UDID" screenshot "$OUT/${lang}-${name}.png" >/dev/null
  echo "$lang $name"
}

for LANG in en de; do
  case "$LANG" in
    en) LOCALE=en_US ;;
    de) LOCALE=de_DE ;;
  esac
  for SCREEN in welcome name home plan firstwin lessonwin paywall sayit cellar signs phrases profile letters table conversation conversationquiz conversationwin conversations; do
    LESSONS=5
    # lessonwin with 2 lessons done: the end of lesson 3, the last free one, with its note (the tallest win).
    [ "$SCREEN" = lessonwin ] && LESSONS=2
    [ "$SCREEN" = paywall ] && LESSONS=3
    [ "$SCREEN" = firstwin ] && LESSONS=0
    [ "$SCREEN" = plan ] && LESSONS=1
    [ "$SCREEN" = sayit ] && LESSONS=3
    case "$SCREEN" in conversation*) LESSONS=12 ;; esac
    shoot "$SCREEN" "$LANG" "$LOCALE" -demoScreen "$SCREEN" -demoLessons "$LESSONS"
  done
  for LESSONS in 0 5; do
    for STEP in $(seq 0 15); do
      shoot "lesson$((LESSONS + 1))-step$(printf %02d "$STEP")" "$LANG" "$LOCALE" \
        -demoScreen lesson -demoLessons "$LESSONS" -demoStep "$STEP"
    done
  done
done
# The end of lesson 2: the way straight on to lesson 3, with Done under it.
for PAIR in en:en_US de:de_DE; do
  shoot lessonwin-next "${PAIR%%:*}" "${PAIR##*:}" -demoScreen lessonwin -demoLessons 1
done
# The paywall in the Russia storefront (-demoStorefront RUS): the Russian note above the button, in Russian,
# the real case, and in German, whose longer list leaves the least room.
for PAIR in ru:ru_RU de:de_DE; do
  shoot paywall-rus "${PAIR%%:*}" "${PAIR##*:}" -demoScreen paywall -demoLessons 3 -demoStorefront RUS
done
# "Your name in Georgian": the row on Home, the question a C asks, the finished card, and the exported files themselves.
for PAIR in en:en_US de:de_DE tr:tr_TR; do
  shoot namerow "${PAIR%%:*}" "${PAIR##*:}" -demoScreen namerow -demoLessons 1
  shoot namecardedit "${PAIR%%:*}" "${PAIR##*:}" -demoScreen namecardedit -demoLessons 1 -demoName Cem
done
export_card() {
  local file="$1" name="$2" lang="$3" locale="$4" docs
  docs="$(xcrun simctl get_app_container "$UDID" "$BUNDLE" data)/Documents"
  rm -f "$docs"/kvi-name-card.*
  xcrun simctl terminate "$UDID" "$BUNDLE" 2>/dev/null || true
  xcrun simctl launch "$UDID" "$BUNDLE" -AppleLanguages "($lang)" -AppleLocale "$locale" \
    -demoScreen namecardexport -demoLessons 1 -demoName "$name" >/dev/null
  for _ in $(seq 1 60); do [ -f "$docs/kvi-name-card.mp4" ] && break; sleep 2; done
  sleep 6
  xcrun simctl io "$UDID" screenshot "$OUT/${lang}-namecard-${file}.png" >/dev/null
  cp "$docs/kvi-name-card.mp4" "$OUT/namecard-${file}.mp4"
  cp "$docs/kvi-name-card.png" "$OUT/namecard-${file}-still.png"
  echo "name card $file"
}
export_card kerem Kerem tr tr_TR
export_card alexander Alexander en en_US
export_card annamaria "Anna Maria" de de_DE
export_card jo Jo ru ru_RU
xcrun simctl shutdown "$UDID" || true
