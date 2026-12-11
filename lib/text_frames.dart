import 'dart:math' as math;
import 'package:characters/characters.dart';
import 'package:flutter/material.dart';
import 'model.dart';

const textFrameModes=['Normal','Columns','Vertical stack','Sideways','Initial cap'];
const textFrameKeys=['textFrameMode','frameColumns','frameGap','frameCapSize','frameCapGap','frameReverse','textDirection'];
bool wantsTextFrame(Layer l)=>l.type=='text'&&textFrameModes.skip(1).contains(l.option('textFrameMode','Normal'));
bool supportsTextFrame(Layer l){
  if(l.text.trim().isEmpty||l.text.length>4000)return false;
  final mode=l.option('textFrameMode','Normal');
  if(mode=='Vertical stack'||mode=='Initial cap'){
    return l.text.characters.length<=120&&RegExp(r'^[\x20-\x7E\xA0-\xFF]+$').hasMatch(l.text)&&l.text==l.text.trim();
  }
  return true;
}
bool usesTextFrame(Layer l)=>wantsTextFrame(l)&&supportsTextFrame(l);
typedef FramePainter=TextPainter Function(String text,double? width,double? fontSize);
class TextFramePart{
  const TextFramePart(this.text,this.width,this.fontSize,this.origin,{this.rotation=0,this.clip});
  final String text;final double? width,fontSize;final Offset origin;final double rotation;final Rect? clip;
}
class TextFrameLayout{
  const TextFrameLayout(this.parts,this.bounds);
  final List<TextFramePart> parts;final Rect bounds;
}
TextFrameLayout layoutTextFrame(Layer l,FramePainter make){
  final mode=l.option('textFrameMode','Normal');
  if(!usesTextFrame(l))return const TextFrameLayout([],Rect.zero);
  if(mode=='Columns'){
    final requested=l.number('frameColumns',2,2,4).round();
    final gap=math.min(l.number('frameGap',24,0,200),l.w/(2*(requested-1)));
    final width=math.max(1.0,(l.w-gap*(requested-1))/requested);
    final t=make(l.text,width,null);
    try{
      final lines=t.computeLineMetrics();
      if(lines.isEmpty)return const TextFrameLayout([],Rect.zero);
      final count=math.min(requested,lines.length);
      final actualWidth=lines.fold<double>(width,(w,line)=>math.max(w,line.left+line.width));
      final slices=<({double top,double bottom})>[];
      for(var i=0;i<count;i++){
        final first=(i*lines.length/count).floor(),last=((i+1)*lines.length/count).floor();
        double boundary(int j)=>j<=0?0.0:j>=lines.length?t.height:(lines[j].baseline-lines[j].ascent).clamp(0,t.height).toDouble();
        slices.add((top:boundary(first),bottom:boundary(last)));
      }
      final height=slices.fold<double>(0,(h,v)=>math.max(h,v.bottom-v.top)),fullWidth=actualWidth*count+gap*(count-1);
      final bounds=Rect.fromCenter(center:Offset.zero,width:fullWidth,height:height);
      final rtl=l.option('textDirection','LTR')=='RTL';
      final parts=<TextFramePart>[];
      for(var i=0;i<count;i++){
        final slice=slices[i],column=rtl?count-i-1:i;
        final origin=Offset(bounds.left+column*(actualWidth+gap),bounds.top-slice.top);
        final margin=math.max(l.size*.25,l.stroke);
        final clip=Rect.fromLTRB(-margin,slice.top,actualWidth+margin,slice.bottom);
        parts.add(TextFramePart(l.text,width,null,origin,clip:count==1?null:clip));
      }
      return TextFrameLayout(parts,bounds);
    }finally{t.dispose();}
  }
  if(mode=='Initial cap'){
    final first=l.text.characters.first,rest=l.text.substring(first.length);
    final capSize=l.size*l.number('frameCapSize',2.5,1.5,4);
    final cap=make(first,null,capSize);
    // A body block beside the initial, deliberately not wrap-around line flow.
    final gap=l.number('frameCapGap',12,0,100),bodyWidth=math.max(40.0,l.w-cap.width-gap);
    final body=rest.isEmpty?null:make(rest,bodyWidth,null);
    try{
      final width=cap.width+(body==null?0.0:gap+body.width),height=math.max(cap.height,body?.height??0.0);
      final bounds=Rect.fromCenter(center:Offset.zero,width:width,height:height);
      return TextFrameLayout([TextFramePart(first,null,capSize,bounds.topLeft),if(body!=null)TextFramePart(rest,bodyWidth,null,Offset(bounds.left+cap.width+gap,bounds.top))],bounds);
    }finally{cap.dispose();body?.dispose();}
  }
  if(mode=='Vertical stack'){
    final text=l.text.characters.join('\n'),t=make(text,null,null);
    try{
      final bounds=Rect.fromCenter(center:Offset.zero,width:t.width,height:t.height);
      return TextFrameLayout([TextFramePart(text,null,null,bounds.topLeft)],bounds);
    }finally{t.dispose();}
  }
  final t=make(l.text,math.max(1.0,l.w),null);
  try{
    final bounds=Rect.fromCenter(center:Offset.zero,width:t.height,height:t.width),reverse=l.flag('frameReverse');
    return TextFrameLayout([TextFramePart(l.text,math.max(1.0,l.w),null,reverse?bounds.bottomLeft:bounds.topRight,rotation:reverse?-math.pi/2:math.pi/2)],bounds);
  }finally{t.dispose();}
}
