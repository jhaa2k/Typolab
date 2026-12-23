#!/usr/bin/env bash
# Verify pristine downloaded ZIP payloads, Android certificate and stable upgrades.
set -euo pipefail
: "${ANDROID_HOME:?Android SDK missing}"
: "${RUNNER_TEMP:?}"
: "${GH_TOKEN:?}"
: "${GITHUB_REPOSITORY:?}"
pkg=com.jhaa2k.typolab
candidate="${1:?pass candidate directory}"
old="$RUNNER_TEMP/typolab-previous"
signer="$(find "$ANDROID_HOME/build-tools" -type f -name apksigner | sort -V | tail -1)"
test -x "$signer"
last="${PREVIOUS_TAG:-$(gh api "repos/$GITHUB_REPOSITORY/releases/latest" --jq .tag_name)}"
[[ "$last" =~ ^v[0-9]+\.[0-9]+\.[0-9]+$ ]]
gh release download "$last" --repo "$GITHUB_REPOSITORY" -D "$old" -p TypoLab-universal.apk -p SHA256SUMS.txt -p release-info.json
for dir in "$old" "$candidate"; do
  (cd "$dir" && sha256sum --strict -c SHA256SUMS.txt)
  unzip -tq "$dir/TypoLab-universal.apk"
  pin=$(jq -er '.certificateSha256 | select(test("^[0-9a-f]{64}$"))' "$dir/release-info.json")
  "$signer" verify --verbose --print-certs "$dir/TypoLab-universal.apk" > "$dir/cert.txt"
  grep -F "certificate SHA-256 digest: $pin" "$dir/cert.txt"
  jq -e --arg pkg "$pkg" '.package == $pkg' "$dir/release-info.json"
  for abi in arm64-v8a armeabi-v7a x86_64; do
    unzip -Z1 "$dir/TypoLab-universal.apk" > "$dir/entries.txt"
    grep -q "^lib/$abi/libflutter.so$" "$dir/entries.txt"
  done
done
test "$(jq -r .tag "$old/release-info.json")" = "$last"
test "$(jq -r .certificateSha256 "$old/release-info.json")" = "$(jq -r .certificateSha256 "$candidate/release-info.json")"
old_code=$(jq -er '.versionCode | select(type=="number")' "$old/release-info.json")
new_code=$(jq -er '.versionCode | select(type=="number")' "$candidate/release-info.json")
(( new_code > old_code ))
echo "APK size in bytes: $(stat -c %s "$candidate/TypoLab-universal.apk")"
echo "Upgrade candidate version: $(jq -r .tag "$candidate/release-info.json")+$new_code"
