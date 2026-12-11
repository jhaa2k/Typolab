import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:image/image.dart' as img;
import 'model.dart';

Color meshColor(List<Color> colors,double x,double y)=>Color.lerp(Color.lerp(colors[0],colors[1],x)!,Color.lerp(colors[2],colors[3],x)!,y)!;
void drawMesh(Canvas c,Rect b,List<Color> colors,{bool preview=false}){
  if(b.isEmpty)return;
  final n=preview?6:18,positions=<Offset>[],values=<Color>[],indices=<int>[];
  for(var y=0;y<=n;y++){for(var x=0;x<=n;x++){
    final u=x/n,v=y/n;positions.add(Offset(b.left+u*b.width,b.top+v*b.height));values.add(meshColor(colors,u,v));
  }}
  for(var y=0;y<n;y++){for(var x=0;x<n;x++){final i=y*(n+1)+x;indices.addAll([i,i+1,i+n+1,i+1,i+n+2,i+n+1]);}}
  final vertices=ui.Vertices(ui.VertexMode.triangles,positions,colors:values,indices:indices);
  c.drawVertices(vertices,BlendMode.modulate,Paint()..color=Colors.white);
}
typedef Silhouette=void Function(Canvas,Offset,Paint);
void innerLighting(Canvas c,Rect b,Layer l,Silhouette draw){
  final highlight=l.number('innerHighlight',0,0,1),shadow=l.number('innerShade',0,0,1);
  if(highlight<=0&&shadow<=0)return;
  final angle=rad(l.number('innerAngle',135,0,360)),width=l.number('innerWidth',8,1,50),soft=l.number('innerSoftness',3,0,20);
  final delta=Offset(math.cos(angle)*width,math.sin(angle)*width);
  void edge(Color color,double opacity,Offset shift){
    if(opacity<=0)return;
    c.saveLayer(b,Paint());
    draw(c,Offset.zero,Paint()..color=color.withOpacity(color.opacity*opacity));
    // Isolate the shifted silhouette so text paragraphs also composite with dstOut.
    c.saveLayer(b,Paint()..blendMode=BlendMode.dstOut);
    final mask=Paint()..color=Colors.white;
    if(soft>0)mask.maskFilter=MaskFilter.blur(BlurStyle.normal,soft);
    draw(c,shift,mask);c.restore();c.restore();
  }
  edge(Color(l.color('innerLightColor',0xffffffff)),highlight,delta);
  edge(Color(l.color('innerShadeColor',0xff000000)),shadow,-delta);
}
class PhotoRequest{
  const PhotoRequest(this.source,this.operation,this.amount);
  final String source,operation;final double amount;
}
Uint8List processPhoto(PhotoRequest request){
  final source=img.decodeImage(base64Decode(request.source));
  if(source==null)throw const FormatException('Unsupported image');
  final w=source.width,h=source.height;
  if(w*h>12000000)throw const FormatException('Use a photo below 12 megapixels');
  final image=source.convert(numChannels:4),out=image.clone();
  if(request.operation=='levels'){
    final hist=List<int>.filled(256,0);int count=0;
    for(final p in image){if(p.a<16)continue;final y=(p.r*.2126+p.g*.7152+p.b*.0722).round().clamp(0,255).toInt();hist[y]++;count++;}
    if(count==0)return img.encodePng(image);
    final cutoff=math.max(1,(count*.01).round());int low=0,high=255,total=0;
    for(;low<255;low++){total+=hist[low];if(total>=cutoff)break;}
    total=0;for(;high>0;high--){total+=hist[high];if(total>=cutoff)break;}
    if(high-low<16)return img.encodePng(image);
    int level(num v)=>((v-low)*255/(high-low)).round().clamp(0,255).toInt();
    for(final p in out){p.setRgba(level(p.r),level(p.g),level(p.b),p.a);}
  }else if(request.operation=='sharpen'){
    final strength=request.amount.clamp(0,1)*.7;
    int channel(num center,num a,num b,num c,num d)=>(center+strength*(center-(a+b+c+d)/4)).round().clamp(0,255).toInt();
    for(var y=1;y<h-1;y++){for(var x=1;x<w-1;x++){
      final p=image.getPixel(x,y),a=image.getPixel(x-1,y),b=image.getPixel(x+1,y),c=image.getPixel(x,y-1),d=image.getPixel(x,y+1);
      if(p.a<16||[a,b,c,d].any((v)=>v.a<16))continue;
      out.setPixelRgba(x,y,channel(p.r,a.r,b.r,c.r,d.r),channel(p.g,a.g,b.g,c.g,d.g),channel(p.b,a.b,b.b,c.b,d.b),p.a);
    }}
  }else if(request.operation=='posterize'){
    final levels=request.amount.round().clamp(2,16).toInt();
    int quant(num v)=>((v/255*(levels-1)).round()*255/(levels-1)).round().clamp(0,255).toInt();
    for(final p in out){p.setRgba(quant(p.r),quant(p.g),quant(p.b),p.a);}
  }else if(request.operation=='pixelate'){
    final block=request.amount.round().clamp(2,80).toInt();
    for(var y=0;y<h;y+=block){for(var x=0;x<w;x+=block){
      final bottom=math.min(h,y+block),right=math.min(w,x+block);
      double red=0,green=0,blue=0,weight=0;
      for(var yy=y;yy<bottom;yy++){for(var xx=x;xx<right;xx++){final p=image.getPixel(xx,yy),a=p.a.toDouble()/255;red+=p.r*a;green+=p.g*a;blue+=p.b*a;weight+=a;}}
      if(weight<=0)continue;
      final rr=(red/weight).round(),gg=(green/weight).round(),bb=(blue/weight).round();
      for(var yy=y;yy<bottom;yy++){for(var xx=x;xx<right;xx++){final p=image.getPixel(xx,yy);out.setPixelRgba(xx,yy,rr,gg,bb,p.a);}}
    }}
  }else{throw const FormatException('Unknown photo operation');}
  return img.encodePng(out);
}

void backgroundPattern(Canvas canvas,Rect r,Project p,{bool preview=false}){
  final type=p.extra['bgPattern'];
  if(type==null||type=='None'||r.isEmpty)return;
  final opacity=p.number('patternOpacity',.2,0,1);
  if(opacity<=0)return;
  final spacing=math.max(p.number('patternSpacing',48,8,200),math.sqrt(r.width*r.height/(preview?2500:16000)));
  final width=p.number('patternWidth',2,1,20);
  final pen=Paint()..color=Color(p.color('patternColor',0xffffffff)).withOpacity(opacity)..strokeWidth=width;
  canvas.save();canvas.clipRect(r);
  if(type=='Dots'){
    for(double y=r.top+spacing/2;y<r.bottom;y+=spacing){for(double x=r.left+spacing/2;x<r.right;x+=spacing){canvas.drawCircle(Offset(x,y),width/2,pen);}}
  }else if(type=='Grid'){
    for(double x=r.left+spacing/2;x<r.right;x+=spacing){canvas.drawLine(Offset(x,r.top),Offset(x,r.bottom),pen);}
    for(double y=r.top+spacing/2;y<r.bottom;y+=spacing){canvas.drawLine(Offset(r.left,y),Offset(r.right,y),pen);}
  }else if(type=='Diagonal'){
    for(double x=r.left-r.height;x<r.right;x+=spacing){canvas.drawLine(Offset(x,r.top),Offset(x+r.height,r.bottom),pen);}
  }
  canvas.restore();
}
