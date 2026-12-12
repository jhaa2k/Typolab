import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'model.dart';
import 'renderer.dart';

/// A text appearance recipe. It does not replace a layer or alter its content,
/// identity, size, position, transform, group, or rich-text runs.
class StudioTypePreset {
  const StudioTypePreset(this.name,this.category,this.description,this._family,
      this._variant,this.foreground,this.background);
  final String name,category,description;
  final int _family,_variant,foreground,background;

  void apply(Layer layer){
    if(layer.type!='text'||layer.locked)return;
    final variant=_variant;
    final scale=(layer.size/100).clamp(.25,2.0).toDouble();
    double u(num v)=>v*scale;
    final tint=Color(foreground),base=Color(background);
    final complement=HSLColor.fromColor(tint).withHue((HSLColor.fromColor(tint).hue+115)%360).toColor().value;
    int mix(Color target,double amount)=>Color.lerp(tint,target,amount)!.value;
    final dark=mix(base,.74), soft=mix(Colors.white,.42);
    final extra=layer.extra;
    for(final key in extra.keys.toList()){
      if(const ['outlines','shadows','texture','glow','glowColor','glowOpacity',
        'badge','badgeColor','badgeRadius','badgeStroke','badgeStrokeColor','padL','padR','padT','padB',
        'reflection','reflectionOpacity','reflectionOffset','reflectionFade','strike',
        'gradientType','gradientColors','gradientStops','gradientX','gradientY','gradientSpread','gradientRepeat',
        'meshTL','meshTR','meshBL','meshBR','freeformPoints','freeformPower',
        'innerHighlight','innerShade','innerWidth','innerAngle','innerSoftness','innerLightColor','innerShadeColor'].contains(key)
        ||key.startsWith('pxOrnament')||key.startsWith('pxDepth')||key.startsWith('pxReflection'))extra.remove(key);
    }
    layer
      ..font=(_family==0?'serif':_family==6&&variant.isEven?'monospace':'Poppins')
      ..fill=foreground..fill2=complement..gradient=false..gradientAngle=0
      ..weight=(_family==6?2+variant%4:_family==0?3+variant%4:6+variant%3)
      ..italic=false..underline=false..spacing=0..leading=1.12
      ..stroke=0..strokeColor=dark..shadow=0..shadowX=0..shadowY=0..shadowColor=dark
      ..depth=0..depthColor=dark..light=135;
    void shade(num amount,num x,num y,[int? color]){
      layer..shadow=u(amount).clamp(0,100).toDouble()
        ..shadowX=u(x)..shadowY=u(y)
        ..shadowColor=color??dark;
    }
    void stroke(num amount,[int? color]){
      layer..stroke=u(amount).clamp(0,40).toDouble()..strokeColor=color??dark;
    }
    void gradient(String type,num angle,{List<int>? colors,List<double>? stops}){
      layer..gradient=true..gradientAngle=angle.toDouble();
      extra['gradientType']=type;
      if(colors!=null){extra['gradientColors']=colors;extra['gradientStops']=stops??List.generate(colors.length,(i)=>i/(colors.length-1));}
    }
    void accentLine(String placement,String style,num width,num offset){
      extra.addAll({'pxOrnament':placement,'pxOrnamentStyle':style,'pxOrnamentWidth':u(width).clamp(1,24).toDouble(),
        'pxOrnamentOffset':u(offset),'pxOrnamentColor':soft,'pxOrnamentInset':.04,'pxOrnamentOpacity':.9});
    }
    void badge(num radius,num padding,{num border=0}){
      extra.addAll({'badge':true,'badgeColor':background,'badgeRadius':u(radius),'badgeStroke':u(border),
        'badgeStrokeColor':mix(Colors.white,.1),'padL':u(padding),'padR':u(padding),
        'padT':u(padding/2),'padB':u(padding/2)});
    }
    switch(_family){
      case 0:
        layer..spacing=u([2,4,-1,6,1,3,8,5][variant])..italic=variant==2||variant==5||variant==6;
        if(variant==1)badge(3,19,border:1);
        if(variant==2)accentLine('Underline','Solid',2,6);
        if(variant==3)accentLine('Overline','Dash',2,5);
        if(variant==4)gradient('Linear',90,colors:[soft,foreground]);
        if(variant==5)shade(0,2,3,base.value);
        if(variant==6){stroke(1,background);shade(2,4,4);}
        if(variant==7)accentLine('Both','Dot',2,8);
        break;
      case 1:
        layer..italic=variant!=1&&variant!=4..spacing=u([1,6,-1,4,2,3,-2,5][variant]);
        if(variant%2==0)stroke(5+variant);
        if(variant==1)shade(0,0,7);
        if(variant==2)extra['outlines']=[{'width':u(13),'color':soft}];
        if(variant==3)accentLine('Underline','Dash',4,8);
        if(variant==4)gradient('Linear',68,colors:[soft,foreground,dark],stops:[0,.54,1]);
        if(variant==5)extra['shadows']=[{'x':u(5),'y':u(3),'blur':0.0,'color':dark},{'x':u(-4),'y':u(4),'blur':0.0,'color':complement}];
        if(variant==6)extra['outlines']=[{'width':u(12),'color':dark},{'width':u(19),'color':soft}];
        if(variant==7)badge(8,16,border:3);
        break;
      case 2:
        layer..depth=u([14,19,12,20,24,28,16,22][variant]).clamp(0,60).toDouble()
          ..light=[35.0,160.0,71.0,132.0,215.0,298.0,94.0,280.0][variant]
          ..spacing=u(variant%3+1)..italic=variant==2||variant==7;
        if(variant==1)extra.addAll({'pxDepthSeparate':true,'pxDepthAngle':20.0});
        if(variant==2)stroke(2);
        if(variant==3)extra.addAll({'pxDepthTwist':17.0,'pxDepthEnd':complement,'pxDepthFade':.7});
        if(variant==4)extra.addAll({'pxDepthTaper':.57,'pxDepthFade':.2});
        if(variant==5)extra.addAll({'pxDepthSpacing':4.0,'pxDepthTaper':1.18});
        if(variant==6)extra.addAll({'reflection':true,'reflectionOpacity':.3,'pxReflectionScale':.48,'reflectionFade':u(52)});
        if(variant==7)gradient('Linear',90,colors:[soft,foreground,dark,soft],stops:[0,.46,.53,1]);
        break;
      case 3:
        layer..spacing=u(variant+1)..fill=soft..italic=variant==0||variant==5;
        extra.addAll({'glow':u(10+4*variant).clamp(0,100).toDouble(),'glowColor':foreground,'glowOpacity':.82});
        if(variant==0||variant==4)stroke(variant==0?2:4,foreground);
        if(variant==1)shade(16,0,0,foreground);
        if(variant==2)extra['shadows']=[{'x':u(-4),'y':0.0,'blur':u(8),'color':complement}];
        if(variant==3||variant==7)gradient('Linear',variant==3?125:95,colors:[soft,foreground,complement],stops:[0,.65,1]);
        if(variant==5)accentLine('Underline','Dash',3,7);
        if(variant==6)badge(14,11,border:1);
        break;
      case 4:
        badge([16,4,6,0,44,60,10,22][variant],[13,16,19,14,18,26,22,19][variant],border:[0,2,4,1,0,2,2,3][variant]);
        layer..spacing=u([1,5,3,2,4,0,1,7][variant])..italic=variant==4||variant==5;
        if(variant==2)layer.font='monospace';
        if(variant==3)accentLine('Underline','Solid',1,4);
        if(variant==4)shade(5,1,2);
        if(variant==6)gradient('Linear',60,colors:[soft,foreground,complement]);
        if(variant==7)accentLine('Both','Dot',1,6);
        break;
      case 5:
        layer..spacing=u(variant%4+1)..fill2=complement..italic=variant==3||variant==7;
        switch(variant){
          case 0:gradient('Linear',90,colors:[soft,foreground,complement]);break;
          case 1:gradient('Radial',40,colors:[soft,foreground,dark]);break;
          case 2:gradient('Mesh',100);extra.addAll({'meshTL':soft,'meshTR':foreground,'meshBL':complement,'meshBR':dark});break;
          case 3:gradient('Radial',100,colors:[foreground,soft,dark]);extra.addAll({'gradientX':.78,'gradientY':.25,'gradientSpread':.72});break;
          case 4:gradient('Linear',35,colors:[foreground,soft,complement]);stroke(2);break;
          case 5:gradient('Linear',155,colors:[soft,foreground,dark,complement,soft],stops:[0,.18,.47,.66,1]);break;
          case 6:gradient('Sweep',105,colors:[soft,foreground,complement,soft]);break;
          default:gradient('Linear',80,colors:[soft,foreground,complement]);layer.depth=u(10);shade(4,0,2);
        }
        break;
      case 6:
        layer..spacing=u([5,8,3,6,2,4,7,1][variant])..leading=[1.1,1.44,1.2,1.05,1.3,1.38,1.16,1.28][variant]..italic=variant==1||variant==5;
        if(variant==0)layer.weight=3;
        if(variant==2)accentLine('Underline','Solid',1,3);
        if(variant==3)badge(0,8,border:1);
        if(variant==4)accentLine('Overline','Solid',1,7);
        if(variant==5)accentLine('Underline','Dash',1,5);
        if(variant==6)accentLine('Overline','Dot',2,4);
        if(variant==7)accentLine('Both','Solid',1,5);
        break;
    }
  }
}

