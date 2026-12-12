import 'package:flutter_test/flutter_test.dart';
import 'package:typolab/studio_section_icons.dart';

void main() {
  test('each section has its own Material glyph code point', () {
    final symbols=studioSectionIcons.values.map((icon)=>icon.codePoint);
    expect(studioSectionIcons.length,greaterThanOrEqualTo(90));
    expect(symbols.toSet(),hasLength(studioSectionIcons.length));
  });
}
