import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:typolab/model.dart';
import 'package:typolab/optical_effects.dart';
import 'package:typolab/renderer.dart';
void main(){
  test('duotone maps black and white to chosen colors',(){
    final p=Project();expect(duotoneMatrix(p),isNull);
    p.extra.addAll({'duotoneAmount':1,'duotoneDark':0xff112233,'duotoneLight':0xffabcdef});
    final m=duotoneMatrix(p)!;
    expect(m.length,20);expect(m[4],17);expect(m[9],34);expect(m[14],51);
    expect(m[0]*255+m[1]*255+m[2]*255+m[4],closeTo(171,.01));
    expect(bloomThresholdMatrix(.65).length,20);expect(channelMatrix(0)[0],1);
  });
  testWidgets('RGB split moves red and blue channels in opaque render',(tester)async{
    final p=Project()..width=64..height=64..bg=0xff000000;
    final l=Layer('a','shape','White',32,32)..w=12..h=20..fill=0xffffffff;
    p.layers=[l];p.extra.addAll({'rgbDistance':8,'rgbStrength':1});
    final image=await tester.runAsync(()=>StudioRenderer(p,{}).renderImage(64,64,false));
    final data=await tester.runAsync(()=>image!.toByteData(format:ui.ImageByteFormat.rawRgba));
    int channel(int x,int y,int c)=>data!.getUint8((y*64+x)*4+c);
    expect(channel(20,32,0),greaterThan(150));expect(channel(20,32,2),lessThan(30));
    expect(channel(44,32,2),greaterThan(150));expect(channel(44,32,0),lessThan(30));image!.dispose();
  });
}
