import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:typolab/photo_retouch.dart';
import 'package:typolab/tone_studio.dart';
void main(){
 test('clone copies source color and preserves original and target alpha',(){
   final src=img.Image(width:20,height:20,numChannels:4);
   for(final p in src){p.setRgba(p.x<10?255:0,0,p.x<10?0:255,200);}
   final result=renderRetouch(src,[const RetouchDab(x:.75,y:.5,sx:.25,sy:.5,radius:.05,softness:0)]);
   expect(result.getPixel(14,10).r,200);expect(result.getPixel(14,10).a,200);expect(src.getPixel(14,10).b,255);
 });
 test('detail smoothing reduces isolated bright pixel and keeps alpha',(){
   final src=img.Image(width:5,height:5,numChannels:4);
   for(final p in src){p.setRgba(40,40,40,255);}
   src.setPixelRgba(2,2,200,200,200,128);
   final result=renderDetail(src,const PhotoDetail(denoise:1,edge:0));
   expect(result.getPixel(2,2).r,lessThan(200));expect(result.getPixel(2,2).a,128);
   expect(src.getPixel(2,2).r,200);
 });
 test('retouch and detail parameters survive recipe round trip',(){
   final r=ToneRecipe.fromJson(const ToneRecipe(detail:PhotoDetail(sharp:1.4),retouch:[RetouchDab(x:.8,y:.4,sx:.3,sy:.4,heal:true,stroke:2)]).toJson());
   expect(r.detail.sharp,1.4);expect(r.retouch.single.heal,true);expect(r.retouch.single.stroke,2);
   expect(readRetouchDabs([{'x':-2,'y':0,'sx':0,'sy':0}]),isEmpty);
 });
}
