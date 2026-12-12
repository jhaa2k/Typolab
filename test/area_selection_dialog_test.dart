import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:typolab/studio_area_selection.dart';

void main() {
  testWidgets('compact photo selection applies a centered ellipse using icons', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(280, 550);
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final recorder = ui.PictureRecorder();
    ui.Canvas(recorder).drawRect(const Rect.fromLTWH(0, 0, 32, 32), ui.Paint()..color=Colors.orange);
    final picture = recorder.endRecording();
    final preview = picture.toImageSync(32, 32);
    picture.dispose();
    addTearDown(preview.dispose);
    StudioAreaSelection? result;
    await tester.pumpWidget(MaterialApp(home: Builder(builder: (context) => Scaffold(
      body: TextButton(onPressed: () async {
        result = await showDialog<StudioAreaSelection>(context: context,
          builder: (_) => StudioAreaSelectionDialog(preview: preview));
      }, child: const Text('Test selection')),
    ))));
    await tester.tap(find.text('Test selection'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Ellipse'));
    await tester.pumpAndSettle();
    expect(find.text('Shape · Ellipse'), findsOneWidget);
    final center = find.byTooltip('Center shape');
    await tester.ensureVisible(center);
    await tester.tap(center);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Apply mask'));
    await tester.pumpAndSettle();
    expect(result?.shape, StudioSelectionShape.ellipse);
    expect(result?.isValid, isTrue);
    expect(tester.takeException(), isNull);
  });
}
