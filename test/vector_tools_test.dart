import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:typolab/vector_tools.dart';
import 'package:typolab/model.dart';
void main(){
  test('editable path and mask data round trip',(){
    final nodes=readNodes([[.1,.1,0,0],[.9,.1,0,0],[.9,.9,0,0],[.1,.9,0,0]]);
    final path=vectorPath(nodes,const Rect.fromLTWH(0,0,100,100),true);
    expect(path.contains(const Offset(50,50)),true);
    expect(path.contains(const Offset(2,2)),false);
    final p=Project(),l=Layer('a','shape','Path',50,50)..shape='Custom path';
    l.extra['nodes']=nodes;l.extra['maskStrokes']=[{'restore':false,'radius':.1,'feather':0,'points':[[.5,.5]]}];p.layers.add(l);
    final next=Project.decode(p.encode()).layers.single;
    expect(readNodes(next.extra['nodes']).length,4);expect(readMaskStrokes(next.extra['maskStrokes']).length,1);
    final dashed=dashPath(Path()..moveTo(0,0)..lineTo(100,0),10,10,0);
    expect(dashed.computeMetrics().length,5);
  });
  testWidgets('mask erases and restores pixels',(tester)async{
    final recorder=ui.PictureRecorder(),canvas=Canvas(recorder),rect=const Rect.fromLTWH(0,0,32,32);
    canvas.saveLayer(rect,Paint());canvas.drawRect(rect,Paint()..color=Colors.red);
    applyImageMask(canvas,rect,readMaskStrokes([{'radius':.3,'feather':0,'points':[[.5,.5]]},{'restore':true,'radius':.08,'feather':0,'points':[[.5,.5]]}]));
    canvas.restore();final picture=recorder.endRecording();
    final image=await tester.runAsync(()=>picture.toImage(32,32));picture.dispose();
    final data=await tester.runAsync(()=>image!.toByteData(format:ui.ImageByteFormat.rawRgba));
    expect(data!.getUint8((16*32+16)*4+3),255);
    expect(data.getUint8((16*32+22)*4+3),0);image!.dispose();
  });
}
