import 'dart:convert';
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

class WorkspacePreferences{
  const WorkspacePreferences({this.density='Balanced',this.thumbnails=true,this.quickActions=true,this.autoSave=true,this.snap=true,this.grid=false,this.guides=true,this.recentColors=const []});
  final String density;final bool thumbnails,quickActions,autoSave,snap,grid,guides;final List<int> recentColors;
  String encode()=>jsonEncode({'density':density,'thumbnails':thumbnails,'quickActions':quickActions,'autoSave':autoSave,'snap':snap,'grid':grid,'guides':guides,'recentColors':recentColors});
  factory WorkspacePreferences.decode(String raw){
    final value=jsonDecode(raw);if(value is! Map)return const WorkspacePreferences();
    final density=value['density'];
    bool flag(String key,bool fallback)=>value[key] is bool?value[key] as bool:fallback;
    return WorkspacePreferences(density:['Canvas first','Balanced','Controls first'].contains(density)?density as String:'Balanced',thumbnails:flag('thumbnails',true),quickActions:flag('quickActions',true),autoSave:flag('autoSave',true),snap:flag('snap',true),grid:flag('grid',false),guides:flag('guides',true),recentColors:value['recentColors'] is List?(value['recentColors'] as List).whereType<int>().where((v)=>v>=0&&v<=0xffffffff).toSet().take(16).toList():const []);
  }
}
const appearanceFields=['fill','fill2','gradient','gradientAngle','stroke','strokeColor','shadow','shadowX','shadowY','shadowColor','blur','opacity','blend','brightness','contrast','saturation','hue'];
const appearanceExtras=['gradientType','gradientColors','gradientStops','gradientX','gradientY','gradientSpread','gradientRepeat','meshTL','meshTR','meshBL','meshBR','freeformPoints','freeformPower','outlines','shadows','glow','glowColor','glowRadius','innerHighlight','innerShade','innerAngle','innerWidth','innerSoftness','dashed','dashLength','dashGap','dashOffset','lineCap','exposure','warmth','tint','vibrance','photoPreset','photoIntensity','overlayTint','overlayColor','edgeFade','objectDepth','objectLight','objectSide','edgeLight'];
Map<String,dynamic> captureAppearance(Layer source){
  final json=source.toJson();
  return jsonDecode(jsonEncode({'type':source.type,'fields':{for(final k in appearanceFields)k:json[k]},'extra':{for(final k in appearanceExtras)if(source.extra.containsKey(k))k:source.extra[k]}})) as Map<String,dynamic>;
}
Layer applyAppearance(Layer target,Map<String,dynamic> appearance){
  if(target.type!=appearance['type'])return target;
  final json=jsonDecode(jsonEncode(target.toJson())) as Map<String,dynamic>;
  final fields=appearance['fields'] as Map,extras=appearance['extra'] as Map;
  for(final k in appearanceFields){if(fields.containsKey(k))json[k]=fields[k];}
  final extra=Map<String,dynamic>.from(json['extra'] as Map);
  for(final k in appearanceExtras){extra.remove(k);if(extras.containsKey(k))extra[k]=extras[k];}
  json['extra']=extra;
  return Layer.fromJson(jsonDecode(jsonEncode(json)) as Map<String,dynamic>);
}
