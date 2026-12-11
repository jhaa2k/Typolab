import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:typolab/vector_tools.dart';
import 'package:typolab/model.dart';
import 'package:typolab/renderer.dart';
import 'package:typolab/document_svg.dart';
Future<List<int>> maskPixels({bool inverted=false,double strength=1})async{
  final recorder=ui.PictureRecorder(),canvas=Canvas(recorder),b=const Rect.fromLTWH(0,0,32,32);
  canvas.saveLayer(b,Paint());canvas.drawRect(b,Paint()..color=Colors.red);
  applyImageMask(canvas,b,[{'points':[[.5,.5]],'radius':.25,'feather':0.0,'restore':false}],inverted:inverted,strength:strength);
  canvas.restore();
  final picture=recorder.endRecording(),image=await picture.toImage(32,32),data=(await image.toByteData())!;
  final result=[data.getUint8((16*32+16)*4+3),data.getUint8((1*32+1)*4+3)];image.dispose();picture.dispose();return result;
}
void main(){
 TestWidgetsFlutterBinding.ensureInitialized();
 test('mask inversion and strength mix alpha correctly',()async{
  expect(await maskPixels(),[0,255]);expect(await maskPixels(inverted:true),[255,0]);
  final partial=await maskPixels(strength:.5);expect(partial[0],closeTo(128,2));expect(partial[1],closeTo(255,2));
 });
 test('fill opacity does not fade the outline',()async{
  final p=Project(),l=Layer('a','shape','Square',32,32)..shape='Rectangle'..w=32..h=32..radius=0..stroke=4..fill=0xffff0000..strokeColor=0xff00ff00;
  l.extra['fillOpacity']=0.0;
  final recorder=ui.PictureRecorder(),canvas=Canvas(recorder);
  StudioRenderer(p,{}).layer(canvas,l);
  final picture=recorder.endRecording(),image=await picture.toImage(64,64),data=(await image.toByteData())!;
  expect(data.getUint8((32*64+32)*4+3),0);
  expect(data.getUint8((32*64+16)*4+3),greaterThan(240));
  image.dispose();picture.dispose();
 });
 test('effects persist and unsupported vector export is explicit',(){
  final p=Project(),l=Layer('a','shape','Shape',50,50)..stroke=4;
  l.extra.addAll({'fillOpacity':.4,'strokeGradient':true,'longShadowLength':40});
  p.layers=[l];final restored=Project()..restore(p.snapshot());
  expect(restored.layers.single.number('fillOpacity',1),.4);
  expect(restored.layers.single.flag('strokeGradient'),true);
  expect(vectorDocumentIssue(restored,transparent:true),isNotNull);
  expect(StudioRenderer(restored,{}).outlinePaint(restored.layers.single,const Rect.fromLTWH(0,0,100,100)).shader,isNotNull);
 });
}
