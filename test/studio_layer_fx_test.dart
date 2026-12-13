import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:typolab/document_svg.dart';
import 'package:typolab/main.dart';
import 'package:typolab/model.dart';
import 'package:typolab/renderer.dart';
import 'package:typolab/studio_layer_fx.dart';
import 'package:typolab/studio_property_search.dart';

void main() {
  Layer sample() => Layer('a', 'shape', 'Main shape', 32, 32)
    ..w = 40
    ..h = 40
    ..fill = 0xffff0000;

  test('layer effects are neutral by default and do not touch QR ink', () {
    final layer = sample();
    expect(layerDuotoneMatrix(layer), isNull);
    expect(hasLayerRelight(layer), isFalse);
    final qr = Layer('qr', 'qr', 'Code', 0, 0)
      ..extra.addAll({'layerDuotone': 1, 'layerLight': 1});
    expect(layerDuotoneMatrix(qr), isNull);
    expect(hasLayerRelight(qr), isFalse);
  });

  test('new effects can be found from FX property search', () {
    expect(matchesStudioProperty('Layer duotone', 'shadow ink'), isTrue);
    expect(matchesStudioProperty('Layer relight', 'spotlight softness'), isTrue);
  });

  testWidgets('FX panel applies an editable preset on narrow screens', (tester) async {
    final temp = Directory.systemTemp.createTempSync('typolab-layer-fx-');
    const channel = MethodChannel('plugins.flutter.io/path_provider');
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, (_) async => temp.path);
    addTearDown(() {
      messenger.setMockMethodCallHandler(channel, null);
      temp.deleteSync(recursive: true);
    });
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(280, 620);
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.runAsync(() async {
      await tester.pumpWidget(const TypoLab());
      await Future<void>.delayed(const Duration(milliseconds: 650));
    });
    await tester.pumpAndSettle();
    final nav = find.byKey(const ValueKey('nav-FX'));
    await tester.ensureVisible(nav);
    await tester.tap(nav);
    await tester.pumpAndSettle();
    final card = find.byKey(const ValueKey('FX-Layer duotone'));
    await tester.ensureVisible(card);
    await tester.tap(card);
    await tester.pumpAndSettle();
    final look = find.widgetWithText(ChoiceChip, 'Lagoon');
    await tester.ensureVisible(look);
    await tester.tap(look);
    await tester.pumpAndSettle();
    expect(tester.widget<ChoiceChip>(look).selected, isTrue);
    expect(find.text('Shadow ink'), findsOneWidget);
    expect(find.text('Highlight ink'), findsOneWidget);
    expect(tester.widget<IconButton>(find.byKey(const ValueKey('editor-undo'))).onPressed, isNotNull);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('duotone persists and maps pixels in raster artwork', (tester) async {
    await tester.runAsync(() async {
      final layer = sample()
        ..fill = 0xff000000
        ..extra.addAll({'layerDuotone': 1, 'layerToneDark': 0xff2050a0});
      final p = Project()..width = 64..height = 64..layers = [layer];
      final restored = Project()..restore(p.snapshot());
      final artwork = await StudioRenderer(restored, {}).renderImage(64, 64, true);
      try {
        final rgba = (await artwork.toByteData(format: ui.ImageByteFormat.rawRgba))!;
        final offset = (32 * 64 + 32) * 4;
        expect(rgba.buffer.asUint8List(offset, 4), [32, 80, 160, 255]);
        expect(rgba.getUint8(3), 0);
        expect(vectorDocumentIssue(restored, transparent: true), contains('effect'));
      } finally {
        artwork.dispose();
      }
    });
  });

  testWidgets('relight moves with the layer and preserves nearby pixels and alpha at 4x', (tester) async {
    await tester.runAsync(() async {
      final layer = sample()
        ..stroke = 0
        ..extra.addAll({
          'layerLight': 1,
          'layerLightMode': 'Spotlight',
          'layerLightX': .25,
          'layerLightY': .5,
          'layerLightInk': 0xff00ff00,
          'layerShade': 0,
        });
      final p = Project()..width = 64..height = 64..layers = [layer];
      final restored = Project()..restore(p.snapshot());
      final artwork = await StudioRenderer(restored, {}).renderImage(256, 256, true);
      try {
        final rgba = (await artwork.toByteData(format: ui.ImageByteFormat.rawRgba))!;
        int sample(int x, int y, int channel) => rgba.getUint8(((y * 4) * 256 + x * 4) * 4 + channel);
        expect(sample(22, 32, 1), greaterThan(230));
        expect(sample(44, 32, 1), lessThan(sample(22, 32, 1)));
        expect(sample(22, 32, 3), 255);
        expect(sample(5, 5, 3), 0);
        expect(vectorDocumentIssue(restored, transparent: true), contains('layer relight'));
      } finally {
        artwork.dispose();
      }
    });
  });
}
