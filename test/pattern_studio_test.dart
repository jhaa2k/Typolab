import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:typolab/model.dart';
import 'package:typolab/pattern_studio.dart';
import 'package:typolab/document_svg.dart';
void main(){
 test('harmonies are deterministic and distinct for saturated colors',(){
  const red=Color(0xffff0000);
  expect(harmonyColors(red,'Complementary'),[0xffff0000,0xff00ffff]);
  expect(harmonyColors(red,'Triadic').toSet().length,3);
  expect(harmonyColors(red,'Tetradic').toSet().length,4);
 });
 test('procedural pattern persists and vector SVG refuses unsupported overlay',(){
  final p=Project(),l=Layer('a','shape','Shape',50,50);
  l.extra['fillPattern']='Dots';l.extra['fillPatternOpacity']=.8;p.layers=[l];
  final restored=Project()..restore(p.snapshot());
  expect(hasFillPattern(restored.layers.single),true);
  expect(vectorDocumentIssue(restored,transparent:false),contains('pattern'));
 });
}
