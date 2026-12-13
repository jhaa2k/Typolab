import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:typolab/studio_font_catalog.dart';
import 'package:typolab/studio_font_picker.dart';

void main() {
  test(
    'all bundled families are unique, registered, and include licenses',
    () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      final manifest = jsonDecode(
        await rootBundle.loadString('FontManifest.json'),
      ) as List<dynamic>;
      final familyMap = {
        for (final item in manifest.cast<Map<String, dynamic>>())
          item['family']: item['fonts'] as List,
      };
      expect(bundledStudioFonts.length, greaterThanOrEqualTo(51));
      expect(
        bundledStudioFonts.map((font) => font.family).toSet().length,
        bundledStudioFonts.length,
      );
      for (final font in bundledStudioFonts) {
        expect(familyMap[font.family], isNotEmpty, reason: font.family);
        for (final face in familyMap[font.family]!) {
          final bytes = await rootBundle.load(face['asset'] as String);
          expect(bytes.lengthInBytes, greaterThan(4096), reason: font.family);
          final magic = bytes.getUint32(0);
          expect(
            [0x00010000, 0x4f54544f],
            contains(magic),
            reason: font.family,
          );
        }
        expect(
          await rootBundle.loadString(font.licenseFile!),
          contains('SIL OPEN FONT LICENSE'),
          reason: font.family,
        );
      }
    },
  );

  test('catalog filters and retains compatibility names', () {
    expect(
      visibleStudioFonts(query: 'Noto Oriya').single.family,
      'Noto Sans Oriya',
    );
    expect(
      visibleStudioFonts(
        query: 'variable',
        category: 'Sans',
      ).every((font) => font.variable),
      isTrue,
    );
    expect(visibleStudioFonts(category: 'System').map((font) => font.family), [
      'sans-serif',
      'serif',
      'monospace',
    ]);
    final imported = visibleStudioFonts(
      category: 'Imported',
      imported: ['custom_font_ttf_l1234567890123456_0'],
    ).single;
    expect(imported.family, 'custom_font_ttf_l1234567890123456_0');
    expect(imported.label, 'custom_font');
  });

  testWidgets(
    'compact picker searches by name and returns the original family identifier',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(280, 560);
      tester.platformDispatcher.textScaleFactorTestValue = 1.6;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      String? result;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () async {
                  result = await showModalBottomSheet<String>(
                    context: context,
                    isScrollControlled: true,
                    useSafeArea: true,
                    builder: (_) => const StudioFontPicker(
                      family: 'serif',
                      layerText: 'Poster design',
                      imported: [],
                    ),
                  );
                },
                child: const Text('Fonts'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Fonts'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Use layer text as sample'));
      await tester.enterText(
        find.byKey(const ValueKey('font-library-search')),
        'Hind',
      );
      await tester.pumpAndSettle();
      expect(find.text('Poster design'), findsWidgets);
      final choice = find.byKey(const ValueKey('font-family-Hind'));
      await tester.ensureVisible(choice);
      await tester.tap(choice);
      await tester.pumpAndSettle();
      expect(result, 'Hind');
      expect(tester.takeException(), isNull);
    },
  );
}
