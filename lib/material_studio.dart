import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'model.dart';

const materialNames=['None','Chrome','Gold','Copper','Plastic','Glass','Iridescent','Matte'];
const materialKeys=['materialType','materialAngle','materialPosition','materialWidth','materialContrast','materialTintStrength','materialTint','materialBevel','materialBevelStrength','materialSoftness'];
bool hasMaterial(Layer l)=>materialNames.skip(1).contains(l.option('materialType','None'))&&['text','shape','sticker'].contains(l.type);

/// Fixed procedural samples in sRGB, blended with an optional user tint.
List<Color> materialColors(Layer l){
  final kind=l.option('materialType','None');
  final values=switch(kind){
    'Chrome'=>[0xff272b33,0xffc9d4df,0xfffcfeff,0xff434c5c,0xff10141e,0xffa5b4c4,0xfff6f8fa],
    'Gold'=>[0xff6c3b08,0xffd79d29,0xfffff2ad,0xff9f620a,0xff4d2805,0xffedb744,0xffffdc83],
    'Copper'=>[0xff57251b,0xffce8057,0xffffd1ad,0xffa44f35,0xff44190e,0xffd88a5c,0xfffac7a0],
    'Plastic'=>[0xff24354f,0xff709bce,0xffeaf5ff,0xff4776b0,0xff29456e,0xff4f85c4,0xffa9c6e5],
    'Glass'=>[0x7793c6e7,0xaab9e5fa,0xeef8ffff,0x8882b5d4,0x553c668c,0x99acd5e9,0xccf0fbff],
    'Iridescent'=>[0xff493582,0xff679bea,0xfff2d4fa,0xffc784d7,0xff427a98,0xff9debd9,0xfff9c8a3],
    _=>[0xff3a4048,0xff606a73,0xff909ba3,0xff747e86,0xff535a60,0xff6f7982,0xff9ba5ae],
  };
  final tint=Color(l.color('materialTint',0xffffffff)),amount=l.number('materialTintStrength',0,0,1),contrast=l.number('materialContrast',1,0,2);
  return values.map((v){
    final c=Color(v);
    int channel(int n,int t)=>((128+(n-128)*contrast)*(1-amount)+(128+(n-128)*contrast)*t/255*amount).round().clamp(0,255).toInt();
    return Color.fromARGB(c.alpha,channel(c.red,tint.red),channel(c.green,tint.green),channel(c.blue,tint.blue));
  }).toList();
}
List<double> materialStops(Layer l){
  final center=l.number('materialPosition',.5,.3,.7),width=l.number('materialWidth',.12,.02,.28);
  final half=math.min(width,math.min(center-.04,.96-center));
  return [0,(center-half)*.5,center-half,center,center+half,(1+center+half)/2,1];
}
Paint materialPaint(Layer l,Rect bounds){
  final a=rad(l.number('materialAngle',90,0,360)),axis=Offset(math.cos(a),math.sin(a)),extent=math.max(1.0,(axis.dx.abs()*bounds.width+axis.dy.abs()*bounds.height)/2);
  return Paint()..shader=ui.Gradient.linear(bounds.center-axis*extent,bounds.center+axis*extent,materialColors(l),materialStops(l));
}
/// The draw callback paints a silhouette on the same canvas in layer space.
/// Clip the material to the face, including curved glyphs, then add inner edges.
void drawMaterial(Canvas c,Layer l,Rect face,Rect buffer,void Function(Paint,Offset) draw){
  if(!hasMaterial(l)||face.isEmpty||buffer.isEmpty)return;
  c.saveLayer(buffer,Paint());
  draw(Paint()..color=Colors.white,Offset.zero);
  c.saveLayer(buffer,Paint()..blendMode=BlendMode.srcIn);
  c.drawRect(buffer,materialPaint(l,face));c.restore();
  final bevel=l.number('materialBevel',4,0,24),strength=l.number('materialBevelStrength',.65,0,1),soft=l.number('materialSoftness',1,0,8);
  if(bevel>0&&strength>0){
    final angle=rad(l.number('materialAngle',90,0,360)),delta=Offset(math.cos(angle),math.sin(angle))*bevel;
    void edge(Color color,double amount,Offset shift){
      c.saveLayer(buffer,Paint()..blendMode=BlendMode.srcATop);
      draw(Paint()..color=color.withOpacity(amount),Offset.zero);
      c.saveLayer(buffer,Paint()..blendMode=BlendMode.dstOut);
      final mask=Paint()..color=Colors.white;
      if(soft>0)mask.maskFilter=MaskFilter.blur(BlurStyle.normal,soft);
      draw(mask,shift);c.restore();c.restore();
    }
    edge(Colors.white,strength,delta);edge(Colors.black,strength*.7,-delta);
  }
  c.restore();
}
