import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'model.dart';

void resetLayerTransform(Layer l){
  l.scale=1;l.rotation=0;l.tiltX=0;l.tiltY=0;l.flipX=false;l.flipY=false;
  for(final k in ['skewX','stretchX','stretchY','perspectiveQuad']){l.extra.remove(k);}
}
List<Layer> repeatLayerGrid(Layer source,int columns,int rows,double stepX,double stepY,String Function() id){
  if(columns<1||rows<1||columns>8||rows>8||!stepX.isFinite||!stepY.isFinite)return [];
  final result=<Layer>[];
  for(var y=0;y<rows;y++){for(var x=0;x<columns;x++){
    if(x==0&&y==0)continue;
    final copy=Layer.fromJson(jsonDecode(jsonEncode(source.toJson())) as Map<String,dynamic>);
    copy.id=id();copy.name='${source.name} ${y+1}.${x+1}';copy.x+=x*stepX;copy.y+=y*stepY;copy.group='';
    result.add(copy);
  }}
  return result;
}
class RepeatGridDialog extends StatefulWidget{
  const RepeatGridDialog({super.key,required this.width,required this.height});
  final double width,height;
  @override State<RepeatGridDialog> createState()=>_RepeatGridDialogState();
}
class _RepeatGridDialogState extends State<RepeatGridDialog>{
  int columns=3,rows=2;double gapX=20,gapY=20;
  @override Widget build(BuildContext context)=>AlertDialog(scrollable:true,title:const Text('Repeat grid'),content:SizedBox(width:320,child:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
    Text('${columns*rows-1} new layers · original retained'),
    const SizedBox(height:12),
    SizedBox(height:100,child:GridView.count(physics:const NeverScrollableScrollPhysics(),crossAxisCount:columns,childAspectRatio:columns/rows*2,crossAxisSpacing:3,mainAxisSpacing:3,children:[for(var i=0;i<columns*rows;i++)DecoratedBox(decoration:BoxDecoration(color:i==0?accent:accent.withOpacity(.22),borderRadius:BorderRadius.circular(4)))])),
    Text('Columns · $columns'),Slider(min:1,max:8,divisions:7,value:columns.toDouble(),onChanged:(v)=>setState(()=>columns=v.round())),
    Text('Rows · $rows'),Slider(min:1,max:8,divisions:7,value:rows.toDouble(),onChanged:(v)=>setState(()=>rows=v.round())),
    Text('Horizontal gap · ${gapX.round()} px'),Slider(min:0,max:300,value:gapX,onChanged:(v)=>setState(()=>gapX=v)),
    Text('Vertical gap · ${gapY.round()} px'),Slider(min:0,max:300,value:gapY,onChanged:(v)=>setState(()=>gapY=v)),
    Text('Approx. step: ${(widget.width+gapX).round()} × ${(widget.height+gapY).round()} px',style:const TextStyle(fontSize:12)),
  ])),actions:[TextButton(onPressed:()=>Navigator.pop(context),child:const Text('Cancel')),FilledButton(onPressed:columns*rows<=1?null:()=>Navigator.pop(context,(columns,rows,gapX,gapY)),child:const Text('Create'))]);
}
class StudioCommand{
  const StudioCommand(this.title,this.subtitle,this.icon,this.action);
  final String title,subtitle;final IconData icon;final VoidCallback action;
}
class CommandSearchSheet extends StatefulWidget{
  const CommandSearchSheet({super.key,required this.commands});
  final List<StudioCommand> commands;
  @override State<CommandSearchSheet> createState()=>_CommandSearchSheetState();
}
class _CommandSearchSheetState extends State<CommandSearchSheet>{
  String query='';
  @override Widget build(BuildContext context){
    final matches=widget.commands.where((c)=>'${c.title} ${c.subtitle}'.toLowerCase().contains(query.trim().toLowerCase())).toList();
    final media=MediaQuery.of(context);
    return SafeArea(top:false,child:Padding(padding:EdgeInsets.only(bottom:media.viewInsets.bottom),child:LayoutBuilder(builder:(ctx,b)=>SizedBox(height:(media.size.height*.68).clamp(0.0,b.maxHeight).toDouble(),child:b.maxHeight<80?const SizedBox.shrink():Column(children:[
      Padding(padding:const EdgeInsets.fromLTRB(16,0,16,8),child:TextField(key:const ValueKey('command-query'),onChanged:(v)=>setState(()=>query=v),decoration:const InputDecoration(prefixIcon:Icon(Icons.search),hintText:'Find a tool or action'))),
      Expanded(child:matches.isEmpty?const Center(child:Text('No matching commands')):ListView.builder(padding:const EdgeInsets.symmetric(horizontal:10),itemCount:matches.length,itemBuilder:(ctx,i){final cmd=matches[i];return ListTile(dense:true,leading:Icon(cmd.icon,color:accent,size:20),title:Text(cmd.title,maxLines:1,overflow:TextOverflow.ellipsis),subtitle:Text(cmd.subtitle,maxLines:1,overflow:TextOverflow.ellipsis),onTap:()=>Navigator.pop(context,cmd.action));})),
    ])))));
  }
}

