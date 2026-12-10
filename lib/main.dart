import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';
import 'model.dart';
import 'renderer.dart';

void main(){
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const TypoLab());
}
class TypoLab extends StatelessWidget{
  const TypoLab({super.key});
  @override Widget build(BuildContext context)=>MaterialApp(
    debugShowCheckedModeBanner:false,title:'TypoLab',
    theme:ThemeData(useMaterial3:true,brightness:Brightness.dark,
      colorScheme:ColorScheme.fromSeed(seedColor:accent,brightness:Brightness.dark,surface:const Color(0xff171a1e)),
      scaffoldBackgroundColor:const Color(0xff101215),
      sliderTheme:const SliderThemeData(trackHeight:2,thumbShape:RoundSliderThumbShape(enabledThumbRadius:8)),
      inputDecorationTheme:const InputDecorationTheme(border:OutlineInputBorder(),isDense:true)),
    home:const EditorScreen());
}

class EditorScreen extends StatefulWidget{
  const EditorScreen({super.key});
  @override State<EditorScreen> createState()=>_EditorScreenState();
}
class _EditorScreenState extends State<EditorScreen>{
  Project p=Project();
  final history=History();
  final images=<String,ui.Image>{};
  final selected=<String>{};
  final panels=['Layers','Text','Move','Style','FX','Canvas','Shapes','Setup'];
  final icons=[Icons.layers_outlined,Icons.text_fields,Icons.open_with,Icons.palette_outlined,
    Icons.auto_awesome,Icons.crop_free,Icons.category_outlined,Icons.settings_outlined];
  String panel='Layers';
  bool ready=false,busy=false,grid=false,snap=true,autoSave=true,multi=false;
  double viewZoom=1;
  Timer? saveTimer;
  String? gestureBefore,sliderBefore;
  Offset startPoint=Offset.zero;
  double startZoom=1;
  final starts=<String,Layer>{};
  int sequence=0;
  Layer? get active=>p.layers.reversed.where((l)=>selected.contains(l.id)).firstOrNull;
  StudioRenderer get renderer=>StudioRenderer(p,images);
  String uid()=> 'l'+DateTime.now().microsecondsSinceEpoch.toString()+'_'+(sequence++).toString();
  @override void initState(){super.initState();load();}
  @override void dispose(){saveTimer?.cancel();for(final im in images.values){im.dispose();}super.dispose();}
  Future<File> storage()async=>File('${(await getApplicationDocumentsDirectory()).path}/typolab.json');
  Future<void> hydrate(Project project)async{
    for(final e in project.fonts.entries){
      try{final loader=FontLoader(e.key)..addFont(Future.value(ByteData.sublistView(base64Decode(e.value))));await loader.load();}catch(_){}
    }
    for(final e in project.assets.entries){
      if(images.containsKey(e.key))continue;
      try{final codec=await ui.instantiateImageCodec(base64Decode(e.value));final frame=await codec.getNextFrame();images[e.key]=frame.image;codec.dispose();}catch(_){}
    }
  }
  Future<void> load()async{
    bool restored=false;
    try{final f=await storage();if(await f.exists()){p=Project.decode(await f.readAsString());await hydrate(p);restored=true;}}
    catch(e){notice('Saved project could not be restored');}
    if(!restored&&p.layers.isEmpty&&p.name=='Untitled design'){
      final l=Layer(uid(),'text','Headline',540,610)..text='MAKE\nIT TYPE.'..size=142..w=950..weight=8;
      final s=Layer(uid(),'text','Caption',540,870)..text='T Y P O L A B   /   S T U D I O'..size=28..fill=0xffb9f56a..w=900..weight=5;
      p.layers=[l,s];selected.add(l.id);
    }
    await Future<void>.delayed(const Duration(milliseconds:450));
    if(mounted)setState(()=>ready=true);
  }
  void notice(String s){if(!mounted)return;ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(s),duration:const Duration(seconds:2)));}
  void scheduleSave(){if(!autoSave)return;saveTimer?.cancel();saveTimer=Timer(const Duration(milliseconds:550),()=>persist());}
  Future<void> persist()async{
    try{final f=await storage();final tmp=File('${f.path}.tmp');await tmp.writeAsString(p.encode(),flush:true);await tmp.rename(f.path);}
    catch(e){notice('Save failed: $e');}
  }
  void change(VoidCallback action){
    final before=p.snapshot();setState(action);history.record(before,p.snapshot());scheduleSave();
  }
  void update(void Function(Layer) action){final l=active;if(l==null||l.locked)return;change(()=>action(l));}
  void updateAll(void Function(Layer) action)=>change(()=>p.layers.where((l)=>selected.contains(l.id)&&!l.locked).forEach(action));
  void cleanSelection()=>selected.removeWhere((id)=>!p.layers.any((l)=>l.id==id));
  void undo(bool redo){
    final result=redo?history.redo(p.snapshot()):history.undo(p.snapshot());
    if(result==null)return;setState((){p.restore(result);cleanSelection();});scheduleSave();
  }
  void add(String type,{String shape='Rectangle',String text='YOUR TEXT',String asset='',double? width,double? height}){
    if(p.layers.length>=200){notice('Layer limit reached');return;}
    change((){
      final l=Layer(uid(),type,type=='shape'?shape:type=='sticker'?'Sticker':type=='image'?'Image':'Text',p.width/2,p.height/2)
        ..shape=shape..text=text..asset=asset..w=width??(type=='text'?p.width*.85:320)..h=height??320;
      if(type=='shape')l.fill=0xffb9f56a;
      if(type=='sticker')l.size=150;
      p.layers.add(l);selected..clear()..add(l.id);
      panel=type=='text'?'Text':type=='shape'?'Shapes':'Layers';
    });
  }
  void select(Layer l){
    setState((){
      if(multi){if(!selected.add(l.id))selected.remove(l.id);}
      else{selected.clear();selected.add(l.id);if(l.group.isNotEmpty){selected.addAll(p.layers.where((e)=>e.group==l.group).map((e)=>e.id));}}
    });
  }
  void duplicate(){
    change((){
      final copies=p.layers.where((l)=>selected.contains(l.id)&&!l.locked).map((l)=>Layer.fromJson(l.toJson())..id=uid()..name='${l.name} copy'..x+=24..y+=24..group='').toList();
      if(p.layers.length+copies.length>200)return;
      p.layers.addAll(copies);selected..clear()..addAll(copies.map((l)=>l.id));
    });
  }
  void arrange(bool front)=>change((){
    final moving=p.layers.where((l)=>selected.contains(l.id)&&!l.locked).toList();
    p.layers.removeWhere(moving.contains);if(front){p.layers.addAll(moving);}else{p.layers.insertAll(0,moving);}
  });
  void group(){if(selected.length<2){notice('Select at least two layers');return;}final id=uid();updateAll((l)=>l.group=id);}
  Future<void> importImage()async{
    try{
      final picked=await FilePicker.platform.pickFiles(type:FileType.image,withData:true);
      if(picked==null)return;final file=picked.files.single;final bytes=file.bytes??await File(file.path!).readAsBytes();
      if(bytes.length>30*1024*1024){notice('Image must be under 30 MB');return;}
      final codec=await ui.instantiateImageCodec(bytes);final frame=await codec.getNextFrame();codec.dispose();
      final im=frame.image;final id=uid();images[id]=im;p.assets[id]=base64Encode(bytes);
      final scale=math.min(p.width*.85/im.width,p.height*.85/im.height);
      if(mounted)add('image',asset:id,width:im.width*scale,height:im.height*scale);
    }catch(e){notice('Image import failed: $e');}
  }
  Future<void> importFont()async{
    try{
      final picked=await FilePicker.platform.pickFiles(type:FileType.custom,allowedExtensions:['ttf','otf'],withData:true);
      if(picked==null)return;final file=picked.files.single;final bytes=file.bytes??await File(file.path!).readAsBytes();
      if(bytes.length>20*1024*1024){notice('Font must be under 20 MB');return;}
      final family=file.name.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'),'_')+'_'+uid();
      final loader=FontLoader(family)..addFont(Future.value(ByteData.sublistView(bytes)));await loader.load();
      p.fonts[family]=base64Encode(bytes);if(mounted){update((l)=>l.font=family);setState((){});scheduleSave();}
    }catch(e){notice('Font import failed: $e');}
  }
  Future<void> importProject()async{
    try{
      final result=await FilePicker.platform.pickFiles(type:FileType.custom,allowedExtensions:['json','typolab'],withData:true);
      if(result==null)return;final f=result.files.single;
      final bytes=f.bytes??await File(f.path!).readAsBytes();
      if(bytes.length>100*1024*1024)throw const FormatException('Project too large');
      final next=Project.decode(utf8.decode(bytes));
      // Avoid stale images when imported IDs overlap.
      for(final im in images.values){im.dispose();}images.clear();
      await hydrate(next);if(!mounted)return;
      setState((){p=next;selected.clear();history.clear();viewZoom=1;});scheduleSave();notice('Project opened');
    }catch(e){notice('Import failed: $e');}
  }
  Future<void> shareFile(Uint8List bytes,String ext)async{
    final dir=await getTemporaryDirectory();
    final name=p.name.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'),'_');
    final file=File('${dir.path}/${name}_${DateTime.now().millisecondsSinceEpoch}.$ext');
    await file.writeAsBytes(bytes,flush:true);
    await Share.shareXFiles([XFile(file.path)]);
  }
  Future<void> saveProject()async{
    try{await shareFile(Uint8List.fromList(utf8.encode(p.encode())),'typolab');}catch(e){notice('Project export failed: $e');}
  }
  Future<void> newProject()async{
    final yes=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(title:const Text('New project?'),content:const Text('Export the current project first if you want to keep it.'),actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Cancel')),FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('New'))]));
    if(yes!=true||!mounted)return;
    setState((){p=Project()..name='New design';selected.clear();history.clear();viewZoom=1;});scheduleSave();
  }
  Future<void> exportDialog()async{
    String format='PNG';double scale=1,quality=95,dpi=300;bool transparent=p.transparent;
    await showModalBottomSheet<void>(context:context,isScrollControlled:true,builder:(ctx)=>StatefulBuilder(builder:(ctx,setLocal){
      final w=(p.width*scale).round(),h=(p.height*scale).round();
      final safe=w<=8192&&h<=8192&&w*h<=20000000;
      return SafeArea(child:Padding(padding:const EdgeInsets.all(20),child:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
        Text('Export artwork',style:Theme.of(ctx).textTheme.headlineSmall),
        const SizedBox(height:12),
        Wrap(spacing:8,children:['PNG','JPG','PDF'].map((f)=>ChoiceChip(label:Text(f),selected:f==format,onSelected:(_)=>setLocal(()=>format=f))).toList()),
        const SizedBox(height:12),const Text('Output scale'),
        Wrap(spacing:8,children:[1.0,2.0,3.0,4.0].map((s)=>ChoiceChip(label:Text('${s.toInt()}×'),selected:s==scale,onSelected:(_)=>setLocal(()=>scale=s))).toList()),
        Text('$w × $h pixels',style:const TextStyle(color:accent)),
        if(format=='JPG')... [Text('JPEG quality: ${quality.round()}%'),Slider(value:quality,min:10,max:100,onChanged:(v)=>setLocal(()=>quality=v))],
        if(format!='JPG')SwitchListTile(contentPadding:EdgeInsets.zero,title:const Text('Transparent background'),value:transparent,onChanged:(v)=>setLocal(()=>transparent=v)),
        if(format=='PDF')... [const Text('PDF print resolution'),Wrap(spacing:8,children:[150.0,300.0,600.0].map((v)=>ChoiceChip(label:Text('${v.toInt()} DPI'),selected:dpi==v,onSelected:(_)=>setLocal(()=>dpi=v))).toList()),Text('${(w/dpi).toStringAsFixed(2)} × ${(h/dpi).toStringAsFixed(2)} inches')],
        if(!safe)const Text('Reduce output size: mobile safety limit is 20 MP / 8192 px per edge.',style:TextStyle(color:Colors.orange)),
        const SizedBox(height:16),
        FilledButton.icon(onPressed:!safe?null:(){Navigator.pop(ctx);export(format,w,h,quality.round(),transparent,dpi);},icon:const Icon(Icons.ios_share),label:const Text('Export & share'))
      ]))));
    }));
  }
  Future<void> export(String format,int w,int h,int quality,bool transparent,double dpi)async{
    if(busy)return;setState(()=>busy=true);ui.Image? output;
    try{
      output=await renderer.renderImage(w,h,format=='JPG'?false:transparent);
      final data=await output.toByteData(format:ui.ImageByteFormat.png);
      if(data==null)throw StateError('Renderer returned no image');
      var bytes=data.buffer.asUint8List(data.offsetInBytes,data.lengthInBytes);
      if(format=='JPG'){final decoded=img.decodePng(bytes);if(decoded==null)throw StateError('Image conversion failed');bytes=img.encodeJpg(decoded,quality:quality);}
      if(format=='PDF'){final doc=pw.Document();final memory=pw.MemoryImage(bytes);
        doc.addPage(pw.Page(pageFormat:PdfPageFormat(w/dpi*72,h/dpi*72,marginAll:0),build:(_)=>pw.Image(memory,fit:pw.BoxFit.fill)));bytes=await doc.save();}
      await shareFile(bytes,format.toLowerCase());notice('Export prepared');
    }catch(e){notice('Export failed: $e');}finally{output?.dispose();if(mounted)setState(()=>busy=false);}
  }
  void gestureStart(ScaleStartDetails d,double zoom){
    final local=d.localFocalPoint/zoom;
    final hit=renderer.hit(local);
    if(hit!=null&&!selected.contains(hit.id))select(hit);
    if(hit==null&&!multi)setState(()=>selected.clear());
    starts.clear();if(hit!=null){for(final l in p.layers.where((l)=>selected.contains(l.id)&&!l.locked)){starts[l.id]=Layer.fromJson(l.toJson());}}
    gestureBefore=p.snapshot();startPoint=d.localFocalPoint;startZoom=viewZoom;
  }
  void gestureMove(ScaleUpdateDetails d,double zoom){
    if(starts.isEmpty){if(d.pointerCount>1)setState(()=>viewZoom=(startZoom*d.scale).clamp(.5,3).toDouble());return;}
    final delta=(d.localFocalPoint-startPoint)/zoom;
    setState((){
      for(final l in p.layers){final start=starts[l.id];if(start==null)continue;
        l.x=start.x+delta.dx;l.y=start.y+delta.dy;
        if(snap){if((l.x-p.width/2).abs()<8/zoom)l.x=p.width/2;if((l.y-p.height/2).abs()<8/zoom)l.y=p.height/2;}
        if(d.pointerCount>1){l.scale=(start.scale*d.scale).clamp(.05,10).toDouble();l.rotation=(start.rotation+d.rotation*180/math.pi).clamp(-360,360).toDouble();}
      }
    });
  }
  void gestureEnd(ScaleEndDetails d){if(gestureBefore!=null){history.record(gestureBefore!,p.snapshot());gestureBefore=null;scheduleSave();setState((){});}starts.clear();}
  Widget viewport()=>LayoutBuilder(builder:(context,b){
    final fit=math.min((b.maxWidth-32)/p.width,(b.maxHeight-48)/p.height).clamp(.001,20).toDouble();
    final zoom=fit*viewZoom;
    return ColoredBox(color:const Color(0xff090b0d),child:Stack(children:[
      Center(child:ClipRect(child:OverflowBox(maxWidth:double.infinity,maxHeight:double.infinity,child:GestureDetector(
        behavior:HitTestBehavior.opaque,onScaleStart:(d)=>gestureStart(d,zoom),onScaleUpdate:(d)=>gestureMove(d,zoom),onScaleEnd:gestureEnd,
        child:CustomPaint(size:Size(p.width*zoom,p.height*zoom),painter:ArtPainter(renderer,Set.of(selected),grid,zoom)))))),
      Positioned(left:12,bottom:10,child:IgnorePointer(child:Container(padding:const EdgeInsets.symmetric(horizontal:9,vertical:4),decoration:BoxDecoration(color:Colors.black87,borderRadius:BorderRadius.circular(6)),child:Text('${p.width} × ${p.height}   ·   ${(zoom*100).round()}%',style:const TextStyle(fontSize:10,color:Colors.white70))))),
      Positioned(right:8,bottom:3,child:Row(children:[
        IconButton(tooltip:'Toggle grid',onPressed:()=>setState(()=>grid=!grid),icon:Icon(Icons.grid_on,color:grid?accent:Colors.white70,size:18)),
        IconButton(tooltip:'Fit canvas',onPressed:()=>setState(()=>viewZoom=1),icon:const Icon(Icons.fit_screen,size:19)),
      ]))
    ]));
  });
  Widget button(String label,IconData icon,VoidCallback? action)=>OutlinedButton.icon(onPressed:action,icon:Icon(icon,size:17),label:Text(label,style:const TextStyle(fontSize:12)));
  Widget title(String s)=>Padding(padding:const EdgeInsets.only(top:12,bottom:6),child:Text(s.toUpperCase(),style:const TextStyle(fontSize:10,fontWeight:FontWeight.w700,letterSpacing:1.6,color:Colors.white54)));
  Widget card(String name,List<Widget> children)=>Card(margin:const EdgeInsets.only(bottom:10),child:ExpansionTile(initiallyExpanded:true,tilePadding:const EdgeInsets.symmetric(horizontal:12),title:Text(name,style:const TextStyle(fontSize:13,fontWeight:FontWeight.w600)),childrenPadding:const EdgeInsets.fromLTRB(12,0,12,12),children:children));
  Widget row(List<Widget> children)=>Wrap(spacing:7,runSpacing:6,children:children);
  Widget toggle(String name,bool value,ValueChanged<bool> cb)=>SwitchListTile(dense:true,contentPadding:EdgeInsets.zero,title:Text(name,style:const TextStyle(fontSize:13)),value:value,onChanged:cb);
  Widget range(String name,double value,double min,double max,void Function(Layer,double) setter,{double? reset}){
    final l=active!;
    return Column(children:[
      Row(children:[Expanded(child:Text(name,style:const TextStyle(fontSize:12))),Text(value.toStringAsFixed(max<=5?2:0),style:const TextStyle(color:accent,fontSize:12)),if(reset!=null)IconButton(visualDensity:VisualDensity.compact,tooltip:'Reset $name',onPressed:l.locked?null:()=>update((e)=>setter(e,reset)),icon:const Icon(Icons.restart_alt,size:16))]),
      Slider(value:value.clamp(min,max).toDouble(),min:min,max:max,
        onChangeStart:l.locked?null:(_)=>sliderBefore=p.snapshot(),
        onChanged:l.locked?null:(v)=>setState(()=>setter(l,v)),
        onChangeEnd:l.locked?null:(_){if(sliderBefore!=null){history.record(sliderBefore!,p.snapshot());sliderBefore=null;}scheduleSave();setState((){});})
    ]);
  }
  Future<void> colorDialog(String title,int initial,ValueChanged<int> apply)async{
    var value=Color(initial);final text=TextEditingController(text:initial.toRadixString(16).padLeft(8,'0').toUpperCase());
    final result=await showDialog<int>(context:context,builder:(ctx)=>StatefulBuilder(builder:(ctx,local)=>AlertDialog(title:Text(title),content:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:[
      Container(height:38,color:value),const SizedBox(height:10),
      TextField(controller:text,decoration:const InputDecoration(labelText:'AARRGGBB hex'),onChanged:(s){final v=int.tryParse(s.replaceAll('#',''),radix:16);if(v!=null&&(s.length==6||s.length==8||s.length==7||s.length==9)){local(()=>value=Color(s.replaceAll('#','').length==6?v|0xff000000:v));}}),
      for(final pair in [('Red',0),('Green',1),('Blue',2),('Alpha',3)])...[
        Text(pair.$1),Slider(min:0,max:255,value:[value.red,value.green,value.blue,value.alpha][pair.$2].toDouble(),onChanged:(v){local((){
          final a=[value.red,value.green,value.blue,value.alpha];a[pair.$2]=v.round();value=Color.fromARGB(a[3],a[0],a[1],a[2]);text.text=value.value.toRadixString(16).padLeft(8,'0').toUpperCase();
        });})],
      Wrap(spacing:8,runSpacing:8,children:[0xffffffff,0xff000000,0xffb9f56a,0xffff5252,0xff7c4dff,0xff2196f3,0xffffd740,0xffff80ab,0x00000000].map((c)=>InkWell(onTap:()=>local((){value=Color(c);text.text=c.toRadixString(16).padLeft(8,'0');}),child:Container(width:30,height:30,decoration:BoxDecoration(color:Color(c),border:Border.all(color:Colors.white38),shape:BoxShape.circle)))).toList())
    ])),actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('Cancel')),FilledButton(onPressed:()=>Navigator.pop(ctx,value.value),child:const Text('Apply'))])));
    text.dispose();if(result!=null&&mounted)apply(result);
  }
  Widget colorButton(String name,int value,ValueChanged<int> apply)=>ListTile(dense:true,contentPadding:EdgeInsets.zero,title:Text(name),trailing:Container(width:30,height:30,decoration:BoxDecoration(color:Color(value),border:Border.all(color:Colors.white38),borderRadius:BorderRadius.circular(8))),onTap:()=>colorDialog(name,value,apply));
  Future<void> editText(Layer l)async{
    final c=TextEditingController(text:l.text);
    final result=await showDialog<String>(context:context,builder:(ctx)=>AlertDialog(title:const Text('Edit text'),content:TextField(controller:c,autofocus:true,maxLines:5,maxLength:1000,decoration:const InputDecoration(hintText:'Type here')),actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('Cancel')),FilledButton(onPressed:()=>Navigator.pop(ctx,c.text),child:const Text('Apply'))]));
    c.dispose();if(result!=null&&mounted)update((e)=>e.text=result);
  }
  Future<void> nameDialog(String initial,ValueChanged<String> apply)async{
    final c=TextEditingController(text:initial);
    final result=await showDialog<String>(context:context,builder:(ctx)=>AlertDialog(title:const Text('Rename'),content:TextField(controller:c,autofocus:true,maxLength:80),actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('Cancel')),FilledButton(onPressed:()=>Navigator.pop(ctx,c.text.trim()),child:const Text('Save'))]));
    c.dispose();if(result!=null&&result.isNotEmpty&&mounted)apply(result);
  }
  Widget layerPanel()=>Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
    row([button('Text',Icons.add,()=>add('text')),button('Image',Icons.image_outlined,importImage),button('Shape',Icons.category_outlined,()=>setState(()=>panel='Shapes')),button('Sticker',Icons.emoji_emotions_outlined,()=>setState(()=>panel='Shapes'))]),
    Row(children:[Expanded(child:title('Layer stack · ${p.layers.length}')),FilterChip(label:const Text('Multi-select'),selected:multi,onSelected:(v)=>setState(()=>multi=v))]),
    if(p.layers.isEmpty)const Padding(padding:EdgeInsets.all(20),child:Text('Add a text, image or shape layer.')),
    for(final l in p.layers.reversed)Container(key:ValueKey(l.id),margin:const EdgeInsets.only(bottom:5),decoration:BoxDecoration(color:selected.contains(l.id)?accent.withOpacity(.12):const Color(0xff1b1e23),borderRadius:BorderRadius.circular(8),border:Border.all(color:selected.contains(l.id)?accent.withOpacity(.6):Colors.transparent)),
      child:ListTile(dense:true,onTap:()=>select(l),onLongPress:()=>nameDialog(l.name,(v)=>change(()=>l.name=v)),
        leading:Icon(l.type=='text'?Icons.text_fields:l.type=='image'?Icons.image_outlined:Icons.category_outlined,size:19),
        title:Text(l.name,maxLines:1,overflow:TextOverflow.ellipsis),subtitle:l.group.isEmpty?null:const Text('Grouped',style:TextStyle(fontSize:10)),
        trailing:Row(mainAxisSize:MainAxisSize.min,children:[
          IconButton(tooltip:'Visibility',visualDensity:VisualDensity.compact,onPressed:()=>change(()=>l.visible=!l.visible),icon:Icon(l.visible?Icons.visibility_outlined:Icons.visibility_off_outlined,size:18)),
          IconButton(tooltip:'Lock',visualDensity:VisualDensity.compact,onPressed:()=>change(()=>l.locked=!l.locked),icon:Icon(l.locked?Icons.lock_outline:Icons.lock_open,size:18)),
          PopupMenuButton<String>(onSelected:(v){if(v=='Rename'){nameDialog(l.name,(s)=>change(()=>l.name=s));}else if(!l.locked){change((){
            final i=p.layers.indexOf(l);if(v=='Delete'){p.layers.remove(l);selected.remove(l.id);}else if(v=='Up'&&i<p.layers.length-1){p.layers.removeAt(i);p.layers.insert(i+1,l);}else if(v=='Down'&&i>0){p.layers.removeAt(i);p.layers.insert(i-1,l);}
          });}},itemBuilder:(_)=>['Rename','Up','Down','Delete'].map((s)=>PopupMenuItem(value:s,child:Text(s))).toList())
        ]))),
    title('Selection'),row([button('All',Icons.select_all,()=>setState(()=>selected.addAll(p.layers.map((l)=>l.id)))),button('Clear',Icons.close,()=>setState(()=>selected.clear())),button('Duplicate',Icons.copy,duplicate),button('Front',Icons.vertical_align_top,()=>arrange(true)),button('Back',Icons.vertical_align_bottom,()=>arrange(false)),button('Group',Icons.group_work,group),button('Ungroup',Icons.link_off,()=>updateAll((l)=>l.group=''))])
  ]);
  Widget textPanel(Layer l)=>Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
    card('Typography',[
      button('Edit text',Icons.edit_outlined,l.locked?null:()=>editText(l)),
      const SizedBox(height:8),
      DropdownButtonFormField<String>(value:['sans-serif','serif','monospace',...p.fonts.keys].contains(l.font)?l.font:'sans-serif',isExpanded:true,items:['sans-serif','serif','monospace',...p.fonts.keys].map((s)=>DropdownMenuItem(value:s,child:Text(s.split('_l').first,overflow:TextOverflow.ellipsis,style:TextStyle(fontFamily:s)))).toList(),onChanged:l.locked?null:(s)=>update((e)=>e.font=s!),decoration:const InputDecoration(labelText:'Font family')),
      const SizedBox(height:8),button('Import TTF / OTF',Icons.file_upload_outlined,importFont),
      range('Size',l.size,8,600,(e,v)=>e.size=v,reset:100),
      range('Weight',l.weight.toDouble(),0,8,(e,v)=>e.weight=v.round().clamp(0,8).toInt(),reset:7),
      range('Text width',l.w,40,p.width.toDouble().clamp(40,8192).toDouble(),(e,v)=>e.w=v),
      range('Tracking',l.spacing,-20,100,(e,v)=>e.spacing=v,reset:0),
      range('Line height',l.leading,.5,3,(e,v)=>e.leading=v,reset:1.2),
      range('Curve',l.curve,-180,180,(e,v)=>e.curve=v,reset:0),
      row([for(var i=0;i<3;i++)ChoiceChip(label:Icon([Icons.format_align_left,Icons.format_align_center,Icons.format_align_right][i],size:18),selected:l.align==i,onSelected:(_)=>update((e)=>e.align=i))]),
      toggle('Italic',l.italic,(v)=>update((e)=>e.italic=v)),toggle('Underline',l.underline,(v)=>update((e)=>e.underline=v))
    ]),
    card('Text presets',[row([button('Bold',Icons.title,()=>update((e){e.weight=8;e.font='sans-serif';e.depth=0;e.stroke=0;})),button('Outline',Icons.format_color_text,()=>update((e){e.stroke=7;e.strokeColor=0xff111111;e.fill=0xffffffff;})),button('Neon',Icons.bolt,()=>update((e){e.fill=0xffb9f56a;e.shadowColor=0xffb9f56a;e.shadow=30;e.shadowX=0;e.shadowY=0;})),button('3D',Icons.view_in_ar,()=>update((e){e.depth=20;e.tiltY=15;e.depthColor=0xff53732a;e.gradient=true;}))])])
  ]);
  Widget movePanel(Layer l)=>Column(children:[
    card('Position & alignment',[range('X',l.x,-p.width.toDouble(),p.width*2.0,(e,v)=>e.x=v),range('Y',l.y,-p.height.toDouble(),p.height*2.0,(e,v)=>e.y=v),
      row([button('Left',Icons.keyboard_arrow_left,()=>updateAll((e)=>e.x-=10)),button('Right',Icons.keyboard_arrow_right,()=>updateAll((e)=>e.x+=10)),button('Up',Icons.keyboard_arrow_up,()=>updateAll((e)=>e.y-=10)),button('Down',Icons.keyboard_arrow_down,()=>updateAll((e)=>e.y+=10)),button('Center X',Icons.align_horizontal_center,()=>update((e)=>e.x=p.width/2)),button('Center Y',Icons.align_vertical_center,()=>update((e)=>e.y=p.height/2))])]),
    card('Transform',[range('Scale',l.scale,.05,5,(e,v)=>e.scale=v,reset:1),range('Rotation',l.rotation,-360,360,(e,v)=>e.rotation=v,reset:0),
      if(l.type!='text'&&l.type!='sticker')... [range('Width',l.w,10,8192,(e,v)=>e.w=v),range('Height',l.h,10,8192,(e,v)=>e.h=v)],
      row([button('Flip H',Icons.flip,()=>updateAll((e)=>e.flipX=!e.flipX)),button('Flip V',Icons.flip,()=>updateAll((e)=>e.flipY=!e.flipY))]),
      if(l.type=='image')toggle('Fit image (contain)',l.contain,(v)=>update((e)=>e.contain=v))])
  ]);
  Widget stylePanel(Layer l)=>Column(children:[
    card('Fill & gradient',[colorButton('Primary color',l.fill,(v)=>update((e)=>e.fill=v)),toggle('Gradient',l.gradient,(v)=>update((e)=>e.gradient=v)),
      if(l.gradient)... [colorButton('Secondary color',l.fill2,(v)=>update((e)=>e.fill2=v)),range('Angle',l.gradientAngle,0,360,(e,v)=>e.gradientAngle=v,reset:0)],
      range('Stroke',l.stroke,0,40,(e,v)=>e.stroke=v,reset:0),colorButton('Stroke color',l.strokeColor,(v)=>update((e)=>e.strokeColor=v)),
      if(l.type!='text'&&l.type!='sticker')range('Corner radius',l.radius,0,500,(e,v)=>e.radius=v,reset:0)]),
    card('Shadow',[range('Softness',l.shadow,0,100,(e,v)=>e.shadow=v,reset:0),range('Offset X',l.shadowX,-150,150,(e,v)=>e.shadowX=v,reset:0),range('Offset Y',l.shadowY,-150,150,(e,v)=>e.shadowY=v,reset:0),colorButton('Shadow color',l.shadowColor,(v)=>update((e)=>e.shadowColor=v))]),
    if(l.type=='text'||l.type=='sticker')card('3D typography',[range('Extrusion depth',l.depth,0,60,(e,v)=>e.depth=v,reset:0),range('Tilt X',l.tiltX,-60,60,(e,v)=>e.tiltX=v,reset:0),range('Tilt Y',l.tiltY,-60,60,(e,v)=>e.tiltY=v,reset:0),range('Light direction',l.light,0,360,(e,v)=>e.light=v,reset:135),colorButton('Depth color',l.depthColor,(v)=>update((e)=>e.depthColor=v))])
  ]);
  Widget fxPanel(Layer l)=>Column(children:[
    card('Compositing',[range('Opacity',l.opacity,0,1,(e,v)=>e.opacity=v,reset:1),
      DropdownButtonFormField<int>(value:l.blend,isExpanded:true,decoration:const InputDecoration(labelText:'Blend mode'),items:List.generate(blends.length,(i)=>DropdownMenuItem(value:i,child:Text(i==0?'Normal':blends[i].name))),onChanged:(v)=>update((e)=>e.blend=v!)),
      range('Gaussian blur',l.blur,0,60,(e,v)=>e.blur=v,reset:0),
      if(l.type=='shape')range('Frosted glass',l.glass,0,60,(e,v)=>e.glass=v,reset:0)]),
    card('Color adjustment',[range('Brightness',l.brightness,0,200,(e,v)=>e.brightness=v,reset:100),range('Contrast',l.contrast,0,200,(e,v)=>e.contrast=v,reset:100),range('Saturation',l.saturation,0,200,(e,v)=>e.saturation=v,reset:100),range('Hue',l.hue,0,360,(e,v)=>e.hue=v,reset:0)])
  ]);
  void resize(int w,int h){if(w<16||h<16||w>8192||h>8192){notice('Use 16–8192 pixels');return;}change((){p.width=w;p.height=h;viewZoom=1;});}
  Future<void> customSize()async{
    final w=TextEditingController(text:p.width.toString()),h=TextEditingController(text:p.height.toString());
    final ok=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(title:const Text('Canvas dimensions'),content:Column(mainAxisSize:MainAxisSize.min,children:[TextField(controller:w,keyboardType:TextInputType.number,decoration:const InputDecoration(labelText:'Width (px)')),const SizedBox(height:10),TextField(controller:h,keyboardType:TextInputType.number,decoration:const InputDecoration(labelText:'Height (px)'))]),actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Cancel')),FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('Apply'))]));
    if(ok==true&&mounted)resize(int.tryParse(w.text)??0,int.tryParse(h.text)??0);w.dispose();h.dispose();
  }
  Widget canvasPanel()=>Column(children:[
    card('Canvas size',[button('${p.width} × ${p.height} · Custom',Icons.aspect_ratio,customSize),const SizedBox(height:8),
      row([for(final s in [('Instagram',1080,1350),('Story',1080,1920),('Square',1080,1080),('Thumbnail',1920,1080),('Facebook',1200,630),('Poster',1800,2400),('A4',2480,3508),('4K',3840,2160)])button('${s.$1} · ${s.$2}×${s.$3}',Icons.crop_free,()=>resize(s.$2,s.$3))])]),
    card('Background',[colorButton('Background color',p.bg,(v)=>change(()=>p.bg=v)),toggle('Transparent canvas',p.transparent,(v)=>change(()=>p.transparent=v)),toggle('Grid overlay',grid,(v)=>setState(()=>grid=v)),toggle('Center snapping',snap,(v)=>setState(()=>snap=v))])
  ]);
  Widget shapesPanel()=>Column(children:[
    card('Shapes',[row([for(final s in [('Rectangle',Icons.crop_square),('Circle',Icons.circle_outlined),('Triangle',Icons.change_history),('Star',Icons.star_border),('Hexagon',Icons.category_outlined),('Diamond',Icons.category_outlined),('Heart',Icons.favorite_border),('Line',Icons.horizontal_rule),('Bubble',Icons.chat_bubble_outline)])button(s.$1,s.$2,()=>add('shape',shape:s.$1))])]),
    card('Stickers',[row(['✦','✧','★','♥','⚡','✓','✕','➜','●','∞','✿','☀','☺','♫','❖','☾'].map((s)=>OutlinedButton(onPressed:()=>add('sticker',text:s),child:Text(s,style:const TextStyle(fontSize:23)))).toList())]),
    if(active?.type=='shape')card('Shape size',[range('Width',active!.w,10,8192,(e,v)=>e.w=v),range('Height',active!.h,10,8192,(e,v)=>e.h=v)])
  ]);
  Widget setupPanel()=>Column(children:[
    card('Project',[button(p.name,Icons.edit_outlined,()=>nameDialog(p.name,(v)=>change(()=>p.name=v))),const SizedBox(height:6),row([button('New',Icons.note_add_outlined,newProject),button('Open',Icons.folder_open,importProject),button('Save locally',Icons.save_outlined,()async{await persist();notice('Local save requested');}),button('Share project',Icons.ios_share,saveProject)])]),
    card('Preferences',[toggle('Auto-save',autoSave,(v){setState(()=>autoSave=v);if(v){scheduleSave();}else{saveTimer?.cancel();}}),toggle('Snap to center',snap,(v)=>setState(()=>snap=v)),toggle('Grid',grid,(v)=>setState(()=>grid=v))]),
    const Text('TYPOLAB / NATIVE STUDIO 1.0',style:TextStyle(color:Colors.white38,fontSize:11,letterSpacing:2))
  ]);
  Widget properties(){
    final l=active;
    Widget child;
    switch(panel){
      case 'Layers':child=layerPanel();break;
      case 'Canvas':child=canvasPanel();break;
      case 'Shapes':child=shapesPanel();break;
      case 'Setup':child=setupPanel();break;
      default:
        if(l==null){child=const Center(child:Padding(padding:EdgeInsets.all(24),child:Text('Select a layer on the canvas or in Layers.')));}
        else if(panel=='Text'&&(l.type=='text'||l.type=='sticker')){child=textPanel(l);}
        else if(panel=='Move'){child=movePanel(l);}
        else if(panel=='Style'){child=stylePanel(l);}
        else if(panel=='FX'){child=fxPanel(l);}
        else{child=const Text('Select a text or sticker layer.');}
    }
    return Column(children:[
      Padding(padding:const EdgeInsets.fromLTRB(14,6,8,4),child:Row(children:[Expanded(child:Text(panel,style:const TextStyle(fontWeight:FontWeight.bold,fontSize:15))),if(l?.locked==true)const Text('Locked',style:TextStyle(color:Colors.orange)),IconButton(tooltip:'Deselect',onPressed:()=>setState(()=>selected.clear()),icon:const Icon(Icons.close,size:18))])),
      Expanded(child:SingleChildScrollView(key:PageStorageKey(panel),padding:const EdgeInsets.fromLTRB(12,0,12,18),child:child)),
      const Divider(height:1),
      SizedBox(height:60,child:ListView.builder(scrollDirection:Axis.horizontal,itemCount:panels.length,itemBuilder:(ctx,i)=>InkWell(onTap:()=>setState(()=>panel=panels[i]),child:SizedBox(width:64,child:Column(mainAxisAlignment:MainAxisAlignment.center,children:[Icon(icons[i],size:22,color:panel==panels[i]?accent:Colors.white54),const SizedBox(height:4),Text(panels[i],style:TextStyle(fontSize:10,color:panel==panels[i]?accent:Colors.white54))])))))
    ]);
  }
  @override Widget build(BuildContext context){
    if(!ready)return const Scaffold(body:Center(child:Column(mainAxisSize:MainAxisSize.min,children:[StudioMark(),SizedBox(height:18),Text('TYPOLAB',style:TextStyle(fontSize:26,letterSpacing:5,fontWeight:FontWeight.w800)),SizedBox(height:8),Text('DESIGN / TYPE / CREATE',style:TextStyle(fontSize:10,letterSpacing:3,color:Colors.white54))])));
    return Scaffold(appBar:AppBar(toolbarHeight:54,title:const Row(children:[StudioMark(size:30),SizedBox(width:9),Text('TypoLab',style:TextStyle(fontWeight:FontWeight.w800,fontSize:20))]),actions:[
      IconButton(tooltip:'Undo',onPressed:history.past.isEmpty?null:()=>undo(false),icon:const Icon(Icons.undo,size:21)),
      IconButton(tooltip:'Redo',onPressed:history.future.isEmpty?null:()=>undo(true),icon:const Icon(Icons.redo,size:21)),
      Padding(padding:const EdgeInsets.only(right:8),child:FilledButton(onPressed:busy?null:exportDialog,child:const Text('Export')))
    ]),body:SafeArea(top:false,child:Stack(children:[
      LayoutBuilder(builder:(ctx,b)=>b.maxWidth>b.maxHeight*1.15?Row(children:[Expanded(flex:6,child:viewport()),const VerticalDivider(width:1),Expanded(flex:4,child:properties())]):Column(children:[Expanded(flex:52,child:viewport()),const Divider(height:1),Expanded(flex:48,child:properties())])),
      if(busy)const Positioned.fill(child:ColoredBox(color:Colors.black87,child:Center(child:Column(mainAxisSize:MainAxisSize.min,children:[CircularProgressIndicator(),SizedBox(height:16),Text('Rendering artwork…')]))))
    ])));
  }
}
class StudioMark extends StatelessWidget{
  const StudioMark({super.key,this.size=78});
  final double size;
  @override Widget build(BuildContext context)=>Container(width:size,height:size,decoration:BoxDecoration(color:accent,borderRadius:BorderRadius.circular(size*.22)),child:CustomPaint(painter:MarkPainter()));
}
class MarkPainter extends CustomPainter{
  @override void paint(Canvas canvas,Size size){
    final p=Paint()..color=const Color(0xff101215)..strokeWidth=size.width*.105..strokeCap=StrokeCap.square;
    canvas.drawLine(Offset(size.width*.24,size.height*.28),Offset(size.width*.76,size.height*.28),p);
    canvas.drawLine(Offset(size.width*.50,size.height*.28),Offset(size.width*.50,size.height*.73),p);
    canvas.drawCircle(Offset(size.width*.75,size.height*.72),size.width*.06,Paint()..color=const Color(0xff101215));
  }
  @override bool shouldRepaint(covariant MarkPainter oldDelegate)=>false;
}
