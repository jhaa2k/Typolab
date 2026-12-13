import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:typolab/main.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:typolab/document_svg.dart';
import 'package:typolab/model.dart';
import 'package:typolab/renderer.dart';
import 'package:typolab/studio_asset_picker.dart';
import 'package:typolab/studio_shape_library.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('every catalog shape paints valid geometry and round-trips', () {
    final engine = StudioRenderer(Project(), {});
    expect(studioShapes.length, greaterThanOrEqualTo(100));
    expect(
      studioShapes.map((s) => s.id).toSet(),
      hasLength(studioShapes.length),
    );
    for (final shape in studioShapes) {
      final layer = Layer('shape', 'shape', shape.id, 100, 100)
        ..shape = shape.id;
      final reloaded = Layer.fromJson(layer.toJson());
      expect(studioShapeById(reloaded.shape), same(shape));
      expect(
        engine
            .shape(reloaded, const Rect.fromLTWH(10, 10, 100, 100))
            .getBounds()
            .isEmpty,
        isFalse,
        reason: shape.id,
      );
    }
    final frame = studioLibraryShapePath(
      'Diamond frame',
      const Rect.fromLTWH(0, 0, 100, 100),
    )!;
    expect(frame.contains(const Offset(50, 50)), isFalse);
    expect(frame.contains(const Offset(50, 11)), isTrue);
    final project = Project()
      ..layers.add(
        Layer('frame', 'shape', 'Diamond frame', 100, 100)
          ..shape = 'Diamond frame'
          ..fill = 0xffabcdef
          ..w = 100
          ..h = 100,
      );
    expect(
      buildVectorDocument(project, 200, 200, transparent: true),
      allOf(
        contains('<path '),
        contains('fill-rule="evenodd"'),
        contains('#abcdef'),
      ),
    );
  });

  testWidgets(
    'at 280dp and large type, search returns a new editable shape ID',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(280, 530));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      String? result;
      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(1.6)),
            child: child!,
          ),
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () async {
                  result = await showDialog<String>(
                    context: context,
                    builder: (_) => const StudioAssetPicker(stickers: false),
                  );
                },
                child: const Text('Open catalog'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open catalog'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'diamond frame');
      await tester.pumpAndSettle();
      expect(find.text('Diamond frame'), findsOneWidget);
      await tester.tap(find.text('Diamond frame'));
      await tester.pumpAndSettle();
      expect(result, 'Diamond frame');
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('editor inserts a new decal and a frame through Add to canvas',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(380, 720));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final temp = Directory.systemTemp.createTempSync('typolab-asset-test-');
    const pathChannel = MethodChannel('plugins.flutter.io/path_provider');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(pathChannel, (_) async => temp.path);
    addTearDown(() {
      messenger.setMockMethodCallHandler(pathChannel, null);
      temp.deleteSync(recursive: true);
    });
    await tester.runAsync(() async {
      await tester.pumpWidget(const TypoLab());
      await Future<void>.delayed(const Duration(milliseconds: 550));
    });
    await tester.pumpAndSettle();

    Future<void> insert(String nav, String term, String asset) async {
      await tester.tap(find.byTooltip('Add object'));
      await tester.pumpAndSettle();
      final option = find.descendant(
          of: find.byType(BottomSheet), matching: find.text(nav));
      await tester.ensureVisible(option);
      await tester.tap(option);
      await tester.pumpAndSettle();
      final search = find.descendant(
          of: find.byType(StudioAssetPicker), matching: find.byType(TextField));
      await tester.enterText(search, term);
      await tester.pumpAndSettle();
      await tester.tap(find.descendant(
          of: find.byType(StudioAssetPicker), matching: find.text(asset)));
      await tester.pumpAndSettle();
      expect(find.byType(StudioAssetPicker), findsNothing);
      expect(tester.takeException(), isNull);
    }

    await insert('Sticker', 'coffee', 'Coffee');
    expect(find.text('Coffee'), findsWidgets);
    await insert('Vector shape', 'diamond frame', 'Diamond frame');
    await tester.ensureVisible(find.byKey(const ValueKey('nav-Layers')));
    await tester.tap(find.byKey(const ValueKey('nav-Layers')));
    await tester.pumpAndSettle();
    expect(find.text('Diamond frame'), findsWidgets);
    expect(find.text('Coffee'), findsWidgets);
    await tester.pumpWidget(const SizedBox());
  });
}
