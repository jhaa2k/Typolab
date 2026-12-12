import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:typolab/studio_asset_suite.dart';
import 'package:typolab/svg_import.dart';

void main() {
  test('EAN-13 handles the leading parity digit and appends a check digit', () {
    final code = StudioBarcode.encode(StudioBarcodeFormat.ean13, '400638133393');
    expect(code.digits, '4006381333931');
    expect(code.modules,
        '101' '0001101' '0100111' '0101111' '0111101' '0001001' '0110011'
        '01010' '1000010' '1000010' '1000010' '1110100' '1000010' '1100110' '101');
    expect(code.width, 113 * 4);
  });

  test('EAN-8 encodes valid data and preserves leading zeros', () {
    final code = StudioBarcode.encode(StudioBarcodeFormat.ean8, '96385074');
    expect(code.modules,
        '101' '0001011' '0101111' '0111101' '0110111'
        '01010' '1001110' '1110010' '1000100' '1011100' '101');
    expect(code.width, 81 * 4);
    expect(StudioBarcode.encode(StudioBarcodeFormat.ean8, '0000001').digits,
        '00000017');
  });

  test('malformed input and incorrect explicit checksums are rejected', () {
    for (final bad in ['96385075', '96385', '96385x7', ' 9638507', '९६३८५०७']) {
      expect(() => StudioBarcode.encode(StudioBarcodeFormat.ean8, bad),
          throwsFormatException);
    }
    expect(() => StudioBarcode.encode(StudioBarcodeFormat.ean13, '4006381333930'),
        throwsFormatException);
  });

  test('existing importer preserves editable white backing and black bars', () {
    final code = StudioBarcode.encode(StudioBarcodeFormat.ean13, '400638133393',
        showDigits: false);
    final items = parseEditableSvg(code.svg);
    expect(items.length, 2);
    expect(items.first.fill, 0xffffffff);
    expect(items.first.bounds.width, code.width.toDouble());
    expect(items.first.bounds.height, code.height.toDouble());
    expect(items.last.fill, 0xff000000);
    expect(items.last.bounds.left, 11 * 4);
    expect(items.first.bounds.right - items.last.bounds.right, 7 * 4);
    final ink = importedSvgPath(items.last.extra, items.last.bounds);
    expect(ink.contains(const Offset(46, 20)), isTrue);
    expect(ink.contains(const Offset(50, 20)), isFalse);
  });

  testWidgets('narrow barcode dialog validates, previews and returns a symbol',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 560));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    StudioBarcode? result;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Builder(builder: (context) {
          return TextButton(
            onPressed: () async => result = await showStudioBarcodeDialog(context),
            child: const Text('Open studio'),
          );
        }),
      ),
    ));
    await tester.tap(find.text('Open studio'));
    await tester.pumpAndSettle();
    expect(tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Add barcode')).onPressed,
        isNull);
    await tester.tap(find.text('EAN-8'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('studio-barcode-digits')), '9638507');
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Add barcode'));
    await tester.pumpAndSettle();
    expect(result?.title, 'EAN-8 96385074');
  });
}

