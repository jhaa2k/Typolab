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

  testWidgets('all inspector tabs open at 320 dp and 160 percent text', (tester) async {
    await openEditor(tester, const Size(320,600), scale: 1.6);
    const names=['Text','Objects','Move','Style','FX','Canvas','Finish','Projects','Setup','Layers'];
    Future<void> settleSheet() async {
      await tester.pump();
      await tester.pump(const Duration(milliseconds:400));
    }
    for(final name in names){
      await tester.tap(find.byKey(const ValueKey('inspector-section')));
      await settleSheet();
      final sheet=find.byType(BottomSheet);
      final choices=find.descendant(of:sheet,matching:find.text(name));
      for(var step=0;step<8 && choices.hitTestable().evaluate().isEmpty;step++){
        await tester.drag(find.descendant(of:sheet,matching:find.byType(ListView)), const Offset(0,-170));
        await settleSheet();
      }
      await tester.tap(choices.hitTestable().first);
      await settleSheet();
      expect(tester.takeException(),isNull,reason:'inspector $name');
    }
    await tester.pumpWidget(const SizedBox());
  });
  testWidgets('repeated text dialog apply and cancel survives route teardown', (tester) async {
    await openEditor(tester,const Size(390,760));
    await tester.tap(find.byKey(const ValueKey('inspector-section')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Text').last);
    await tester.pumpAndSettle();
    for(var i=0;i<3;i++){
      await tester.ensureVisible(find.text('Edit text'));
      await tester.tap(find.text('Edit text'));
      await tester.pumpAndSettle();
      final field=find.descendant(of:find.byType(AlertDialog),matching:find.byType(TextField));
      await tester.enterText(field,'Test title $i');
      await tester.tap(find.text(i.isEven?'Apply':'Cancel'));
      await tester.pumpAndSettle();
      expect(tester.takeException(),isNull,reason:'text dialog iteration $i');
    }
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('add menu closes before QR editor opens and cancels', (tester) async {
    await openEditor(tester,const Size(390,760));
    for(var i=0;i<3;i++){
      await tester.tap(find.byTooltip('Add object'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('QR code'));
      await tester.tap(find.text('QR code'));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog),findsOneWidget);
      await tester.enterText(find.descendant(of:find.byType(AlertDialog),matching:find.byType(TextField)),'https://example.com');
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(tester.takeException(),isNull,reason:'QR iteration $i');
    }
    await tester.pumpWidget(const SizedBox());
  });
}
