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
