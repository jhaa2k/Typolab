import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image/image.dart' as img;
import 'model.dart';

class CreativeStyle{
  const CreativeStyle(this.name,this.description,this.foreground,this.background,this.italic,this.apply);
  final String name,description;
  final int foreground,background;
  final bool italic;
  final void Function(Layer) apply;
}
void _reset(Layer l){
  l.gradient=false;l.stroke=0;l.shadow=0;l.depth=0;l.italic=false;l.tiltX=0;l.tiltY=0;
  for(final k in ['gradientColors','gradientStops','outlines','shadows','glow','badge','reflection','texture'])l.extra.remove(k);
}
final creativeStyles=<CreativeStyle>[
  CreativeStyle('Editorial','Elegant serif typography',0xffe7d8bc,0xff28231e,false,(l){_reset(l);l.font='serif';l.weight=4;l.spacing=2;l.fill=0xffe7d8bc;}),
  CreativeStyle('Streetwear','Bold high contrast outline',0xffffffff,0xff222222,false,(l){_reset(l);l.font='sans-serif';l.weight=8;l.fill=0xffffffff;l.stroke=8;l.strokeColor=0xff111111;l.extra['outlines']=[{'width':18.0,'color':0xffef4c37}];}),
  CreativeStyle('Chrome','Metallic-inspired gradient',0xffc4d8e9,0xff202b3a,false,(l){_reset(l);l.font='sans-serif';l.weight=8;l.gradient=true;l.gradientAngle=90;l.extra['gradientColors']=[0xfff8fcff,0xff627b91,0xffffffff,0xff344b65,0xffe1f1ff];l.extra['gradientStops']=[0.0,.32,.49,.58,1.0];l.stroke=2;l.strokeColor=0xffbfcdda;}),
  CreativeStyle('Neon acid','Electric lime outer glow',0xffb9f56a,0xff151e19,false,(l){_reset(l);l.font='sans-serif';l.weight=7;l.fill=0xffd4ff91;l.extra['glow']=45.0;l.extra['glowColor']=0xff8fff32;l.extra['glowOpacity']=.9;}),
  CreativeStyle('Retro pop','Warm dimensional lettering',0xffffd56c,0xff713e3e,true,(l){_reset(l);l.font='serif';l.italic=true;l.weight=8;l.fill=0xffffd56c;l.stroke=4;l.strokeColor=0xff783536;l.depth=16;l.depthColor=0xffad4d41;l.light=50;}),
  CreativeStyle('Glass label','Soft dark badge and fine border',0xffeff5f8,0xff3a4852,false,(l){_reset(l);l.font='sans-serif';l.weight=5;l.fill=0xffeff5f8;l.extra.addAll({'badge':true,'badgeColor':0x884b6474,'badgeRadius':28.0,'badgeStroke':2.0,'badgeStrokeColor':0x99ffffff,'padL':30.0,'padR':30.0});}),
  CreativeStyle('Gradient punch','Pink to orange color blend',0xffff8865,0xff321b32,false,(l){_reset(l);l.font='sans-serif';l.weight=8;l.gradient=true;l.fill=0xfff34bcf;l.fill2=0xffffae45;l.gradientAngle=45;l.shadow=18;l.shadowColor=0x9935133a;}),
  CreativeStyle('Minimal mono','Clean monospaced caption',0xfff3f3f3,0xff181818,false,(l){_reset(l);l.font='monospace';l.weight=4;l.fill=0xfff3f3f3;l.spacing=3;}),
];
const photoPresets=['Original','Cinema','Vintage','B&W','Cool','Warm','Faded','Cyberpunk'];
List<double>? photoMatrix(String name,double intensity){
  final identity=<double>[1,0,0,0,0,0,1,0,0,0,0,0,1,0,0,0,0,0,1,0];
  final List<double>? matrix=switch(name){
    'Cinema'=>[1.12,0,0,0,-12,0,1.02,0,0,0,0,0,.85,0,14,0,0,0,1,0],
    'Vintage'=>[.393,.769,.189,0,4,.349,.686,.168,0,0,.272,.534,.131,0,0,0,0,0,1,0],
    'B&W'=>[.213,.715,.072,0,0,.213,.715,.072,0,0,.213,.715,.072,0,0,0,0,0,1,0],
    'Cool'=>[.9,0,0,0,0,0,1,0,0,2,0,0,1.12,0,9,0,0,0,1,0],
    'Warm'=>[1.1,0,0,0,10,0,1,0,0,1,0,0,.88,0,-5,0,0,0,1,0],
    'Faded'=>[.8,0,0,0,25,0,.8,0,0,25,0,0,.8,0,25,0,0,0,1,0],
    'Cyberpunk'=>[1.2,0,.12,0,8,0,.82,0,0,-8,.08,0,1.18,0,15,0,0,0,1,0],
    _=>null};
  if(matrix==null||intensity<=0)return null;
  return List<double>.generate(20,(i)=>identity[i]+(matrix[i]-identity[i])*intensity);
}
const studioGuide=[
  (Icons.add_circle_outline,'Create artwork','Use Add to insert text, shapes, photos, stickers, drawing or QR codes.'),
  (Icons.layers_outlined,'Organize layers','Search, reorder, group, lock or duplicate layers.'),
  (Icons.open_with,'Precise editing','Drag on the canvas, or tap a slider value to type an exact number.'),
  (Icons.texture,'Texture fills','Open Style → Image texture to fill text and vector shapes with a photo.'),
  (Icons.auto_fix_high,'Background color removal','Select an image and open FX → Image processing. Use tolerance and feather for flat backgrounds.'),
  (Icons.speed,'Smooth preview','Open Setup → Performance and choose Fast on slower devices.'),
  (Icons.file_download_outlined,'Export','Choose PNG, JPG, WebP or PDF and your output resolution.'),
];
class CutoutRequest{
  const CutoutRequest(this.source,this.color,this.tolerance,this.feather,this.borderOnly,this.auto);
  final String source;
  final int color;
  final double tolerance,feather;
  final bool borderOnly,auto;
}
Uint8List removeBackgroundColor(CutoutRequest q){
  final decoded=img.decodeImage(base64Decode(q.source));
  if(decoded==null)throw const FormatException('Unsupported image');
  final w=decoded.width,h=decoded.height,n=w*h;
  if(n>16000000)throw const FormatException('Use an image below 16 megapixels for cutout');
  final image=decoded.convert(numChannels:4);
  final samples=[image.getPixel(0,0),image.getPixel(w-1,0),image.getPixel(0,h-1),image.getPixel(w-1,h-1)];
  final rr=q.auto?samples.map((p)=>p.r.toDouble()).reduce((a,b)=>a+b)/4:((q.color>>16)&255).toDouble();
  final gg=q.auto?samples.map((p)=>p.g.toDouble()).reduce((a,b)=>a+b)/4:((q.color>>8)&255).toDouble();
  final bb=q.auto?samples.map((p)=>p.b.toDouble()).reduce((a,b)=>a+b)/4:(q.color&255).toDouble();
  double distance(int x,int y){final p=image.getPixel(x,y);final dr=p.r-rr,dg=p.g-gg,db=p.b-bb;return math.sqrt((dr*dr+dg*dg+db*db)/3);}
  final limit=q.tolerance+q.feather;
  final marked=Uint8List(n);
  if(q.borderOnly){
    final queue=Int32List(n);int head=0,tail=0;
    void visit(int x,int y){if(x<0||y<0||x>=w||y>=h)return;final i=y*w+x;if(marked[i]!=0)return;marked[i]=1;if(distance(x,y)<=limit){marked[i]=2;queue[tail++]=i;}}
    for(var x=0;x<w;x++){visit(x,0);visit(x,h-1);}for(var y=0;y<h;y++){visit(0,y);visit(w-1,y);}
    while(head<tail){final i=queue[head++],x=i%w,y=i~/w;visit(x-1,y);visit(x+1,y);visit(x,y-1);visit(x,y+1);}
  }
  for(var y=0;y<h;y++){for(var x=0;x<w;x++){
    if(q.borderOnly&&marked[y*w+x]!=2)continue;
    final d=distance(x,y);if(d>limit)continue;final p=image.getPixel(x,y);
    final alpha=d<=q.tolerance?0.0:((d-q.tolerance)/math.max(1.0,q.feather)).clamp(0,1).toDouble();
    image.setPixelRgba(x,y,p.r,p.g,p.b,(p.a*alpha).round());
  }}
  return img.encodePng(image);
}

