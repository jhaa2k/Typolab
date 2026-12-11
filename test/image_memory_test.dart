import 'package:flutter_test/flutter_test.dart';
import 'package:typolab/image_memory.dart';
import 'package:typolab/model.dart';
void main(){
 test('bounded previews preserve aspect and never upscale',(){
   expect(boundedImageSize(6000,4000,maxEdge:1536,maxPixels:2359296),(1536,1024));
   expect(boundedImageSize(200,100,maxEdge:1536,maxPixels:2359296),(200,100));
   final size=boundedImageSize(8000,8000,maxEdge:8192,maxPixels:20000000);
   expect(size.$1*size.$2,lessThanOrEqualTo(20000000));
 });
 test('export includes only referenced image and texture ids',(){
   final p=Project(),l=Layer('a','image','Photo',0,0)..asset='photo';l.extra['texture']='texture';p.layers.add(l);p.assets['unused']='';
   expect(referencedImages(p),{'photo','texture'});
 });
}
