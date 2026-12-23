#!/usr/bin/env bash
# Run only on the disposable CI emulator, never on an owner's phone.
set -euo pipefail
pkg=com.jhaa2k.typolab
candidate="${1:?pass candidate directory}"
old="$RUNNER_TEMP/typolab-previous"
version=$(jq -er .tag "$candidate/release-info.json")
code=$(jq -er .versionCode "$candidate/release-info.json")
adb shell input keyevent 82
adb install "$old/TypoLab-universal.apk"
adb shell am start -W -n "$pkg/.MainActivity" | grep 'Status: ok'
adb shell dumpsys package "$pkg" | tr -d '\r' > "$RUNNER_TEMP/typolab-before.txt"
uid_before="$(grep -m1 -E '(userId|appId)=[0-9]+' "$RUNNER_TEMP/typolab-before.txt" | xargs)"
installed_before="$(grep -m1 'firstInstallTime=' "$RUNNER_TEMP/typolab-before.txt" | xargs)"
test -n "$uid_before" && test -n "$installed_before"
adb install -r "$candidate/TypoLab-universal.apk"
adb shell dumpsys package "$pkg" | tr -d '\r' > "$RUNNER_TEMP/typolab-after.txt"
grep -F "versionName=${version#v}" "$RUNNER_TEMP/typolab-after.txt"
grep -E "versionCode=$code( |$)" "$RUNNER_TEMP/typolab-after.txt"
grep -F "$uid_before" "$RUNNER_TEMP/typolab-after.txt"
grep -F "$installed_before" "$RUNNER_TEMP/typolab-after.txt"
adb shell am force-stop "$pkg"
adb shell am start -W -n "$pkg/.MainActivity" | grep 'Status: ok'
adb shell pidof "$pkg"
echo "Android 11: signed install-over followed by launch verified. App UID and firstInstallTime unchanged."
