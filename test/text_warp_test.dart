import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:typolab/model.dart';
import 'package:typolab/text_warp.dart';
import 'package:typolab/renderer.dart';
void main(){
 TestWidgetsFlutterBinding.ensureInitialized();
 final glyphs=['A','B','C','D','E'],sizes=List.filled(5,const Size(20,40));
 Layer layer(String mode)=>Layer('a','text','Warp',100,100)..text='ABCDE'..extra.addAll({'warpStyle':mode,'warpStrength':1.0});
 test('warp styles produce finite positive transforms with bounded geometry',(){
   for(final style in warpStyles.skip(1)){
     for(final strength in [-1.0,0.0,1.0]){
       final l=layer(style);l.extra['warpStrength']=strength;
       final layout=layoutWarp(l,glyphs,sizes);
       expect(layout.placements.length,5);expect(layout.bounds.isFinite,true);
       for(final item in layout.placements){expect(item.scaleX,greaterThan(0));expect(item.scaleY,greaterThan(0));expect(item.angle.isFinite,true);}
       if(strength==0){expect(layout.bounds,const Rect.fromLTWH(-50,-20,100,40));}
     }
   }
 });
 test('bulge enlarges center, squeeze shrinks center and fisheye stays ordered',(){
   final b=layoutWarp(layer('Bulge'),glyphs,sizes),s=layoutWarp(layer('Squeeze'),glyphs,sizes),f=layoutWarp(layer('Fisheye'),glyphs,sizes);
   expect(b.placements[2].scaleY,greaterThan(b.placements.first.scaleY));
   expect(s.placements[2].scaleY,lessThan(s.placements.first.scaleY));
   final x=f.placements.map((p)=>p.position.dx).toList();expect(x,List<double>.of(x)..sort());
 });
 test('warp persists, path takes precedence and unsupported text falls back',(){
   final p=Project(),l=layer('Flag');p.layers=[l];final restored=Project()..restore(p.snapshot());
   final t=restored.layers.single;expect(usesTextWarp(t),true);expect(StudioRenderer(restored,{}).bounds(t).isFinite,true);
   t.extra['textPathEnabled']=true;expect(usesTextWarp(t),false);
   t.extra['textPathEnabled']=false;t.text='नमस्ते';expect(usesTextWarp(t),false);
   t.text='A\nB';expect(usesTextWarp(t),false);
 });
}
