#!/bin/bash
# Runs some of the device tests on a fresh simulator, and prints what they found.
# usage: tools/use.sh "iPhone 17 Pro" testName...
set -uo pipefail
TYPE=$1; shift
RUNTIME=$(xcrun simctl list runtimes -j | python3 -c "import json,sys;print([r for r in json.load(sys.stdin)['runtimes'] if r['platform']=='iOS' and r['isAvailable']][-1]['identifier'])")
D=$(xcrun simctl create "$TYPE" "$TYPE" "$RUNTIME") || exit 1
xcrun simctl bootstatus "$D" -b >/dev/null; echo "=== $TYPE ready $(date +%T)"
only=(); for t in "$@"; do only+=("-only-testing:WagMeetUITests/WagMeetUITests/$t"); done
failed=0
xcodebuild -project WagMeet.xcodeproj -scheme WagMeet -destination "id=$D" -derivedDataPath build -parallel-testing-enabled NO \
  CODE_SIGN_IDENTITY=- "${only[@]}" test-without-building > log.txt 2>&1 || failed=1
grep -E 'FRAME|AUDIT|LINES|error:|Test Case.*(passed|failed)|\*\* TEST' log.txt | cut -c1-600 || tail -40 log.txt
[ $failed = 0 ] || { sleep 5; python3 tools/crashes.py; }
xcrun simctl shutdown "$D"
exit $failed
