import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:typolab/studio_color_picker.dart';
void main(){
 test('hex accepts RGB and ARGB but rejects malformed strings',(){
   expect(parseStudioHex('#FF0000')?.value,0xffff0000);
   expect(parseStudioHex('8000FF00')?.value,0x8000ff00);
   expect(parseStudioHex('12345'),isNull);
   expect(parseStudioHex('XX0000'),isNull);
 });
 test('hue follows clockwise wheel coordinates',(){
   expect(hueAt(const Offset(1,0),Offset.zero),0);
   expect(hueAt(const Offset(0,1),Offset.zero),90);
   expect(hueAt(const Offset(-1,0),Offset.zero),180);
 });
}
