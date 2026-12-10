# TypoLab

Native Flutter graphic design and typography studio for Android. No WebView or HTML runtime.

## Editor
- Canvas preview with touch drag, pinch scale/rotation, fit and grid.
- Text, vector-style shapes, symbol stickers, local image and TTF/OTF font import.
- Layer lock, visibility, ordering, duplicate, multi-select and group selection.
- Text wrapping, spacing, weight, curve, gradient, outline, shadow and depth extrusion with perspective tilt.
- Color adjustments, blend modes, blur and frosted shape rendering.
- Custom canvas sizes, social presets and transparent background.
- Undo/redo, local autosave, portable .typolab project import and export.
- PNG, JPEG and raster PDF output through the same Canvas renderer; export via Android share sheet.
- Minimal lime-and-charcoal brand, Android launcher mark and splash.

## Build
Install Flutter 3.32.8, JDK 17 and Android SDK, then run:

```sh
python3 tool/bootstrap_android.py
flutter pub get
flutter analyze --no-fatal-infos --no-fatal-warnings
flutter test
flutter build apk --debug
```

GitHub Actions runs these steps and uploads the debug APK. Android host scaffolding is generated from the pinned Flutter SDK. Release signing is not configured.

## Limits
3D text is layered extrusion with perspective, not a mesh renderer. Curved text currently supports single-line strings with grapheme placement; complex-script shaping may differ from straight text. The frost pass re-renders underlying layers and does not recursively reapply earlier glass effects. Export is limited to 8192 px per edge and 20 megapixels to reduce memory failures. PDF is rasterized, not editable vector or CMYK. Device testing is required before production release.