class WorkspacePreferences {
  const WorkspacePreferences({
    this.density='Balanced',this.vision='Normal',this.thumbnails=true,this.quickActions=true,
    this.autoSave=true,this.snap=true,this.grid=false,this.guides=true,this.recentColors=const [],
    this.theme=ThemeMode.dark,this.accentColor=0xffb9f56a,
  });
  final String density,vision;
  final bool thumbnails,quickActions,autoSave,snap,grid,guides;
  final List<int> recentColors;
  final ThemeMode theme;
  final int accentColor;

  WorkspacePreferences copyWith({
    String? density,String? vision,bool? thumbnails,bool? quickActions,bool? autoSave,
    bool? snap,bool? grid,bool? guides,ThemeMode? theme,int? accentColor,
  })=>WorkspacePreferences(
    density:density??this.density,vision:vision??this.vision,thumbnails:thumbnails??this.thumbnails,
    quickActions:quickActions??this.quickActions,autoSave:autoSave??this.autoSave,
    snap:snap??this.snap,grid:grid??this.grid,guides:guides??this.guides,recentColors:recentColors,
    theme:theme??this.theme,accentColor:accentColor??this.accentColor,
  );

  String encode()=>jsonEncode({'density':density,'vision':vision,'thumbnails':thumbnails,
    'quickActions':quickActions,'autoSave':autoSave,'snap':snap,'grid':grid,'guides':guides,
    'recentColors':recentColors,'theme':theme.name,'accentColor':accentColor});
  factory WorkspacePreferences.decode(String raw){
    final value=jsonDecode(raw);if(value is! Map)return const WorkspacePreferences();
    final density=value['density'],seed=value['accentColor'];
    bool flag(String key,bool fallback)=>value[key] is bool?value[key] as bool:fallback;
    return WorkspacePreferences(
      density:['Canvas first','Balanced','Controls first'].contains(density)?density as String:'Balanced',
      vision:const ['Normal','Protanopia','Deuteranopia','Tritanopia','Grayscale'].contains(value['vision'])?value['vision'] as String:'Normal',
      thumbnails:flag('thumbnails',true),quickActions:flag('quickActions',true),autoSave:flag('autoSave',true),
      snap:flag('snap',true),grid:flag('grid',false),guides:flag('guides',true),
      recentColors:value['recentColors'] is List?(value['recentColors'] as List).whereType<int>().where((v)=>v>=0&&v<=0xffffffff).toSet().take(16).toList():const [],
      theme:ThemeMode.values.firstWhere((m)=>m.name==value['theme'],orElse:()=>ThemeMode.dark),
      accentColor:seed is int && seed>=0 && seed<=0xffffffff ? seed|0xff000000 : 0xffb9f56a,
    );
  }
}
const appearanceFields=['fill','fill2','gradient','gradientAngle','stroke','strokeColor','shadow','shadowX','shadowY','shadowColor','blur','glass','opacity','blend','brightness','contrast','saturation','hue'];
const appearanceExtras=['materialType','materialAngle','materialPosition','materialWidth','materialContrast','materialTintStrength','materialTint','materialBevel','materialBevelStrength','materialSoftness','fillOpacity','strokeGradient','strokeGradientEnd','strokeGradientAngle','longShadowLength','longShadowAngle','longShadowOpacity','longShadowColor','fillPattern','fillPatternColor','fillPatternSpacing','fillPatternDensity','fillPatternOpacity','fillPatternAngle','fillPatternColor2','fillPatternSeed','fillPatternDetail','fillPatternContrast','gradientType','gradientColors','gradientStops','gradientX','gradientY','gradientSpread','gradientRepeat','meshTL','meshTR','meshBL','meshBR','freeformPoints','freeformPower','outlines','shadows','glow','glowColor','glowRadius','innerHighlight','innerShade','innerAngle','innerWidth','innerSoftness','dashed','dashLength','dashGap','dashOffset','lineCap','exposure','warmth','tint','vibrance','photoPreset','photoIntensity','layerDuotone','layerToneDark','layerToneLight','layerLight','layerLightMode','layerLightAngle','layerLightX','layerLightY','layerLightRadius','layerLightSoftness','layerShade','layerLightInk','layerShadeInk','overlayTint','overlayColor','edgeFade','directionalFade','fadeAngle','fadeStart','fadeStrength','fadeReverse','objectDepth','objectLight','objectSide','edgeLight','shapeStrokeAlign','glassEnabled','glassAxes','glassBlurY','glassMix','glassSaturation','glassBrightness','glassUseFill','glassTintColor','glassTintOpacity','glassRimWidth','glassRimOpacity','glassRimColor','glassShine','glassShineAngle'];
// Copy base typography as part of the existing appearance clipboard. Keep
// content-specific runs, transforms, paths, texture assets and links local.
const _textStyleFields=['font','size','weight','italic','underline','spacing','leading'];
const _textStyleExtras=['wordSpacing','strike','fontAxes','axisWeight','axisWidth','axisOptical','axisSlant'];
const _sharedStyleExtras=['join','glowOpacity','innerLightColor','innerShadeColor'];
List<String> _copyFields(String type)=>[...appearanceFields,if(type=='text')..._textStyleFields];
List<String> _copyExtras(String type)=>[...appearanceExtras,..._sharedStyleExtras,if(type=='text')..._textStyleExtras];

