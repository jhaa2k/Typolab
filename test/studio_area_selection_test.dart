import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';

import '../lib/studio_area_selection.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('recipe round-trips normalized geometry, invert and feather', () {
    final recipe = StudioAreaSelection(
      shape: StudioSelectionShape.ellipse,
      points: const [ui.Offset(.2, .3), ui.Offset(.8, .9)],
      inverted: true,
      feather: .031,
    );
    final restored = StudioAreaSelection.tryParse(recipe.toJson())!;
    expect(restored.toJson(), recipe.toJson());
    final path = restored.pathIn(const ui.Rect.fromLTWH(14, 22, 100, 50));
    expect(path.getBounds().left, closeTo(34, .01));
    expect(path.getBounds().top, closeTo(37, .01));
    expect(path.contains(const ui.Offset(64, 52)), isTrue);
    expect(path.contains(const ui.Offset(35, 38)), isFalse);
  });

  test('rejects hostile recipes and degenerate freeform outlines', () {
    final recipe = StudioAreaSelection(
      shape: StudioSelectionShape.polygon,
      points: const [ui.Offset.zero, ui.Offset(.5, .5), ui.Offset(1, 1)],
    );
    expect(recipe.isValid, isFalse);
    expect(StudioAreaSelection.tryParse(recipe.toJson()), isNull);
    expect(StudioAreaSelection.tryParse({
      ...recipe.toJson(),
      'shape': 'unknown',
    }), isNull);
    expect(StudioAreaSelection.tryParse({
      ...recipe.toJson(),
      'points': [[0, 0], [double.nan, 1], [0, 1]],
    }), isNull);
  });

  test('inversion complements feathered alpha and preserves image border', () async {
    Future<List<int>> sample(bool invert, double feather) async {
      final recorder = ui.PictureRecorder();
      final canvas = ui.Canvas(recorder);
      const bounds = ui.Rect.fromLTWH(0, 0, 64, 64);
      canvas.saveLayer(bounds, ui.Paint());
      canvas.drawRect(bounds, ui.Paint()..color = const ui.Color(0xFFFF0000));
      canvas.saveLayer(bounds, ui.Paint()..blendMode = ui.BlendMode.dstIn);
      paintStudioAreaSelectionMask(canvas, bounds, StudioAreaSelection(
        shape: StudioSelectionShape.rectangle,
        points: const [ui.Offset(.25, .25), ui.Offset(.75, .75)],
        inverted: invert,
        feather: feather,
      ));
      canvas.restore();
      canvas.restore();
      final picture = recorder.endRecording();
      final image = await picture.toImage(64, 64);
      try {
        final data = (await image.toByteData())!;
        int alpha(int x, int y) => data.getUint8((y * 64 + x) * 4 + 3);
        return [alpha(0, 0), alpha(32, 32), alpha(16, 32)];
      } finally {
        image.dispose();
        picture.dispose();
      }
    }
    expect(await sample(false, 0), [0, 255, 255]);
    expect(await sample(true, 0), [255, 0, 0]);
    final feathered = await sample(false, .04);
    final reverse = await sample(true, .04);
    expect(feathered.last, inExclusiveRange(0, 255));
    expect(reverse.last + feathered.last, closeTo(255, 2));
    expect(reverse.first, 255);
  });
}

