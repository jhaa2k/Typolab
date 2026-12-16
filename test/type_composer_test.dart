import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:typolab/main.dart';
import 'package:typolab/model.dart';
import 'package:typolab/renderer.dart';
import 'package:typolab/type_composer.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('splits line endings and words without breaking graphemes', () {
    expect(typePieces('  नमस्ते\r\n\r🌻 Family\u2028أهلاً ', words: false),
        ['नमस्ते', '🌻 Family', 'أهلاً']);
    expect(typePieces('  👨‍👩‍👧‍👦\tनमस्ते  ', words: true),
        ['👨‍👩‍👧‍👦', 'नमस्ते']);
  });

  test('four layouts fit measured text and preserve the editable source', () {
    final original = Layer('source', 'text', 'Original title', 0, 0)
      ..text = 'Original'
      ..gradient = true
      ..curve = 45
      ..size = 60
      ..rotation = 30
      ..extra['richRuns'] = [
        {'start': 0, 'end': 2, 'bold': true},
      ];
    final project = Project()
      ..width = 320
      ..height = 240
      ..layers = [original];
    final before = project.snapshot();
    final patterns = <List<double>>[];
    for (final style in TypeLayout.values) {
      var seq = 0;
      final copies = composeType(
          project,
          original,
          (
            pieces: ['CHROME', 'in the', 'CITY'],
            layout: style,
            gap: .16,
            inset: .10,
            emphasis: 1.5,
            highlight: 0xff12aa88,
            group: true,
            hideSource: true,
          ),
          () => 'layer${seq++}');
      final renderer = StudioRenderer(project, {});
      final bounds = copies
          .map((l) =>
              MatrixUtils.transformRect(renderer.matrix(l), renderer.bounds(l)))
          .toList();
      for (var i = 0; i < bounds.length; i++) {
        final rect = bounds[i];
        expect(rect.left, greaterThanOrEqualTo(31.99));
        expect(rect.right, lessThanOrEqualTo(288.01));
        expect(rect.top, greaterThanOrEqualTo(23.99));
        expect(rect.bottom, lessThanOrEqualTo(216.01));
        if (i > 0) expect(rect.top, greaterThan(bounds[i - 1].bottom));
      }
      expect(copies.map((l) => l.group).toSet(), hasLength(1));
      expect(copies.first.group, isNotEmpty);
      expect(copies.first.fill, 0xff12aa88);
      expect(copies.first.gradient, isFalse);
      expect(copies[1].gradient, isTrue);
      expect(copies.first.size, greaterThan(copies[1].size));
      expect(copies.first.curve, 0);
      expect(copies.first.extra.containsKey('richRuns'), isFalse);
      patterns.add(bounds.map((b) => b.left).toList());
      final roundTrip =
          Project.decode((Project()..layers = [original, ...copies]).encode());
      expect(roundTrip.layers.map((l) => l.text),
          ['Original', 'CHROME', 'in the', 'CITY']);
    }
    expect(patterns.map((p) => p.toString()).toSet(), hasLength(4));
    expect(project.snapshot(), before);
  });

  test('layer capacity is checked before generating IDs', () {
    final project = Project()
      ..layers =
          List.generate(199, (i) => Layer('layer$i', 'text', 'Title', 0, 0));
    expect(
        () => composeType(
            project,
            project.layers.first,
            (
              pieces: ['one', 'two'],
              layout: TypeLayout.stack,
              gap: .16,
              inset: .10,
              emphasis: 1.5,
              highlight: null,
              group: false,
              hideSource: false,
            ),
            () => throw StateError('Should not generate IDs')),
        throwsFormatException);
  });

  testWidgets(
      'compose at 280 dp, apply, undo, redo and flush while backgrounding',
      (tester) async {
    final temp = Directory.systemTemp.createTempSync('typolab-composer');
    const channel = MethodChannel('plugins.flutter.io/path_provider');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, (_) async => temp.path);
    addTearDown(() {
      messenger.setMockMethodCallHandler(channel, null);
      temp.deleteSync(recursive: true);
    });
    final file = File('${temp.path}/typolab.json');
    file.writeAsStringSync((Project()
          ..layers = [
            Layer('original', 'text', 'Source title', 540, 600)
              ..text = 'Original'
              ..extra['warpStyle'] = 'Flag',
          ])
        .encode());
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(280, 640);
    tester.platformDispatcher.textScaleFactorTestValue = 1.4;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.runAsync(() async {
      await tester.pumpWidget(const TypoLab());
      await Future<void>.delayed(const Duration(milliseconds: 600));
    });
    await tester.pumpAndSettle();
    await tester.tap(find.text('Source title').first);
    final tab = find.byKey(const ValueKey('nav-Text'));
    await tester.ensureVisible(tab);
    await tester.tap(tab);
    await tester.pumpAndSettle();
    final advanced = find.byKey(const ValueKey('Text-advanced-toggle'));
    await tester.ensureVisible(advanced);
    await tester.tap(advanced);
    await tester.pumpAndSettle();
    final section = find.byKey(const ValueKey('Text-Type Composer'));
    await tester.ensureVisible(section);
    await tester.tap(section);
    await tester.pumpAndSettle();
    final open = find.text('Compose editable lettering');
    await tester.ensureVisible(open);
    await tester.tap(open);
    await tester.pumpAndSettle();
    expect(find.text('Put each piece on a new line.'), findsOneWidget);
    final field = find.byKey(const ValueKey('type-composer-input'));
    await tester.enterText(field, 'MIDNIGHT\nPOSTERS\nVOL. 1');
    tester.testTextInput.hide();
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Create text layers'));
    await tester.pumpAndSettle();
    final undo = find.byKey(const ValueKey('editor-undo'));
    expect(tester.widget<IconButton>(undo).onPressed, isNotNull);
    await tester.tap(undo);
    await tester.pumpAndSettle();
    expect(find.byTooltip('Hide layer'), findsOneWidget);
    await tester.tap(find.byTooltip('Redo'));
    await tester.pumpAndSettle();
    await tester.runAsync(() async {
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      for (var i = 0; i < 40; i++) {
        if (Project.decode(file.readAsStringSync()).layers.length == 4) break;
        await Future<void>.delayed(const Duration(milliseconds: 25));
      }
    });
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    final saved = Project.decode(file.readAsStringSync());
    expect(saved.layers.map((l) => l.text),
        ['Original', 'MIDNIGHT', 'POSTERS', 'VOL. 1']);
    expect(saved.layers.first.visible, isFalse);
    expect(saved.layers.first.extra['warpStyle'], 'Flag');
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
