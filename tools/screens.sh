#!/bin/bash
# Installs a built app on a few simulators and photographs every screen.
# usage: tools/screens.sh path/to/WagMeet.app output-folder
set -uo pipefail
APP=$1; OUT=$2; ID=com.SankrityaT.WagMeet; mkdir -p "$OUT"
ALL=("pro:iPhone 17 Pro" "se:iPhone SE (3rd generation)" "ipad:iPad Pro 13-inch (M5)")
DEVICES=("${ALL[@]}"); [ -n "${ONLY:-}" ] && DEVICES=("${ALL[$ONLY]}")
RUNTIME=$(xcrun simctl list runtimes -j | python3 -c "import json,sys;print([r for r in json.load(sys.stdin)['runtimes'] if r['platform']=='iOS' and r['isAvailable']][-1]['identifier'])")

shot() { # device name, key=value...
  local device=$1 name=$2; shift 2
  xcrun simctl terminate "$device" $ID >/dev/null 2>&1
  if ! env $(printf 'SIMCTL_CHILD_%s ' "$@") perl -e 'alarm 40; exec @ARGV' xcrun simctl launch "$device" $ID >/dev/null; then echo "FAILED to launch $name"; return 1; fi
  sleep "${WAIT:-2}"
  xcrun simctl io "$device" screenshot --type=png "$OUT/$name.png" >/dev/null 2>&1 || echo "FAILED to photograph $name"
  echo "$(date +%T) $name"
}

for pair in "${DEVICES[@]}"; do
  short=${pair%%:*}; type=${pair#*:}
  D=$(xcrun simctl create "wag-$short" "$type" "$RUNTIME") || { echo "no $type"; continue; }
  xcrun simctl bootstatus "$D" -b >/dev/null; xcrun simctl install "$D" "$APP" || exit 1
  xcrun simctl status_bar "$D" override --time 9:41 --batteryState charged --batteryLevel 100 >/dev/null 2>&1
  echo "$(date +%T) $short ready"; WAIT=6 shot "$D" "$short-01-hello" WAG_DEMO=new
  for t in park pack finds me sniff; do shot "$D" "$short-02-$t" WAG_DEMO=pack WAG_TAB=$t; done
  shot "$D" "$short-03-walking" WAG_DEMO=pack WAG_TAB=park WAG_WALK=1 WAG_HOUR=18
  for m in 4 7 10; do shot "$D" "$short-04-month-$m" WAG_DEMO=pack WAG_TAB=park WAG_MONTH=$m; done
  WAIT=4 shot "$D" "$short-05-brought" WAG_DEMO=pack WAG_SCREEN=brought
  for s in draw facts ontag promise rules report help find missing dressup share tag met maker remember walks reminders settings safety audience parkname human paw guide grownup emptypark emptypack emptyfinds emptywalks; do shot "$D" "$short-10-$s" WAG_DEMO=pack WAG_SCREEN=$s; done
  if [ $short != ipad ]; then
    xcrun simctl ui "$D" appearance dark
    for t in park pack finds me sniff; do shot "$D" "$short-20-dark-$t" WAG_DEMO=pack WAG_TAB=$t WAG_HOUR=22; done
    for s in tag walks settings dressup; do shot "$D" "$short-20-dark-$s" WAG_DEMO=pack WAG_SCREEN=$s; done
    xcrun simctl ui "$D" appearance light
    xcrun simctl ui "$D" content_size accessibility-large
    for t in park pack finds me sniff; do shot "$D" "$short-30-big-$t" WAG_DEMO=pack WAG_TAB=$t; done
    for s in facts draw settings walks dressup met tag; do shot "$D" "$short-30-big-$s" WAG_DEMO=pack WAG_SCREEN=$s; done
  fi
  xcrun simctl shutdown "$D"
done
ls "$OUT" | wc -l
