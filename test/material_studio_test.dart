import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:typolab/model.dart';
import 'package:typolab/material_studio.dart';
import 'package:typolab/document_svg.dart';
void main(){
 TestWidgetsFlutterBinding.ensureInitialized();
 test('all materials have finite ordered stops and persist independently',(){
   final p=Project(),l=Layer('a','shape','Square',50,50)..fill=0xff123456;
   l.extra.addAll({'materialType':'Gold','materialPosition':.3,'materialWidth':.28});
   for(final name in materialNames.skip(1)){
     l.extra['materialType']=name;
     final stops=materialStops(l);
     expect(stops.first,0);expect(stops.last,1);expect(stops,(List<double>.of(stops)..sort()));expect(materialColors(l),hasLength(stops.length));
   }
   l.extra['materialType']='Gold';p.layers=[l];final q=Project()..restore(p.snapshot());
   expect(hasMaterial(q.layers.single),true);expect(q.layers.single.fill,0xff123456);
   expect(vectorDocumentIssue(q,transparent:true),contains('material'));
 });
 test('material clips to silhouette and preserves transparent surroundings',()async{
   final l=Layer('a','shape','Square',32,32);l.extra.addAll({'materialType':'Chrome','materialBevel':0});
   const face=Rect.fromLTWH(16,16,32,32);
   final recorder=ui.PictureRecorder(),c=Canvas(recorder);
   drawMaterial(c,l,face,face.inflate(8),(paint,shift)=>c.drawRect(face.shift(shift),paint));
   final picture=recorder.endRecording(),image=await picture.toImage(64,64),data=(await image.toByteData())!;
   expect(data.getUint8((2*64+2)*4+3),0);expect(data.getUint8((32*64+32)*4+3),255);
   expect(data.getUint8((18*64+32)*4),isNot(data.getUint8((32*64+32)*4)));
   image.dispose();picture.dispose();
 });
}
