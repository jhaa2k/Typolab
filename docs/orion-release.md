# TypoLab stable Android releases (GitHub and Orion)

Orion follows the repository's public GitHub release. The **TypoLab Android APK
(preview)** workflow now posts test APKs to Actions artifacts only. It does not
write releases. Do not use preview APKs as store updates. The old Build 76
release stays available until the first production release is ready.

## One-time setup (repository owner)

1. On your own PC, install JDK 17 or later (`keytool`), Python 3.9 or later, and
   GitHub CLI (`gh`). Sign into GitHub by running `gh auth login` as the repository
   owner. Open an up-to-date local copy of this repository.
2. From PowerShell in the checkout, run:

   ```powershell
   py tool/setup_orion_signing.py "$env:USERPROFILE\TypoLab-Keys\typolab-release.p12"
   ```

   macOS/Linux equivalent:

   ```sh
   python3 tool/setup_orion_signing.py "$HOME/TypoLab-Keys/typolab-release.p12"
   ```

   The helper sets up the **orion-production** GitHub environment if missing
   and checks that only **Branch: main** is allowed before it uploads any
   secrets. If that rule cannot be verified, it stops. Then it creates the
   PKCS12 key locally (alias `typolab`), or uses the key
   already at that path. Keep an offline backup of the encrypted file and keep
   its unique password in your password manager. After you confirm the backup,
   the helper sets the two encrypted environment secrets via GitHub CLI and
   stores the **public** fingerprint as an environment variable. It refuses
   to overwrite an existing signing identity. Never share the private file,
   its base64, or its password in chat, an issue, or a commit. Base64 itself
   provides no security.

   If provisioning was interrupted, inspect the environment before doing
   anything else. Restore the original local key. Do not reset a working
   production signing identity or create a new key to retry. An admin can
   complete the original environment setup with these exact keys:
   `TYPOLAB_KEYSTORE_B64` (base64 of the original encrypted PKCS12 file),
   `TYPOLAB_KEYSTORE_PASSWORD` (the original password), and
   `TYPOLAB_SIGNER_SHA256` (environment variable; SHA-256 of the DER public
   signing certificate).

## Existing installs and local data

Keep the installed app until a matching-signer update or a verified backup is
ready. A newer version code does not override a different signing certificate.
An in-place update of an older test install requires its exact original private
signing key (or a supported lineage authorized with that key). A certificate
from an old public APK cannot reconstruct the private key.

For different-signer installs, export each editable project as a `.tlp` outside
the app before removing anything. Check that the files exist and can be
reopened, preferably on a separate device or test environment. In TypoLab 5.10.5 and later, **Projects → Project backups** can save the open design directly to Downloads, check a selected backup without changing the canvas, and import an existing editable project. Make sure the project actually reopens before uninstalling. Project files are not a full settings/history backup. Do not uninstall if a required project
cannot be exported. Once on the owner-signed stable track, continue with the
same signer and increasing version codes to keep app data during updates.

## Verify and promote

1. **Actions → TypoLab Android (stable) → Run workflow → main**. Leave
   **Publish** unchecked. The **TypoLab-stable-candidate** artifact contains
   the signed universal APK, metadata and hashes. Ignore **stable-signing-input**;
   it is an intermediate test-signed build, not a release.
2. Validate the candidate on Android 11: first launch, open an imported
   editable `.tlp`, edit/export a design and relaunch. For the initial migration,
   a second candidate with a higher version code and the same key is needed to
   verify install-over; open the first candidate's project after updating.
   Subsequent releases can test installing over the previous **public stable**
   release. For existing test APKs, back up important designs to Downloads or
   Drive via **Projects → My projects → each design menu → Share .tlp** before
   the one-time uninstall and fresh install. Export the open design separately.
3. When ready, start the stable workflow for **main** with **Publish** checked.
   It rebuilds, verifies and uploads the assets to a draft before promoting it
   to GitHub **Latest**. It checks the package name, version and signing
   fingerprint; after the first stable release it also refuses a different
   certificate or a non-incrementing version code. If a draft upload succeeds
   but promotion fails, inspect that draft rather than deleting or replacing a
   public release.
4. In Orion, refresh the **Typolab** listing and confirm that the selected APK
   is **TypoLab-universal.apk** from the new `vX.Y.Z` release. Install from
   Orion and test the next stable update. Android signing is documented in the
   [official Android guide](https://developer.android.com/studio/publish/app-signing).

Change `version:` in `pubspec.yaml` for each new stable release. Use a new
version name and a higher version code. Keep the package `com.jhaa2k.typolab`
and the same owner-controlled key for production releases. Only the APK asset
has an `.apk` filename in a stable release so Orion's `apk` keyword has one
match.
