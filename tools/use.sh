#!/bin/bash
# Runs some of the device tests on a fresh simulator, and prints what they found.
# usage: tools/use.sh "iPhone 17 Pro" testName...
set -uo pipefail
TYPE=$1; shift
D=$(tools/simulator.sh "$TYPE") || exit 1
xcrun simctl bootstatus "$D" -b >/dev/null; echo "=== $TYPE ready $(date +%T)"
only=(); for t in "$@"; do only+=("-only-testing:WagMeetUITests/WagMeetUITests/$t"); done
run() {
  # A tired simulator sometimes fails to close or open the app. A real problem fails twice.
  xcodebuild -project WagMeet.xcodeproj -scheme WagMeet -destination "id=$D" -derivedDataPath build -parallel-testing-enabled NO -retry-tests-on-failure -test-iterations 2 \
    CODE_SIGN_IDENTITY=- "${only[@]}" test-without-building > log.txt 2>&1
}
failed=0
run || failed=1
# Now and then a slow Mac can't even start the tests. That says nothing about the app, so try once more.
if ! grep -q 'Test Case .* started' log.txt; then
  echo "The tests never started:"; tail -15 log.txt | cut -c1-400
  xcrun simctl shutdown "$D"; xcrun simctl bootstatus "$D" -b >/dev/null
  failed=0; run || failed=1
fi
grep -E 'FRAME|AUDIT|LINES|error:|Test Case.*(passed|failed)|\*\* TEST' log.txt | cut -c1-600 || tail -40 log.txt
# Tests that failed once and then passed are fine. An app that crashed even once is not.
sleep 5; python3 tools/crashes.py | tee crashes.txt; [ -s crashes.txt ] && failed=1
xcrun simctl shutdown "$D"
exit $failed
