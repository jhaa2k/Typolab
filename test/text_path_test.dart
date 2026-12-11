import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:typolab/model.dart';
import 'package:typolab/text_path.dart';
import 'package:typolab/renderer.dart';
void main(){
 TestWidgetsFlutterBinding.ensureInitialized();
 test('path layout fits, reverses and respects normal offset',(){
   final path=Path()..moveTo(0,0)..lineTo(100,0);
   final a=layoutTextPath(path,[20,20],alignment:'Center',normal:10);
   expect(a.first.position.dx,closeTo(40,.01));expect(a.first.position.dy,closeTo(10,.01));
   final b=layoutTextPath(path,[100,100],reverse:true);
   expect(b.first.scale,.5);expect(b.first.position.dx,closeTo(75,.01));expect(b.last.position.dx,closeTo(25,.01));
   expect(layoutTextPath(path,[20],alignment:'Start',rotate:false).first.angle,0);
 });
 test('path settings persist and complex text falls back',(){
   final p=Project(),l=Layer('a','text','Path',100,100)..text='HELLO';
   l.extra.addAll({'textPathEnabled':true,'textPathNodes':defaultTextPath(),'textPathWidth':700});
   p.layers=[l];final restored=Project()..restore(p.snapshot());
   final t=restored.layers.single;expect(usesCustomTextPath(t),true);
   expect(customTextPath(t).getBounds().width,greaterThan(500));
   expect(StudioRenderer(restored,{}).bounds(t).width,greaterThan(500));
   t.text='नमस्ते';expect(usesCustomTextPath(t),false);
   t.text='A\nB';expect(usesCustomTextPath(t),false);
   t.text='A';t.extra['textPathNodes']=[[.5,.5,0,0],[.5,.5,0,0]];expect(usesCustomTextPath(t),false);
 });
}
