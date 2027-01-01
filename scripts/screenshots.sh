#!/bin/bash
# Takes a screenshot of every screen in every language on an iOS simulator, using the app's
# debug-only demo mode (-demoScreen). Usage: scripts/screenshots.sh <path to Kartuli.app> <output folder>
set -euo pipefail
APP="$1"
OUT="$2"
BUNDLE=com.keremsekerci.kartuli
mkdir -p "$OUT"

DEVICE_TYPE=$(xcrun simctl list devicetypes | grep -E "iPhone 1[6-9] Pro \(" | head -1 | sed -E 's/.*\((com\.apple[^)]*)\).*/\1/')
RUNTIME=$(xcrun simctl list runtimes | grep -E "^iOS" | tail -1 | sed -E 's/.* - (com\.apple[^ ]*).*/\1/')
echo "device type $DEVICE_TYPE, runtime $RUNTIME"
UDID=$(xcrun simctl create shots "$DEVICE_TYPE" "$RUNTIME")
xcrun simctl boot "$UDID"
xcrun simctl bootstatus "$UDID" -b
xcrun simctl status_bar "$UDID" override --time 9:41 --batteryState charged --batteryLevel 100 --cellularBars 4 --wifiBars 3
xcrun simctl install "$UDID" "$APP"

SCREENS="welcome name home lesson phrases signs paywall cellar profile table letters widget lessonwin firstwin continue locked januarysoon january januarydone plan sayit conversation conversationquiz conversationwin conversations namecard"
for LANG in en tr ru it es de uk; do
  case "$LANG" in
    en) LOCALE=en_US; NAME=Nino ;;
    tr) LOCALE=tr_TR; NAME="Ayşe" ;;
    ru) LOCALE=ru_RU; NAME="Ирина" ;;
    it) LOCALE=it_IT; NAME="Giulia" ;;
    es) LOCALE=es_ES; NAME="José" ;;
    de) LOCALE=de_DE; NAME="Stefan" ;;
    uk) LOCALE=uk_UA; NAME="Ольга" ;;
  esac
  for SCREEN in $SCREENS; do
    LESSONS=5
    [ "$SCREEN" = paywall ] && LESSONS=3
    [ "$SCREEN" = lessonwin ] && LESSONS=2
    [ "$SCREEN" = firstwin ] && LESSONS=0
    # The next lesson must be free, or Home shows a lock instead of Continue.
    [ "$SCREEN" = continue ] && LESSONS=1
    [ "$SCREEN" = januarysoon ] && LESSONS=5
    [ "$SCREEN" = january ] && LESSONS=3
    [ "$SCREEN" = januarydone ] && LESSONS=11
    # The plan comes right after lesson 1; Say it today shows one word already readable after lesson 3.
    [ "$SCREEN" = plan ] && LESSONS=1
    [ "$SCREEN" = sayit ] && LESSONS=3
    # Conversations open after lesson 11, once the whole alphabet is owned.
    case "$SCREEN" in conversation*) LESSONS=12 ;; esac
    xcrun simctl terminate "$UDID" "$BUNDLE" 2>/dev/null || true
    xcrun simctl launch "$UDID" "$BUNDLE" \
      -AppleLanguages "($LANG)" -AppleLocale "$LOCALE" \
      -demoScreen "$SCREEN" -demoLessons "$LESSONS" -demoName "$NAME" >/dev/null
    # The name card is written for about five seconds and its video is made meanwhile; show it finished.
    if [ "$SCREEN" = namecard ]; then sleep 20; else sleep 5; fi
    xcrun simctl io "$UDID" screenshot "$OUT/${LANG}-${SCREEN}.png" >/dev/null
    echo "$LANG $SCREEN"
  done
done
xcrun simctl shutdown "$UDID" || true