Map<String,dynamic> captureAppearance(Layer source){
  final json=source.toJson();
  return jsonDecode(jsonEncode({'type':source.type,'fields':{for(final k in _copyFields(source.type))k:json[k]},'extra':{for(final k in _copyExtras(source.type))if(source.extra.containsKey(k))k:source.extra[k]}})) as Map<String,dynamic>;
}
Layer applyAppearance(Layer target,Map<String,dynamic> appearance){
  if(target.type!=appearance['type']||target.locked)return target;
  final json=jsonDecode(jsonEncode(target.toJson())) as Map<String,dynamic>;
  final fields=appearance['fields'] as Map,extras=appearance['extra'] as Map;
  for(final k in _copyFields(target.type)){if(fields.containsKey(k))json[k]=fields[k];}
  final extra=Map<String,dynamic>.from(json['extra'] as Map);
  for(final k in _copyExtras(target.type)){extra.remove(k);if(extras.containsKey(k))extra[k]=extras[k];}
  json['extra']=extra;
  return Layer.fromJson(jsonDecode(jsonEncode(json)) as Map<String,dynamic>);
}

class RadialRepeatResult{
  const RadialRepeatResult(this.count,this.radius,this.startAngle,this.rotateCopies);
  final int count;final double radius,startAngle;final bool rotateCopies;
}
List<Layer> radialLayerCopies(Layer source,RadialRepeatResult settings,String Function() uid){
  if(settings.count<2||settings.count>48||!settings.radius.isFinite||settings.radius<0||!settings.startAngle.isFinite)return [];
  final start=rad(settings.startAngle),center=Offset(source.x,source.y)-Offset(math.cos(start),math.sin(start))*settings.radius;
  return List.generate(settings.count-1,(i){
    final delta=360*(i+1)/settings.count,angle=start+rad(delta),pos=center+Offset(math.cos(angle),math.sin(angle))*settings.radius;
    final copy=Layer.fromJson(jsonDecode(jsonEncode(source.toJson())) as Map<String,dynamic>);
    copy.id=uid();copy.name='${source.name} ${i+2}';copy.group='';copy.x=pos.dx;copy.y=pos.dy;
    if(settings.rotateCopies)copy.rotation=(source.rotation+delta)%360;
    return copy;
  });
}
class RadialRepeatDialog extends StatefulWidget{
  const RadialRepeatDialog({super.key,required this.initialRadius});
  final double initialRadius;
  @override State<RadialRepeatDialog> createState()=>_RadialRepeatDialogState();
}
class _RadialRepeatDialogState extends State<RadialRepeatDialog>{
  int count=8;late double radius=widget.initialRadius.clamp(1,4096).toDouble();double angle=0;bool rotate=true;
  @override Widget build(BuildContext context)=>AlertDialog(scrollable:true,title:const Text('Radial repeat'),content:SizedBox(width:300,child:Column(mainAxisSize:MainAxisSize.min,children:[
    SizedBox(height:120,width:180,child:CustomPaint(painter:_RadialPreview(count,angle,rotate,radius/math.max(1,widget.initialRadius)))),
    Text('$count objects · ${count-1} new layers'),Slider(min:2,max:48,divisions:46,value:count.toDouble(),onChanged:(v)=>setState(()=>count=v.round())),
    Text('Radius · ${radius.round()} px'),Slider(min:1,max:math.max(4096.0,widget.initialRadius),value:radius,onChanged:(v)=>setState(()=>radius=v)),
    Text('Start angle · ${angle.round()}°'),Slider(min:0,max:360,value:angle,onChanged:(v)=>setState(()=>angle=v)),
    SwitchListTile(contentPadding:EdgeInsets.zero,title:const Text('Rotate copies'),value:rotate,onChanged:(v)=>setState(()=>rotate=v)),
    const Text('Original remains in its current position.',style:TextStyle(fontSize:11)),
  ])),actions:[TextButton(onPressed:()=>Navigator.pop(context),child:const Text('Cancel')),FilledButton(onPressed:()=>Navigator.pop(context,RadialRepeatResult(count,radius,angle,rotate)),child:const Text('Create'))]);
}
class _RadialPreview extends CustomPainter{
  _RadialPreview(this.count,this.angle,this.rotate,this.ratio);
  final int count;final double angle,ratio;final bool rotate;
  @override void paint(Canvas c,Size size){
    final center=size.center(Offset.zero),radius=math.min(size.width,size.height)*(.12+.29*ratio.clamp(0,1).toDouble());
    c.drawCircle(center,radius,Paint()..style=PaintingStyle.stroke..color=Colors.white24);
    for(var i=0;i<count;i++){
      final a=rad(angle+360*i/count),point=center+Offset(math.cos(a),math.sin(a))*radius;
      c.save();c.translate(point.dx,point.dy);if(rotate)c.rotate(a);c.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center:Offset.zero,width:12,height:8),const Radius.circular(2)),Paint()..color=(i==0?Colors.white:accent));c.restore();
    }
  }
  @override bool shouldRepaint(covariant _RadialPreview old)=>old.count!=count||old.angle!=angle||old.rotate!=rotate||old.ratio!=ratio;
}
