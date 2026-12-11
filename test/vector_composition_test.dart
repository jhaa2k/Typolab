import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:typolab/vector_tools.dart';
import 'package:typolab/model.dart';
void main(){
  test('boolean contour holes survive project persistence',(){
    final outer=Path()..addRect(const Rect.fromLTWH(0,0,100,100));
    final inner=Path()..addOval(const Rect.fromLTWH(25,25,50,50));
    final cut=Path.combine(PathOperation.difference,outer,inner),b=cut.getBounds();
    final contours=sampleContours(cut,b);
    final p=Project(),l=Layer('b','shape','Boolean',50,50)..shape='Boolean path';
    l.extra.addAll({'contours':contours,'evenOdd':cut.fillType==PathFillType.evenOdd});p.layers.add(l);
    final saved=Project.decode(p.encode()).layers.single;
    final restored=contourPath(saved.extra['contours'],b,evenOdd:saved.flag('evenOdd'));
    expect(restored.contains(const Offset(5,5)),true);expect(restored.contains(const Offset(50,50)),false);
    expect(svgPathData(restored),contains('Z'));
  });
  test('legacy nodes migrate to independent tangents',(){
    final n=readNodes([[.5,.5,.2,-.1]]);
    expect(n.single.length,6);expect(n.single[4],-.2);expect(n.single[5],.1);
    final independent=readNodes([[.1,.2,.3,.4,-.1,-.2]]);
    expect(independent.single[4],-.1);
  });
}
