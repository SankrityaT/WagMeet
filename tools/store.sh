#!/bin/bash
# Makes every App Store picture: builds the app, photographs it on an iPhone and an iPad, then puts the photographs in the frames.
# usage: tools/store.sh        a few minutes, on a Mac with Xcode and Google Chrome
# The finished pictures land in AppStore/Screenshots/ready. SKIP_BUILD=1 uses the app from last time.
set -uo pipefail
cd "$(dirname "$0")/.."
ID=com.SankrityaT.WagMeet; APP=build/Build/Products/Debug-iphonesimulator/WagMeet.app; OUT=AppStore/Screenshots/app
[ -n "${SKIP_BUILD:-}" ] || tools/build.sh; [ -d "$APP" ] || { echo "error: The app didn't build"; exit 1; }
# Reads the words in a photograph, to be sure it shows the right screen, and that the screen has finished arriving.
swiftc -O tools/words.swift -o build/words || exit 1
bad=0

shot() { # name, words that have to be in it, KEY=value...
  local name=$1 want=$2 file="$OUT/$KIND/$1.png" before=0 after=0 state="error: never said '$2'"; shift 2
  xcrun simctl terminate "$D" $ID >/dev/null 2>&1
  # A Saturday morning in June. The dogs hold still.
  if ! env $(printf 'SIMCTL_CHILD_%s ' WAG_DEMO=pack WAG_STILL=1 WAG_MONTH=6 WAG_DAY=27 WAG_HOUR=9 "$@") perl -e 'alarm 90; exec @ARGV' xcrun simctl launch "$D" $ID >/dev/null; then
    echo "error: Couldn't open the app for $name"; bad=1; return
  fi
  for _ in $(seq 15); do
    sleep 2
    xcrun simctl io "$D" screenshot --type=png "$file" >/dev/null 2>&1 || continue
    after=$(wc -c < "$file" | tr -d ' ')
    # Two the same size in a row, give or take a shimmer in the glass, and the right words on it.
    if [ $(( (after > before ? after - before : before - after) * 500 )) -lt "$after" ] && build/words "$file" | grep -qF "$want"; then state=; break; fi
    before=$after
  done
  [ -z "$state" ] || bad=1
  echo "${state:+$state, }$(date +%T) $KIND $name $(sips -g pixelWidth -g pixelHeight "$file" | awk '/pixel/{printf "%s ", $2}')"
}

begin() { # iphone or ipad, simulator
  KIND=$1; mkdir -p "$OUT/$KIND"
  D=$(tools/simulator.sh "$2") || { echo "error: No $2 on this Mac"; exit 1; }
  xcrun simctl bootstatus "$D" -b >/dev/null; xcrun simctl install "$D" "$APP" || exit 1
  xcrun simctl status_bar "$D" override --batteryState charged --batteryLevel 100 --wifiBars 3 --cellularBars 4 >/dev/null || echo "The battery and signal are its own"
  # An iPad also shows the date, so try for a Saturday in June as well as 9:41. Simulators are fussy about how it's written.
  local when clock='its own time'
  for when in $(python3 -c "
from datetime import datetime as d, timezone as z
here = d(d.now().year, 6, 27, 9, 41).astimezone(); there = here.astimezone(z.utc)
print(there.strftime('%Y-%m-%dT%H:%M:%SZ'), there.strftime('%Y-%m-%dT%H:%M:%S.000Z'), here.isoformat(timespec='milliseconds'), here.strftime('%Y-%m-%dT%H:%M:%S%z'), here.strftime('%Y-%m-%dT%H:%M:%S'), '9:41')"); do
    xcrun simctl status_bar "$D" override --time "$when" >/dev/null 2>&1 && { clock=$when; break; }
  done
  echo "The clock says $clock"
  shot warmup "wants out" WAG_TAB=park; rm -f "$OUT/$KIND/warmup.png"
}
finish() { xcrun simctl shutdown "$D"; xcrun simctl delete "$D"; }

begin iphone "iPhone 17 Pro Max"
shot park "wants out" WAG_TAB=park
shot walking "at the park" WAG_TAB=park WAG_WALK=1
shot pack "The pack" WAG_TAB=pack
shot finds "has brought home" WAG_TAB=finds
shot sniff "Swap tags" WAG_TAB=sniff
shot brought "The golden ball" WAG_SCREEN=brought WAG_FIND=golden_ball
shot draw "Who are you walking" WAG_SCREEN=draw
shot dressup "Dress up" WAG_SCREEN=dressup WAG_WEAR=flowerCrown,heartSpecs,bandana
shot walks "best walk buddy" WAG_SCREEN=walks
shot reminders "Reminders" WAG_SCREEN=reminders
shot guide "First hellos" WAG_SCREEN=guide
shot paw "Keep it there" WAG_SCREEN=paw WAG_LEFT=3
xcrun simctl ui "$D" appearance dark
shot safety "Nobody can see you" WAG_SCREEN=safety WAG_QUIET=1
finish

begin ipad "iPad Pro 13-inch (M5)"
shot park "wants out" WAG_TAB=park
shot pack "The pack" WAG_TAB=pack
shot finds "has brought home" WAG_TAB=finds
shot me "Grown up husky" WAG_TAB=me WAG_WEAR=flowerCrown,bandana
xcrun simctl ui "$D" appearance dark
shot safety "Nobody can see you" WAG_SCREEN=safety WAG_QUIET=1
finish

echo "=== What each photograph says"; build/words "$OUT"/*/*.png
# Widgets live on a Home Screen, so that one is yours to take: $OUT/iphone/widgets.png, from an iPhone Pro Max.
python3 tools/frames.py || bad=1
exit $bad
