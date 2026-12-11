import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:path_drawing/path_drawing.dart' show parseSvgPathData;
import 'package:xml/xml.dart';

class SvgItem{
  SvgItem(this.name,this.bounds,this.fill,this.strokeColor,this.stroke,this.opacity,this.extra);
  final String name;final Rect bounds;final int fill,strokeColor;final double stroke,opacity;final Map<String,dynamic> extra;
}
final _num=RegExp(r'[-+]?(?:\d*\.\d+|\d+\.?\d*)(?:[eE][-+]?\d+)?');
List<double> _numbers(String input){
  final vals=_num.allMatches(input).map((m)=>double.parse(m.group(0)!)).toList();
  if(input.replaceAll(_num,'').replaceAll(RegExp(r'[\s,]'),'').isNotEmpty||vals.any((v)=>!v.isFinite||v.abs()>1000000))throw const FormatException('Invalid SVG number');
  return vals;
}
double _value(String? input,double fallback){
  if(input==null)return fallback;final vals=_numbers(input.trim().replaceFirst(RegExp(r'px$'),''));
  if(vals.length!=1)throw const FormatException('Unsupported SVG unit');return vals.first;
}
Matrix4 _transform(String? text){
  final matrix=Matrix4.identity();if(text==null||text.trim().isEmpty)return matrix;
  final pattern=RegExp(r'([A-Za-z]+)\s*\(([^)]*)\)');
  if(text.replaceAll(pattern,'').replaceAll(RegExp(r'[\s,]'),'').isNotEmpty)throw const FormatException('Invalid SVG transform');
  for(final m in pattern.allMatches(text)){
    final n=_numbers(m.group(2)!),op=Matrix4.identity();
    switch(m.group(1)){
      case 'matrix':
        if(n.length!=6)throw const FormatException('Invalid SVG matrix');
        op.setEntry(0,0,n[0]);op.setEntry(1,0,n[1]);op.setEntry(0,1,n[2]);op.setEntry(1,1,n[3]);op.setEntry(0,3,n[4]);op.setEntry(1,3,n[5]);break;
      case 'translate':
        if(n.isEmpty||n.length>2)throw const FormatException('Invalid translation');
        op.translate(n[0],n.length==2?n[1]:0.0);break;
      case 'scale':
        if(n.isEmpty||n.length>2)throw const FormatException('Invalid scale');
        op.scale(n[0],n.length==2?n[1]:n[0]);break;
      case 'rotate':
        if(n.length!=1&&n.length!=3)throw const FormatException('Invalid rotation');
        if(n.length==3)op.translate(n[1],n[2]);
        op.rotateZ(n[0]*math.pi/180);
        if(n.length==3)op.translate(-n[1],-n[2]);break;
      case 'skewX':
      case 'skewY':
        if(n.length!=1)throw const FormatException('Invalid skew');
        op.setEntry(m.group(1)=='skewX'?0:1,m.group(1)=='skewX'?1:0,math.tan(n[0]*math.pi/180));break;
      default:throw const FormatException('Unsupported transform');
    }
    matrix.multiply(op);
  }
  return matrix;
}
int? _color(String raw){
  final s=raw.trim().toLowerCase();
  if(s=='none')return null;
  if(s=='transparent')return 0;
  const names={'black':0xff000000,'white':0xffffffff,'red':0xffff0000,'green':0xff008000,'blue':0xff0000ff,'yellow':0xffffff00,'gray':0xff808080,'grey':0xff808080,'orange':0xffffa500,'purple':0xff800080,'pink':0xffffc0cb};
  if(names.containsKey(s))return names[s];
  if(s.startsWith('#')){
    var h=s.substring(1);
    if(h.length==3||h.length==4)h=h.split('').map((x)=>x+x).join();
    if(h.length==6)return 0xff000000|int.parse(h,radix:16);
    if(h.length==8){final n=int.parse(h,radix:16);return ((n&255)<<24)|(n>>8);}
  }
  if(s.startsWith('rgb(')&&s.endsWith(')')){final n=_numbers(s.substring(4,s.length-1));if(n.length==3)return 0xff000000|(n[0].round().clamp(0,255).toInt()<<16)|(n[1].round().clamp(0,255).toInt()<<8)|n[2].round().clamp(0,255).toInt();}
  throw FormatException('Unsupported paint: $raw');
}
int _alpha(int c,double opacity)=>((((c>>24)&255)*opacity.clamp(0,1)).round()<<24)|(c&0xffffff);
String _geometry(XmlElement e){
  double n(String key,[double fallback=0])=>_value(e.getAttribute(key),fallback);
  String ellipse(double x,double y,double rx,double ry){if(rx<=0||ry<=0)throw const FormatException('Invalid ellipse');return 'M ${x-rx} $y A $rx $ry 0 1 0 ${x+rx} $y A $rx $ry 0 1 0 ${x-rx} $y Z';}
  switch(e.name.local){
    case 'path':return e.getAttribute('d')??'';
    case 'circle':return ellipse(n('cx'),n('cy'),n('r'),n('r'));
    case 'ellipse':return ellipse(n('cx'),n('cy'),n('rx'),n('ry'));
    case 'rect':
      final x=n('x'),y=n('y'),w=n('width'),h=n('height');
      if(w<=0||h<=0)throw const FormatException('Invalid rectangle');
      final rx=n('rx',n('ry')).clamp(0,w/2),ry=n('ry',n('rx')).clamp(0,h/2);
      if(rx==0||ry==0)return 'M $x $y H ${x+w} V ${y+h} H $x Z';
      return 'M ${x+rx} $y H ${x+w-rx} A $rx $ry 0 0 1 ${x+w} ${y+ry} V ${y+h-ry} A $rx $ry 0 0 1 ${x+w-rx} ${y+h} H ${x+rx} A $rx $ry 0 0 1 $x ${y+h-ry} V ${y+ry} A $rx $ry 0 0 1 ${x+rx} $y Z';
    case 'line':return 'M ${n('x1')} ${n('y1')} L ${n('x2')} ${n('y2')}';
    case 'polygon':
    case 'polyline':
      final p=_numbers(e.getAttribute('points')??'');
      if(p.length<4||p.length.isOdd)throw const FormatException('Invalid points');
      return [for(var i=0;i<p.length;i+=2)'${i==0?'M':'L'} ${p[i]} ${p[i+1]}',if(e.name.local=='polygon')'Z'].join(' ');
    default:throw FormatException('Unsupported SVG element: ${e.name.local}');
  }
}
List<SvgItem> parseEditableSvg(String input){
  if(input.length>1024*1024||RegExp(r'<!DOCTYPE|<!ENTITY',caseSensitive:false).hasMatch(input))throw const FormatException('Unsafe or oversized SVG');
  final root=XmlDocument.parse(input).rootElement;
  if(root.name.local!='svg')throw const FormatException('Not an SVG document');
  final output=<SvgItem>[];
  const inherited={'fill','stroke','stroke-width','fill-opacity','stroke-opacity','fill-rule','stroke-linecap','stroke-dasharray','stroke-dashoffset','display','visibility','color'};
  void visit(XmlElement e,Map<String,String> parent,Matrix4 ancestor,double opacity,int depth){
    if(depth>32||output.length>=100)throw const FormatException('SVG complexity limit');
    final tag=e.name.local;
    if(['title','desc','metadata'].contains(tag))return;
    if(e.getAttribute('class')!=null||e.getAttribute('clip-path')!=null||e.getAttribute('mask')!=null||e.getAttribute('filter')!=null||e.getAttribute('vector-effect')!=null||e.getAttribute('stroke-linejoin')!=null&&e.getAttribute('stroke-linejoin')!='round')throw const FormatException('CSS, masks, filters or clip paths are not supported');
    final style=Map<String,String>.of(parent);
    for(final key in inherited){final v=e.getAttribute(key);if(v!=null)style[key]=v;}
    final direct=<String,String>{};
    for(final entry in (e.getAttribute('style')??'').split(';')){
      if(entry.trim().isEmpty)continue;final pos=entry.indexOf(':');if(pos<1)throw const FormatException('Invalid SVG style');
      final key=entry.substring(0,pos).trim(),value=entry.substring(pos+1).trim();
      if(!inherited.contains(key)&&key!='opacity')throw FormatException('Unsupported style: $key');
      direct[key]=value;if(inherited.contains(key))style[key]=value;
    }
    if(style['display']=='none'||style['visibility']=='hidden')return;
    final localOpacity=_value(direct['opacity']??e.getAttribute('opacity'),1).clamp(0,1).toDouble();
    final matrix=Matrix4.copy(ancestor)..multiply(_transform(e.getAttribute('transform')));
    if(tag=='g'||tag=='svg'){
      if(tag=='svg'&&depth>0)throw const FormatException('Nested SVG is not supported');
      if(localOpacity!=1)throw const FormatException('Group opacity is not supported');
      for(final child in e.childElements){visit(child,style,matrix,opacity*localOpacity,depth+1);}return;
    }
    final data=_geometry(e);
    if(data.isEmpty||data.length>100000)throw const FormatException('Empty or oversized path');
    final path=parseSvgPathData(data)..fillType=style['fill-rule']=='evenodd'?PathFillType.evenOdd:PathFillType.nonZero;
    final transformed=path.transform(matrix.storage),raw=transformed.getBounds();
    if(raw.isEmpty&&raw.width==0&&raw.height==0)throw const FormatException('Empty SVG shape');
    final b=Rect.fromCenter(center:raw.center,width:math.max(1.0,raw.width),height:math.max(1.0,raw.height));
    if(b.width>1000000||b.height>1000000||!b.center.dx.isFinite||!b.center.dy.isFinite)throw const FormatException('Invalid SVG bounds');
    String paint(String key,String fallback){final v=style[key]??fallback;return v=='currentColor'?style['color']??'black':v;}
    final fill=tag=='line'?null:_color(paint('fill','black')),stroke=_color(paint('stroke','none'));
    if(fill==null&&stroke==null)return;
    final avgScale=math.sqrt(matrix.entry(0,0)*matrix.entry(0,0)+matrix.entry(1,0)*matrix.entry(1,0));
    final extras=<String,dynamic>{'svgData':data,'svgMatrix':matrix.storage.toList(),'svgBounds':[b.left,b.top,b.width,b.height],'evenOdd':path.fillType==PathFillType.evenOdd,'svgNoFill':fill==null,'lineCap':style['stroke-linecap']=='butt'?'Butt':style['stroke-linecap']=='square'?'Square':'Round'};
    final dash=style['stroke-dasharray'];
    if(dash!=null&&dash!='none'){
      final n=_numbers(dash);if(n.length!=2||n.any((v)=>v<=0))throw const FormatException('Only two-value dash arrays supported');
      extras.addAll({'dashed':true,'dashLength':n[0]*avgScale,'dashGap':n[1]*avgScale,'dashOffset':_value(style['stroke-dashoffset'],0).abs()*avgScale});
    }
    output.add(SvgItem(e.getAttribute('id')??'SVG $tag',b,fill==null?0:_alpha(fill,_value(style['fill-opacity'],1)),stroke==null?0:_alpha(stroke,_value(style['stroke-opacity'],1)),stroke==null?0:_value(style['stroke-width'],1)*avgScale,opacity*localOpacity,extras));
  }
  visit(root,{},Matrix4.identity(),1,0);return output;
}
Path importedSvgPath(Map<String,dynamic> extra,Rect rect){
  try{
    final data=extra['svgData'],m=extra['svgMatrix'],b=extra['svgBounds'];
    if(data is! String||data.length>100000||m is! List||m.length!=16||b is! List||b.length!=4)return Path();
    if([...m,...b].any((v)=>v is! num||!v.isFinite))return Path();
    final bounds=Rect.fromLTWH((b[0] as num).toDouble(),(b[1] as num).toDouble(),(b[2] as num).toDouble(),(b[3] as num).toDouble());
    if(bounds.width<=0||bounds.height<=0)return Path();
    final path=parseSvgPathData(data)..fillType=extra['evenOdd']==true?PathFillType.evenOdd:PathFillType.nonZero;
    final transform=Matrix4.identity()..translate(rect.left,rect.top)..scale(rect.width/bounds.width,rect.height/bounds.height)..translate(-bounds.left,-bounds.top);
    transform.multiply(Matrix4.fromList(m.map((v)=>(v as num).toDouble()).toList()));
    return path.transform(transform.storage);
  }catch(_){return Path();}
}
