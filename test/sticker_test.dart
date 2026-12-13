import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:typolab/model.dart';
import 'package:typolab/renderer.dart';
import 'package:typolab/stickers.dart';
import 'package:path_drawing/path_drawing.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('modern sticker IDs are unique and survive Layer JSON roundtrip', () {
    final decals = studioStickers.where((s) => s.glyph != null).toList();
    expect(decals.length, greaterThanOrEqualTo(100));
    expect(decals.map((s) => s.glyph).toSet(), hasLength(decals.length));
    expect(
      studioStickers.map((s) => s.id).toSet(),
      hasLength(studioStickers.length),
    );
    expect(
      studioStickers.map((s) => s.category).toSet(),
      containsAll(['Accents', 'Badges', 'Marks', 'Nature', 'Sport']),
    );
    for (final decal in decals) {
      expect(
        parseSvgPathData(decal.glyph!).getBounds().isEmpty,
        isFalse,
        reason: decal.id,
      );
    }
    for (final sticker in studioStickers) {
      final layer = Layer(sticker.id, 'sticker', sticker.label, 100, 100)
        ..shape = sticker.id
        ..text = sticker.label;
      final restored = Layer.fromJson(layer.toJson());
      expect(stickerById(restored.shape), same(sticker));
      expect(
        stickerPath(
          sticker,
          const Rect.fromLTWH(0, 0, 60, 60),
        ).getBounds().isEmpty,
        isFalse,
      );
    }
    final legacy = Layer('legacy', 'sticker', 'Old sticker', 0, 0)..text = '★';
    expect(stickerById(legacy.shape), isNull);
    expect(Layer.fromJson(legacy.toJson()).text, '★');
  });

  test(
    'legacy text and modern vectors both paint nonempty canvas layers',
    () async {
      final renderer = StudioRenderer(Project(), {});
      final legacy = Layer('legacy', 'sticker', 'Old sticker', 48, 48)
        ..text = '★'
        ..size = 36;
      final modern = Layer('modern', 'sticker', 'Bend arrow', 48, 48)
        ..shape = 'sticker:arrow'
        ..size = 64
        ..fill = 0xffdce784;
      expect(renderer.bounds(modern).size, const Size.square(64));
      expect(renderer.bounds(legacy).isEmpty, isFalse);
      final decal = Layer('decal', 'sticker', 'Coffee', 48, 48)
        ..shape = 'decal:coffee'
        ..size = 64
        ..fill = 0xffffc777;
      expect(renderer.bounds(decal).size, const Size.square(64));
      for (final layer in [legacy, modern, decal]) {
        final recorder = ui.PictureRecorder();
        renderer.layer(Canvas(recorder), layer);
        final picture = recorder.endRecording();
        final image = picture.toImageSync(96, 96);
        final bytes = (await image.toByteData(
          format: ui.ImageByteFormat.rawRgba,
        ))!;
        expect(
          bytes.buffer.asUint8List().asMap().entries.any(
            (p) => p.key % 4 == 3 && p.value != 0,
          ),
          isTrue,
        );
        image.dispose();
        picture.dispose();
      }
    },
  );
}
