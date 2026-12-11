import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

Color? parseStudioHex(String raw){
  final s=raw.trim().replaceFirst(RegExp(r'^#'),'');
  if(!RegExp(r'^[0-9a-fA-F]{6}$|^[0-9a-fA-F]{8}$').hasMatch(s))return null;
  final value=int.parse(s,radix:16);
  return Color(s.length==6?value|0xff000000:value);
}
double hueAt(Offset point,Offset center)=>((math.atan2(point.dy-center.dy,point.dx-center.dx)*180/math.pi)+360)%360;

class StudioColorDialog extends StatefulWidget{
  const StudioColorDialog({super.key,required this.title,required this.initial,this.recent=const []});
  final String title;final Color initial;final List<int> recent;
  @override State<StudioColorDialog> createState()=>_StudioColorDialogState();
}
class _StudioColorDialogState extends State<StudioColorDialog>{
  late HSVColor hsv=HSVColor.fromColor(widget.initial);
  late final TextEditingController hex=TextEditingController(text:widget.initial.value.toRadixString(16).padLeft(8,'0').toUpperCase());
  bool rgb=false,invalid=false;
  @override void dispose(){hex.dispose();super.dispose();}
  void setColor(HSVColor color,{bool sync=true}){setState((){hsv=color;invalid=false;if(sync)hex.text=color.toColor().value.toRadixString(16).padLeft(8,'0').toUpperCase();});}
  Widget swatches(List<int> colors)=>SingleChildScrollView(
    scrollDirection:Axis.horizontal,
    child:Row(children:[
      for(final value in colors)Padding(
        padding:const EdgeInsets.only(right:7),
        child:Semantics(
          button:true,label:'Color ${value.toRadixString(16).padLeft(8,'0')}',
          child:InkWell(
            onTap:()=>setColor(HSVColor.fromColor(Color(value))),
            borderRadius:BorderRadius.circular(8),
            child:Container(width:36,height:36,decoration:BoxDecoration(
              color:Color(value),
              border:Border.all(color:Theme.of(context).colorScheme.outline),
              borderRadius:BorderRadius.circular(8),
            )),
          ),
        ),
      ),
    ]),
  );
  Widget slider(String label,double value,double max,ValueChanged<double> onChanged)=>Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
    Row(children:[Expanded(child:Text(label,style:const TextStyle(fontSize:12))),Text(value.round().toString(),style:const TextStyle(fontSize:12))]),
    Slider(min:0,max:max,value:value.clamp(0,max).toDouble(),onChanged:onChanged),
  ]);
  @override Widget build(BuildContext context){
    final color=hsv.toColor();
    return AlertDialog(scrollable:true,title:Text(widget.title),content:SizedBox(width:340,child:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      Center(child:ConstrainedBox(constraints:const BoxConstraints(maxWidth:230),child:AspectRatio(aspectRatio:1,child:LayoutBuilder(builder:(ctx,b){
        final size=Size(b.maxWidth,b.maxHeight),center=size.center(Offset.zero),radius=size.width/2,side=radius*.92,field=Rect.fromCenter(center:center,width:side,height:side);
        return _ColorGesture(size:size,field:field,hsv:hsv,onHue:(v)=>setColor(hsv.withHue(v)),onSV:(s,v)=>setColor(hsv.withSaturation(s).withValue(v)));
      })))),
      const SizedBox(height:12),
      SizedBox(height:42,child:Row(children:[
        Expanded(child:CustomPaint(painter:_ColorChip(widget.initial),child:const SizedBox.expand())),
        const SizedBox(width:6),
        Expanded(child:CustomPaint(painter:_ColorChip(color),child:const SizedBox.expand())),
      ])),
      const SizedBox(height:8),
      TextField(controller:hex,maxLength:9,inputFormatters:[FilteringTextInputFormatter.allow(RegExp('[#0-9a-fA-F]'))],decoration:InputDecoration(labelText:'RGB / ARGB hex',counterText:'',errorText:invalid?'Enter 6 or 8 hex digits':null),onChanged:(v){final parsed=parseStudioHex(v);if(parsed==null){setState(()=>invalid=true);}else{setColor(HSVColor.fromColor(parsed),sync:false);}}),
      const SizedBox(height:8),
      SegmentedButton<bool>(segments:const [ButtonSegment(value:false,label:Text('HSV')),ButtonSegment(value:true,label:Text('RGB'))],selected:{rgb},onSelectionChanged:(v)=>setState(()=>rgb=v.first)),
      if(rgb)...[
        for(final i in [0,1,2])slider(['Red','Green','Blue'][i],[color.red,color.green,color.blue][i].toDouble(),255,(v){final c=[color.red,color.green,color.blue];c[i]=v.round();setColor(HSVColor.fromColor(Color.fromARGB(color.alpha,c[0],c[1],c[2])));}),
      ]else...[
        slider('Hue',hsv.hue,360,(v)=>setColor(hsv.withHue(v))),
        slider('Saturation',hsv.saturation*100,100,(v)=>setColor(hsv.withSaturation(v/100))),
        slider('Brightness',hsv.value*100,100,(v)=>setColor(hsv.withValue(v/100))),
      ],
      slider('Opacity',hsv.alpha*100,100,(v)=>setColor(hsv.withAlpha(v/100))),
      const Text('Swatches',style:TextStyle(fontSize:12)),const SizedBox(height:6),
      swatches([0xffffffff,0xff000000,0xffb9f56a,0xffff5252,0xff7c4dff,0xff2196f3,0xffffd740,0xffff80ab,0x00000000]),
      if(widget.recent.isNotEmpty)...[const SizedBox(height:12),const Text('Recent colors',style:TextStyle(fontSize:12)),const SizedBox(height:6),swatches(widget.recent)],
    ])),actions:[TextButton(onPressed:()=>setColor(HSVColor.fromColor(widget.initial)),child:const Text('Reset')),TextButton(onPressed:()=>Navigator.pop(context),child:const Text('Cancel')),FilledButton(onPressed:invalid?null:()=>Navigator.pop(context,color.value),child:const Text('Apply'))]);
  }
}
class _ColorGesture extends StatefulWidget{
  const _ColorGesture({required this.size,required this.field,required this.hsv,required this.onHue,required this.onSV});
  final Size size;final Rect field;final HSVColor hsv;final ValueChanged<double> onHue;final void Function(double,double) onSV;
  @override State<_ColorGesture> createState()=>_ColorGestureState();
}
class _ColorGestureState extends State<_ColorGesture>{
  bool ring=false;
  void move(Offset p){final center=widget.size.center(Offset.zero),r=widget.field;if(ring){widget.onHue(hueAt(p,center));}else{widget.onSV(((p.dx-r.left)/r.width).clamp(0,1).toDouble(),(1-(p.dy-r.top)/r.height).clamp(0,1).toDouble());}}
  void start(Offset p){ring=!widget.field.inflate(4).contains(p)&&(p-widget.size.center(Offset.zero)).distance>widget.size.width*.365;move(p);}
  @override Widget build(BuildContext context)=>GestureDetector(behavior:HitTestBehavior.opaque,onTapDown:(d)=>start(d.localPosition),onPanStart:(d)=>start(d.localPosition),onPanUpdate:(d)=>move(d.localPosition),child:CustomPaint(painter:_WheelPainter(widget.hsv,widget.field)));
}
class _WheelPainter extends CustomPainter{
  _WheelPainter(this.hsv,this.field);final HSVColor hsv;final Rect field;
  @override void paint(Canvas c,Size size){
    final center=size.center(Offset.zero),radius=size.width/2,ring=Rect.fromCircle(center:center,radius:radius*.85);
    final rainbow=List.generate(7,(i)=>HSVColor.fromAHSV(1,(i*60).toDouble()%360,1,1).toColor());
    c.drawCircle(center,radius*.85,Paint()..style=PaintingStyle.stroke..strokeWidth=radius*.23..shader=SweepGradient(colors:rainbow).createShader(ring));
    final hue=hsv.withAlpha(1).withSaturation(1).withValue(1).toColor();
    c.drawRect(field,Paint()..shader=LinearGradient(colors:[Colors.white,hue]).createShader(field));
    c.drawRect(field,Paint()..shader=const LinearGradient(begin:Alignment.topCenter,end:Alignment.bottomCenter,colors:[Colors.transparent,Colors.black]).createShader(field));
    final radians=hsv.hue*math.pi/180,point=center+Offset(math.cos(radians),math.sin(radians))*radius*.85;
    final sv=Offset(field.left+field.width*hsv.saturation,field.top+field.height*(1-hsv.value));
    for(final p in [point,sv]){c.drawCircle(p,7,Paint()..color=Colors.black..style=PaintingStyle.stroke..strokeWidth=4);c.drawCircle(p,7,Paint()..color=Colors.white..style=PaintingStyle.stroke..strokeWidth=2);}
  }
  @override bool shouldRepaint(covariant _WheelPainter old)=>old.hsv!=hsv||old.field!=field;
}
class _ColorChip extends CustomPainter{
  _ColorChip(this.color);final Color color;
  @override void paint(Canvas c,Size size){c.save();c.clipRRect(RRect.fromRectAndRadius(Offset.zero&size,const Radius.circular(8)));for(double y=0;y<size.height;y+=8){for(double x=0;x<size.width;x+=8){c.drawRect(Rect.fromLTWH(x,y,8,8),Paint()..color=((x~/8+y~/8).isEven?Colors.grey.shade300:Colors.grey.shade600));}}c.drawRect(Offset.zero&size,Paint()..color=color);c.restore();}
  @override bool shouldRepaint(covariant _ColorChip old)=>old.color!=color;
}
