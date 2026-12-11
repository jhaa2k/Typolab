import 'dart:math' as math;
import 'package:flutter/material.dart';

/// Anchor position and symmetric tangent offset, in normalized frame units.
List<List<double>> readNodes(dynamic raw){
  if(raw is! List)return [];
  return raw.whereType<List>().where((n)=>(n.length==4||n.length==6)&&n.every((v)=>v is num&&v.isFinite)).take(200)
      .map((n)=>[for(var i=0;i<n.length;i++)(n[i] as num).toDouble().clamp(i<2?0.0:-1.0,1.0).toDouble(),if(n.length==4)...[-(n[2] as num).toDouble().clamp(-1,1).toDouble(),-(n[3] as num).toDouble().clamp(-1,1).toDouble()]]).toList();
}
Path vectorPath(List<List<double>> nodes,Rect rect,bool closed){
  final path=Path();if(nodes.isEmpty)return path;
  Offset point(List<double> n,[double sign=0]){final dx=sign>0?n[2]:sign<0?(n.length==6?n[4]:-n[2]):0.0,dy=sign>0?n[3]:sign<0?(n.length==6?n[5]:-n[3]):0.0;return Offset(rect.left+(n[0]+dx)*rect.width,rect.top+(n[1]+dy)*rect.height);}
  final first=point(nodes.first);path.moveTo(first.dx,first.dy);
  for(var i=1;i<nodes.length+(closed?1:0);i++){
    final prev=nodes[(i-1)%nodes.length],next=nodes[i%nodes.length];
    final p=point(prev,1),q=point(next,-1),end=point(next);
    path.cubicTo(p.dx,p.dy,q.dx,q.dy,end.dx,end.dy);
  }
  if(closed)path.close();return path;
}
StrokeCap strokeCapFor(String name)=>name=='Butt'?StrokeCap.butt:name=='Square'?StrokeCap.square:StrokeCap.round;
Path dashPath(Path original,double dash,double gap,double offset){
  final result=Path(),period=dash+gap;
  if(dash<=0||gap<=0||!period.isFinite)return original;
  var count=0;
  for(final metric in original.computeMetrics()){
    for(double start=-(offset%period);start<metric.length;start+=period){
      final a=math.max(0.0,start),b=math.min(metric.length,start+dash);
      if(b>a){result.addPath(metric.extractPath(a,b),Offset.zero);if(++count>=20000)return result;}
    }
  }
  return result;
}
class VectorEditResult{
  const VectorEditResult(this.nodes,this.closed);
  final List<List<double>> nodes;final bool closed;
}
class VectorPathDialog extends StatefulWidget{
  const VectorPathDialog({super.key,required this.initial,required this.closed,this.allowClosed=true,this.title='Bezier pen'});
  final List<List<double>> initial;final bool closed;final bool allowClosed;final String title;
  @override State<VectorPathDialog> createState()=>_VectorPathDialogState();
}
class _VectorPathDialogState extends State<VectorPathDialog>{
  late List<List<double>> nodes=widget.initial.map((e)=>List<double>.of(e)).toList();
  late bool closed=widget.closed;
  String mode='Add';int selected=-1;
  final history=<List<List<double>>>[];
  void remember(){history.add(nodes.map((n)=>List<double>.of(n)).toList());if(history.length>30)history.removeAt(0);}
  Offset normalized(Offset p,Size size)=>Offset((p.dx/size.width).clamp(0,1).toDouble(),(p.dy/size.height).clamp(0,1).toDouble());
  int nearest(Offset p,Size size){int index=-1;double best=25;for(var i=0;i<nodes.length;i++){final d=(Offset(nodes[i][0]*size.width,nodes[i][1]*size.height)-p).distance;if(d<best){best=d;index=i;}}return index;}
  void start(Offset p,Size size){
    final hit=nearest(p,size),n=normalized(p,size);
    setState((){
      remember();
      if(mode=='Add'){
        if(hit>=0){selected=hit;}else if(nodes.length<200){nodes.add([n.dx,n.dy,0,0,0,0]);selected=nodes.length-1;}
      }else if(hit>=0){selected=hit;}else{selected=-1;}
    });
  }
  void move(Offset p,Size size){if(selected<0||selected>=nodes.length)return;final n=normalized(p,size);setState((){
    final a=nodes[selected];if(mode=='Move'){a[0]=n.dx;a[1]=n.dy;}else if(mode=='Incoming'){a[4]=n.dx-a[0];a[5]=n.dy-a[1];}else{a[2]=n.dx-a[0];a[3]=n.dy-a[1];if(mode!='Outgoing'){a[4]=-a[2];a[5]=-a[3];}}
  });}
  @override Widget build(BuildContext context)=>AlertDialog(scrollable:true,title:Text(widget.title),content:SizedBox(width:340,child:Column(mainAxisSize:MainAxisSize.min,children:[
    const Text('Tap to add anchors. Select Move to reposition. Drag from an anchor in Tangent mode for symmetric handles, or use Incoming/Outgoing for independent handles.'),
    const SizedBox(height:8),
    SingleChildScrollView(scrollDirection:Axis.horizontal,child:Row(children:[for(final v in ['Add','Move','Tangent','Incoming','Outgoing'])Padding(padding:const EdgeInsets.only(right:6),child:ChoiceChip(label:Text(v),selected:mode==v,onSelected:(_)=>setState(()=>mode=v)))])),
    const SizedBox(height:8),
    AspectRatio(aspectRatio:1,child:LayoutBuilder(builder:(ctx,c){
      final size=Size(c.maxWidth,c.maxHeight);
      return GestureDetector(behavior:HitTestBehavior.opaque,onTapUp:(d)=>start(d.localPosition,size),onPanStart:(d)=>start(d.localPosition,size),onPanUpdate:(d)=>move(d.localPosition,size),child:CustomPaint(painter:_VectorPreview(nodes,selected,closed)));
    })),
    if(widget.allowClosed)SwitchListTile(contentPadding:EdgeInsets.zero,title:const Text('Closed path'),value:closed,onChanged:(v)=>setState(()=>closed=v)),
    SingleChildScrollView(scrollDirection:Axis.horizontal,child:Row(children:[
      TextButton.icon(onPressed:history.isEmpty?null:()=>setState((){nodes=history.removeLast();selected=-1;}),icon:const Icon(Icons.undo),label:const Text('Undo')),
      TextButton.icon(onPressed:selected<0?null:()=>setState((){remember();nodes.removeAt(selected);selected=-1;}),icon:const Icon(Icons.delete_outline),label:const Text('Delete node')),
      TextButton(onPressed:()=>setState((){remember();nodes.clear();selected=-1;}),child:const Text('Clear')),
    ])),
  ])),actions:[TextButton(onPressed:()=>Navigator.pop(context),child:const Text('Cancel')),FilledButton(onPressed:nodes.length<(closed?3:2)?null:()=>Navigator.pop(context,VectorEditResult(nodes,closed)),child:const Text('Apply'))]);
}
class _VectorPreview extends CustomPainter{
  _VectorPreview(this.nodes,this.selected,this.closed);
  final List<List<double>> nodes;final int selected;final bool closed;
  @override void paint(Canvas c,Size size){
    final rect=Offset.zero&size;c.drawRect(rect,Paint()..color=const Color(0xff101419));
    final grid=Paint()..color=Colors.white12..strokeWidth=1;
    for(var i=1;i<8;i++){c.drawLine(Offset(size.width*i/8,0),Offset(size.width*i/8,size.height),grid);c.drawLine(Offset(0,size.height*i/8),Offset(size.width,size.height*i/8),grid);}
    final path=vectorPath(nodes,rect,closed);
    if(closed)c.drawPath(path,Paint()..color=const Color(0x55b9f56a));
    c.drawPath(path,Paint()..color=const Color(0xffb9f56a)..style=PaintingStyle.stroke..strokeWidth=2);
    for(var i=0;i<nodes.length;i++){
      final n=nodes[i],p=Offset(n[0]*size.width,n[1]*size.height),v=Offset(n[2]*size.width,n[3]*size.height);
      if(i==selected){final incoming=n.length==6?Offset(n[4]*size.width,n[5]*size.height):-v;c.drawLine(p+incoming,p,Paint()..color=Colors.cyanAccent..strokeWidth=1);c.drawLine(p,p+v,Paint()..color=Colors.cyanAccent..strokeWidth=1);c.drawCircle(p+incoming,4,Paint()..color=Colors.cyanAccent);c.drawCircle(p+v,4,Paint()..color=Colors.cyanAccent);}
      c.drawCircle(p,5,Paint()..color=i==selected?Colors.white:const Color(0xffb9f56a));
    }
  }
  @override bool shouldRepaint(covariant _VectorPreview old)=>true;
}
List<Map<String,dynamic>> readMaskStrokes(dynamic raw){
  if(raw is! List)return [];
  final result=<Map<String,dynamic>>[];
  for(final s in raw.whereType<Map>().take(100)){
    final points=s['points'];if(points is! List)continue;
    final valid=points.whereType<List>().where((p)=>p.length==2&&p.every((v)=>v is num&&v.isFinite)).take(1000).map((p)=>p.map((v)=>(v as num).toDouble().clamp(0,1).toDouble()).toList()).toList();
    if(valid.isEmpty)continue;
    double n(String k,double fallback,double lo,double hi)=>s[k] is num&&(s[k] as num).isFinite?(s[k] as num).toDouble().clamp(lo,hi).toDouble():fallback;
    result.add({'restore':s['restore']==true,'radius':n('radius',.05,.005,.5),'feather':n('feather',.3,0,1),'points':valid});
  }
  return result;
}
/// Caller isolates the artwork; composite an editable alpha mask over it.
void applyImageMask(Canvas c,Rect b,List<Map<String,dynamic>> strokes,{bool inverted=false,double strength=1}){
  strength=strength.clamp(0,1).toDouble();
  if(strength==0||(strokes.isEmpty&&!inverted))return;
  c.saveLayer(b,Paint()..blendMode=BlendMode.dstIn);
  if(strength<1){
    c.drawRect(b,Paint()..color=Colors.white.withOpacity(1-strength));
    c.saveLayer(b,Paint()..blendMode=BlendMode.plus..color=Colors.white.withOpacity(strength));
  }
  if(!inverted)c.drawRect(b,Paint()..color=Colors.white);
  final unit=math.min(b.width,b.height);
  for(final s in strokes){
    final points=s['points'] as List;final radius=(s['radius'] as num).toDouble()*unit,feather=(s['feather'] as num).toDouble();
    Offset at(List p)=>Offset(b.left+(p[0] as num).toDouble()*b.width,b.top+(p[1] as num).toDouble()*b.height);
    final first=at(points.first as List);
    final pen=Paint()..color=Colors.white..blendMode=((s['restore']==true)!=inverted?BlendMode.srcOver:BlendMode.dstOut)..strokeCap=StrokeCap.round..strokeJoin=StrokeJoin.round..strokeWidth=radius*2;
    if(feather>0)pen.maskFilter=MaskFilter.blur(BlurStyle.normal,math.max(.1,radius*feather*.5));
    if(points.length==1){c.drawCircle(first,radius,pen);}else{
      final path=Path()..moveTo(first.dx,first.dy);
      for(final pt in points.skip(1)){final p=at(pt as List);path.lineTo(p.dx,p.dy);}
      pen.style=PaintingStyle.stroke;c.drawPath(path,pen);
    }
  }
  if(strength<1)c.restore();
  c.restore();
}
class ImageMaskDialog extends StatefulWidget{
  const ImageMaskDialog({super.key,required this.aspect,required this.initial,required this.paintImage,this.inverted=false,this.strength=1});
  final bool inverted;final double strength;
  final double aspect;final List<Map<String,dynamic>> initial;
  final void Function(Canvas,Rect) paintImage;
  @override State<ImageMaskDialog> createState()=>_ImageMaskDialogState();
}
class _ImageMaskDialogState extends State<ImageMaskDialog>{
  late List<Map<String,dynamic>> strokes=readMaskStrokes(widget.initial);
  final removed=<Map<String,dynamic>>[];
  bool restore=false;double radius=.06,feather=.3;int? current;
  List<double> point(Offset p,Size s)=>[(p.dx/s.width).clamp(0,1).toDouble(),(p.dy/s.height).clamp(0,1).toDouble()];
  void start(Offset p,Size size){current=null;if(strokes.length>=100)return;setState((){removed.clear();strokes.add({'restore':restore,'radius':radius,'feather':feather,'points':<List<double>>[point(p,size)]});current=strokes.length-1;});}
  void move(Offset p,Size s){if(current==null)return;final points=strokes[current!]['points'] as List;if(points.length<1000)setState(()=>points.add(point(p,s)));}
  @override Widget build(BuildContext context)=>AlertDialog(scrollable:true,title:const Text('Image mask'),content:SizedBox(width:340,child:Column(mainAxisSize:MainAxisSize.min,children:[
    Text(widget.inverted?'Inverted mask: Erase reveals and Restore hides. Original stays unchanged.':'Paint to erase or restore. Your original image remains unchanged.'),
    Row(children:[Expanded(child:ChoiceChip(label:const Text('Erase'),selected:!restore,onSelected:(_)=>setState(()=>restore=false))),Expanded(child:ChoiceChip(label:const Text('Restore'),selected:restore,onSelected:(_)=>setState(()=>restore=true)))]),
    LayoutBuilder(builder:(ctx,limits){
      final width=limits.maxWidth,aspect=widget.aspect.clamp(.1,10).toDouble(),height=math.min(260.0,width/aspect),w=math.min(width,height*aspect);
      return Center(child:SizedBox(width:w,height:height,child:GestureDetector(behavior:HitTestBehavior.opaque,
        onTapUp:(d){start(d.localPosition,Size(w,height));current=null;},onPanStart:(d)=>start(d.localPosition,Size(w,height)),onPanUpdate:(d)=>move(d.localPosition,Size(w,height)),onPanEnd:(_)=>current=null,onPanCancel:()=>current=null,
        child:CustomPaint(painter:_MaskPreview(widget.paintImage,strokes,widget.inverted,widget.strength)))));
    }),
    Text('Brush size: ${(radius*200).round()}%'),Slider(min:.005,max:.25,value:radius,onChanged:(v)=>setState(()=>radius=v)),
    Text('Feather: ${(feather*100).round()}%'),Slider(min:0,max:1,value:feather,onChanged:(v)=>setState(()=>feather=v)),
    SingleChildScrollView(scrollDirection:Axis.horizontal,child:Row(children:[
      TextButton.icon(onPressed:strokes.isEmpty?null:()=>setState(()=>removed.add(strokes.removeLast())),icon:const Icon(Icons.undo),label:const Text('Undo')),
      TextButton.icon(onPressed:removed.isEmpty?null:()=>setState(()=>strokes.add(removed.removeLast())),icon:const Icon(Icons.redo),label:const Text('Redo')),
      TextButton(onPressed:()=>setState((){strokes.clear();removed.clear();}),child:const Text('Reset')),
    ])),
  ])),actions:[TextButton(onPressed:()=>Navigator.pop(context),child:const Text('Cancel')),FilledButton(onPressed:()=>Navigator.pop(context,strokes),child:const Text('Apply'))]);
}
class _MaskPreview extends CustomPainter{
  _MaskPreview(this.paintImage,this.strokes,this.inverted,this.strength);
  final bool inverted;final double strength;
  final void Function(Canvas,Rect) paintImage;final List<Map<String,dynamic>> strokes;
  @override void paint(Canvas c,Size size){
    final b=Offset.zero&size;c.save();c.clipRect(b);
    for(double y=0;y<size.height;y+=12){for(double x=0;x<size.width;x+=12){c.drawRect(Rect.fromLTWH(x,y,12,12),Paint()..color=(x~/12+y~/12).isEven?const Color(0xff49505a):const Color(0xff30363e));}}
    c.saveLayer(b,Paint());paintImage(c,b);applyImageMask(c,b,strokes,inverted:inverted,strength:strength);c.restore();c.restore();
  }
  @override bool shouldRepaint(covariant _MaskPreview old)=>true;
}

