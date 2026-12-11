import 'dart:math' as math;
import 'package:characters/characters.dart';
import 'package:flutter/material.dart';
import 'model.dart';

const warpStyles=['None','Bulge','Squeeze','Flag','Fisheye','Arch'];
const warpKeys=['warpStyle','warpStrength','warpCycles','warpPhase','warpTangent'];
bool wantsTextWarp(Layer l)=>l.type=='text'&&!l.flag('textPathEnabled')&&warpStyles.skip(1).contains(l.option('warpStyle','None'));
bool supportsTextWarp(Layer l)=>l.text.isNotEmpty&&l.text.characters.length<=120&&RegExp(r'^[\x20-\x7E\xA0-\xFF]+$').hasMatch(l.text);
bool usesTextWarp(Layer l)=>wantsTextWarp(l)&&supportsTextWarp(l)&&l.number('warpStrength',.5,-1,1).abs()>.0001;
class WarpPlacement{
  const WarpPlacement(this.glyph,this.position,this.scaleX,this.scaleY,this.angle,this.size);
  final String glyph;
  final Offset position;
  final double scaleX,scaleY,angle;
  final Size size;
  Rect get bounds{
    final w=size.width*scaleX,h=size.height*scaleY,cos=math.cos(angle).abs(),sin=math.sin(angle).abs();
    return Rect.fromCenter(center:position,width:w*cos+h*sin,height:w*sin+h*cos);
  }
}
class WarpLayout{
  const WarpLayout(this.placements,this.bounds);
  final List<WarpPlacement> placements;
  final Rect bounds;
}
WarpLayout layoutWarp(Layer l,List<String> glyphs,List<Size> sizes){
  if(glyphs.isEmpty||glyphs.length!=sizes.length||sizes.any((v)=>!v.width.isFinite||!v.height.isFinite||v.width<0||v.height<0))return const WarpLayout([],Rect.zero);
  final total=sizes.fold<double>(0,(sum,v)=>sum+v.width),height=sizes.fold<double>(0,(h,v)=>math.max(h,v.height));
  if(total<.001||height<.001)return const WarpLayout([],Rect.zero);
  final strength=l.number('warpStrength',.5,-1,1),style=l.option('warpStyle','None'),cycles=l.number('warpCycles',1,.5,3),phase=rad(l.number('warpPhase',0,0,360));
  final tangent=l.extra['warpTangent']!=false;
  double cursor=-total/2;
  final result=<WarpPlacement>[];
  Rect? bounds;
  for(var i=0;i<glyphs.length;i++){
    final size=sizes[i],x=cursor+size.width/2,u=(x/(total/2)).clamp(-1,1).toDouble(),center=1-u*u;
    cursor+=size.width;
    double px=x,py=0,sx=1,sy=1,angle=0;
    switch(style){
      case 'Bulge':sy=1+strength*.85*center;break;
      case 'Squeeze':sy=1-strength*.8*center;break;
      case 'Fisheye':
        px=(u+strength*.38*(u-u*u*u))*total/2;
        sx=1+strength*.38*(1-3*u*u);
        sy=1+strength*.55*center;
        break;
      case 'Flag':
        final t=(u+1)*math.pi*cycles+phase;
        py=height*.55*strength*math.sin(t);
        if(tangent)angle=math.atan(height*.55*strength*math.cos(t)*2*math.pi*cycles/total);
        break;
      case 'Arch':
        py=-height*.8*strength*center;
        if(tangent)angle=math.atan(height*3.2*strength*u/total);
        break;
    }
    final item=WarpPlacement(glyphs[i],Offset(px,py),sx.clamp(.15,2).toDouble(),sy.clamp(.15,2).toDouble(),angle,size);
    result.add(item);bounds=bounds==null?item.bounds:bounds.expandToInclude(item.bounds);
  }
  return WarpLayout(result,bounds??Rect.zero);
}
