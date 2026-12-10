import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:typolab/main.dart';
import 'package:typolab/stickers.dart';

void main() {
  late Directory temp;
  const pathChannel = MethodChannel('plugins.flutter.io/path_provider');
  setUp(() {
    temp = Directory.systemTemp.createTempSync('typolab-test-');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(pathChannel, (_) async => temp.path);
  });
  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(pathChannel, null);
    temp.deleteSync(recursive: true);
  });

  Future<void> openEditor(WidgetTester tester, Size size, {double scale=1}) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    tester.platformDispatcher.textScaleFactorTestValue = scale;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.runAsync(() async {
      await tester.pumpWidget(const TypoLab());
      await Future<void>.delayed(const Duration(milliseconds:650));
    });
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('artboard')), findsOneWidget);
    expect(tester.takeException(), isNull);
  }

  testWidgets('narrow layout keeps canvas and list choices reachable', (tester) async {
    await openEditor(tester, const Size(320,640), scale: 1.35);
    final artboard = find.byKey(const ValueKey('artboard'));
    final normalHeight = tester.getSize(artboard).height;
    await tester.tap(find.byTooltip('Hide inspector'));
    await tester.pumpAndSettle();
    expect(tester.getSize(artboard).height, greaterThan(normalHeight));
    await tester.tap(find.text('Show inspector'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('inspector-section')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Text').last);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Font family'));
    await tester.tap(find.text('Font family'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('monospace'));
    await tester.pumpAndSettle();
    expect(find.text('monospace'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('landscape canvas does not change size while browsing tools or inserting a vector sticker', (tester) async {
    await openEditor(tester, const Size(740,375), scale: 1.2);
    final artboard = find.byKey(const ValueKey('artboard'));
    final initial = tester.getSize(artboard);
    await tester.tap(find.byTooltip('Add object'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sticker'));
    await tester.pumpAndSettle();
    final label = studioStickers.first.label;
    await tester.ensureVisible(find.text(label));
    await tester.tap(find.text(label));
    await tester.pumpAndSettle();
    expect(tester.getSize(artboard), initial);
    expect(find.text(label), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });
}
