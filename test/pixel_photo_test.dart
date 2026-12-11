import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:typolab/pixel_photo.dart';

img.Image runPhoto(img.Image image, PixelPhotoRecipe recipe) =>
  img.decodePng(renderPixelPhoto(PixelPhotoJob(img.encodePng(image),recipe)))!;

void main() {
  test('edge-connected key does not remove a matching interior island', () {
    final i=img.Image(width:5,height:5,numChannels:4);
    for(final p in i) {
      final edge=p.x==0||p.y==0||p.x==4||p.y==4;
      final green=edge||(p.x==2&&p.y==2);
      p.setRgba(green?0:255,green?255:0,0,255);
    }
    final connected=runPhoto(i,const PixelPhotoRecipe(keyMode:PixelKeyMode.connected));
    final all=runPhoto(i,const PixelPhotoRecipe(keyMode:PixelKeyMode.all));
    expect(connected.getPixel(0,0).a,0);
    expect(connected.getPixel(2,2).a,255);
    expect(all.getPixel(2,2).a,0);
    expect(all.getPixel(1,1).a,255);
    expect(i.getPixel(0,0).a,255);
  });

  test('sample seed may select an enclosed region; invert preserves source alpha', () {
    final i=img.Image(width:3,height:3,numChannels:4);
    for(final p in i) {
      final center=p.x==1&&p.y==1;
      p.setRgba(center?0:255,center?255:0,0,center?120:255);
    }
    final result=runPhoto(i,const PixelPhotoRecipe(
        keyMode:PixelKeyMode.connected,sampleX:.5,sampleY:.5,invertKey:true));
    expect(result.getPixel(0,0).a,0);
    expect(result.getPixel(1,1).a,120);
  });

  test('feather interpolates alpha, matte blends, and trim runs before matte', () {
    final i=img.Image(width:3,height:1,numChannels:4);
    i.setPixelRgba(0,0,0,255,0,255);
    i.setPixelRgba(1,0,0,210,0,255);
    i.setPixelRgba(2,0,255,0,0,255);
    final result=runPhoto(i,const PixelPhotoRecipe(keyMode:PixelKeyMode.all,tolerance:12,feather:35,spill:0,
        trim:true,matte:0xff0000ff,matteOpacity:1));
    expect(result.width,2);
    final feather=result.getPixel(0,0);
    expect(feather.a,255);
    expect(feather.g,greaterThan(0));
    expect(feather.b,greaterThan(0));
    expect(result.getPixel(1,0).r,255);
  });

  test('aspect framing selects different source columns', () {
    final i=img.Image(width:6,height:2,numChannels:4);
    for(final p in i) {p.setRgba(p.x*40,0,0,255);}
    final left=runPhoto(i,const PixelPhotoRecipe(cropRatio:1,cropX:0));
    final right=runPhoto(i,const PixelPhotoRecipe(cropRatio:1,cropX:1));
    expect(left.width,2);
    expect(right.height,2);
    expect(left.getPixel(0,0).r,0);
    expect(right.getPixel(0,0).r,160);
  });

  test('negative, ink, and alpha conversion do not conflate RGB with opacity', (){
    final i=img.Image(width:1,height:1,numChannels:4)..setPixelRgba(0,0,20,75,125,90);
    final neg=runPhoto(i,const PixelPhotoRecipe(tone:PixelTone.negative)).getPixel(0,0);
    final ink=runPhoto(i,const PixelPhotoRecipe(tone:PixelTone.ink)).getPixel(0,0);
    final stencil=runPhoto(i,const PixelPhotoRecipe(tone:PixelTone.alphaStencil)).getPixel(0,0);
    expect([neg.r,neg.g,neg.b,neg.a],[235,180,130,90]);
    expect([ink.r,ink.a],[0,90]);
    expect([stencil.r,stencil.a],[90,255]);
    expect(runPhoto(i,const PixelPhotoRecipe(tone:PixelTone.lumaMask)).getPixel(0,0).a,lessThan(90));
  });

  test('invalid input is rejected', (){
    expect(()=>renderPixelPhoto(PixelPhotoJob(Uint8List(5),const PixelPhotoRecipe())),throwsFormatException);
  });
}
