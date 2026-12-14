import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:typolab/model.dart';
import 'package:typolab/renderer.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<Uint8List> pixels(
    Project p, {
    bool preview = false,
    bool transparent = false,
    int scale = 1,
    int? tileX,
  }) async {
    final width = tileX == null ? 96 * scale : 24 * scale;
    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder)
      ..clipRect(ui.Rect.fromLTWH(0, 0, width.toDouble(), 32.0 * scale))
      ..scale(scale.toDouble())
      ..translate(-(tileX ?? 0).toDouble(), 0);
    StudioRenderer(
      p,
      {},
      preview: preview,
    ).paint(canvas, transparent: transparent);
    final picture = recorder.endRecording();
    try {
      final image = await picture.toImage(width, 32 * scale);
      try {
        final data = (await image.toByteData())!;
        return data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
      } finally {
        image.dispose();
      }
    } finally {
      picture.dispose();
    }
  }

  int at(Uint8List b, int x, [int channel = 0]) => b[x * 4 + channel];

  test('Grain size controls 2px vs 8px at preview and export scale', () async {
    final p = Project()
      ..width = 1080
      ..height = 1350
      ..bg = 0xff808080;
    p.extra.addAll({'grain': 1.0, 'grainSize': 2});
    final fine = await pixels(p, preview: true);
    p.extra['grainSize'] = 8;
    final coarse = await pixels(p, preview: true);
    expect(at(fine, 0), at(fine, 1));
    expect(at(fine, 0), isNot(at(fine, 2)));
    expect(at(coarse, 0), at(coarse, 7));
    expect(at(coarse, 0), isNot(at(coarse, 8)));
    expect(await pixels(p), coarse);
    final large = await pixels(p, scale: 4);
    expect(at(large, 0), at(large, 31));
    expect(at(large, 32), at(coarse, 8));
    final tile = await pixels(p, tileX: 11, scale: 4);
    for (var x = 0; x < 24 * 4; x++) {
      expect(at(tile, x), at(large, 11 * 4 + x));
    }
  });

  test(
    'Amount, color mode and transparent pixels behave independently',
    () async {
      final p = Project()
        ..width = 96
        ..height = 32
        ..bg = 0xff808080;
      final off = await pixels(p);
      p.extra.addAll({'grain': 1.0, 'grainSize': 2});
      final mono = await pixels(p);
      expect(mono, isNot(off));
      for (var x = 0; x < 96; x++) {
        expect(at(mono, x), at(mono, x, 1));
      }
      p.extra['colorGrain'] = true;
      final color = await pixels(p);
      expect(
        List.generate(96, (x) => at(color, x) != at(color, x, 1)),
        contains(true),
      );
      expect(await pixels(p, transparent: true), everyElement(0));
    },
  );
}
