#!/bin/bash
# Makes the copy Apple would get, without signing it, and checks the things that get an app sent back.
# usage: tools/store_check.sh
set -uo pipefail
bad=0
fail() { echo "error: $1"; bad=1; }
archive() {
  xcodebuild -project WagMeet.xcodeproj -scheme WagMeet -configuration Release -destination 'generic/platform=iOS' \
    -derivedDataPath build-release -archivePath build-release/WagMeet.xcarchive CODE_SIGNING_ALLOWED=NO "$@" archive > archive.txt 2>&1
}

echo "=== Without its settings, it must refuse"
if archive; then fail "It archived with no contact email, privacy policy or server"; else
  for what in WAG_CONTACT_EMAIL WAG_PRIVACY_PAGE WAG_RELAY_HOST WAG_RELAY_KEY; do grep -q "error: No $what" archive.txt || fail "It didn't ask for $what"; done
fi

echo "=== With them, it must build"
if ! archive WAG_CONTACT_EMAIL=hello@example.com WAG_PRIVACY_PAGE=example.com/privacy WAG_RELAY_HOST=example.com WAG_RELAY_KEY=key; then
  grep -E 'error:|warning:' archive.txt | sort -u | head -40; fail "The release build failed"; exit 1
fi
grep -E 'warning:' archive.txt | grep -v appintentsmetadataprocessor | sort -u | head -20

APP=build-release/WagMeet.xcarchive/Products/Applications/WagMeet.app; EXT=$APP/PlugIns/WagMeetWidgets.appex
info() { /usr/libexec/PlistBuddy -c "Print :$2" "$1/Info.plist" 2>/dev/null; }
for key in NSCameraUsageDescription NSPhotoLibraryAddUsageDescription ITSAppUsesNonExemptEncryption WagContactEmail WagPrivacyPage UILaunchScreen CFBundleIcons LSApplicationCategoryType; do
  [ -n "$(info "$APP" $key)" ] || fail "Info.plist has no $key"
done
[ -f "$APP/PrivacyInfo.xcprivacy" ] || fail "No privacy manifest"
[ "$(info "$APP" CFBundleShortVersionString)" = "$(info "$EXT" CFBundleShortVersionString)" ] || fail "The widgets have a different version"
[ "$(info "$APP" CFBundleVersion)" = "$(info "$EXT" CFBundleVersion)" ] || fail "The widgets have a different build number"
for part in "$APP/WagMeet" "$EXT/WagMeetWidgets"; do
  words=$(strings -a "$part")
  # Nothing hidden: the made-up pack and its switches are for debug builds only.
  grep -qE 'WAG_(DEMO|SCREEN|TAB|RESET|STILL)' <<< "$words" && fail "Test switches are in $(basename "$part")"
  # APIs Apple wants a reason for. We say we use none.
  grep -qE 'NSUserDefaults|systemUptime|mach_absolute_time|NSFileSystemFreeSize|volumeAvailableCapacity|activeInputModes' <<< "$words$(nm -u "$part" 2>/dev/null)" && fail "$(basename "$part") uses something the privacy manifest doesn't mention"
  # Nothing that can find or follow anybody. Apple's own frameworks may bring Core Location along, so look for what is used.
  spies=$(nm -u "$part" 2>/dev/null | grep -oE '(CLLocation|CLGeocoder|CLMonitor|ASIdentifier|ATTracking|CNContact|MKMap|CLBeacon)[A-Za-z]*' | sort -u | tr '\n' ' ')
  [ -z "$spies" ] || fail "$(basename "$part") uses $spies"
done
echo "Version $(info "$APP" CFBundleShortVersionString) ($(info "$APP" CFBundleVersion)), $(du -sh "$APP" | cut -f1) before Apple squeezes it"
[ $bad = 0 ] && echo "STORE CHECK PASSED"
exit $bad
