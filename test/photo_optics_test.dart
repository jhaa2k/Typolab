import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:typolab/photo_optics.dart';
import 'package:typolab/tone_studio.dart';
void main(){
 test('neutral sampler preserves pixel and alpha; radial center stays anchored',(){
   final source=img.Image(width:5,height:5,numChannels:4)..setPixelRgba(2,2,100,150,200,128);
   final a=OpticalSampler(source,const PhotoOptics()).sample(2,2);
   expect(a.$1,closeTo(100/255,1e-6));expect(a.$4,closeTo(128/255,1e-6));
   for(final mode in ['Spin','Zoom']){
     final b=OpticalSampler(source,PhotoOptics(mode:mode,blur:1,distortion:.4,aberration:.03)).sample(2,2);
     expect(b.$1,closeTo(a.$1,1e-6));expect(b.$4,closeTo(a.$4,1e-6));
   }
 });
 test('optics preserves dimensions and transparent edge policy',(){
   final source=img.Image(width:5,height:5,numChannels:4);
   for(final p in source){p.setRgba(255,0,0,255);}
   final result=renderTone(ToneJob(img.encodePng(source),const ToneRecipe(optics:PhotoOptics(distortion:.6,transparent:true))));
   final image=img.decodePng(result.bytes)!;
   expect(image.width,5);expect(image.height,5);expect(image.getPixel(0,0).a,0);expect(image.getPixel(2,2).a,255);
 });
 test('strong Zoom blur produces a continuous trail rather than five ghost copies',(){
   final source=img.Image(width:620,height:64,numChannels:4);
   for(var y=0;y<source.height;y++){
     source.setPixelRgba(400,y,255,100,20,255);
     source.setPixelRgba(401,y,255,100,20,255);
   }
   final sample=OpticalSampler(source,const PhotoOptics(blur:1,centerX:0));
   for(var x=340;x<=480;x++){
     final p=sample.sample(x,32);
     expect(p.$4,greaterThan(.0001),reason:'gap at x=$x');
     expect(p.$1,closeTo(1,.02));
     expect(p.$2,closeTo(100/255,.08));
   }
 });
 test('strong Spin blur makes a continuous arc without losing its focal center',(){
   final source=img.Image(width:420,height:420,numChannels:4);
   for(var x=300;x<390;x++){
     for(var y=208;y<212;y++){source.setPixelRgba(x,y,20,220,255,255);}
   }
   source.setPixelRgba(210,210,120,50,230,255);
   final sample=OpticalSampler(source,const PhotoOptics(blur:1,mode:'Spin',centerX:210/419,centerY:210/419));
   for(var y=179;y<=241;y++){
     final p=sample.sample(351,y);
     expect(p.$4,greaterThan(.001),reason:'gap at y=$y');
     expect(p.$3,closeTo(1,.02));
   }
   final center=sample.sample(210,210);
   expect(center.$1,closeTo(120/255,1e-6));
   expect(center.$4,closeTo(1,1e-6));
 });
 test('color balance and split toning are neutral by default and persist',(){
   final neutral=BalanceTransform(const PhotoBalance()).apply(.2,.4,.6);
   expect(neutral.$1,closeTo(.2,1e-6));expect(neutral.$2,closeTo(.4,1e-6));expect(neutral.$3,closeTo(.6,1e-6));
   final balance=PhotoBalance(channels:[1,0,0,0,0,0,0,0,0],shadowStrength:.5);
   final r=ToneRecipe.fromJson(ToneRecipe(balance:balance,optics:const PhotoOptics(blur:.7,mode:'Spin')).toJson());
   expect(r.balance.channels.first,1);expect(r.optics.blur,.7);expect(r.optics.mode,'Spin');
   final grade=BalanceTransform(r.balance).apply(.25,.25,.25);
   expect(grade.$1,isNot(closeTo(.25,.001)));
 });
}
