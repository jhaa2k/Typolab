import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path_drawing/path_drawing.dart' show parseSvgPathData;

enum StudioBarcodeFormat {
  ean13('EAN-13', 13, 11, 69),
  ean8('EAN-8', 8, 7, 55);

  const StudioBarcodeFormat(this.label, this.length, this.leftQuiet, this.barHeight);

  final String label;
  final int length, leftQuiet, barHeight;
}

/// Vector EAN symbol with an opaque backing and a seven-module right quiet zone.
/// Encoding a GTIN does not assign or register that number.
class StudioBarcode {
  StudioBarcode._(this.format, this.digits, this.modules, this.showDigits);

  final StudioBarcodeFormat format;
  final String digits, modules;
  final bool showDigits;
  String get title => '${format.label} $digits';
  int get width => (format.leftQuiet + modules.length + 7) * 4;
  int get height => (format.barHeight + (showDigits ? 15 : 9)) * 4;

  static const _left = [
    '0001101', '0011001', '0010011', '0111101', '0100011',
    '0110001', '0101111', '0111011', '0110111', '0001011',
  ];
  static const _parities = [
    'LLLLLL', 'LLGLGG', 'LLGGLG', 'LLGGGL', 'LGLLGG',
    'LGGLLG', 'LGGGLL', 'LGLGLG', 'LGLGGL', 'LGGLGL',
  ];
  static final _nonDigit = RegExp(r'[^0-9]');

  static StudioBarcode encode(
    StudioBarcodeFormat format,
    String input, {
    bool showDigits = true,
  }) {
    if (input.contains(_nonDigit) ||
        (input.length != format.length - 1 && input.length != format.length)) {
      throw FormatException('Enter ${format.length - 1} or ${format.length} digits (0–9).');
    }
    final symbols = input.codeUnits.map((n) => n - 48).toList();
    final dataLength = format.length - 1;
    var sum = 0;
    for (var i = 0; i < dataLength; i++) {
      sum += symbols[i] * ((dataLength - i).isOdd ? 3 : 1);
    }
    final check = (10 - sum % 10) % 10;
    if (symbols.length == dataLength) {
      symbols.add(check);
    } else if (symbols.last != check) {
      throw FormatException('Invalid check digit. Expected $check.');
    }

    String right(int n) =>
        _left[n].split('').map((v) => v == '0' ? '1' : '0').join();
    final pattern = StringBuffer('101');
    final isLong = format == StudioBarcodeFormat.ean13;
    final half = isLong ? 6 : 4;
    final start = isLong ? 1 : 0;
    for (var i = 0; i < half; i++) {
      final n = symbols[start + i];
      final isG = isLong && _parities[symbols.first][i] == 'G';
      pattern.write(isG ? right(n).split('').reversed.join() : _left[n]);
    }
    pattern.write('01010');
    for (var i = start + half; i < symbols.length; i++) {
      pattern.write(right(symbols[i]));
    }
    pattern.write('101');
    return StudioBarcode._(format, symbols.join(), pattern.toString(), showDigits);
  }

  static const _numberSegments = [
    'abcdef', 'bc', 'abdeg', 'abcdg', 'bcfg', 'acdfg',
    'acdefg', 'abc', 'abcdefg', 'abcdfg',
  ];

  late final String inkPath = _makeInkPath();

  String _makeInkPath() {
    final path = StringBuffer();
    void rect(int left, int top, int w, int h) {
      path.write('M $left $top h $w v $h h ${-w} Z ');
    }

    final center = (modules.length - 5) ~/ 2;
    for (var i = 0; i < modules.length;) {
      if (modules[i] == '0') {
        i++;
        continue;
      }
      final start = i++;
      while (i < modules.length && modules[i] == '1') {
        i++;
      }
      final guard = start < 3 || (start >= center && start < center + 5) ||
          start >= modules.length - 3;
      rect((format.leftQuiet + start) * 4, 12, (i - start) * 4,
          (format.barHeight + (guard ? 5 : 0)) * 4);
    }
    if (showDigits) {
      final half = format.length ~/ 2;
      final isLong = format == StudioBarcodeFormat.ean13;
      for (var i = 0; i < digits.length; i++) {
        final n = digits.codeUnitAt(i) - 48;
        final offset = isLong ? i - 1 : i;
        final x = offset < 0
            ? 8
            : (format.leftQuiet + 3 + offset * 7 + (offset >= half ? 5 : 0)) * 4 + 5;
        final y = (format.barHeight + 5) * 4;
        final segments = _numberSegments[n];
        if (segments.contains('a')) rect(x + 2, y, 11, 2);
        if (segments.contains('b')) rect(x + 13, y + 2, 2, 9);
        if (segments.contains('c')) rect(x + 13, y + 13, 2, 9);
        if (segments.contains('d')) rect(x + 2, y + 22, 11, 2);
        if (segments.contains('e')) rect(x, y + 13, 2, 9);
        if (segments.contains('f')) rect(x, y + 2, 2, 9);
        if (segments.contains('g')) rect(x + 2, y + 11, 11, 2);
      }
    }
    return path.toString();
  }

