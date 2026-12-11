import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:typolab/cube_lut.dart';
import 'package:typolab/tone_studio.dart';
const identity='LUT_3D_SIZE 2\n0 0 0\n1 0 0\n0 1 0\n1 1 0\n0 0 1\n1 0 1\n0 1 1\n1 1 1';
void main(){
 test('cube red-fastest indexing and trilinear identity',(){
   final lut=parseCube(identity),v=lut.sample(.23,.61,.78);
   expect(v.$1,closeTo(.23,1e-6));expect(v.$2,closeTo(.61,1e-6));expect(v.$3,closeTo(.78,1e-6));
 });
 test('domain mapping and malformed file rejection',(){
   final lut=parseCube('DOMAIN_MIN -1 -1 -1\nDOMAIN_MAX 1 1 1\n$identity');
   expect(lut.sample(0,0,0),(.5,.5,.5));
   for(final input in ['LUT_3D_SIZE 34','LUT_3D_SIZE 2\n0 0 0','LUT_1D_SIZE 2','$identity\n0 0 0','DOMAIN_MAX 0 0 0\n$identity','LUT_3D_SIZE 2\nNaN 0 0']){
     expect(()=>parseCube(input),throwsFormatException);
   }
 });
 test('channel curves and LUT roundtrip, alpha unchanged',(){
   final source=img.Image(width:1,height:1,numChannels:4)..setPixelRgba(0,0,128,128,128,93);
   final recipe=ToneRecipe(redCurve:[.1,.25,.8],lutData:identity,lutName:'identity.cube',lutIntensity:.5);
   final restored=ToneRecipe.fromJson(recipe.toJson());
   final out=img.decodePng(renderTone(ToneJob(img.encodePng(source),restored)).bytes)!.getPixel(0,0);
   expect(out.r,lessThan(out.g));expect(out.g,128);expect(out.b,128);expect(out.a,93);expect(restored.lutData,identity);
 });
}
