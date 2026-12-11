import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:typolab/model.dart';
import 'package:typolab/studio_production_tools.dart';

void main() {
  const canvas = Size(900, 600);
  Layer source(String id, String title, double x, double y) =>
      Layer(id, 'shape', title, x, y)
        ..w = 200
        ..h = 100;
  test(
    'independent margins and gutters place every cell; no title overlap',
    () {
      const o = StudioSheetOptions(
        columns: 2,
        left: 20,
        right: 40,
        top: 30,
        bottom: 50,
        gapX: 10,
        gapY: 20,
        labels: SheetLabels.above,
      );
      final slots = studioSheetSlots(canvas, 4, o);
      expect(slots.first.card.left, 20);
      expect(slots[1].card.right, 860);
      expect(slots.first.card.top, 30);
      expect(slots.last.card.bottom, 550);
      expect(slots[1].card.left - slots.first.card.right, 10);
      expect(slots[2].card.top - slots.first.card.bottom, 20);
      expect(slots.first.caption!.bottom, slots.first.art.top);
    },
  );
  test(
    'sorting, sheet-fit, captions and cards emit independent editable layers',
    () {
      var serial = 0;
      final z = source('z', 'Zulu', 100, 100)
        ..rotation = 45
        ..extra = {
          'nested': [1],
        };
      final a = source('a', 'Alpha', 100, 100);
      final hidden = source('h', 'Hidden', 100, 100)..visible = false;
      const o = StudioSheetOptions(
        columns: 2,
        order: SheetOrder.name,
        caption: SheetCaption.both,
        start: 10,
        groupCopies: true,
        border: 4,
        alternate: true,
        reading: SheetReading.zigzag,
      );
      final layers = buildStudioContactSheet(
        canvas,
        [
          StudioSheetItem(z, bounds: const Rect.fromLTWH(30, 60, 290, 160)),
          StudioSheetItem(a),
          StudioSheetItem(hidden),
        ],
        o,
        uid: () => '${serial++}',
        maxLayers: 10,
      );
      expect(layers.length, 6);
      expect(layers[0].stroke, 4);
      expect(layers[1].fill, o.alternateColor);
      expect(layers[2].name, 'Alpha · Sheet');
      expect(layers[3].rotation, 45);
      expect(layers[4].text, '10 · Alpha');
      expect(layers[5].text, '11 · Zulu');
      expect(layers.map((l) => l.group).toSet().single, isNotEmpty);
      (layers[3].extra['nested'] as List).add(2);
      expect(z.extra['nested'], [1]);
      expect(z.x, 100);
    },
  );
  test('cannot emit invalid or over-budget sheets', () {
    expect(
      () => studioSheetSlots(
        canvas,
        6,
        const StudioSheetOptions(left: 870, right: 100),
      ),
      throwsFormatException,
    );
    expect(
      () => buildStudioContactSheet(
        canvas,
        [StudioSheetItem(source('a', 'Alpha', 100, 100))],
        const StudioSheetOptions(),
        uid: () => 'a',
        maxLayers: 2,
      ),
      throwsFormatException,
    );
  });
  test('column flow and alternating rows have distinct physical positions', () {
    final columns = studioSheetSlots(
      canvas,
      6,
      const StudioSheetOptions(columns: 3, reading: SheetReading.columns),
    );
    final zigzag = studioSheetSlots(
      canvas,
      6,
      const StudioSheetOptions(columns: 3, reading: SheetReading.zigzag),
    );
    expect(columns[1].card.left, columns[0].card.left);
    expect(columns[1].card.top, greaterThan(columns[0].card.top));
    expect(zigzag[3].card.left, greaterThan(zigzag[5].card.left));
  });
  testWidgets('280-dp dialog shows its key actions without overflow', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(280, 560);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StudioContactSheetDialog(
            size: canvas,
            items: [StudioSheetItem(source('a', 'Alpha', 100, 100))],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Create sheet'), findsOneWidget);
    expect(find.byTooltip('Cancel'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
