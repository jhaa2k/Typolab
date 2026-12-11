import 'dart:math' as math;
import 'package:characters/characters.dart';
import 'package:flutter/material.dart';
import 'model.dart';
import 'vector_tools.dart';

const textPathKeys=['textPathEnabled','textPathNodes','textPathWidth','textPathHeight','textPathAlign','textPathOffset','textPathNormal','textPathRotate','textPathReverse','textPathFit'];
List<List<double>> defaultTextPath()=>[[.05,.7,.3,-.6,0,0],[.95,.7,0,0,-.3,-.6]];
bool usesCustomTextPath(Layer l)=>l.type=='text'&&l.flag('textPathEnabled')&&l.text.isNotEmpty&&l.text.characters.length<=120&&RegExp(r'^[\x20-\x7E\xA0-\xFF]+$').hasMatch(l.text)&&readNodes(l.extra['textPathNodes']).length>=2&&customTextPath(l).computeMetrics().any((m)=>m.length.isFinite&&m.length>1);
Path customTextPath(Layer l){
  final nodes=readNodes(l.extra['textPathNodes']);
  return vectorPath(nodes.length>=2?nodes:defaultTextPath(),Rect.fromCenter(center:Offset.zero,width:l.number('textPathWidth',600,80,4096),height:l.number('textPathHeight',220,40,4096)),false);
}
class TextPathPlacement{
  const TextPathPlacement(this.index,this.position,this.angle,this.scale);
  final int index;final Offset position;final double angle,scale;
}
List<TextPathPlacement> layoutTextPath(Path path,List<double> widths,{String alignment='Center',double offset=0,double normal=0,bool reverse=false,bool fit=true,bool rotate=true}){
  final metrics=path.computeMetrics().where((m)=>m.length.isFinite&&m.length>1).toList();
  if(metrics.isEmpty||widths.isEmpty||widths.any((w)=>!w.isFinite||w<0))return [];
  final metric=metrics.first,length=metric.length,total=widths.fold<double>(0,(s,w)=>s+w);
  if(total<=0)return [];
  final scale=fit?math.min(1.0,length/total):1.0,remaining=length-total*scale;
  var pos=(alignment=='Start'?0.0:alignment=='End'?remaining:remaining/2)+offset.clamp(-1,1).toDouble()*length;
  final result=<TextPathPlacement>[];
  for(var i=0;i<widths.length;i++){
    final center=pos+widths[i]*scale/2;
    pos+=widths[i]*scale;
    if(center<0||center>length)continue;
    final tangent=metric.getTangentForOffset(reverse?length-center:center);
    if(tangent==null)continue;
    final vector=reverse?-tangent.vector:tangent.vector;
    final angle=math.atan2(vector.dy,vector.dx);
    final location=tangent.position+Offset(-math.sin(angle),math.cos(angle))*normal;
    result.add(TextPathPlacement(i,location,rotate?angle:0,scale));
  }
  return result;
}
