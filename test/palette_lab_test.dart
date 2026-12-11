import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:typolab/palette_lab.dart';

void main() {
  test('complement and square produce real hue changes and keep base', () {
    const red = 0xffff0000;
    expect(generatePalette(red, PaletteHarmony.complement, count: 2), [
      red,
      0xff00ffff,
    ]);
    expect(
      generatePalette(red, PaletteHarmony.square, count: 4).toSet().length,
      4,
    );
    final variants = generatePalette(
      red,
      PaletteHarmony.monochrome,
      count: 6,
      tone: .25,
    );
    expect(variants.toSet().length, 6);
  });
  test('ramp endpoints stay exact and curve changes intermediate colors', () {
    final uniform = gradientPalette(0xff000000, 0xffffffff, count: 4);
    final curved = gradientPalette(
      0xff000000,
      0xffffffff,
      count: 4,
      ramp: PaletteRamp.easeIn,
    );
    expect(uniform.first, 0xff000000);
    expect(curved.last, 0xffffffff);
    expect(curved[1], lessThan(uniform[1]));
    final short = gradientPalette(
      0xffff0000,
      0xff0000ff,
      count: 3,
      mix: PaletteMix.shortestHue,
    );
    final long = gradientPalette(
      0xffff0000,
      0xff0000ff,
      count: 3,
      mix: PaletteMix.longestHue,
    );
    expect(short[1], 0xffff00ff);
    expect(long[1], 0xff00ff00);
  });
  test(
    'contrast quantizes toward a passing target and reports impossible ratios',
    () {
      expect(paletteContrast(0xff000000, 0xffffffff), 21);
      const bg = 0xffeeeeee;
      final result = tunePaletteContrast(0xffaaaaaa, bg, 4.5);
      expect(paletteContrast(result, bg), greaterThanOrEqualTo(4.5));
      expect(tunePaletteContrast(result, bg, 4.5), result);
      expect(tunePaletteContrast(0xff000000, 0xff777777, 21), 0xff000000);
    },
  );
  test('deterministic sampler honors coverage, ordering, and alpha', () {
    final bytes = Uint8List.fromList([
      244,
      0,
      0,
      255,
      248,
      0,
      0,
      255,
      0,
      240,
      0,
      255,
      0,
      0,
      255,
      0,
    ]);
    final dominant = paletteFromRgba(bytes, count: 3);
    expect(dominant, [0xfff60000, 0xff00f000]);
    expect(paletteFromRgba(bytes, count: 3, minAlpha: 0), contains(0xff0000ff));
    expect(paletteFromRgba(bytes, count: 3), dominant);
  });
  testWidgets(
    'compact palette dialog returns selected swatch and remains scrollable',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(280, 520);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      PaletteLabResult? result;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () async {
                  result = await showDialog<PaletteLabResult>(
                    context: context,
                    builder: (_) => const PaletteLabDialog(
                      seed: 0xffff0000,
                      background: 0xff101010,
                    ),
                  );
                },
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      expect(find.text('Palette Lab'), findsOneWidget);
      final use = find.text('Use palette');
      await tester.tap(use);
      await tester.pumpAndSettle();
      expect(result?.colors.length, 6);
      expect(result?.selected, 0xffff0000);
      expect(tester.takeException(), isNull);
    },
  );
}
