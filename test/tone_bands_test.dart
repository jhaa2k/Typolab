import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:typolab/tone_studio.dart';
void main(){
 test('legacy single-band settings migrate',(){
   final legacy=ToneRecipe.fromJson({'band':4,'hue':-30,'saturation':.2});
   expect(legacy.effectiveBands[4].hue,-30);
   expect(legacy.effectiveBands[4].saturation,.2);
   expect(legacy.effectiveBands[0].active,false);
   expect(ToneRecipe.fromJson(legacy.toJson()).effectiveBands[4].hue,-30);
 });
 test('two HSL bands act together and preserve alpha',(){
   final image=img.Image(width:2,height:1,numChannels:4)..setPixelRgba(0,0,255,0,0,128)..setPixelRgba(1,0,0,0,255,200);
   final bands=List.generate(6,(_)=>const ToneBand());
   bands[0]=const ToneBand(hue:60);bands[4]=const ToneBand(hue:-60);
   final recipe=ToneRecipe.fromJson(ToneRecipe(bands:bands).toJson());
   final result=img.decodePng(renderTone(ToneJob(img.encodePng(image),recipe)).bytes)!;
   expect(result.getPixel(0,0).g,255);expect(result.getPixel(0,0).a,128);
   expect(result.getPixel(1,0).g,255);expect(result.getPixel(1,0).b,255);expect(result.getPixel(1,0).a,200);
 });
 test('malformed HSL ranges use safe defaults',(){
   final r=ToneRecipe.fromJson({'bands':[{'hue':999},{'saturation':-9},{'lightness':'bad'},null,{},{}]});
   expect(r.effectiveBands[0].hue,90);expect(r.effectiveBands[1].saturation,-1);expect(r.effectiveBands[2].lightness,0);
 });
}
