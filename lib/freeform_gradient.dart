import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';

class GradientPoint{
  const GradientPoint(this.position,this.color,[this.influence=1]);
  final Offset position;final Color color;final double influence;
  GradientPoint copy({Offset? position,Color? color,double? influence})=>GradientPoint(position??this.position,color??this.color,influence??this.influence);
  Map<String,dynamic> toJson()=>{'x':position.dx,'y':position.dy,'color':color.value,'influence':influence};
}
List<GradientPoint> readGradientPoints(dynamic raw,{List<int> fallback=const [0xff7c4dff,0xff36d1dc,0xffff75a0,0xff182952]}){
  final out=<GradientPoint>[];
  if(raw is List){
    for(final n in raw.whereType<Map>().take(12)){
      final x=n['x'],y=n['y'],c=n['color'],i=n['influence'];
      if(x is! num||y is! num||!x.isFinite||!y.isFinite||c is! int)continue;
      out.add(GradientPoint(Offset(x.toDouble().clamp(0,1).toDouble(),y.toDouble().clamp(0,1).toDouble()),Color(c.clamp(0,0xffffffff).toInt()),i is num&&i.isFinite?i.toDouble().clamp(.1,4).toDouble():1));
    }
  }
  if(out.length>=2)return out;
  final corners=[const Offset(.1,.1),const Offset(.9,.1),const Offset(.1,.9),const Offset(.9,.9)];
  final colors=fallback.length>=4?fallback:const [0xff7c4dff,0xff36d1dc,0xffff75a0,0xff182952];
  return List.generate(4,(i)=>GradientPoint(corners[i],Color(colors[i])));
}
Color freeformColor(List<GradientPoint> points,Offset position,double power){
  if(points.isEmpty)return Colors.transparent;
  double weight=0,alpha=0,r=0,g=0,b=0;
  final exponent=power.clamp(1,5)/2;
  for(final n in points){
    final d=(n.position-position).distanceSquared;
    if(d<1e-10)return n.color;
    final w=n.influence/math.pow(d,exponent).toDouble(),a=n.color.alpha/255;
    weight+=w;alpha+=w*a;r+=w*a*n.color.red;g+=w*a*n.color.green;b+=w*a*n.color.blue;
  }
  if(alpha<=0||weight<=0)return Colors.transparent;
  int byte(double x)=>x.round().clamp(0,255).toInt();
  return Color.fromARGB(byte(alpha/weight*255),byte(r/alpha),byte(g/alpha),byte(b/alpha));
}
void drawFreeform(Canvas c,Rect bounds,List<GradientPoint> points,double power,{bool preview=false}){
  if(bounds.isEmpty||points.isEmpty)return;
  final n=preview?12:36,positions=<Offset>[],colors=<Color>[],indices=<int>[];
  for(var y=0;y<=n;y++){for(var x=0;x<=n;x++){
    final u=x/n,v=y/n;positions.add(Offset(bounds.left+u*bounds.width,bounds.top+v*bounds.height));colors.add(freeformColor(points,Offset(u,v),power));
  }}
  for(var y=0;y<n;y++){for(var x=0;x<n;x++){final i=y*(n+1)+x;indices.addAll([i,i+1,i+n+1,i+1,i+n+2,i+n+1]);}}
  final mesh=ui.Vertices(ui.VertexMode.triangles,positions,colors:colors,indices:indices);
  c.drawVertices(mesh,BlendMode.modulate,Paint()..color=Colors.white);
}
class FreeformResult{
  const FreeformResult(this.points,this.power);
  final List<GradientPoint> points;final double power;
}
class FreeformGradientDialog extends StatefulWidget{
  const FreeformGradientDialog({super.key,required this.initial,required this.power});
  final List<GradientPoint> initial;final double power;
  @override State<FreeformGradientDialog> createState()=>_FreeformGradientDialogState();
}
class _FreeformGradientDialogState extends State<FreeformGradientDialog>{
  late List<GradientPoint> points=List.of(widget.initial);
  late double power=widget.power;
  int selected=0;
  final hex=TextEditingController();
  @override void initState(){super.initState();syncHex();}
  @override void dispose(){hex.dispose();super.dispose();}
  void syncHex(){hex.text=points[selected].color.value.toRadixString(16).padLeft(8,'0').toUpperCase();}
  void select(int index){setState((){selected=index;syncHex();});}
  void update(GradientPoint node,{bool sync=true}){setState((){points=List<GradientPoint>.of(points);points[selected]=node;if(sync)syncHex();});}
  Offset normalized(Offset p,Size s)=>Offset((p.dx/s.width).clamp(0,1).toDouble(),(p.dy/s.height).clamp(0,1).toDouble());
  void hit(Offset p,Size s){
    int index=selected;double best=double.infinity;
    for(var i=0;i<points.length;i++){final q=points[i].position,d=(Offset(q.dx*s.width,q.dy*s.height)-p).distanceSquared;if(d<best){best=d;index=i;}}
    select(index);
  }
  void add(){if(points.length>=12)return;setState((){points=[...points,GradientPoint(const Offset(.5,.5),points[selected].color)];selected=points.length-1;syncHex();});}
  void remove(){if(points.length<=2)return;setState((){points=List.of(points)..removeAt(selected);selected=selected.clamp(0,points.length-1).toInt();syncHex();});}
  @override Widget build(BuildContext context){
    final n=points[selected],hsl=HSLColor.fromColor(n.color);
    return AlertDialog(scrollable:true,insetPadding:const EdgeInsets.symmetric(horizontal:12,vertical:8),titlePadding:const EdgeInsets.fromLTRB(16,8,4,0),contentPadding:const EdgeInsets.fromLTRB(12,6,12,0),actionsPadding:const EdgeInsets.fromLTRB(8,0,8,6),title:Row(children:[Expanded(child:Text('Freeform gradient',maxLines:1,overflow:TextOverflow.ellipsis,style:Theme.of(context).textTheme.titleMedium)),IconButton(tooltip:'Close gradient editor',onPressed:()=>Navigator.pop(context),icon:const Icon(Icons.close,size:20))]),content:SizedBox(width:340,child:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      const Text('Select a color point and drag it to reposition. Add up to 12 points.',style:TextStyle(fontSize:12)),
      const SizedBox(height:8),
      AspectRatio(aspectRatio:1.3,child:LayoutBuilder(builder:(ctx,c){
        final size=Size(c.maxWidth,c.maxHeight);
        return ClipRRect(borderRadius:BorderRadius.circular(10),child:GestureDetector(behavior:HitTestBehavior.opaque,onTapUp:(d)=>hit(d.localPosition,size),onPanStart:(d)=>hit(d.localPosition,size),onPanUpdate:(d)=>update(points[selected].copy(position:normalized(d.localPosition,size)),sync:false),child:CustomPaint(painter:_GradientPreview(points,power,selected))));
      })),
      SingleChildScrollView(scrollDirection:Axis.horizontal,child:Row(children:[
        for(var i=0;i<points.length;i++)Padding(padding:const EdgeInsets.all(4),child:InkWell(onTap:()=>select(i),child:Container(width:34,height:34,alignment:Alignment.center,decoration:BoxDecoration(color:points[i].color,shape:BoxShape.circle,border:Border.all(color:selected==i?Colors.white:Colors.white38,width:selected==i?3:1)),child:Text('${i+1}',style:TextStyle(fontSize:12,color:points[i].color.computeLuminance()>.45?Colors.black:Colors.white))))),
      ])),
      SingleChildScrollView(scrollDirection:Axis.horizontal,child:Row(children:[
        IconButton(tooltip:'Add gradient point',onPressed:points.length<12?add:null,icon:const Icon(Icons.add)),
        IconButton(tooltip:'Remove gradient point',onPressed:points.length>2?remove:null,icon:const Icon(Icons.remove_circle_outline)),
        IconButton(tooltip:'Reset gradient',onPressed:()=>setState((){points=List.of(widget.initial);power=widget.power;selected=0;syncHex();}),icon:const Icon(Icons.restart_alt)),
      ])),
      TextField(controller:hex,maxLength:8,decoration:const InputDecoration(labelText:'AARRGGBB or RRGGBB',counterText:''),onChanged:(value){final parsed=int.tryParse(value,radix:16);if(parsed!=null&&(value.length==6||value.length==8))update(points[selected].copy(color:Color(value.length==6?parsed|0xff000000:parsed)),sync:false);}),
      for(final item in [('Hue',hsl.hue,360.0),('Saturation',hsl.saturation,1.0),('Lightness',hsl.lightness,1.0),('Alpha',hsl.alpha,1.0)])
        Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(item.$1,style:const TextStyle(fontSize:12)),Slider(value:item.$2.clamp(0,item.$3).toDouble(),max:item.$3,onChanged:(v)=>update(n.copy(color:(switch(item.$1){'Hue'=>hsl.withHue(v),'Saturation'=>hsl.withSaturation(v),'Lightness'=>hsl.withLightness(v),_=>hsl.withAlpha(v)}).toColor())))]),
      Text('Influence: ${n.influence.toStringAsFixed(1)}',style:const TextStyle(fontSize:12)),Slider(value:n.influence,min:.1,max:4,onChanged:(v)=>update(n.copy(influence:v),sync:false)),
      Text('Falloff: ${power.toStringAsFixed(1)}',style:const TextStyle(fontSize:12)),Slider(value:power,min:1,max:5,onChanged:(v)=>setState(()=>power=v)),
    ])),actions:[FilledButton.icon(onPressed:()=>Navigator.pop(context,FreeformResult(points,power)),icon:const Icon(Icons.check,size:18),label:const Text('Apply'))]);
  }
}
class _GradientPreview extends CustomPainter{
  _GradientPreview(this.points,this.power,this.selected);
  final List<GradientPoint> points;final double power;final int selected;
  @override void paint(Canvas c,Size size){
    final rect=Offset.zero&size;
    for(double y=0;y<size.height;y+=12){for(double x=0;x<size.width;x+=12){c.drawRect(Rect.fromLTWH(x,y,12,12),Paint()..color=(x~/12+y~/12).isEven?const Color(0xff474b54):const Color(0xff292e34));}}
    drawFreeform(c,rect,points,power,preview:true);
    for(var i=0;i<points.length;i++){final n=points[i],p=Offset(n.position.dx*size.width,n.position.dy*size.height);c.drawCircle(p,10,Paint()..color=Colors.black54);c.drawCircle(p,8,Paint()..color=n.color);c.drawCircle(p,9,Paint()..color=(i==selected?Colors.white:Colors.white70)..style=PaintingStyle.stroke..strokeWidth=(i==selected?3.0:1.0));}
  }
  @override bool shouldRepaint(covariant _GradientPreview old)=>true;
}
