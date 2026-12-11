import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:typolab/color_lab.dart';
import 'package:typolab/model.dart';
void main(){
 test('palette ignores fully transparent pixels',(){
   final bytes=Uint8List.fromList([255,0,0,255,255,0,0,255,0,0,255,255,0,255,0,0]);
   expect(extractPalette(bytes),[0xffff0000,0xff0000ff]);
   expect(extractPalette(Uint8List(4)),isEmpty);
 });
 test('average sampling is alpha weighted and edge safe',(){
   final bytes=Uint8List.fromList([255,0,0,255,0,0,255,0]);
   expect(sampleColor(bytes,2,1,0,0,1),0x80ff0000);
   expect(sampleColor(bytes,2,1,99,0,0),0);
 });
 test('swap changes only known colors, skips locked layers and preserves assets',(){
   final p=Project()..bg=0xffff0000;
   final a=Layer('a','shape','A',50,50)..fill=0xffff0000;
   final b=Layer('b','shape','B',50,50)..fill=0xffff0000..locked=true;
   a.extra['gradientColors']=[0xffff0000,0xff0000ff];
   a.extra['number']=0xffff0000;
   p.layers=[a,b];p.assets['photo']='unchanged';
   final snapshot=p.snapshot();
   expect(editableColorCounts(p)[0xffff0000],3);
   expect(p.snapshot(),snapshot);
   expect(replaceEditableColors(p,0xffff0000,0xff00ff00),3);
   expect(a.fill,0xff00ff00);expect(b.fill,0xffff0000);
   expect(a.extra['number'],0xffff0000);expect(p.assets['photo'],'unchanged');
 });
}
