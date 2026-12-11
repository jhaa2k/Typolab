import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:typolab/model.dart';
import 'package:typolab/renderer.dart';
import 'package:typolab/text_frames.dart';
void main(){
 TestWidgetsFlutterBinding.ensureInitialized();
 Layer layer(String mode,String text)=>Layer('a','text','Frame',200,200)..text=text..font='sans-serif'..size=24..w=300..extra['textFrameMode']=mode;
 test('columns cover every shaped line without dropping content',(){
   final l=layer('Columns',List.generate(30,(i)=>'Line number $i').join('\n'));
   l.extra['frameColumns']=3;
   final renderer=StudioRenderer(Project(),{});
   final layout=renderer.frameLayout(l);
   expect(layout.parts.length,3);expect(layout.bounds.isFinite,true);
   expect(layout.parts.every((p)=>p.text==l.text),true);
   expect(layout.parts[0].clip!.top,0);
   expect(layout.parts[0].clip!.bottom,closeTo(layout.parts[1].clip!.top,.001));
   expect(layout.parts[1].clip!.bottom,closeTo(layout.parts[2].clip!.top,.001));
   final rtl=layer('Columns',l.text);rtl.extra['frameColumns']=3;rtl.extra['textDirection']='RTL';
   final other=StudioRenderer(Project(),{}).frameLayout(rtl);
   expect(other.parts.first.origin.dx,greaterThan(other.parts.last.origin.dx));
 });
 test('vertical stack, sideways and initial cap preserve source text',(){
   final p=Project(),l=layer('Vertical stack','ABCD');p.layers=[l];
   final layout=StudioRenderer(p,{}).frameLayout(l);
   expect(layout.parts.single.text,'A\nB\nC\nD');expect(l.text,'ABCD');
   l.extra['textFrameMode']='Initial cap';
   final cap=StudioRenderer(p,{}).frameLayout(l);
   expect(cap.parts.first.text,'A');expect(cap.parts.last.text,'BCD');
   l.extra['textFrameMode']='Sideways';l.extra['textDirection']='RTL';l.text='مرحبا';
   expect(StudioRenderer(p,{}).frameLayout(l).parts.single.text,l.text);
   final restored=Project()..restore(p.snapshot());expect(usesTextFrame(restored.layers.single),true);
   expect(restored.layers.single.option('textDirection','LTR'),'RTL');
   l.extra['textFrameMode']='Vertical stack';expect(usesTextFrame(l),false);
 });
}
