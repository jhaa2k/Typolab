import 'package:flutter_test/flutter_test.dart';
import 'package:typolab/studio_property_search.dart';
import 'package:typolab/studio_qr.dart';

void main() {
  test('finds properties by familiar control names with mixed case', () {
    expect(matchesStudioProperty('Transform', ' HEIGHT  ratio '), isTrue);
    expect(matchesStudioProperty('Erase & restore', 'feather mask'), isTrue);
    expect(matchesStudioProperty('QR properties', 'quiet zone'), isTrue);
    expect(matchesStudioProperty('Typography', 'photo mask'), isFalse);
  });

  test('QR recovery is selectable and invalid stored names fall back', () {
    const content = 'https://example.com/editable-qr-studio';
    final low = studioQrImage(content, 'Low');
    final high = studioQrImage(content, 'High');
    expect(high.moduleCount, greaterThan(low.moduleCount));
    expect(studioQrImage(content, 'bad').moduleCount,
        studioQrImage(content, 'Medium').moduleCount);
  });
}
