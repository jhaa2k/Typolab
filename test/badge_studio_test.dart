import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:typolab/badge_studio.dart';
import 'package:typolab/model.dart';
import 'package:typolab/main.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('all silhouettes emit correctly ordered and editable project layers',
      () {
    final project = Project()
      ..width = 1080
      ..height = 1920;
    for (final s in BadgeSilhouette.values) {
      var n = 0;
      final spec = BadgeDesign(silhouette: s, x: 1, y: 0);
      final layers = buildBadge(project, spec, () => 'b${n++}');
      expect(layers.length, spec.layerCount);
      expect(layers.first.shape, s.shape);
      expect(layers.last.text, 'EST. 2026');
      expect(layers.map((layer) => layer.group).toSet(), hasLength(1));
      expect(layers.map((layer) => layer.id).toSet(), hasLength(layers.length));
      expect(layers.every((layer) => !layer.locked && layer.asset.isEmpty),
          isTrue);
      expect(layers.first.x + layers.first.w / 2, closeTo(1080, .001));
      expect(layers.first.y - layers.first.h / 2, closeTo(0, .001));
      final roundTrip = Layer.fromJson(layers[1].toJson());
      expect(roundTrip.shape, s.shape);
      expect(roundTrip.group, layers.first.group);
    }
  });

  test('minimal variant uses two layers; available slots are respected', () {
    final p = Project()
      ..layers = List.generate(
          198, (i) => Layer('existing-$i', 'shape', 'Layer', 0, 0));
    var n = 0;
    String id() => 'added-${n++}';
    const minimal = BadgeDesign(
        border: 0,
        inlay: false,
        caption: '',
        emblem: BadgeEmblem.none,
        group: false);
    expect(buildBadge(p, minimal, id).map((l) => l.type), ['shape', 'text']);
    expect(() => buildBadge(p, const BadgeDesign(), id), throwsFormatException);
    expect(p.layers, hasLength(198));
    expect(() => buildBadge(Project()..width = 64, minimal, id),
        throwsFormatException);
  });

  testWidgets(
      'preview is usable at phone width, exposes type and yields editable spec',
      (tester) async {
    tester.view.physicalSize = const Size(320, 620);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 1.35;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    BadgeDesign? result;
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: Builder(
                builder: (context) => TextButton(
                    onPressed: () async {
                      result = await showDialog<BadgeDesign>(
                          context: context,
                          builder: (_) =>
                              BadgeStudioDialog(document: Project()));
                    },
                    child: const Text('Open badge tools'))))));
    await tester.tap(find.text('Open badge tools'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Type'));
    await tester.pumpAndSettle();
    await tester.enterText(
        find.byKey(const ValueKey('badge-title')), 'FIELD NOTES');
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Add badge'));
    await tester.pumpAndSettle();
    expect(result?.title, 'FIELD NOTES');
    expect(tester.takeException(), isNull);
  });
  testWidgets('Add menu inserts the complete badge in one undo step',
      (tester) async {
    const channel = MethodChannel('plugins.flutter.io/path_provider');
    final temp = Directory.systemTemp.createTempSync('badge-integration-');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, (_) async => temp.path);
    addTearDown(() {
      messenger.setMockMethodCallHandler(channel, null);
      temp.deleteSync(recursive: true);
    });
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 760);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    await tester.runAsync(() async {
      await tester.pumpWidget(const TypoLab());
      await Future<void>.delayed(const Duration(milliseconds: 650));
    });
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('nav-Add')));
    await tester.pumpAndSettle();
    final option = find.text('Badge Studio').last;
    await tester.ensureVisible(option);
    await tester.tap(option);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Add badge'));
    await tester.pumpAndSettle();
    expect(find.text('Badge · Title'), findsWidgets);
    await tester.tap(find.byKey(const ValueKey('editor-undo')));
    await tester.pumpAndSettle();
    expect(find.text('Badge · Title'), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });
}
