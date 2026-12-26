import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'model.dart';
import 'renderer.dart';
import 'perspective.dart';
import 'vector_tools.dart';
import 'studio_layer_fx.dart';
import 'studio_glass.dart';
import 'svg_text_outline.dart';

String _n(double x)=>x.toStringAsFixed(5);
String _hex(int color)=>'#${(color&0xffffff).toRadixString(16).padLeft(6,'0')}';
String _alpha(int color)=>_n(((color>>24)&255)/255);

/// Appearance export is intentionally a raster image in an SVG container.
Uint8List svgArtworkBytes((Uint8List,int,int) request){
  final (bytes,w,h)=request;
  final source=base64Encode(bytes);
  return Uint8List.fromList(utf8.encode('<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" width="$w" height="$h" viewBox="0 0 $w $h"><image width="$w" height="$h" xlink:href="data:image/png;base64,$source"/></svg>'));
}
String? vectorDocumentIssue(Project p,{required bool transparent,bool allowText=false}){
  if(p.number('brightness',100)!=100||p.number('contrast',100)!=100||p.number('saturation',100)!=100||p.number('hue',0)!=0||p.number('warmth',0)!=0)return 'Master color grading';
  for(final k in ['vignette','grain','scanlines','halftone','lightLeak','colorWash','bloomAmount','duotoneAmount']){
    if(p.number(k,0)>0)return 'Canvas effect: $k';
  }
  if(!transparent&&p.number('rgbDistance',0)>0&&p.number('rgbStrength',1)>0)return 'RGB split';
  if(!transparent&&(p.flag('bgMesh')||p.flag('bgFreeform')||(p.extra['bgPattern']!=null&&p.extra['bgPattern']!='None'&&p.number('patternOpacity',.2)>0)))return 'Advanced background';
  if(!transparent&&p.extra['bgTextureType']!=null&&p.extra['bgTextureType']!='None'&&p.number('bgTextureOpacity',.45)>0)return 'Procedural background texture';
  final engine=StudioRenderer(p,{});
  for(final l in p.layers.where((l)=>l.visible&&l.opacity>0)){
    if(l.type=='text'&&allowText){final issue=vectorTextIssue(l);if(issue!=null)return '${l.name}: $issue';}
    else if(l.type!='shape')return '${l.name}: ${l.type} layer';
    if(l.tiltX!=0||l.tiltY!=0||hasPerspective(l))return '${l.name}: perspective or 3D tilt';
    if(hasBackdropGlass(l))return '${l.name}: backdrop glass';
    if(l.stroke>0&&l.option('shapeStrokeAlign','Center')!='Center')return '${l.name}: non-centered stroke';
    if(l.blend!=0||l.blur>0||l.shadow>0||l.flag('clipBelow')||l.option('texture','').isNotEmpty||l.effects('outlines').isNotEmpty||engine.filter(l)!=null)return '${l.name}: advanced compositing or effect';
    if(hasLayerRelight(l))return '${l.name}: layer relight';
    for(final k in ['objectDepth','edgeLight','innerHighlight','innerShade']){if(l.number(k,0)>0)return '${l.name}: $k';}
    if(l.option('materialType','None')!='None')return '${l.name}: material surface';
    if(l.number('fillOpacity',1,0,1)!=1||l.flag('strokeGradient')&&l.stroke>0||l.number('longShadowLength',0,0,160)>0)return '${l.name}: advanced fill or outline';
    if(l.option('fillPattern','None')!='None'&&l.number('fillPatternOpacity',.45,0,1)>0)return '${l.name}: procedural pattern';
    if(l.gradient&&!['Linear','Radial'].contains(l.option('gradientType','Linear')))return '${l.name}: unsupported gradient';
  }
  return null;
}
String buildVectorDocument(Project p,int width,int height,{required bool transparent,Map<String,String>? textOutlines}){
  if(width<1||height<1||width>8192||height>8192||width*height>20000000)throw const FormatException('Invalid output dimensions');
  final issue=vectorDocumentIssue(p,transparent:transparent,allowText:textOutlines!=null);
  if(issue!=null)throw FormatException('$issue. Use SVG Artwork for visual fidelity.');
  final engine=StudioRenderer(p,{}),defs=StringBuffer(),body=StringBuffer();
  int nextId=0;
  String gradient(Rect b,List<int> colors,List<double>? stops,{required bool radial,required double angle,required double spread,required double x,required double y,required String repeat}){
    final id='gradient${nextId++}',center=Offset(b.left+b.width*x,b.top+b.height*y),a=rad(angle),v=Offset(math.cos(a)*b.width/2,math.sin(a)*b.height/2)*spread;
    final mode=switch(repeat){'Repeat'=>'repeat','Mirror'=>'reflect',_=>'pad'};
    final tag=radial?'radialGradient':'linearGradient';
    final coordinates=radial?'cx="${_n(center.dx)}" cy="${_n(center.dy)}" r="${_n(math.max(1.0,math.max(b.width,b.height)/2*spread))}"':'x1="${_n(center.dx-v.dx)}" y1="${_n(center.dy-v.dy)}" x2="${_n(center.dx+v.dx)}" y2="${_n(center.dy+v.dy)}"';
    defs.write('<$tag id="$id" gradientUnits="userSpaceOnUse" spreadMethod="$mode" $coordinates>');
    for(var i=0;i<colors.length;i++){defs.write('<stop offset="${_n(stops?[i]??i/(colors.length-1))}" stop-color="${_hex(colors[i])}" stop-opacity="${_alpha(colors[i])}"/>');}
    defs.write('</$tag>');return 'url(#$id)';
  }
  final rect=Rect.fromLTWH(0,0,p.width.toDouble(),p.height.toDouble());
  if(!transparent){
    final grad=p.flag('bgGradient');
    final fill=grad?gradient(rect,[p.bg,p.color('bg2',0xff536735)],null,radial:false,angle:p.number('bgAngle',90,0,360),spread:1,x:.5,y:.5,repeat:'Clamp'):_hex(p.bg);
    body.write('<rect width="${p.width}" height="${p.height}" fill="$fill" fill-opacity="${grad?'1':_alpha(p.bg)}"/>');
  }
  for(final l in p.layers.where((l)=>l.visible&&l.opacity>0)){
    final b=engine.bounds(l),isText=l.type=='text';
    final path=isText?null:engine.shape(l,b);
    final data=isText?textOutlines![l.id]:svgPathData(path!);
    if(data==null)throw FormatException('Missing outlines for ${l.name}');
    if(data.isEmpty)continue;
    final open=!isText&&((l.shape=='Custom path'&&l.extra['pathClosed']==false)||l.flag('svgNoFill'));
    final values=l.extra['gradientColors'],raw=l.extra['gradientStops'];
    final colors=values is List&&values.whereType<int>().length>=2?values.whereType<int>().take(24).toList():[l.fill,l.fill2];
    final stops=raw is List&&raw.length==colors.length&&raw.every((v)=>v is num&&v.isFinite)?(raw.map((v)=>(v as num).toDouble().clamp(0,1).toDouble()).toList()..sort()):null;
    final fill=open?'none':l.gradient?gradient(b,colors,stops,radial:l.option('gradientType','Linear')=='Radial',angle:l.gradientAngle,spread:l.number('gradientSpread',1,.1,3),x:l.number('gradientX',.5,0,1),y:l.number('gradientY',.5,0,1),repeat:l.option('gradientRepeat','Clamp')):_hex(l.fill);
    final m=engine.matrix(l),matrix=[m.entry(0,0),m.entry(1,0),m.entry(0,1),m.entry(1,1),m.entry(0,3),m.entry(1,3)].map(_n).join(' ');
    final cap=switch(l.option('lineCap','Round')){'Butt'=>'butt','Square'=>'square',_=>'round'};
    final dashed=l.flag('dashed')?' stroke-dasharray="${l.number('dashLength',24,2,200)} ${l.number('dashGap',12,2,200)}" stroke-dashoffset="${-l.number('dashOffset',0,0,400)}"':'';
    body.write('<path d="$data" transform="matrix($matrix)" fill="$fill" fill-opacity="${l.gradient?'1':_alpha(l.fill)}" fill-rule="${path?.fillType==PathFillType.evenOdd?'evenodd':'nonzero'}" stroke="${l.stroke>0?_hex(l.strokeColor):'none'}" stroke-opacity="${_alpha(l.strokeColor)}" stroke-width="${l.stroke}" stroke-linecap="$cap" stroke-linejoin="round" opacity="${l.opacity}"${isText?' paint-order="stroke fill"':''}$dashed/>');
  }
  return '<svg xmlns="http://www.w3.org/2000/svg" width="$width" height="$height" viewBox="0 0 ${p.width} ${p.height}" preserveAspectRatio="none" overflow="hidden"><defs>$defs</defs>$body</svg>';
}
