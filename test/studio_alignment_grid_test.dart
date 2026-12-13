import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:typolab/studio_alignment_grid.dart';

void main() {
  var axisMode = false;
  test('nine anchors place a transformed rectangle inside a target', () {
    const bounds = Rect.fromLTWH(-10, 30, 140, 80);
    const canvas = Rect.fromLTWH(30, 50, 340, 260);
    for (final anchor in AlignAnchor.values) {
      final rect = bounds.shift(anchor.translation(bounds, canvas));
      expect(
        rect.left + rect.width * anchor.column / 2,
        canvas.left + canvas.width * anchor.column / 2,
        reason: anchor.label,
      );
      expect(
        rect.top + rect.height * anchor.row / 2,
        canvas.top + canvas.height * anchor.row / 2,
        reason: anchor.label,
      );
    }
  });

  testWidgets('canvas and selection use ordered three-column grids', (
    tester,
  ) async {
    AlignAnchor? anchor;
    SelectionAxis? axis;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: 235,
              child: Column(
                children: [
                  StudioAlignmentGrid.anchors(
                    target: 'canvas',
                    onAnchor: (v) => anchor = v,
                  ),
                  StudioAlignmentGrid.selection(onAxis: (v) => axis = v),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    final topLeft = find.byTooltip('Align Top left to canvas');
    final topRight = find.byTooltip('Align Top right to canvas');
    final bottomRight = find.byTooltip('Align Bottom right to canvas');
    expect(tester.getCenter(topLeft).dy, tester.getCenter(topRight).dy);
    expect(tester.getCenter(topRight).dx, tester.getCenter(bottomRight).dx);
    expect(tester.getSize(bottomRight).width, greaterThanOrEqualTo(48));
    await tester.tap(bottomRight);
    await tester.tap(find.byTooltip('Align Center vertically to selection'));
    expect(anchor, AlignAnchor.bottomRight);
    expect(axis, SelectionAxis.centerY);
    expect(find.byType(IconButton), findsNWidgets(15));
    expect(tester.takeException(), isNull);
  });
  test('one-axis canvas and safe-area alignment leave the other axis untouched',
      () {
    const bounds = Rect.fromLTWH(-10, 30, 140, 80);
    const target = Rect.fromLTWH(30, 50, 340, 260);
    expect(
        SelectionAxis.right.translation(bounds, target), const Offset(240, 0));
    expect(SelectionAxis.top.translation(bounds, target), const Offset(0, 20));
  });

  for (final width in [270.0, 342.0]) {
    testWidgets('position controls adapt at ${width.round()}dp',
        (tester) async {
      Offset? nudged;
      SelectionAxis? chosen;
      await tester.pumpWidget(MaterialApp(
          home: Scaffold(
        body: Center(
            child: SizedBox(
                width: width,
                child: StatefulBuilder(
                  builder: (context, setState) => StudioPositionControls(
                    axisOnly: axisMode,
                    onMode: (value) => setState(() => axisMode = value),
                    target: 'canvas',
                    onAnchor: (_) {},
                    onAxis: (axis) => chosen = axis,
                    onNudge: (offset) => nudged = offset,
                    onStep: (_) {},
                  ),
                ))),
      )));
      final center = tester
          .getCenter(find.byTooltip('Align Center on both axes to canvas'));
      final left = tester.getCenter(find.byTooltip('Nudge left'));
      if (width >= 312) {
        expect(left.dx, greaterThan(center.dx + 95));
      } else {
        expect(center.dx, closeTo(400, .1));
        expect(left.dy, greaterThan(center.dy));
      }
      await tester.tap(find.byTooltip('Nudge left'));
      expect(nudged, const Offset(-1, 0));
      await tester.tap(find.text('One axis'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Align Bottom to canvas'));
      expect(chosen, SelectionAxis.bottom);
      expect(tester.takeException(), isNull);
      axisMode = false;
    });
  }
}
