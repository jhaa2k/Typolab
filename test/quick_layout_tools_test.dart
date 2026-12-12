import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:typolab/quick_layout_tools.dart';

const items = [
  QuickLayoutItem(id: 'wide', bounds: Rect.fromLTWH(10, 20, 50, 20)),
  QuickLayoutItem(id: 'small', bounds: Rect.fromLTWH(70, 70, 20, 40)),
  QuickLayoutItem(id: 'tall', bounds: Rect.fromLTWH(130, 40, 25, 80)),
];
const artboard = Size(240, 200);

void main() {
  test('equal visual gaps account for different layer widths and preserve outer edges', () {
    final p = planQuickLayout(items, canvasSize: artboard);
    expect(p.error, isNull);
    expect(p.gap, 25);
    expect(p.moves['wide'], Offset.zero);
    expect(p.moves['small'], const Offset(15, 0));
    expect(p.moves['tall'], Offset.zero);
  });

  test('exact spacing and cross-axis alignment work with reverse order', () {
    final p = planQuickLayout(
      items,
      canvasSize: artboard,
      exactGap: 10,
      anchor: QuickLayoutAnchor.start,
      reverse: true,
      alignment: QuickCrossAlignment.end,
    );
    final byName = {
      for (final item in items) item.id: item.bounds.shift(p.moves[item.id]!),
    };
    expect(byName['tall']!.left, 10);
    expect(byName['small']!.left - byName['tall']!.right, 10);
    expect(byName['wide']!.left - byName['small']!.right, 10);
    expect(byName.values.map((x) => x.bottom).toSet(), {120});
    expect(p.outside, 0);
  });

  test('vertical centering anchors to artboard and warns when a layer crosses the edge', () {
    final p = planQuickLayout(
      items,
      canvasSize: artboard,
      axis: QuickLayoutAxis.vertical,
      exactGap: 10,
      anchor: QuickLayoutAnchor.canvasCenter,
      alignment: QuickCrossAlignment.start,
    );
    final moved = items
        .map((item) => item.bounds.shift(p.moves[item.id]!))
        .toList();
    final merged = moved.reduce((a, b) => a.expandToInclude(b));
    expect(merged.center.dy, 100);
    expect(moved.map((r) => r.left).toSet(), {10});
    expect(
      planQuickLayout(items, canvasSize: const Size(90, 200)).outside,
      greaterThan(0),
    );
  });

  test('negative gaps are opt-in and cannot reverse visual order', () {
    expect(
      planQuickLayout(items, canvasSize: artboard, exactGap: -4).error,
      isNotNull,
    );
    expect(
      planQuickLayout(
        items,
        canvasSize: artboard,
        exactGap: -20,
        allowOverlap: true,
      ).error,
      isNotNull,
    );
    expect(
      planQuickLayout(
        items,
        canvasSize: artboard,
        exactGap: -4,
        allowOverlap: true,
      ).gap,
      -4,
    );
    expect(
      planQuickLayout(items, canvasSize: artboard, exactGap: double.nan).error,
      isNotNull,
    );
  });

  testWidgets(
    'compact route provides a scrollable editor and returns layer translations',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(280, 560);
      tester.platformDispatcher.textScaleFactorTestValue = 1.35;
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      Map<String, Offset>? result;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () async {
                  result = await showDialog<Map<String, Offset>>(
                    context: context,
                    builder: (_) => const QuickLayoutDialog(
                      items: items,
                      canvasSize: artboard,
                    ),
                  );
                },
                child: const Text('Open quick layout'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open quick layout'));
      await tester.pumpAndSettle();
      expect(find.text('Visual gap: 25.0 px'), findsOneWidget);
      await tester.tap(find.byTooltip('Apply layout'));
      await tester.pumpAndSettle();
      expect(result!['small'], const Offset(15, 0));
      expect(tester.takeException(), isNull);
    },
  );
}