  String get svg => '<svg xmlns="http://www.w3.org/2000/svg" '
      'width="$width" height="$height" viewBox="0 0 $width $height">'
      '<rect id="barcode_backing" width="$width" height="$height" fill="#ffffff"/>'
      '<path id="${format.name}_$digits" d="$inkPath" fill="#000000"/></svg>';
}

Future<StudioBarcode?> showStudioBarcodeDialog(BuildContext context) =>
    showDialog<StudioBarcode>(
      context: context,
      builder: (_) => const _StudioBarcodeDialog(),
    );

class _StudioBarcodeDialog extends StatefulWidget {
  const _StudioBarcodeDialog();

  @override
  State<_StudioBarcodeDialog> createState() => _StudioBarcodeDialogState();
}

class _StudioBarcodeDialogState extends State<_StudioBarcodeDialog> {
  StudioBarcodeFormat _format = StudioBarcodeFormat.ean13;
  var _digits = '';
  var _showDigits = true;

  @override
  Widget build(BuildContext context) {
    StudioBarcode? barcode;
    String? error;
    if (_digits.isNotEmpty) {
      try {
        barcode = StudioBarcode.encode(_format, _digits, showDigits: _showDigits);
      } on FormatException catch (e) {
        error = e.message;
      }
    }
    final ready = barcode;
    return AlertDialog(
      scrollable: true,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      title: const Text('Barcode studio'),
      content: SizedBox(
        width: 440,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (final format in StudioBarcodeFormat.values)
                  ChoiceChip(
                    label: Text(format.label),
                    selected: _format == format,
                    onSelected: (_) => setState(() => _format = format),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              key: const Key('studio-barcode-digits'),
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(13),
              ],
              decoration: InputDecoration(
                labelText: 'GTIN digits',
                helperText: 'Enter ${_format.length - 1} digits to add the check digit.',
                helperMaxLines: 2,
                errorText: error,
                errorMaxLines: 2,
              ),
              onChanged: (value) => setState(() => _digits = value),
            ),
            const SizedBox(height: 8),
            SwitchListTile.adaptive(
              title: const Text('Show numbers below bars'),
              value: _showDigits,
              contentPadding: EdgeInsets.zero,
              onChanged: (value) => setState(() => _showDigits = value),
            ),
            const SizedBox(height: 8),
            if (ready != null)
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: AspectRatio(
                  aspectRatio: ready.width / ready.height,
                  child: Semantics(
                    label: 'Barcode preview: ${ready.title}',
                    child: CustomPaint(painter: _BarcodePainter(ready)),
                  ),
                ),
              )
            else
              const Text('The preview appears when the number is valid.'),
            const SizedBox(height: 8),
            const Text(
              'Use an assigned GTIN for retail. Keep the white margins and '
              'aspect ratio intact, and scan-test at the intended print size.',
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        FilledButton(
          onPressed: ready == null ? null : () => Navigator.pop(context, ready),
          child: const Text('Add barcode'),
        ),
      ],
    );
  }
}

class _BarcodePainter extends CustomPainter {
  _BarcodePainter(this.barcode);

  final StudioBarcode barcode;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = Colors.white);
    canvas.save();
    canvas.scale(size.width / barcode.width, size.height / barcode.height);
    canvas.drawPath(parseSvgPathData(barcode.inkPath), Paint()..color = Colors.black);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _BarcodePainter oldDelegate) =>
      (barcode.format, barcode.digits, barcode.showDigits) !=
      (oldDelegate.barcode.format, oldDelegate.barcode.digits, oldDelegate.barcode.showDigits);
}

