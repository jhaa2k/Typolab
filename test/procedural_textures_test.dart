import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:typolab/model.dart';
import 'package:typolab/procedural_textures.dart';
import 'package:typolab/document_svg.dart';
void main(){
 TestWidgetsFlutterBinding.ensureInitialized();
 test('all textures are periodic and bounded',(){
   for(final name in textureNames){
     final field=TextureField(TextureRecipe(kind:name,seed:93,detail:.9));
     for(final x in [.0,.13,.5,.91,1.0]){
       expect(field.sample(0,x),closeTo(field.sample(1,x),1e-9));
       expect(field.sample(x,0),closeTo(field.sample(x,1),1e-9));
       expect(field.sample(x,.4),inInclusiveRange(0,1));
     }
   }
 });
 test('texture recipe and background metadata persist',(){
   final p=Project()..extra.addAll({'bgTextureType':'Marble','bgTextureSeed':42,'bgTextureColor2':0xff123456});
   final q=Project()..restore(p.snapshot()),recipe=TextureRecipe.fromLayer(backgroundTextureLayer(q));
   expect(recipe.kind,'Marble');expect(recipe.seed,42);expect(recipe.second,0xff123456);
   expect(vectorDocumentIssue(q,transparent:false),contains('texture'));
 });
 test('tile rendering produces opaque colored pixels when requested',()async{
   final rec=ui.PictureRecorder(),c=Canvas(rec);
   drawTextureTile(c,const Rect.fromLTWH(0,0,64,64),const TextureRecipe(kind:'Marble',opacity:1));
   final picture=rec.endRecording(),image=await picture.toImage(64,64),bytes=(await image.toByteData())!;
   expect(bytes.getUint8((32*64+32)*4+3),greaterThan(250));
   image.dispose();picture.dispose();
 });
}