class StarterDesign{
  const StarterDesign(this.name,this.width,this.height,this.bg,this.accent,this.shape,this.headline,this.subtitle);
  final String name,shape,headline,subtitle;
  final int width,height,bg,accent;
}
const starterDesigns=[
  StarterDesign('Bold thumbnail',1920,1080,0xff15151a,0xffff8e42,'Burst','MAKE IT\nSTAND OUT','NEW VIDEO / WATCH NOW'),
  StarterDesign('Editorial poster',1080,1350,0xff23201d,0xffe2c79d,'Ring','LESS,\nBUT BETTER','DESIGN / EDITORIAL / 01'),
  StarterDesign('Neon story',1080,1920,0xff111c18,0xffb9f56a,'Cross','NEXT\nLEVEL','CREATIVE STUDIO'),
  StarterDesign('Minimal brand',1080,1080,0xff192434,0xff7cc9f8,'Shield','YOUR\nBRAND','IDENTITY / EST. 2026'),
  StarterDesign('Sale promotion',1080,1350,0xff331a29,0xffff85a6,'Burst','BIG\nSALE','LIMITED TIME / SHOP NOW'),
  StarterDesign('Music cover',1080,1080,0xff151329,0xffa99bff,'Crescent','AFTER\nHOURS','NEW RELEASE / VOL. 01'),
];