const studioTypePresets=<StudioTypePreset>[
  StudioTypePreset('Bask','Editorial','Quiet serif',0,0,0xffffe4b1,0xff302925),
  StudioTypePreset('Bookplate','Editorial','Framed folio',0,1,0xfff1dcc2,0xff302925),
  StudioTypePreset('Gallery','Editorial','Underlined title',0,2,0xfffbecd1,0xff302925),
  StudioTypePreset('Broadsheet','Editorial','Marked column',0,3,0xfff3e5d0,0xff302925),
  StudioTypePreset('Folio','Editorial','Modern serif',0,4,0xffe6f8ff,0xff302925),
  StudioTypePreset('Letterpress','Editorial','Printed impression',0,5,0xffffd09c,0xff302925),
  StudioTypePreset('Dispatch','Editorial','Wide italic',0,6,0xffddcde9,0xff302925),
  StudioTypePreset('Atelier','Editorial','Ornamented cover',0,7,0xfff7edc6,0xff302925),
  StudioTypePreset('Touchline','Sport','Slanted headline',1,0,0xffefff87,0xff192724),
  StudioTypePreset('Stadium','Sport','Wide stadium title',1,1,0xff63f5a5,0xff192724),
  StudioTypePreset('Breaker','Sport','Hard stroke',1,2,0xffff7548,0xff192724),
  StudioTypePreset('Corner Kick','Sport','Striped underline',1,3,0xfff8f4fa,0xff192724),
  StudioTypePreset('Podium','Sport','Two-tone medal',1,4,0xffffda6b,0xff192724),
  StudioTypePreset('Rally','Sport','Split shadow',1,5,0xff62dcff,0xff192724),
  StudioTypePreset('Overdrive','Sport','Double outline',1,6,0xffd7ff36,0xff192724),
  StudioTypePreset('Final Whistle','Sport','Stage-ready badge',1,7,0xffff9da2,0xff192724),
  StudioTypePreset('Cliff','Dimensional','Solid depth',2,0,0xffd4c3fd,0xff242638),
  StudioTypePreset('Offset Block','Dimensional','Side extrusion',2,1,0xffffc4a5,0xff242638),
  StudioTypePreset('Tilted Type','Dimensional','Slanted face',2,2,0xff87dfb0,0xff242638),
  StudioTypePreset('Twisted Monument','Dimensional','Twisted depth',2,3,0xffffcb73,0xff242638),
  StudioTypePreset('Pillar','Dimensional','Tapered profile',2,4,0xff90d1fa,0xff242638),
  StudioTypePreset('Angled Tower','Dimensional','Wide steps',2,5,0xfff8adba,0xff242638),
  StudioTypePreset('Glass Steps','Dimensional','Reflection base',2,6,0xffd0edff,0xff242638),
  StudioTypePreset('Folded Steel','Dimensional','Gradient-metal face',2,7,0xffdfecf0,0xff242638),
  StudioTypePreset('Arcade Tube','Glow','Sharp tube edge',3,0,0xff70f8e6,0xff211931),
  StudioTypePreset('Night Pulse','Glow','Soft wide glow',3,1,0xffdf9aff,0xff211931),
  StudioTypePreset('Electric Sign','Glow','Two-stage glow',3,2,0xffffa2e4,0xff211931),
  StudioTypePreset('Violet Haze','Glow','Gradient haze',3,3,0xffc3a8ff,0xff211931),
  StudioTypePreset('Aurora Rim','Glow','Luminous border',3,4,0xff7be9f8,0xff211931),
  StudioTypePreset('Laser Wire','Glow','Dash accent',3,5,0xfffcf98e,0xff211931),
  StudioTypePreset('City Halo','Glow','Nested shadows',3,6,0xffff9778,0xff211931),
  StudioTypePreset('Ion Display','Glow','Bright electric face',3,7,0xffa0ffc2,0xff211931),
  StudioTypePreset('Tiny Notice','Badges','Small rounded plate',4,0,0xfffbd9a5,0xff303039),
  StudioTypePreset('Open Ticket','Badges','Open border ticket',4,1,0xffd9f9c8,0xff303039),
  StudioTypePreset('Unit Stamp','Badges','Bold serial tag',4,2,0xfff7e1dc,0xff303039),
  StudioTypePreset('Shelf Tag','Badges','Straight label',4,3,0xffb4e0ff,0xff303039),
  StudioTypePreset('Soft Ribbon','Badges','Soft ribbon badge',4,4,0xffecd5ff,0xff303039),
  StudioTypePreset('Price Mark','Badges','Wide price pill',4,5,0xffe0ffae,0xff303039),
  StudioTypePreset('Match Card','Badges','Two-tone card',4,6,0xfffdcf92,0xff303039),
  StudioTypePreset('Border Pass','Badges','Decorated media pass',4,7,0xffedebf6,0xff303039),
  StudioTypePreset('Blue Hour','Gradient','Vertical sky ramp',5,0,0xffa4cefc,0xff252139),
  StudioTypePreset('Warm Marble','Gradient','Radial center wash',5,1,0xffffd3a0,0xff252139),
  StudioTypePreset('Boreal','Gradient','Polar mesh',5,2,0xff94ead3,0xff252139),
  StudioTypePreset('Reef','Gradient','Offset radial color',5,3,0xff6affdc,0xff252139),
  StudioTypePreset('Blush Fade','Gradient','Fine outline fade',5,4,0xffffadd5,0xff252139),
  StudioTypePreset('Spectrum Slice','Gradient','Multiple color stops',5,5,0xffff9c6d,0xff252139),
  StudioTypePreset('Opal Letter','Gradient','Pearl sweep',5,6,0xffd8d0ff,0xff252139),
  StudioTypePreset('Desert Sky','Gradient','Warm depth fade',5,7,0xfff5b58d,0xff252139),
  StudioTypePreset('Grid Note','Minimal','Monospaced caption',6,0,0xffe5e9ed,0xff282d32),
  StudioTypePreset('Bare Caption','Minimal','Light sparse type',6,1,0xfff0e9d9,0xff282d32),
  StudioTypePreset('Footline','Minimal','Fine baseline',6,2,0xffcdddf8,0xff282d32),
  StudioTypePreset('Micro Index','Minimal','Numbering style',6,3,0xffe9e0fb,0xff282d32),
  StudioTypePreset('Paper Margin','Minimal','Soft upper line',6,4,0xffd7eedc,0xff282d32),
  StudioTypePreset('Clean Division','Minimal','Vertical rhythm',6,5,0xfff4dfbc,0xff282d32),
  StudioTypePreset('Mono Dots','Minimal','Dotted separator',6,6,0xffd0f3f5,0xff282d32),
  StudioTypePreset('Quiet Marker','Minimal','Two-line marking',6,7,0xfff2dee4,0xff282d32),
];

