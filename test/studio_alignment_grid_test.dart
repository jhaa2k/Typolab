import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:typolab/studio_alignment_grid.dart';

void main() {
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
}
