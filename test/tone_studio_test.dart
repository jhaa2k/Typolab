import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:typolab/tone_studio.dart';
void main(){
 test('identity table preserves every byte',(){expect(toneTable(const ToneRecipe()),List.generate(256,(i)=>i));});
 test('levels clip and gamma lifts midtones',(){
  final t=toneTable(const ToneRecipe(black:.2,white:.8,gamma:2));expect(t[0],0);expect(t[255],255);expect(t[128],greaterThan(128));
 });
 test('recipe is validated and round trips',(){
  final r=ToneRecipe.fromJson({'black':.9,'white':.1,'curve':[.8,.1,.4],'gamma':0,'band':99});
  expect(r.white,greaterThan(r.black));expect(r.curve,[.1,.4,.8]);expect(r.gamma,.2);expect(r.band,5);
  expect(ToneRecipe.fromJson(r.toJson()).toJson(),r.toJson());
 });
 test('selective HSL preserves alpha and image dimensions',(){
  final image=img.Image(width:2,height:1,numChannels:4)..setPixelRgba(0,0,255,0,0,128)..setPixelRgba(1,0,0,0,255,255);
  final out=renderTone(ToneJob(img.encodePng(image),const ToneRecipe(hue:60)));
  final decoded=img.decodePng(out.bytes)!;
  expect(decoded.width,2);expect(decoded.height,1);expect(decoded.getPixel(0,0).a,128);expect(decoded.getPixel(0,0).g,255);expect(decoded.getPixel(1,0).b,255);expect(out.histogram.reduce((a,b)=>a+b),2);
 });
}
