#!/bin/bash
# Installs a built app on a few simulators and photographs every screen.
# usage: tools/screens.sh path/to/WagMeet.app output-folder
set -uo pipefail
APP=$1; OUT=$2; ID=com.SankrityaT.WagMeet; mkdir -p "$OUT"
RUNTIME=$(xcrun simctl list runtimes -j | python3 -c "import json,sys;print([r for r in json.load(sys.stdin)['runtimes'] if r['platform']=='iOS' and r['isAvailable']][-1]['identifier'])")

shot() { # device name, key=value...
  local device=$1 name=$2; shift 2
  xcrun simctl terminate "$device" $ID >/dev/null 2>&1
  env $(printf 'SIMCTL_CHILD_%s ' "$@") xcrun simctl launch "$device" $ID >/dev/null || { echo "FAILED to launch $name"; return 1; }
  sleep "${WAIT:-3}"
  xcrun simctl spawn "$device" launchctl list 2>/dev/null | grep -q $ID || echo "CRASHED $name"
  xcrun simctl io "$device" screenshot --type=png "$OUT/$name.png" >/dev/null 2>&1
}

for pair in "se:iPhone SE (3rd generation)" "pro:iPhone 17 Pro" "ipad:iPad Pro 13-inch (M5)"; do
  short=${pair%%:*}; type=${pair#*:}
  D=$(xcrun simctl create "wag-$short" "$type" "$RUNTIME") || { echo "no $type"; continue; }
  xcrun simctl bootstatus "$D" -b >/dev/null; xcrun simctl install "$D" "$APP" || exit 1
  xcrun simctl status_bar "$D" override --time 9:41 --batteryState charged --batteryLevel 100 >/dev/null 2>&1
  WAIT=8 shot "$D" "$short-01-hello" WAG_DEMO=new
  shot "$D" "$short-02-park" WAG_DEMO=pack WAG_TAB=park
  shot "$D" "$short-03-walking" WAG_DEMO=pack WAG_TAB=park WAG_WALK=1 WAG_HOUR=18
  shot "$D" "$short-04-pack" WAG_DEMO=pack WAG_TAB=pack
  shot "$D" "$short-05-me" WAG_DEMO=pack WAG_TAB=me
  shot "$D" "$short-06-sniff" WAG_DEMO=pack WAG_TAB=sniff
  for s in tag met maker facts promise safety audience diary paw hello grownup remember emptypark emptypack; do shot "$D" "$short-10-$s" WAG_DEMO=pack WAG_SCREEN=$s; done
  if [ $short != ipad ]; then
    xcrun simctl ui "$D" appearance dark
    shot "$D" "$short-20-dark-park" WAG_DEMO=pack WAG_TAB=park WAG_HOUR=22
    shot "$D" "$short-20-dark-me" WAG_DEMO=pack WAG_TAB=me
    shot "$D" "$short-20-dark-safety" WAG_DEMO=pack WAG_SCREEN=safety
    xcrun simctl ui "$D" appearance light
    xcrun simctl ui "$D" content_size accessibility-large
    for t in park pack me sniff; do shot "$D" "$short-30-big-$t" WAG_DEMO=pack WAG_TAB=$t; done
    for s in facts maker safety met tag; do shot "$D" "$short-30-big-$s" WAG_DEMO=pack WAG_SCREEN=$s; done
  fi
  xcrun simctl shutdown "$D"
done
ls "$OUT" | wc -l
