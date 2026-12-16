import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as image;
import 'package:typolab/studio_export_sheet.dart';
import 'package:typolab/studio_raster_export.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'true 4× fits common canvases in PNG without silently shrinking them',
    () {
      expect(validStudioOutput(4320, 5400, format: 'PNG'), isTrue);
      expect(validStudioOutput(4320, 7680, format: 'PNG'), isTrue);
      expect(validStudioOutput(4320, 5400, format: 'JPG'), isFalse);
      expect(validStudioOutput(8192, 8192, format: 'PNG'), isFalse);
      expect(validStudioOutput(8193, 100, format: 'PNG'), isFalse);
      final fit = fitStudioOutput(4320, 5400, 'JPG');
      expect(validStudioOutput(fit.width, fit.height, format: 'JPG'), isTrue);
      expect(fit.width / fit.height, closeTo(.8, .001));
      expect(fitStudioOutput(0, 1, 'PNG'), (width: 0, height: 0));
    },
  );

  test(
    'streamed PNG preserves straight alpha and horizontal/vertical tile seams',
    () async {
      void draw(ui.Canvas canvas) {
        canvas.drawRect(
          const Rect.fromLTWH(1500, 348, 180, 180),
          Paint()
            ..color = const Color(0x807926db)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12),
        );
      }

      final single = image.decodePng(await renderStudioPng(1800, 520, draw))!;
      final tiled = image.decodePng(
        await renderStudioPng(1800, 520, draw, halo: 40, forceTiled: true),
      )!;
      expect(tiled.width, 1800);
      expect(tiled.height, 520);
      for (final (x, y) in [
        (20, 20),
        (1534, 382),
        (1535, 383),
        (1536, 384),
        (1537, 385),
        (1510, 350),
      ]) {
        final expected = single.getPixel(x, y), actual = tiled.getPixel(x, y);
        for (final (found, want) in [
          (actual.r, expected.r),
          (actual.g, expected.g),
          (actual.b, expected.b),
          (actual.a, expected.a),
        ]) {
          expect(found, closeTo(want, 3), reason: 'Pixel ($x, $y)');
        }
      }
      expect(tiled.getPixel(1536, 384).a, closeTo(128, 2));
      expect(tiled.getPixel(20, 20).a, 0);
    },
  );

  test(
    'PNG encoder produces a real 4320 × 5400 file for the default design at 4×',
    () async {
      final png = await renderStudioPng(4320, 5400, (canvas) {
        canvas.drawColor(const Color(0xff161b24), BlendMode.src);
        canvas.drawRect(
          const Rect.fromLTWH(3900, 5000, 600, 600),
          Paint()..color = const Color(0xffb9f56a),
        );
      });
      final header = ByteData.sublistView(png);
      expect(header.getUint32(0), 0x89504e47);
      expect(header.getUint32(12), 0x49484452); // IHDR
      expect(header.getUint32(16), 4320);
      expect(header.getUint32(20), 5400);
      expect(header.getUint32(png.length - 8), 0x49454e44); // IEND
      expect(png.length, greaterThan(1000));
    },
  );

  testWidgets('compact 280dp Export keeps true 4× PNG available at 160% text', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(280, 520));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    StudioExportRequest? answer;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) {
            return Scaffold(
              body: TextButton(
                onPressed: () async {
                  answer = await showModalBottomSheet<StudioExportRequest>(
                    context: context,
                    isScrollControlled: true,
                    useSafeArea: true,
                    builder: (context) => MediaQuery(
                      data: MediaQuery.of(context)
                          .copyWith(textScaler: TextScaler.linear(1.6)),
                      child: const StudioExportSheet(
                        width: 1080,
                        height: 1350,
                        transparent: false,
                      ),
                    ),
                  );
                },
                child: const Text('Open export'),
              ),
            );
          },
        ),
      ),
    );
    await tester.tap(find.text('Open export'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('4×'));
    await tester.tap(find.text('4×'));
    await tester.pumpAndSettle();
    expect(find.text('4320 × 5400 pixels'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tap(find.byKey(const ValueKey('save-export')));
    await tester.pumpAndSettle();
    expect(answer, ('PNG', 4320, 5400, 95, false, 300.0, false));
  });
  testWidgets('4× JPG explains the cap and fits only after explicit action', (
    tester,
  ) async {
    StudioExportRequest? answer;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async {
                answer = await showModalBottomSheet<StudioExportRequest>(
                  context: context,
                  isScrollControlled: true,
                  builder: (_) => const StudioExportSheet(
                    width: 1080,
                    height: 1350,
                    transparent: false,
                  ),
                );
              },
              child: const Text('Open export'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open export'));
    await tester.pumpAndSettle();
    expect(find.text('Limit: 40 MP · 8,192 px per edge'), findsOneWidget);
    await tester.tap(find.text('PNG'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('JPG').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('4×'));
    await tester.pumpAndSettle();
    final save = find.byKey(const ValueKey('save-export'));
    expect(tester.widget<FilledButton>(save).onPressed, isNull);
    expect(find.text('4320 × 5400 pixels'), findsOneWidget);
    expect(find.text('Limit: 20 MP · 8,192 px per edge'), findsOneWidget);
    expect(find.text('Output exceeds 20 MP.'), findsOneWidget);
    final fit = find.text('Largest safe size: 4000 × 5000');
    await tester.ensureVisible(fit);
    await tester.tap(fit);
    await tester.pumpAndSettle();
    expect(find.text('4000 × 5000 pixels'), findsOneWidget);
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(answer, ('JPG', 4000, 5000, 95, false, 300.0, false));
  });
}