List<StudioTypePreset> searchStudioTypePresets(String query,{String? category}){
  final words=query.toLowerCase().trim().split(RegExp(r'\s+')).where((s)=>s.isNotEmpty);
  return studioTypePresets.where((p)=>(category==null||p.category==category)&&
    words.every('${p.name} ${p.category} ${p.description}'.toLowerCase().contains)).toList(growable:false);
}

class StudioTypePresetDialog extends StatefulWidget {
  const StudioTypePresetDialog({super.key});
  @override State<StudioTypePresetDialog> createState()=>_StudioTypePresetDialogState();
}

class _StudioTypePresetDialogState extends State<StudioTypePresetDialog> {
  String query='';
  String? category;

  @override Widget build(BuildContext context){
    final colors=Theme.of(context).colorScheme;
    final size=MediaQuery.sizeOf(context);
    final inset=MediaQuery.viewInsetsOf(context);
    final avail=math.max(0.0,size.height-inset.vertical-28);
    final options=searchStudioTypePresets(query,category:category);
    final labels=studioTypePresets.map((p)=>p.category).toSet();
    final tileHeight=MediaQuery.textScalerOf(context).scale(14)>20?140.0:116.0;
    return Dialog(
      insetPadding:const EdgeInsets.symmetric(horizontal:12,vertical:10),
      clipBehavior:Clip.antiAlias,
      child: SizedBox(
        width:560,height:math.min(avail*.92,595.0),
        child:LayoutBuilder(builder:(context,box){
          final tiny=box.maxHeight<145;
          final short=box.maxHeight<210;
          final header=Row(children:[
            if(!tiny)Expanded(child:Text('Text presets',maxLines:1,overflow:TextOverflow.ellipsis,style:Theme.of(context).textTheme.titleMedium)),
            if(tiny)const Spacer(),
            IconButton(tooltip:'Close text presets',onPressed:()=>Navigator.pop(context),icon:const Icon(Icons.close)),
          ]);
          final field=TextField(key:const ValueKey('preset-search'),onChanged:(s)=>setState(()=>query=s),
            textInputAction:TextInputAction.search,decoration:const InputDecoration(isDense:true,
              prefixIcon:Icon(Icons.search),hintText:'Search styles'));
          return Padding(padding:const EdgeInsets.fromLTRB(12,0,12,8),child:Column(children:[
            if(!tiny)header,
            if(box.maxHeight>=100)field,
            if(!short)SizedBox(height:45,child:ListView(scrollDirection:Axis.horizontal,children:[
              for(final label in <String?>[null,...labels])Padding(padding:const EdgeInsetsDirectional.only(end:6),
                child:ChoiceChip(showCheckmark:false,selected:category==label,label:Text(label??'All'),
                  onSelected:(_)=>setState(()=>category=label))),
            ])),
            const SizedBox(height:5),
            Expanded(child:options.isEmpty?Center(child:Text('No matching presets',style:TextStyle(color:colors.onSurfaceVariant))):
              GridView.builder(key:ValueKey('$category:$query'),itemCount:options.length,
                gridDelegate:SliverGridDelegateWithMaxCrossAxisExtent(maxCrossAxisExtent:200,mainAxisSpacing:8,
                  crossAxisSpacing:8, mainAxisExtent:tileHeight),itemBuilder:(context,i){
                  final p=options[i];
                  return Material(clipBehavior:Clip.antiAlias,borderRadius:BorderRadius.circular(12),color:colors.surfaceContainerHigh,
                    child:InkWell(key:ValueKey('preset-${p.name}'),onTap:()=>Navigator.pop(context,p),
                      child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
                        SizedBox(height:50,child:ColoredBox(color:Color(p.background),child:CustomPaint(
                          painter:_PresetSample(p),size:Size.infinite))),
                        Expanded(child:Padding(padding:const EdgeInsets.symmetric(horizontal:7,vertical:4),
                          child:Column(crossAxisAlignment:CrossAxisAlignment.start,mainAxisAlignment:MainAxisAlignment.center,children:[
                            Text(p.name,maxLines:1,overflow:TextOverflow.ellipsis,style:Theme.of(context).textTheme.labelLarge),
                            Text(p.description,maxLines:1,overflow:TextOverflow.ellipsis,
                              style:Theme.of(context).textTheme.labelSmall?.copyWith(color:colors.onSurfaceVariant)),
                          ]))),
                      ])));
                })),
          ]));
        }),
      ),
    );
  }
}

class _PresetSample extends CustomPainter {
  const _PresetSample(this.preset);
  final StudioTypePreset preset;
  @override void paint(Canvas canvas,Size size){
    final layer=Layer('preset-sample','text','Sample',0,0)..text='Aa'..size=39..w=160;
    preset.apply(layer);
    final project=Project();
    final renderer=StudioRenderer(project,{},preview:true,previewZoom:.36);
    final bounds=renderer.bounds(layer).inflate(11);
    if(bounds.isEmpty||!bounds.isFinite)return;
    final fit=math.min(size.width/bounds.width,size.height/bounds.height)*.83;
    canvas.save();
    canvas.clipRect(Offset.zero&size);
    canvas.translate(size.width/2,size.height/2);
    canvas.scale(fit);
    canvas.translate(-bounds.center.dx,-bounds.center.dy);
    renderer.layer(canvas,layer);
    canvas.restore();
  }
  @override bool shouldRepaint(covariant _PresetSample other)=>other.preset!=preset;
}

