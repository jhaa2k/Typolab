import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:typolab/model.dart';
import 'package:typolab/perspective.dart';
import 'package:typolab/renderer.dart';
void main(){
 test('homography maps all corners and inverse restores coordinates',(){
   final q=readQuad([[.12,.02],[.88,.02],[1,1],[0,1]]);
   final b=const Rect.fromLTWH(-100,-80,200,160);
   final m=perspectiveMatrix(b,q)!;
   final corners=[b.topLeft,b.topRight,b.bottomRight,b.bottomLeft];
   for(var i=0;i<4;i++){
     final pt=MatrixUtils.transformPoint(m,corners[i]);
     expect(pt.dx,closeTo(b.left+q[i].dx*b.width,.001));
     expect(pt.dy,closeTo(b.top+q[i].dy*b.height,.001));
   }
   final point=const Offset(12,15),inverse=Matrix4.tryInvert(planarMatrix(m))!;
   final back=MatrixUtils.transformPoint(inverse,MatrixUtils.transformPoint(m,point));
   expect((back-point).distance,lessThan(.001));
 });
 test('crossed corners are rejected and warp persists',(){
   expect(isIdentityQuad(readQuad([[0,0],[1,1],[1,0],[0,1]])),true);
   final p=Project(),l=Layer('a','shape','Perspective',100,100)..w=80..h=80;
   l.extra['perspectiveQuad']=[[.12,.02],[.88,.02],[1,1],[0,1]];p.layers=[l];
   final loaded=Project.decode(p.encode()),layer=loaded.layers.single;
   expect(hasPerspective(layer),true);
   final engine=StudioRenderer(loaded,{});
   final inside=MatrixUtils.transformPoint(engine.matrix(layer),const Offset(0,0));
   expect(engine.hit(inside)?.id,'a');
 });
}
