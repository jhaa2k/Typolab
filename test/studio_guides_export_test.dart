import 'package:flutter_test/flutter_test.dart';
import 'package:typolab/image_memory.dart';
import 'package:typolab/model.dart';
import 'package:typolab/studio_guides.dart';

void main() {
  test(
      'one canvas-size 4K photo keeps an 8.29MP budget beside five small sources',
      () {
    final plan = planExportImageMemory({
      'hero': 3840 * 2160,
      for (var i = 0; i < 5; i++) 'thumb$i': 500 * 400
    });
    expect(plan.budgets['hero'], 3840 * 2160);
    expect(plan.budgets['thumb0'], 200000);
    expect(plan.limited, isFalse);
  });
  test('oversized photo demands remain within total and per-asset budgets', () {
    final plan =
        planExportImageMemory({'a': 90000000, 'b': 20000000, 'c': 1000});
    expect(plan.budgets['a'], lessThanOrEqualTo(20000000));
    expect(plan.budgets['c'], 1000);
    expect(plan.budgets.values.fold(0, (a, b) => a + b),
        lessThanOrEqualTo(24000000));
    expect(plan.limited, isTrue);
  });
  test('guide geometry persists and master off hides every axis', () {
    final p = Project()
      ..width = 1200
      ..height = 900;
    p.extra.addAll({
      'guideOn': true,
      'guideThirds': true,
      'guideX1On': true,
      'guideX1': .1,
      'guideMargins': true,
      'guideMarginY': .15
    });
    final restored = Project()..restore(p.snapshot());
    final plan = StudioGuidePlan(restored).lines();
    expect(plan.x, containsAll([120.0, 400.0, 800.0]));
    expect(plan.y, containsAll([135.0, 300.0, 600.0, 765.0]));
    restored.extra['guideOn'] = false;
    expect(StudioGuidePlan(restored).lines().x, isEmpty);
  });
  test('columns preserve external margins and measured gutters', () {
    final p = Project()..width = 1000;
    p.extra.addAll({
      'guideOn': true,
      'guideColumns': true,
      'guideColumnCount': 3,
      'guideGutter': .02,
      'guideMarginX': .1
    });
    final x = StudioGuidePlan(p).lines().x.toList()..sort();
    expect(x.length, 6);
    expect(x.first, 100);
    expect(x.last, closeTo(900, .001));
    expect(x[2] - x[1], closeTo(20, .001));
  });
}
