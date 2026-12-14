#!/usr/bin/env bash
# Re-sign a release-mode APK that Flutter built with its test key.
set -euo pipefail
umask 077

: "${SIGNING_KEYSTORE_B64:?Set the TYPOLAB_KEYSTORE_B64 environment secret}"
: "${SIGNING_PASSWORD:?Set the TYPOLAB_KEYSTORE_PASSWORD environment secret}"
: "${SIGNING_CERT_SHA256:?Set the TYPOLAB_SIGNER_SHA256 environment variable}"
: "${ANDROID_HOME:=${ANDROID_SDK_ROOT:?Android SDK missing}}"
: "${RUNNER_TEMP:=/tmp}"

[[ $# == 3 ]] || { echo 'Usage: sign_release.sh INPUT OUTPUT EXPECTED_VERSION+CODE' >&2; exit 2; }
source_apk=$1
output_apk=$2
expected_version=$3
pin=$(printf '%s' "$SIGNING_CERT_SHA256" | tr -d ':[:space:]' | tr 'A-F' 'a-f')
[[ $pin =~ ^[0-9a-f]{64}$ ]] || { echo 'Signing fingerprint must be 64 hex digits' >&2; exit 2; }
[[ $expected_version =~ ^([0-9]+\.[0-9]+\.[0-9]+)\+([0-9]+)$ ]] || exit 2
version=${BASH_REMATCH[1]}
code=${BASH_REMATCH[2]}
(( 10#$code > 54 && 10#$code <= 2100000000 )) || { echo 'Stable version code must be above legacy build code 54' >&2; exit 2; }

sdk_tools=$(find "$ANDROID_HOME/build-tools" -type f -name apksigner | sort -V | tail -n1)
test -x "$sdk_tools"
aapt="$(dirname "$sdk_tools")/aapt2"
test -x "$aapt"
tmp=$(mktemp -d "$RUNNER_TEMP/typolab-sign.XXXXXXXX")
trap 'rm -rf -- "$tmp"' EXIT

printf '%s' "$SIGNING_KEYSTORE_B64" | base64 --decode > "$tmp/signing.p12"
unset SIGNING_KEYSTORE_B64
# Re-sign to a temp file first; a rejected artifact never reaches dist/.
"$sdk_tools" sign --ks "$tmp/signing.p12" --ks-type PKCS12 --ks-key-alias typolab \
  --ks-pass env:SIGNING_PASSWORD --key-pass env:SIGNING_PASSWORD \
  --v4-signing-enabled false --out "$tmp/stable.apk" "$source_apk"
unset SIGNING_PASSWORD
"$sdk_tools" verify --verbose --print-certs "$tmp/stable.apk" > "$tmp/verify"
grep -q '^Verifies$' "$tmp/verify"
grep -q '^Number of signers: 1$' "$tmp/verify"
if grep -qi '^Signer #1 certificate DN: .*CN=Android Debug' "$tmp/verify"; then
  echo 'Refusing an Android Debug signing certificate' >&2; exit 2
fi
test "$(awk '/^Signer #1 certificate SHA-256 digest: /{print tolower($NF)}' "$tmp/verify")" = "$pin" ||
  { echo 'Signing certificate does not match the production fingerprint' >&2; exit 2; }
badging=$("$aapt" dump badging "$tmp/stable.apk")
package_line=$(printf '%s\n' "$badging" | grep '^package: ')
[[ "$package_line" == *"name='com.jhaa2k.typolab'"* &&
   "$package_line" == *"versionCode='$code'"* &&
   "$package_line" == *"versionName='$version'"* ]] ||
  { echo 'APK package or version does not match the expected release' >&2; exit 2; }
native_line=$(printf '%s\n' "$badging" | grep '^native-code: ')
[[ "$native_line" == *"'arm64-v8a'"* && "$native_line" == *"'armeabi-v7a'"* &&
   "$native_line" == *"'x86_64'"* ]] ||
  { echo 'Universal APK is missing an expected architecture' >&2; exit 2; }
unzip -tq "$tmp/stable.apk"
mkdir -p "$(dirname "$output_apk")"
mv "$tmp/stable.apk" "$output_apk"
jq -n --arg tag "v$version" --argjson code "$code" --arg signer "$pin" --arg commit "${GITHUB_SHA:-local}" \
  '{tag:$tag, versionCode:$code, package:"com.jhaa2k.typolab", certificateSha256:$signer, commit:$commit}' \
  > "$(dirname "$output_apk")/release-info.json"
echo "Verified com.jhaa2k.typolab $version+$code, certificate $pin"
