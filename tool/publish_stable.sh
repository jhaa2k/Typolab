#!/usr/bin/env bash
set -euo pipefail
: "${GITHUB_REPOSITORY:?}"
: "${GITHUB_SHA:?}"
: "${GH_TOKEN:?}"
test "${GITHUB_REF:-}" = refs/heads/main
[[ "$GITHUB_SHA" =~ ^[0-9a-f]{40}$ ]]

(cd dist && sha256sum --strict --check SHA256SUMS.txt)
info=dist/release-info.json
tag=$(jq -er '.tag | select(test("^v[0-9]+[.][0-9]+[.][0-9]+$"))' "$info")
code=$(jq -er '.versionCode | select(type=="number" and . == floor and . > 54)' "$info")
pin=$(jq -er '.certificateSha256 | select(test("^[0-9a-f]{64}$"))' "$info")
test "$(jq -er .commit "$info")" = "$GITHUB_SHA"
test "$(jq -er .package "$info")" = com.jhaa2k.typolab
main=$(gh api "repos/$GITHUB_REPOSITORY/branches/main" --jq .commit.sha)
test "$main" = "$GITHUB_SHA" || { echo 'Main changed; start a fresh stable build for its current commit.' >&2; exit 2; }

last=$(gh api "repos/$GITHUB_REPOSITORY/releases/latest" --jq .tag_name)
if [[ "$last" =~ ^v[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
  # Fail closed if Latest has no verifiable stable metadata.
  previous=$(gh release download "$last" --repo "$GITHUB_REPOSITORY" --pattern release-info.json --output -)
  old_code=$(jq -er '.versionCode | select(type=="number" and . == floor and . > 54)' <<<"$previous")
  test "$(jq -er .tag <<<"$previous")" = "$last"
  test "$(jq -er .package <<<"$previous")" = com.jhaa2k.typolab
  test "$(jq -er .certificateSha256 <<<"$previous")" = "$pin" ||
    { echo 'Certificate differs from GitHub Latest. No release was published.' >&2; exit 2; }
  (( code > old_code )) ||
    { echo 'Version code must exceed the previous stable APK.' >&2; exit 2; }
elif [[ ! "$last" =~ ^android-build-[0-9]+-[0-9]+$ ]]; then
  echo 'Unrecognized Latest tag. Check the public signing history before changing it.' >&2
  exit 2
fi

notes="Stable Android release for GitHub and Orion Store. Download TypoLab-universal.apk. APK integrity, package, version, and signing fingerprint were verified before publishing."
if [[ "$last" =~ ^android-build- ]]; then
  notes="$notes

One-time migration from test builds: Before uninstalling an older test build, export your editable designs from Projects > My projects > each design menu > Share .tlp, and back up the open design separately. Save outside TypoLab. Install this stable APK, then import your backups. Android cannot update the older test-signed installations in place. Future stable releases use the same key."
fi
# Draft first so Orion cannot see a release while assets are still uploading.
gh release create "$tag" dist/TypoLab-universal.apk dist/SHA256SUMS.txt dist/release-info.json \
  --repo "$GITHUB_REPOSITORY" --target "$GITHUB_SHA" --draft --title "TypoLab ${tag#v}" --notes "$notes"
gh release edit "$tag" --repo "$GITHUB_REPOSITORY" --draft=false --latest
