import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:typolab/creative_tools.dart';
import 'package:typolab/model.dart';

void main(){
  test('edge-connected background cutout preserves enclosed matching pixels',(){
    final source=img.Image(width:5,height:5,numChannels:4);
    for(var y=0;y<5;y++){for(var x=0;x<5;x++){final ring=x>=1&&x<=3&&y>=1&&y<=3&&!(x==2&&y==2);source.setPixelRgba(x,y,ring?0:255,ring?0:255,ring?0:255,255);}}
    final bytes=removeBackgroundColor(CutoutRequest(base64Encode(img.encodePng(source)),0xffffffff,10,0,true,false));
    final out=img.decodePng(bytes)!;
    expect(out.getPixel(0,0).a,0);
    expect(out.getPixel(1,1).a,255);
    expect(out.getPixel(2,2).a,255);
  });
  test('filter intensity and styles are serializable',(){
    expect(photoMatrix('Cinema',0),isNull);
    expect(photoMatrix('Cinema',.5)!.length,20);
    final p=Project(),l=Layer('1','text','Headline',50,50);
    p.layers.add(l);
    for(final style in creativeStyles){style.apply(l);expect(Project.decode(p.encode()).layers.single.id,'1');}
    expect(starterDesigns.length,6);
  });
}
