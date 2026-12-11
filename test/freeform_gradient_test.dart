import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:typolab/freeform_gradient.dart';
import 'package:typolab/model.dart';
void main(){
 test('gradient points persist and interpolate endpoints',(){
   final points=[const GradientPoint(Offset(0,0),Color(0xffff0000)),const GradientPoint(Offset(1,0),Color(0xff0000ff))];
   expect(freeformColor(points,Offset.zero,2).value,Color(0xffff0000).value);
   final center=freeformColor(points,const Offset(.5,0),2);
   expect(center.red,closeTo(128,1));expect(center.blue,closeTo(128,1));
   final p=Project(),l=Layer('a','shape','Gradient',50,50)..gradient=true;
   l.extra['freeformPoints']=points.map((n)=>n.toJson()).toList();p.layers=[l];
   final loaded=readGradientPoints(Project.decode(p.encode()).layers.single.extra['freeformPoints']);
   expect(loaded.length,2);expect(loaded.last.position,const Offset(1,0));
 });
 test('malformed points fall back and alpha stays bounded',(){
   expect(readGradientPoints([{'x':double.nan,'y':0,'color':0}]).length,4);
   final c=freeformColor([const GradientPoint(Offset.zero,Colors.transparent),const GradientPoint(Offset(1,0),Colors.white)],const Offset(.5,0),2);
   expect(c.alpha,closeTo(128,1));expect(c.red,255);
 });
}
