import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:typolab/document_svg.dart';
import 'package:typolab/model.dart';
import 'package:typolab/renderer.dart';
import 'package:typolab/studio_glass.dart';
import 'package:typolab/studio_raster_export.dart';
import 'package:typolab/workspace_tools.dart';

Layer panel() => Layer('glass', 'shape', 'Pane', 80, 60)
  ..w = 80
  ..h = 70
  ..radius = 14
  ..glass = 26
  ..extra.addAll({
    'glassEnabled': true,
    'glassTintOpacity': 0,
    'glassRimOpacity': 0,
  });

final step = Layer('step', 'shape', 'White half', 40, 60)
  ..w = 80
  ..h = 120;
final semi = Layer('semi', 'shape', 'Translucent half', 40, 60)
  ..w = 80
  ..h = 120
  ..fill = 0x80ffffff;

Future<img.Image> render(Project p, {bool tiled = false, bool preview = false}) async {
  final engine = StudioRenderer(p, {}, preview: preview, previewZoom: 2);
  return img.decodePng(
    await renderStudioPng(
      p.width,
      p.height,
      (c) => engine.paint(c),
      forceTiled: tiled,
      halo: engine.rasterTileHalo(1, transparent: p.transparent),
    ),
  )!;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  Project design(Layer pane, {bool transparent = false}) => Project()
    ..width = 160
    ..height = 120
    ..bg = 0xff000000
    ..transparent = transparent
    ..layers = [transparent ? semi : step, pane];

  test(
    'backdrop blurs the lower artwork and clips to the transformed shape',
    () async {
      final pane = panel()..shape = 'Circle';
      final p = design(pane);
      final result = await render(p);
      expect(result.getPixel(85, 60).r, inInclusiveRange(30, 145));
      expect(result.getPixel(75, 60).r, inInclusiveRange(125, 225));
      expect(result.getPixel(85, 13).r, 0);
      expect(result.getPixel(52, 29).r, 255); // outside the circle, above-left
      pane.visible = false;
      expect((await render(p)).getPixel(85, 60).r, 0);
    },
  );

  test('opaque backdrop blur does not bleed in transparent edges', () async {
    final pane = panel()
      ..x = 3
      ..y = 4
      ..w = 80
      ..h = 70
      ..radius = 0
      ..glass = 60;
    final p = design(pane)
      ..bg = 0xffb07040
      ..layers = [pane];
    final out = await render(p);
    for (final (x, y) in [(0, 0), (4, 4), (38, 20)]) {
      final px = out.getPixel(x, y);
      expect((px.r, px.g, px.b, px.a), (176, 112, 64, 255));
    }
  });

  test('ring keeps its hole, and a higher layer stays sharp', () async {
    final pane = panel()
      ..shape = 'Ring'
      ..w = 120
      ..h = 100;
    final p = design(pane)
      ..layers.add(Layer('above', 'shape', 'Foreground', 85, 88)
        ..w = 4
        ..h = 6
        ..fill = 0xffff4000);
    final out = await render(p);
    expect(out.getPixel(85, 60).r, 0);
    expect(out.getPixel(85, 98).r, inInclusiveRange(25, 145));
    final fg = out.getPixel(85, 88);
    expect((fg.r, fg.g, fg.b), (255, 64, 0));
  });

  test('shape outline placement stays distinct inside and outside', () async {
    final pane = panel()
      ..extra['glassEnabled'] = false
      ..radius = 0
      ..fill = 0
      ..stroke = 5
      ..strokeColor = 0xffff4000;
    final p = design(pane)..layers.removeAt(0);
    pane.extra['shapeStrokeAlign'] = 'Inside';
    final inner = await render(p);
    expect(inner.getPixel(43, 60).r, 255);
    expect(inner.getPixel(37, 60).r, 0);
    pane.extra['shapeStrokeAlign'] = 'Outside';
    final outer = await render(p);
    expect(outer.getPixel(43, 60).r, 0);
    expect(outer.getPixel(37, 60).r, 255);
  });

  test(
    'zero backdrop blur on one axis actually preserves that direction',
    () async {
      final pane = panel()
        ..extra['glassAxes'] = true
        ..extra['glassBlurY'] = 26;
      pane.glass = 0;
      final p = design(pane);
      final vertical = await render(p);
      expect(vertical.getPixel(85, 60).r, 0);
      pane.glass = 26;
      pane.extra['glassBlurY'] = 0;
      final horizontal = await render(p);
      expect(horizontal.getPixel(85, 60).r, inInclusiveRange(30, 145));
    },
  );

  test(
    'transparent export preserves alpha without duplicating the original',
    () async {
      final pane = panel();
      final p = design(pane, transparent: true);
      final result = await render(p);
      expect(result.getPixel(85, 60).a, inInclusiveRange(15, 65));
      expect(result.getPixel(60, 60).a, inInclusiveRange(109, 128));
      expect(result.getPixel(85, 10).a, 0);
      pane.opacity = 0;
      final disabled = await render(p);
      expect(disabled.getPixel(85, 60).a, 0);
      expect(disabled.getPixel(60, 60).a, 128);
    },
  );

  test(
      'overrides persist, copy with appearance, and legacy projects stay editable',
      () {
    final legacy = Layer('old', 'shape', 'Legacy', 0, 0)..glass = 12;
    expect(hasBackdropGlass(legacy), isTrue);
    expect(glassUsesShapeFill(legacy), isTrue);
    final pane = panel();
    applyGlassLook(pane, 'Aurora');
    pane.extra['glassAxes'] = true;
    pane.extra['glassBlurY'] = 8;
    final project = design(pane);
    final restored = Project()..restore(project.snapshot());
    expect(restored.layers.last.extra, pane.extra);
    final pasted = applyAppearance(legacy, captureAppearance(pane));
    expect(pasted.toJson()['id'], 'old');
    expect(glassBlurY(pasted), 8);
    expect(hasBackdropGlass(pasted), isTrue);
    expect(jsonEncode(restored.layers.last.extra), jsonEncode(pane.extra));
    pasted.extra['glassEnabled'] = false;
    expect(hasBackdropGlass(pasted), isFalse);
    pane.shape = 'Custom path';
    pane.extra['pathClosed'] = false;
    expect(hasBackdropGlass(pane), isFalse);
  });

  test('glass that has zero blur is still not plain SVG geometry', () {
    final pane = panel();
    applyGlassLook(pane, 'Clear');
    expect(pane.glass, 0);
    expect(
      vectorDocumentIssue(design(pane), transparent: false),
      contains('Pane'),
    );
    pane.extra['glassEnabled'] = false;
    expect(vectorDocumentIssue(design(pane), transparent: false), isNull);
  });

  test('strong bloom is consistent in preview and across export tiles', () async {
    final p = Project()
      ..width = 1700
      ..height = 164
      ..bg = 0xff000000
      ..layers = [
        Layer('light', 'shape', 'Light', 1496, 82)
          ..w = 40
          ..h = 160,
      ];
    p.extra.addAll({'bloomAmount': 1.0, 'bloomRadius': 80.0});
    final full = await render(p);
    final preview = await render(p, preview: true);
    final tiled = await render(p, tiled: true);
    expect(full.getPixel(1536, 82).r, greaterThan(14));
    for (final x in [1518, 1535, 1536, 1554, 1580]) {
      expect(preview.getPixel(x, 82).r, closeTo(full.getPixel(x, 82).r, 2));
      expect(tiled.getPixel(x, 82).r, closeTo(full.getPixel(x, 82).r, 2));
    }
  });

  test('layer blur, glass and bloom stay continuous in the same 4× PNG', () async {
    final p = Project()
      ..width = 450
      ..height = 110
      ..bg = 0xff000000
      ..layers = [
        Layer('light', 'shape', 'Light', 376, 55)
          ..w = 36
          ..h = 60
          ..fill = 0xffffffff
          ..blur = 38
          ..extra['stretchX'] = 1.7,
        panel()
          ..x = 391
          ..y = 68
          ..glass = 54
          ..w = 104,
      ];
    p.extra.addAll({'bloomAmount': .8, 'bloomRadius': 54.0});
    final engine = StudioRenderer(p, {});
    Future<img.Image> atScale(bool tiled) async => img.decodePng(
      await renderStudioPng(1800, 440, (c) {
        c.scale(4);
        engine.paint(c);
      }, forceTiled: tiled, halo: engine.rasterTileHalo(4, transparent: false)),
    )!;
    final full = await atScale(false), tiled = await atScale(true);
    for (final y in [160, 220, 320, 383, 384, 385, 402]) {
      for (final x in [1500, 1534, 1535, 1536, 1537, 1582]) {
        expect(tiled.getPixel(x, y).r, closeTo(full.getPixel(x, y).r, 2),
          reason: 'near a 4× tile boundary at ($x,$y)');
      }
    }
  });

  test('tiled PNG uses the same glass sample across a tile boundary', () async {
    final pane = panel()
      ..x = 1536
      ..y = 48
      ..w = 110
      ..h = 86;
    final p = Project()
      ..width = 1690
      ..height = 96
      ..bg = 0xff000000
      ..layers = [
        Layer('white', 'shape', 'White half', 768, 48)
          ..w = 1536
          ..h = 96,
        pane,
      ];
    final full = await render(p), tiled = await render(p, tiled: true);
    for (final x in [1520, 1534, 1535, 1536, 1537, 1558]) {
      expect(tiled.getPixel(x, 48).r, closeTo(full.getPixel(x, 48).r, 2));
    }
  });
}
