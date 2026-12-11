import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'model.dart';
import 'procedural_textures.dart';

const patternNames=['None','Dots','Stripes','Checker','Grid','Concentric','Waves',...textureNames];
const patternKeys=['fillPattern','fillPatternColor','fillPatternSpacing','fillPatternDensity','fillPatternOpacity','fillPatternAngle',...textureExtraKeys];
bool hasFillPattern(Layer l)=>patternNames.skip(1).contains(l.option('fillPattern','None'))&&l.number('fillPatternOpacity',.45,0,1)>0;
void drawFillPattern(Canvas c,Rect bounds,Layer l,{bool preview=false}){
  if(!hasFillPattern(l)||bounds.isEmpty||!bounds.width.isFinite||!bounds.height.isFinite)return;
  if(isProceduralTexture(l.option('fillPattern','None'))){drawProceduralTexture(c,bounds,l);return;}
  final pattern=l.option('fillPattern','None'),density=l.number('fillPatternDensity',.35,.05,.95);
  final color=Color(l.color('fillPatternColor',0xffffffff));
  final paint=Paint()..color=color.withOpacity(color.opacity*l.number('fillPatternOpacity',.45,0,1));
  final center=bounds.center;
  final span=math.sqrt(bounds.width*bounds.width+bounds.height*bounds.height);
  final step=math.max(l.number('fillPatternSpacing',36,6,240),span/100);
  final n=(span/step/2).ceil()+1;
  c.save();c.clipRect(bounds);c.translate(center.dx,center.dy);c.rotate(rad(l.number('fillPatternAngle',0,0,360)));
  final edge=n*step;
  switch(pattern){
    case 'Dots':
    case 'Checker':
      for(var y=-n;y<=n;y++){for(var x=-n;x<=n;x++){
        if(pattern=='Dots'){c.drawCircle(Offset(x*step,y*step),step*density/2,paint);}
        else if((x+y).isEven){c.drawRect(Rect.fromCenter(center:Offset(x*step,y*step),width:step*density,height:step*density),paint);}
      }}break;
    case 'Stripes':
    case 'Grid':
      paint.strokeWidth=step*density;paint.style=PaintingStyle.stroke;
      for(var i=-n;i<=n;i++){c.drawLine(Offset(i*step,-edge),Offset(i*step,edge),paint);if(pattern=='Grid')c.drawLine(Offset(-edge,i*step),Offset(edge,i*step),paint);}
      break;
    case 'Concentric':
      paint.style=PaintingStyle.stroke;paint.strokeWidth=step*density;
      for(var i=1;i<=n;i++){c.drawCircle(Offset.zero,i*step,paint);}break;
    case 'Waves':
      paint.style=PaintingStyle.stroke;paint.strokeWidth=step*density*.7;
      for(var y=-n;y<=n;y++){
        final path=Path();for(var x=-n*4;x<=n*4;x++){final px=x*step/4,py=y*step+math.sin(x*math.pi/4)*step*.28;if(x==-n*4){path.moveTo(px,py);}else{path.lineTo(px,py);}}c.drawPath(path,paint);
      }break;
  }
  c.restore();
}
const harmonyNames=['Complementary','Analogous','Triadic','Split complementary','Tetradic'];
List<int> harmonyColors(Color base,String mode){
  final h=HSLColor.fromColor(base).withAlpha(1);
  final offsets=switch(mode){'Analogous'=>[-30.0,0.0,30.0],'Triadic'=>[0.0,120.0,240.0],'Split complementary'=>[0.0,150.0,210.0],'Tetradic'=>[0.0,90.0,180.0,270.0],_=>[0.0,180.0]};
  return offsets.map((d)=>h.withHue((h.hue+d+360)%360).toColor().value).toList();
}
class HarmonyDialog extends StatefulWidget{
  const HarmonyDialog({super.key,required this.initial});
  final Color initial;
  @override State<HarmonyDialog> createState()=>_HarmonyDialogState();
}
class _HarmonyDialogState extends State<HarmonyDialog>{
  late HSLColor base=HSLColor.fromColor(widget.initial).withAlpha(1);
  String mode='Triadic';
  @override Widget build(BuildContext context){
    final palette=harmonyColors(base.toColor(),mode);
    return AlertDialog(scrollable:true,title:const Text('Color harmony'),content:SizedBox(width:320,child:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      SingleChildScrollView(scrollDirection:Axis.horizontal,child:Row(children:[for(final name in harmonyNames)Padding(padding:const EdgeInsets.only(right:6),child:ChoiceChip(label:Text(name),selected:mode==name,onSelected:(_)=>setState(()=>mode=name)))])),
      const SizedBox(height:10),Row(children:[for(final value in palette)Expanded(child:Padding(padding:const EdgeInsets.all(2),child:Column(children:[Container(height:56,decoration:BoxDecoration(color:Color(value),borderRadius:BorderRadius.circular(8))),const SizedBox(height:4),FittedBox(fit:BoxFit.scaleDown,child:Text('#${(value&0xffffff).toRadixString(16).padLeft(6,'0').toUpperCase()}',style:const TextStyle(fontSize:10)))])))]),
      for(final channel in [('Hue',base.hue,360.0),('Saturation',base.saturation,1.0),('Lightness',base.lightness,1.0)])...[
        Text(channel.$1,style:const TextStyle(fontSize:12)),Slider(min:0,max:channel.$3,value:channel.$2,onChanged:(v)=>setState(()=>base=channel.$1=='Hue'?base.withHue(v):channel.$1=='Saturation'?base.withSaturation(v):base.withLightness(v))),
      ],
    ])),actions:[TextButton(onPressed:()=>Navigator.pop(context),child:const Text('Cancel')),FilledButton(onPressed:()=>Navigator.pop(context,palette),child:const Text('Add to palette'))]);
  }
}