/// Sample arbitrary Flutter paths for durable editable vector contours.
/// Bound the count for mobile memory and preserve contour winding.
List<List<List<double>>> sampleContours(Path path,Rect bounds,{int maxPoints=16000}){
  if(bounds.width<=0||bounds.height<=0)return [];
  final metrics=path.computeMetrics().toList();
  final length=metrics.fold<double>(0,(sum,m)=>sum+m.length);
  final step=math.max(1.0,length/math.max(1,maxPoints-metrics.length*2));
  final result=<List<List<double>>>[];int total=0;
  for(final m in metrics){
    if(m.length<=0)continue;
    final count=math.max(1,(m.length/step).ceil());
    final contour=<List<double>>[];
    for(var i=0;i<=count;i++){
      if(++total>maxPoints)throw const FormatException('Path too complex');
      final pt=m.getTangentForOffset(m.length*i/count)?.position;
      if(pt!=null)contour.add([(pt.dx-bounds.left)/bounds.width,(pt.dy-bounds.top)/bounds.height]);
    }
    if(contour.length>2)result.add(contour);
  }
  return result;
}
Path contourPath(dynamic raw,Rect bounds,{bool evenOdd=false}){
  final path=Path()..fillType=evenOdd?PathFillType.evenOdd:PathFillType.nonZero;
  if(raw is! List)return path;
  int remaining=16000;
  for(final c in raw.whereType<List>().take(1024)){
    final points=<Offset>[];
    for(final p in c.whereType<List>()){
      if(remaining--<=0)break;
      if(p.length!=2||!p.every((n)=>n is num&&n.isFinite))continue;
      points.add(Offset(bounds.left+(p[0] as num).toDouble().clamp(-2,3)*bounds.width,bounds.top+(p[1] as num).toDouble().clamp(-2,3)*bounds.height));
    }
    if(points.length>2)path.addPolygon(points,true);
    if(remaining<=0)break;
  }
  return path;
}
String svgPathData(Path path,{int limit=20000}){
  final metrics=path.computeMetrics().toList();
  final length=metrics.fold<double>(0,(s,m)=>s+m.length);
  final step=math.max(.75,length/math.max(1,limit-metrics.length*2));
  final out=StringBuffer();int points=0;
  String n(double v)=>v.toStringAsFixed(3);
  for(final m in metrics){
    if(m.length<=0)continue;
    final count=math.max(1,(m.length/step).ceil());
    for(var i=0;i<=count;i++){
      if(++points>limit)throw const FormatException('SVG path too complex');
      final pt=m.getTangentForOffset(m.length*i/count)?.position;
      if(pt!=null)out.write('${i==0?'M':'L'}${n(pt.dx)} ${n(pt.dy)} ');
    }
    if(m.isClosed)out.write('Z ');
  }
  return out.toString().trim();
}
