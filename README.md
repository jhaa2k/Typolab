# TypoLab

An offline Android design studio for typography and graphics. Build posters, thumbnails, social posts, and other artwork on a layered canvas. Keep your design editable, then export a finished copy when it’s ready.

## What you can do

- **Design a canvas:** Start with a size preset or custom dimensions. Place text, photos, shapes, and stickers on separate layers. Use guides, snapping, and precise position controls to line things up.
- **Style your type:** Browse 61 bundled font families or import your own TTF or OTF. Add gradients, outlines, shadows, curved text, and depth.
- **Edit photos and shapes:** Crop and mask images, adjust color with curves and LUTs, and add effects such as blur, film grain, and backdrop glass. Draw editable vector paths for custom shapes.
- **Save and export:** Keep project versions locally and move editable designs between devices with `.tlp` backups. Export PNG (including transparent backgrounds), JPG, WebP, PDF, or SVG. Use **SVG Vector** for supported shapes and **SVG Artwork** to preserve the rendered look as an embedded image.

## Get started

1. Pick a canvas size and add your first layer.
2. Select a layer to edit its properties. Use **Layers** to reorder, lock, or hide it.
3. Open **Projects** to save a version or back up the editable design. Use **Export** for the finished artwork.

## Android downloads

- **Public builds:** [GitHub Releases](https://github.com/jhaa2k/Typolab/releases). Older `android-build-*` APKs are test-signed.
- **Signed test builds:** [Stable Android workflow](https://github.com/jhaa2k/Typolab/actions/workflows/android-stable.yml). In a successful run, download **TypoLab-stable-candidate**, unzip it, and open `TypoLab-universal.apk`. A test candidate is not a public release.

If Android won’t install an update because the APK uses a different signing key, **don’t uninstall yet**. Save your `.tlp` files outside the app and verify they open with their images and fonts intact first.

## Build from source

Requires Flutter **3.32.8**, JDK **17**, the Android SDK, and Python **3**.

```sh
python3 tool/bootstrap_android.py
python3 tool/bootstrap_fonts.py
flutter pub get
flutter test
flutter build apk --debug
```

[Changelog](CHANGELOG.md) · [Release and signing guide](docs/orion-release.md) · [MIT license](LICENSE)
