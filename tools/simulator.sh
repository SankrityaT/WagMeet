#!/bin/bash
# Makes a simulator with the newest iOS that runs on it, and prints its ID.
# usage: tools/simulator.sh "iPhone 17 Pro"
RUNTIME=$(xcrun simctl list runtimes -j | python3 -c '
import json, sys
found = [r for r in json.load(sys.stdin)["runtimes"] if r["platform"] == "iOS" and r["isAvailable"]]
fit = [r for r in found if any(d["name"] == sys.argv[1] for d in r.get("supportedDeviceTypes", []))]
print((fit or found)[-1]["identifier"])' "$1") || exit 1
echo "$1 on ${RUNTIME##*.}" >&2
xcrun simctl create "wag $1" "$1" "$RUNTIME"
