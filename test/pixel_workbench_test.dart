import 'dart:ui';
import 'package:flutter_test/flutter_test.dart';
import 'package:typolab/model.dart';
import 'package:typolab/pixel_workbench.dart';

void main() {
  test('every motif layout emits finite, distinct placements', () {
    final generated = <String>{};
    for (final layout in MotifLayout.values) {
      final points =
          motifOffsets(MotifSpec(layout: layout, count: 16, phase: 17));
      expect(points.length, 16);
      expect(points.every((p) => p.isFinite), isTrue);
      expect(points.toSet().length, 16);
      generated.add(points.toString());
    }
    expect(generated.length, MotifLayout.values.length);
  });
  test('copies are editable, independent and never mutate the source', () {
    final source = Layer('source', 'text', 'Title', 200, 300)
      ..text = 'Original'
      ..fill = 0xff3377bb
      ..fill2 = 0xffdd8833
      ..opacity = .8;
    source.extra['nested'] = [1, 2, 3];
    var sequence = 0;
    final copies = makeMotifCopies(
        source,
        const MotifSpec(
          count: 3,
          palette: MotifPalette.alternating,
          rotationStep: 10,
          scaleStart: .5,
          scaleEnd: 1.5,
          opacityEnd: .5,
        ),
        const Offset(200, 300),
        () => '${sequence++}');
    expect(copies[0].fill, source.fill);
    expect(copies[1].fill, source.fill2);
    expect(copies.last.rotation, 20);
    expect(copies.last.opacity, closeTo(.4, .00001));
    expect(copies.first.scale, closeTo(.5, .0001));
    expect(copies.map((x) => x.group).toSet().length, 1);
    expect(source.group, isEmpty);
    expect(source.opacity, .8);
    (copies.first.extra['nested'] as List).add(4);
    expect(source.extra['nested'], [1, 2, 3]);
  });
  test(
      'batch edits use literal replacements, Unicode boundaries and stable numbering',
      () {
    const spec = TextBatchSpec(
        find: 'cat',
        replacement: r'$1',
        wholeWord: true,
        firstOnly: true,
        prefix: '[',
        suffix: ']',
        dropBlank: true,
        stripEdges: true,
        number: true,
        start: 9,
        step: 2,
        digits: 3);
    expect(batchText('  CAT cat scatter écat\n\n end  ', spec, 1),
        '[011. \$1 cat scatter écat\nend]');
  });
  test(
      'batch line cleanup and case are independent and avoid splitting graphemes',
      () {
    expect(
        batchText(
            '  word    one\n\n two ',
            const TextBatchSpec(
                stripEdges: true,
                squeezeSpaces: true,
                dropBlank: true,
                reverseLines: true,
                caseMode: 'Upper'),
            0),
        'TWO\nWORD ONE');
    final output = batchText(
        List.filled(1000, 'é').join(), const TextBatchSpec(prefix: '👩‍🎨'), 0);
    expect(output.startsWith('👩‍🎨'), isTrue);
    expect(output.length, lessThanOrEqualTo(1000));
  });
}
