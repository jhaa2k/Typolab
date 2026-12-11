import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:typolab/svg_import.dart';
import 'package:typolab/rich_type.dart';
import 'package:typolab/model.dart';
void main(){
 test('SVG solid geometry and transforms',(){
   final items=parseEditableSvg('<svg xmlns="http://www.w3.org/2000/svg"><g transform="translate(20 10)" fill="#ff0000"><rect width="80" height="40"/><circle cx="100" cy="25" r="10"/></g></svg>');
   expect(items.length,2);expect(items.first.bounds.left,20);expect(items.first.fill,0xffff0000);
   final path=importedSvgPath(items.first.extra,const Rect.fromLTWH(0,0,80,40));expect(path.contains(const Offset(20,20)),true);
   expect(()=>parseEditableSvg('<svg><text>Hello</text></svg>'),throwsFormatException);
 });
 test('inline ranges split and persist',(){
   final a=applyRichRange('hello world',[],0,5,{'weight':8});
   final b=applyRichRange('hello world',a,3,8,{'color':0xffff0000});
   expect(b.length,3);expect(b[1]['weight'],8);expect(b[2]['color'],0xffff0000);
   final p=Project(),l=Layer('x','text','Rich',0,0)..text='hello world';
   l.extra.addAll({'richSource':l.text,'richRuns':b});p.layers.add(l);
   expect(richRuns(Project.decode(p.encode()).layers.single).length,3);
 });
}
