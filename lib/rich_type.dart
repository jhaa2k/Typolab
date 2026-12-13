import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:characters/characters.dart';
import 'model.dart';
List<Map<String,dynamic>> richRuns(Layer l)=>l.extra['richSource']==l.text?normalizeRuns(l.text,l.extra['richRuns']):[];
List<Map<String,dynamic>> normalizeRuns(String text,dynamic raw){
  if(raw is! List)return [];
  final runs=<Map<String,dynamic>>[];
  int end=0;
  for(final r in raw.whereType<Map>().take(200)){
    if(r['start'] is! int||r['end'] is! int)continue;
    final a=(r['start'] as int).clamp(end,text.length).toInt(),b=(r['end'] as int).clamp(a,text.length).toInt();
    if(b<=a)continue;
    final style=<String,dynamic>{'start':a,'end':b};
    if(r['weight'] is int)style['weight']=(r['weight'] as int).clamp(0,8).toInt();
    if(r['italic'] is bool)style['italic']=r['italic'];
    if(r['underline'] is bool)style['underline']=r['underline'];
    if(r['size'] is num&&(r['size'] as num).isFinite)style['size']=(r['size'] as num).toDouble().clamp(.5,2).toDouble();
    if(r['color'] is int)style['color']=(r['color'] as int).clamp(0,0xffffffff).toInt();
    if(style.length>2)runs.add(style);end=b;
  }return runs;
}
TextSpan richSpan(String text,TextStyle base,List<Map<String,dynamic>> runs,{bool inlineColors=false,bool weightAxis=false}){
  final children=<InlineSpan>[];int pos=0;
  for(final r in runs){
    final a=r['start'] as int,b=r['end'] as int;
    if(a>pos)children.add(TextSpan(text:text.substring(pos,a)));
    final color=r['color'];
    final style=TextStyle(
      fontWeight:r['weight'] is int?FontWeight.values[r['weight'] as int]:null,
      fontVariations:weightAxis&&r['weight'] is int?[ui.FontVariation('wght',(100*((r['weight'] as int)+1)).toDouble())]:null,
      fontStyle:r['italic'] is bool?(r['italic']==true?FontStyle.italic:FontStyle.normal):null,
      decoration:r['underline']==true?TextDecoration.combine([if(base.decoration!=null)base.decoration!,TextDecoration.underline]):null,
      fontSize:r['size'] is num?(base.fontSize??100)*(r['size'] as num).toDouble():null,
      foreground:inlineColors&&color is int?(Paint()..color=Color(color)):null,
    );
    children.add(TextSpan(text:text.substring(a,b),style:style));pos=b;
  }
  if(pos<text.length)children.add(TextSpan(text:text.substring(pos)));
  return TextSpan(style:base,children:children);
}
List<Map<String,dynamic>> applyRichRange(String text,List<Map<String,dynamic>> runs,int start,int end,Map<String,dynamic> style){
  final breaks=<int>{0,text.length,start,end,for(final r in runs)...[r['start'] as int,r['end'] as int]}.toList()..sort();
  final out=<Map<String,dynamic>>[];
  for(var i=1;i<breaks.length;i++){
    final a=breaks[i-1],b=breaks[i];if(a==b)continue;
    final old=runs.where((r)=>(r['start'] as int)<=a&&(r['end'] as int)>=b).firstOrNull;
    final s=<String,dynamic>{if(old!=null)...old};
    if(a>=start&&b<=end){if(style.isEmpty){s.clear();}else{s.addAll(style);}}
    s.remove('start');s.remove('end');if(s.isNotEmpty)out.add({'start':a,'end':b,...s});
  }return normalizeRuns(text,out);
}
class RichEditResult{
  const RichEditResult(this.text,this.runs);final String text;final List<Map<String,dynamic>> runs;
}
class RichTypeDialog extends StatefulWidget{
  const RichTypeDialog({super.key,required this.text,required this.runs});
  final String text;final List<Map<String,dynamic>> runs;
  @override State<RichTypeDialog> createState()=>_RichTypeDialogState();
}
class _RichTypeDialogState extends State<RichTypeDialog>{
  late final controller=TextEditingController(text:widget.text);
  late List<Map<String,dynamic>> runs=normalizeRuns(widget.text,widget.runs);
  final focus=FocusNode();String hint='Select words in the text field, then tap a formatting control.';
  @override void dispose(){controller.dispose();focus.dispose();super.dispose();}
  void apply(Map<String,dynamic> style){
    final s=controller.selection,text=controller.text;
    if(!s.isValid||s.isCollapsed){setState(()=>hint='Select a non-empty text range first.');return;}
    final boundaries=<int>[0];int pos=0;for(final c in text.characters){pos+=c.length;boundaries.add(pos);}
    final a=boundaries.lastWhere((v)=>v<=s.start),b=boundaries.firstWhere((v)=>v>=s.end);
    setState((){runs=applyRichRange(text,runs,a,b,style);hint='Formatted selection: ${b-a} code units';});
  }
  @override Widget build(BuildContext context)=>AlertDialog(scrollable:true,title:const Text('Inline typography'),content:SizedBox(width:360,child:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
    Text(hint,style:const TextStyle(fontSize:12)),
    TextField(controller:controller,focusNode:focus,maxLines:4,maxLength:1000,onChanged:(_)=>setState((){runs=[];hint='Text changed. Select a range to format again.';})),
    SingleChildScrollView(scrollDirection:Axis.horizontal,child:Row(children:[
      for(final option in [('Bold',{'weight':8}),('Light',{'weight':2}),('Italic',{'italic':true}),('Regular',{'italic':false,'weight':4}),('Underline',{'underline':true}),('Larger',{'size':1.4}),('Smaller',{'size':.7}),('Clear',<String,dynamic>{})])
        Padding(padding:const EdgeInsets.only(right:5),child:OutlinedButton(onPressed:()=>apply(option.$2),child:Text(option.$1)))
    ])),
    SingleChildScrollView(scrollDirection:Axis.horizontal,child:Row(children:[
      for(final c in [0xffffffff,0xffb9f56a,0xffff7755,0xff7dcfff,0xffef8bff,0xff000000])Padding(padding:const EdgeInsets.all(4),child:InkWell(onTap:()=>apply({'color':c}),child:Container(width:34,height:34,decoration:BoxDecoration(color:Color(c),shape:BoxShape.circle,border:Border.all(color:Colors.white38)))))
    ])),
    const SizedBox(height:8),const Text('PREVIEW',style:TextStyle(fontSize:10,letterSpacing:1.2)),
    Container(padding:const EdgeInsets.all(12),color:const Color(0xff101419),child:RichText(text:richSpan(controller.text,const TextStyle(color:Colors.white,fontSize:22),runs,inlineColors:true))),
  ])),actions:[TextButton(onPressed:()=>Navigator.pop(context),child:const Text('Cancel')),FilledButton(onPressed:()=>Navigator.pop(context,RichEditResult(controller.text,runs)),child:const Text('Apply'))]);
}
