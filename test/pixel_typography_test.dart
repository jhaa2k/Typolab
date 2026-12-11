import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:typolab/model.dart';
import 'package:typolab/pixel_typography.dart';
import 'package:typolab/renderer.dart';

Future<Uint8List> render(Layer text, {bool preview = false}) async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  final renderer = StudioRenderer(Project(), {}, preview: preview);
  renderer.layer(canvas, text);
  final picture = recorder.endRecording();
  final image = await picture.toImage(360, 360);
  try {
    final bytes = (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!;
    return bytes.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes);
  } finally {
    image.dispose();
    picture.dispose();
  }
}

Layer example() => Layer('text','text','Caption',150,110)
  ..size = 33
  ..text = 'PLAY\nMAKER';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('extrusion spacing stays bounded and far end is sampled', () {
    expect(pixelExtrusionDistances(10, 3, 1), [10, 7, 4, 1]);
    expect(pixelExtrusionDistances(10, 1, 4), [10, 6, 2]);
    expect(pixelExtrusionDistances(6000, 0, 0).length, 60);
  });
  test('reflection falloff is bounded and monotonic', () {
    final soft = pixelFadeSamples(.5), fast = pixelFadeSamples(3);
    expect(soft.first, 1);
    expect(soft.last, 0);
    expect(soft[4], greaterThan(fast[4]));
    for (var i = 1; i < fast.length; i++) {
      expect(fast[i], lessThanOrEqualTo(fast[i-1]));
    }
  });
  test('advanced attributes remain editable through layer JSON', () {
    final layer = example()
      ..extra = {'pxOrnament':'Both','pxDepthAngle':222.0,'pxReflectionScale':.65};
    final restored = Layer.fromJson(layer.toJson());
    expect(restored.extra, layer.extra);
  });
  testWidgets('optional ornaments, extrusion and reflection modify actual output', (tester) async {
    await tester.runAsync(() async {
      final layer = example();
      final original = await render(layer);
      layer.extra = {'pxOrnament':'Both','pxOrnamentStyle':'Wave','pxOrnamentColor':0xff00ffff,'pxOrnamentWidth':4,'pxOrnamentOffset':13};
      final ornaments = await render(layer);
      expect(ornaments, isNot(orderedEquals(original)));
      layer.depth = 22;
      layer.extra.addAll({'pxDepthSeparate':true,'pxDepthAngle':40,'pxDepthTwist':13,'pxDepthTaper':.72,'pxDepthSpacing':2,'pxDepthFade':.8,'pxDepthEnd':0xff00ff00});
      final material = await render(layer);
      expect(material, isNot(orderedEquals(ornaments)));
      layer.extra.addAll({'reflection':true,'pxReflectionX':22,'pxReflectionScale':.75,'pxReflectionBlur':2,'pxReflectionTint':0xffff40bb,'pxReflectionTintAmount':.65,'pxReflectionMirrorX':true,'pxReflectionFadeCurve':2});
      expect(await render(layer), isNot(orderedEquals(material)));
    });
  });
}
