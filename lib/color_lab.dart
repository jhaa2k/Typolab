import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'model.dart';
import 'studio_color_picker.dart';

String colorHex(int value)=>'#${value.toRadixString(16).padLeft(8,'0').toUpperCase()}';
class _Bin{
  double r=0,g=0,b=0,weight=0;
  void add(int red,int green,int blue,double alpha){r+=red*alpha;g+=green*alpha;b+=blue*alpha;weight+=alpha;}
  int get color=>0xff000000|((r/weight).round()<<16)|((g/weight).round()<<8)|(b/weight).round();
}
/// Quantize the preview into weighted RGB bins, then select populous distinct colors.
List<int> extractPalette(Uint8List pixels){
  final bins=<int,_Bin>{};
  for(var i=0;i+3<pixels.length;i+=4){
    final a=pixels[i+3];if(a<16)continue;
    final r=pixels[i],g=pixels[i+1],b=pixels[i+2],key=(r>>3)<<10|(g>>3)<<5|(b>>3);
    bins.putIfAbsent(key,_Bin.new).add(r,g,b,a/255);
  }
  final candidates=bins.values.toList()..sort((a,b){final order=b.weight.compareTo(a.weight);return order==0?a.color.compareTo(b.color):order;});
  final result=<int>[];
  double distance(int a,int b){
    final r=((a>>16)&255)-((b>>16)&255),g=((a>>8)&255)-((b>>8)&255),blue=(a&255)-(b&255);
    return math.sqrt(r*r+g*g+blue*blue);
  }
  for(final threshold in [48.0,24.0,8.0,0.0]){
    for(final bin in candidates){
      if(result.length>=8)return result;
      final color=bin.color;
      if(result.every((v)=>v!=color&&distance(v,color)>=threshold))result.add(color);
    }
  }
  return result;
}
int sampleColor(Uint8List pixels,int width,int height,int x,int y,int radius){
  if(width<1||height<1||pixels.length<width*height*4)return 0;
  x=x.clamp(0,width-1).toInt();y=y.clamp(0,height-1).toInt();radius=radius.clamp(0,3).toInt();
  double red=0,green=0,blue=0,alpha=0;int count=0;
  for(var py=math.max(0,y-radius);py<=math.min(height-1,y+radius);py++){
    for(var px=math.max(0,x-radius);px<=math.min(width-1,x+radius);px++){
      final i=(py*width+px)*4,a=pixels[i+3]/255;
      red+=pixels[i]*a;green+=pixels[i+1]*a;blue+=pixels[i+2]*a;alpha+=a;count++;
    }
  }
  if(alpha<=0)return 0;
  return ((alpha/count*255).round()<<24)|((red/alpha).round()<<16)|((green/alpha).round()<<8)|(blue/alpha).round();
}
class ColorLabResult{
  const ColorLabResult(this.colors,{this.applyToLayer=false});
  final List<int> colors;final bool applyToLayer;
}
class ColorLabDialog extends StatefulWidget{
  const ColorLabDialog({super.key,required this.image,required this.pixels,required this.palette,required this.canApply,required this.title});
  final ui.Image image;final Uint8List pixels;final List<int> palette;final bool canApply;final String title;
  @override State<ColorLabDialog> createState()=>_ColorLabDialogState();
}
class _ColorLabDialogState extends State<ColorLabDialog>{
  int radius=1,count=6;
  late int x=widget.image.width~/2,y=widget.image.height~/2;
  int? chosen;
  int get sampled=>chosen??sampleColor(widget.pixels,widget.image.width,widget.image.height,x,y,radius);
  void select(Offset position,Size size){
    setState((){
      x=(position.dx/size.width*widget.image.width).floor().clamp(0,widget.image.width-1).toInt();
      y=(position.dy/size.height*widget.image.height).floor().clamp(0,widget.image.height-1).toInt();chosen=null;
    });
  }
  @override Widget build(BuildContext context){
    final media=MediaQuery.sizeOf(context),maxWidth=math.min(340.0,math.max(100.0,media.width-64)),maxHeight=math.min(240.0,math.max(80.0,media.height*.36));
    final aspect=widget.image.width/widget.image.height,w=math.min(maxWidth,maxHeight*aspect),h=w/aspect;
    final color=sampled;
    final palette=widget.palette.take(count).toList();
    return AlertDialog(scrollable:true,insetPadding:const EdgeInsets.symmetric(horizontal:12,vertical:10),title:Text(widget.title),content:SizedBox(width:maxWidth,child:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      Center(child:SizedBox(width:w,height:h,child:GestureDetector(behavior:HitTestBehavior.opaque,onTapUp:(d)=>select(d.localPosition,Size(w,h)),onPanStart:(d)=>select(d.localPosition,Size(w,h)),onPanUpdate:(d)=>select(d.localPosition,Size(w,h)),child:CustomPaint(painter:_SamplePreview(widget.image,x,y))))),
      const SizedBox(height:8),
      Row(children:[
        SizedBox(width:56,height:56,child:CustomPaint(painter:_Loupe(widget.image,x,y))),
        const SizedBox(width:8),Container(width:36,height:36,decoration:BoxDecoration(color:Color(color),border:Border.all(color:Theme.of(context).colorScheme.outline),borderRadius:BorderRadius.circular(7))),
        const SizedBox(width:8),Expanded(child:Text(colorHex(color),style:const TextStyle(fontSize:12))),
        IconButton(tooltip:'Copy ARGB',onPressed:()=>Clipboard.setData(ClipboardData(text:colorHex(color))),icon:const Icon(Icons.copy_outlined,size:18)),
      ]),
      const SizedBox(height:4),
      SingleChildScrollView(scrollDirection:Axis.horizontal,child:Row(children:[
        const Text('Average',style:TextStyle(fontSize:12)),const SizedBox(width:8),
        for(final r in [0,1,3])Padding(padding:const EdgeInsets.only(right:5),child:ChoiceChip(label:Text('${r*2+1} px'),selected:radius==r,onSelected:(_)=>setState((){radius=r;chosen=null;}))),
      ])),
      if(palette.isNotEmpty)...[
        Row(children:[const Expanded(child:Text('Extracted palette')),DropdownButton<int>(value:count,items:[for(final n in [5,6,7,8])DropdownMenuItem(value:n,child:Text('$n colors'))],onChanged:(v)=>setState(()=>count=v??6))]),
        Wrap(spacing:6,runSpacing:6,children:[for(final value in palette)colorSwatch(context,value,selected:chosen==value,onTap:()=>setState(()=>chosen=value))]),
        const SizedBox(height:8),OutlinedButton(onPressed:()=>Navigator.pop(context,ColorLabResult(palette)),child:const Text('Save extracted palette')),
      ]else const Text('No visible colors in this preview.'),
      TextButton(onPressed:()=>Navigator.pop(context,ColorLabResult([color])),child:const Text('Save sampled color')),
      const Text('Samples use the bounded preview, including alpha. Photo pixels are not changed.',style:TextStyle(fontSize:11)),
    ])),actions:[TextButton(onPressed:()=>Navigator.pop(context),child:const Text('Close')),if(widget.canApply)FilledButton(onPressed:()=>Navigator.pop(context,ColorLabResult([color],applyToLayer:true)),child:const Text('Apply fill'))]);
  }
}
Widget colorSwatch(BuildContext context,int value,{bool selected=false,required VoidCallback onTap})=>Semantics(button:true,selected:selected,label:colorHex(value),child:InkWell(onTap:onTap,borderRadius:BorderRadius.circular(8),child:Container(width:44,height:44,decoration:BoxDecoration(color:Color(value),borderRadius:BorderRadius.circular(8),border:Border.all(color:selected?Theme.of(context).colorScheme.primary:Theme.of(context).colorScheme.outline,width:selected?3:1)))));
class _SamplePreview extends CustomPainter{
  _SamplePreview(this.image,this.x,this.y);
  final ui.Image image;final int x,y;
  @override void paint(Canvas c,Size size){
    final rect=Offset.zero&size;
    c.drawRect(rect,Paint()..color=const Color(0xff464a50));
    c.drawImageRect(image,Rect.fromLTWH(0,0,image.width.toDouble(),image.height.toDouble()),rect,Paint()..filterQuality=FilterQuality.low);
    final p=Offset((x+.5)/image.width*size.width,(y+.5)/image.height*size.height);
    c.drawCircle(p,7,Paint()..style=PaintingStyle.stroke..strokeWidth=4..color=Colors.black);
    c.drawCircle(p,7,Paint()..style=PaintingStyle.stroke..strokeWidth=2..color=Colors.white);
  }
  @override bool shouldRepaint(covariant _SamplePreview old)=>old.image!=image||old.x!=x||old.y!=y;
}
class _Loupe extends CustomPainter{
  _Loupe(this.image,this.x,this.y);final ui.Image image;final int x,y;
  @override void paint(Canvas c,Size size){
    final center=size.center(Offset.zero),r=size.shortestSide/2,span=math.min(11,math.min(image.width,image.height)).toDouble();
    final src=Rect.fromLTWH((x-span/2).clamp(0.0,image.width-span).toDouble(),(y-span/2).clamp(0.0,image.height-span).toDouble(),span,span);
    c.save();c.clipPath(Path()..addOval(Rect.fromCircle(center:center,radius:r)));
    c.drawRect(Offset.zero&size,Paint()..color=const Color(0xff464a50));
    c.drawImageRect(image,src,Offset.zero&size,Paint()..filterQuality=FilterQuality.none);
    final point=Offset((x+.5-src.left)/span*size.width,(y+.5-src.top)/span*size.height);
    c.drawRect(Rect.fromCenter(center:point,width:size.width/span,height:size.height/span),Paint()..color=Colors.white..style=PaintingStyle.stroke..strokeWidth=1.5);
    c.restore();c.drawCircle(center,r-1,Paint()..color=Colors.white70..style=PaintingStyle.stroke..strokeWidth=2);
  }
  @override bool shouldRepaint(covariant _Loupe old)=>old.image!=image||old.x!=x||old.y!=y;
}
const _layerColors={'meshTL','meshTR','meshBL','meshBR','badgeColor','badgeStrokeColor','pxOrnamentColor','fillPatternColor','fillPatternColor2','strokeGradientEnd','innerLightColor','innerShadeColor','longShadowColor','glowColor','pxReflectionTint','pxDepthEnd','objectSide','overlayColor','materialTint'};
const _projectColors={'bg2','patternColor','bgTextureColor','bgTextureColor2','bgMeshTL','bgMeshTR','bgMeshBL','bgMeshBR','vignetteColor','washColor','dotColor','duotoneDark','duotoneLight','leakColor'};
/// Only explicit color properties. Never traverse arbitrary IDs, numbers or assets.
void visitEditableColors(Project p,int Function(int) map){
  int update(int color)=>color>=0&&color<=0xffffffff?map(color):color;
  void scalar(Map<String,dynamic> extra,Iterable<String> keys){for(final k in keys){final v=extra[k];if(v is int)extra[k]=update(v);}}
  void list(Map<String,dynamic> extra,String key){final raw=extra[key];if(raw is List)extra[key]=raw.map((v)=>v is int?update(v):v).toList();}
  void records(Map<String,dynamic> extra,String key){
    final raw=extra[key];if(raw is List)extra[key]=raw.map((v){
      if(v is! Map)return v;
      final copy=Map<String,dynamic>.from(v);if(copy['color'] is int)copy['color']=update(copy['color'] as int);return copy;
    }).toList();
  }
  p.bg=update(p.bg);scalar(p.extra,_projectColors);list(p.extra,'palette');records(p.extra,'bgFreeformPoints');
  for(final l in p.layers){
    if(l.locked)continue;
    l.fill=update(l.fill);l.fill2=update(l.fill2);l.strokeColor=update(l.strokeColor);l.shadowColor=update(l.shadowColor);l.depthColor=update(l.depthColor);
    scalar(l.extra,_layerColors);list(l.extra,'gradientColors');
    for(final key in ['freeformPoints','outlines','shadows','richRuns'])records(l.extra,key);
  }
}
Map<int,int> editableColorCounts(Project p){
  // Use a detached snapshot: counting must not mutate the live project.
  final copy=Project()..restore(p.snapshot()),result=<int,int>{};
  visitEditableColors(copy,(v){result[v]=(result[v]??0)+1;return v;});return result;
}
int replaceEditableColors(Project p,int from,int to){
  if(from==to||from<0||from>0xffffffff||to<0||to>0xffffffff)return 0;
  int changed=0;visitEditableColors(p,(v){if(v!=from)return v;changed++;return to;});return changed;
}
class ColorSwapResult{
  const ColorSwapResult(this.from,this.to);final int from,to;
}
class ColorSwapDialog extends StatefulWidget{
  const ColorSwapDialog({super.key,required this.colors});final Map<int,int> colors;
  @override State<ColorSwapDialog> createState()=>_ColorSwapDialogState();
}
class _ColorSwapDialogState extends State<ColorSwapDialog>{
  late final entries=widget.colors.entries.toList()..sort((a,b)=>b.value.compareTo(a.value));
  late int from=entries.first.key;
  int to=0xffb9f56a;
  Future<void> pick()async{
    final route=DialogRoute<int>(context:context,builder:(_)=>StudioColorDialog(title:'Replacement color',initial:Color(to)));
    final result=await Navigator.of(context,rootNavigator:true).push(route);await route.completed;
    if(result!=null&&mounted)setState(()=>to=result);
  }
  @override Widget build(BuildContext context)=>AlertDialog(scrollable:true,title:const Text('Replace design color'),content:SizedBox(width:320,child:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
    const Text('Choose exact source ARGB',style:TextStyle(fontSize:12)),
    SizedBox(height:150,child:GridView.builder(gridDelegate:const SliverGridDelegateWithMaxCrossAxisExtent(maxCrossAxisExtent:60,mainAxisSpacing:4,crossAxisSpacing:4),itemCount:entries.length,itemBuilder:(ctx,i){final entry=entries[i];return colorSwatch(ctx,entry.key,selected:from==entry.key,onTap:()=>setState(()=>from=entry.key));})),
    Text('${colorHex(from)} · ${widget.colors[from]} stored values',style:const TextStyle(fontSize:12)),
    ListTile(contentPadding:EdgeInsets.zero,title:const Text('Replacement'),subtitle:Text(colorHex(to)),trailing:colorSwatch(context,to,onTap:pick),onTap:pick),
    const Text('Locked layers, image pixels, saved styles and previous versions are excluded. Exact stored colors only; inactive effect fields may also match. Undo restores the changes.',style:TextStyle(fontSize:12)),
  ])),actions:[TextButton(onPressed:()=>Navigator.pop(context),child:const Text('Cancel')),FilledButton(onPressed:from==to?null:()=>Navigator.pop(context,ColorSwapResult(from,to)),child:const Text('Replace'))]);
}
