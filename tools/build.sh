#!/bin/bash
# Builds the app and its tests for the simulator, and prints only what went wrong.
set -o pipefail
xcodebuild -project WagMeet.xcodeproj -scheme WagMeet -destination 'generic/platform=iOS Simulator' \
  -derivedDataPath build CODE_SIGN_IDENTITY=- build-for-testing 2>&1 | grep -E 'error:|warning:|BUILD|note: ' | sort -u | head -150
