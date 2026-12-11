import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:typolab/studio_effects.dart';
void main(){
  test('mesh corners and center interpolate',(){
    final colors=[Colors.black,Colors.red,Colors.green,Colors.blue];
    expect(meshColor(colors,0,0).value,colors.first.value);expect(meshColor(colors,1,1).value,colors.last.value);
    expect(meshColor(colors,.5,.5),isNot(colors.first));
  });
  test('photo processing preserves size and alpha',(){
    final source=img.Image(width:5,height:5,numChannels:4);
    for(var y=0;y<5;y++){for(var x=0;x<5;x++){source.setPixelRgba(x,y,50+x*30,70+y*25,100,x==0?0:255);}}
    final encoded=base64Encode(img.encodePng(source));
    for(final op in ['levels','sharpen','pixelate','posterize']){
      final out=img.decodePng(processPhoto(PhotoRequest(encoded,op,op=='pixelate'?3:op=='posterize'?4:.5)))!;
      expect(out.width,5);expect(out.height,5);expect(out.getPixel(0,0).a,0);expect(out.getPixel(2,2).a,255);
    }
  });
}
