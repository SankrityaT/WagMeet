#!/bin/bash
# Makes every App Store picture: builds the app, photographs it on an iPhone and an iPad, then puts the photographs in the frames.
# usage: tools/store.sh        a few minutes, on a Mac with Xcode and Google Chrome
# The finished pictures land in AppStore/Screenshots/ready. SKIP_BUILD=1 uses the app from last time.
set -uo pipefail
cd "$(dirname "$0")/.."
ID=com.SankrityaT.WagMeet; APP=build/Build/Products/Debug-iphonesimulator/WagMeet.app; OUT=AppStore/Screenshots/app
[ -n "${SKIP_BUILD:-}" ] || tools/build.sh; [ -d "$APP" ] || { echo "error: The app didn't build"; exit 1; }
RUNTIME=$(xcrun simctl list runtimes -j | python3 -c "import json,sys;print([r for r in json.load(sys.stdin)['runtimes'] if r['platform']=='iOS' and r['isAvailable']][-1]['identifier'])")
bad=0

shot() { # name, KEY=value...
  local name=$1 file="$OUT/$KIND/$1.png" before='' after=''; shift
  xcrun simctl terminate "$D" $ID >/dev/null 2>&1
  # A Saturday morning in June. The dogs hold still.
  if ! env $(printf 'SIMCTL_CHILD_%s ' WAG_DEMO=pack WAG_STILL=1 WAG_MONTH=6 WAG_DAY=27 WAG_HOUR=9 "$@") perl -e 'alarm 90; exec @ARGV' xcrun simctl launch "$D" $ID >/dev/null; then
    echo "error: Couldn't open the app for $name"; bad=1; return
  fi
  for _ in $(seq 20); do
    sleep 2
    xcrun simctl io "$D" screenshot --type=png "$file" >/dev/null 2>&1 || continue
    after=$(shasum "$file" | cut -c1-40)
    # Two the same in a row means everything has arrived. An empty launch screen makes a very small file.
    [ "$after" = "$before" ] && [ "$(wc -c < "$file")" -gt 90000 ] && break
    before=$after
  done
  echo "$(date +%T) $KIND $name $(sips -g pixelWidth -g pixelHeight "$file" | awk '/pixel/{printf "%s ", $2}')"
}

begin() { # iphone or ipad, simulator
  KIND=$1; mkdir -p "$OUT/$KIND"
  D=$(xcrun simctl create "wag-store-$KIND" "$2" "$RUNTIME") || { echo "error: No $2 on this Mac"; exit 1; }
  xcrun simctl bootstatus "$D" -b >/dev/null; xcrun simctl install "$D" "$APP" || exit 1
  # An iPad also shows the date, so it has to match.
  local when; when=$(python3 -c "from datetime import datetime as d; print(d(d.now().year, 6, 27, 9, 41).astimezone().isoformat())")
  xcrun simctl status_bar "$D" override --time "$when" --batteryState charged --batteryLevel 100 --wifiBars 3 --cellularBars 4 --operatorName '' >/dev/null
  shot warmup WAG_TAB=park; rm -f "$OUT/$KIND/warmup.png"
}
finish() { xcrun simctl shutdown "$D"; xcrun simctl delete "$D"; }

begin iphone "iPhone 17 Pro Max"
shot park WAG_TAB=park
shot walking WAG_TAB=park WAG_WALK=1
shot pack WAG_TAB=pack
shot finds WAG_TAB=finds
shot sniff WAG_TAB=sniff
shot brought WAG_SCREEN=brought WAG_FIND=golden_ball
shot draw WAG_SCREEN=draw
shot dressup WAG_SCREEN=dressup WAG_WEAR=flowerCrown,heartSpecs,bandana
shot walks WAG_SCREEN=walks
shot reminders WAG_SCREEN=reminders
shot guide WAG_SCREEN=guide
shot paw WAG_SCREEN=paw WAG_LEFT=3
xcrun simctl ui "$D" appearance dark
shot safety WAG_SCREEN=safety WAG_QUIET=1
finish

begin ipad "iPad Pro 13-inch (M5)"
shot park WAG_TAB=park
shot pack WAG_TAB=pack
shot finds WAG_TAB=finds
shot me WAG_TAB=me WAG_WEAR=flowerCrown,bandana
xcrun simctl ui "$D" appearance dark
shot safety WAG_SCREEN=safety WAG_QUIET=1
finish

echo "=== What each photograph says"; swift tools/words.swift "$OUT"/*/*.png
# Widgets live on a Home Screen, so that one is yours to take: $OUT/iphone/widgets.png, from an iPhone Pro Max.
python3 tools/frames.py || bad=1
exit $bad
