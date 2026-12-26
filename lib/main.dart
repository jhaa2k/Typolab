import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:file_picker/file_picker.dart';
import 'studio_qr.dart';
import 'badge_studio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';
import 'model.dart';
import 'renderer.dart';
import 'stickers.dart';
import 'studio_sticker_pack.dart';
import 'studio_shape_library.dart';
import 'studio_asset_picker.dart';
import 'creative_tools.dart';
import 'vector_tools.dart';
import 'svg_import.dart';
import 'rich_type.dart';
import 'studio_effects.dart';
import 'studio_layer_fx.dart';
import 'studio_glass.dart';
import 'project_library.dart';
import 'image_memory.dart';
import 'perspective.dart';
import 'freeform_gradient.dart';
import 'document_svg.dart';
import 'svg_text_outline.dart';
import 'workspace_tools.dart';
import 'studio_settings.dart';
import 'studio_section_icons.dart';
import 'studio_icon_actions.dart';
import 'studio_alignment_grid.dart';
import 'studio_tool_sheet.dart';
import 'studio_property_search.dart';
import 'type_composer.dart';
import 'exact_zoom_dialog.dart';
import 'studio_color_picker.dart';
import 'pixel_workbench.dart';
import 'pixel_photo.dart';
import 'pattern_studio.dart';
import 'procedural_textures.dart';
import 'text_path.dart';
import 'material_studio.dart';
import 'text_warp.dart';
import 'color_lab.dart';
import 'smart_assist.dart';
import 'text_frames.dart';
import 'tone_studio.dart';

import 'studio_guides.dart';
import 'studio_production_tools.dart';
import 'palette_lab.dart';
import 'type_preset_catalog.dart';
import 'studio_font_catalog.dart';
import 'studio_font_picker.dart';
import 'quick_layout_tools.dart';
import 'studio_workflow_tools.dart';
import 'studio_area_selection.dart';
import 'studio_asset_suite.dart';
import 'studio_raster_export.dart';
import 'studio_export_sheet.dart';

Uint8List encodeJpeg((Uint8List,int) input){final decoded=img.decodePng(input.$1);if(decoded==null)throw StateError('Image conversion failed');return img.encodeJpg(decoded,quality:input.$2);}

void main(){
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(() async* {
    for (final font in bundledStudioFonts) {
      yield LicenseEntryWithLineBreaks([font.family], await rootBundle.loadString(font.licenseFile!));
    }
  });
  LicenseRegistry.addLicense(()async*{yield const LicenseEntryWithLineBreaks(['Lucide sticker pack'],lucideStickerLicense);});
  runApp(const TypoLab());
}
class TypoLab extends StatefulWidget {
  const TypoLab({super.key});
  @override State<TypoLab> createState()=>_TypoLabState();
}
class _TypoLabState extends State<TypoLab>{
  final appearance=ValueNotifier<(ThemeMode,int)>((ThemeMode.dark,0xffb9f56a));
  @override void dispose(){appearance.dispose();super.dispose();}
  ThemeData studioTheme(Brightness brightness,int seed){
    final dark=brightness==Brightness.dark;
    final generated=ColorScheme.fromSeed(seedColor:Color(seed),brightness:brightness,
      surface:dark?const Color(0xff121316):const Color(0xfffafafa));
    final colors=dark?generated.copyWith(
      surfaceContainer:const Color(0xff1b1d21),surfaceContainerHigh:const Color(0xff21242a),
      surfaceContainerHighest:const Color(0xff282c32),outlineVariant:const Color(0xff383d45),
    ):generated.copyWith(
      surfaceContainerLow:const Color(0xfff5f5f7),surfaceContainer:const Color(0xffeeeff2),
      surfaceContainerHigh:const Color(0xffe8eaee),surfaceContainerHighest:const Color(0xffe1e4e9),
    );
    return ThemeData(useMaterial3:true,colorScheme:colors,fontFamily:'Poppins',
      scaffoldBackgroundColor:dark?const Color(0xff0b0c0e):const Color(0xffeceef2),
      appBarTheme:AppBarTheme(backgroundColor:colors.surface,surfaceTintColor:Colors.transparent,elevation:0,centerTitle:false),
      bottomSheetTheme:BottomSheetThemeData(backgroundColor:colors.surfaceContainerHigh,surfaceTintColor:Colors.transparent,shape:const RoundedRectangleBorder(borderRadius:BorderRadius.vertical(top:Radius.circular(22)))),
      dividerTheme:DividerThemeData(color:colors.outlineVariant,thickness:1),
      sliderTheme:const SliderThemeData(trackHeight:3,thumbShape:RoundSliderThumbShape(enabledThumbRadius:8)),
      filledButtonTheme:FilledButtonThemeData(style:FilledButton.styleFrom(
        minimumSize:const Size(48,48),shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(14)),
      )),
      outlinedButtonTheme:OutlinedButtonThemeData(style:OutlinedButton.styleFrom(
        minimumSize:const Size(48,48),shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(12)),
      )),
      inputDecorationTheme:InputDecorationTheme(filled:true,fillColor:colors.surfaceContainerHighest,
        border:OutlineInputBorder(borderRadius:BorderRadius.circular(12))),
    );
  }
  @override Widget build(BuildContext context)=>ValueListenableBuilder(
    valueListenable:appearance,
    builder:(ctx,style,_)=>MaterialApp(
      debugShowCheckedModeBanner:false,title:'TypoLab',themeMode:style.$1,
      scrollBehavior:const MaterialScrollBehavior().copyWith(scrollbars:false),
      theme:studioTheme(Brightness.light,style.$2),darkTheme:studioTheme(Brightness.dark,style.$2),
      home:EditorScreen(appearance:appearance),
    ),
  );
}

class EditorScreen extends StatefulWidget{
  const EditorScreen({super.key,required this.appearance});
  final ValueNotifier<(ThemeMode,int)> appearance;
  @override State<EditorScreen> createState()=>_EditorScreenState();
}
class _EditorScreenState extends State<EditorScreen> with WidgetsBindingObserver{
  Project p=Project();
  final history=History();
  Map<String,ui.Image> images=<String,ui.Image>{};
  final canvasRevision=ValueNotifier<int>(0);
  void redraw()=>canvasRevision.value++;
  final snapX=<double>[],snapY=<double>[];
  Rect? dragLocalBounds;
  final selected=<String>{};
  final panels=['Projects','Text','Objects','Canvas','Finish','Layers','Move','Style','FX','Setup'];
  final icons=[Icons.folder_open,Icons.text_fields,Icons.category_outlined,Icons.crop_free,Icons.auto_awesome,Icons.layers_outlined,Icons.open_with,Icons.palette_outlined,Icons.tune,Icons.settings_outlined];
  String panel='Layers';
  bool inspectorVisible = true;
  String workspaceDensity='Balanced',visionPreview='Normal';
  bool layerThumbnails=true,quickActions=true;
  Map<String,dynamic>? copiedAppearance;
  Project? appearanceProject;
  String? styleFeedback;
  Timer? styleFeedbackTimer;
  Future<void> preferenceQueue=Future<void>.value();
  final openSections = <String,String?>{};
  String propertyQuery='',propertyQueryPanel='';
  String get currentPropertyQuery=>propertyQueryPanel==panel?propertyQuery:'';
  final guidePosition=ValueNotifier<Offset?>(null);
  bool showGuides=true;
  Future<List<LibraryEntry>>? savedVersions;
  String librarySort='Recent',libraryCategory='All';bool favoritesOnly=false;
  final librarySearch=TextEditingController(),layerSearch=TextEditingController();
  bool libraryWorking=false;
  void showPanel(String next, {String? section}) => setState(() {
    if(panel!=next)propertyQuery='';
    panel = next;
    inspectorVisible = true;
    if (section != null) { propertyQuery=''; openSections[next] = section; }
  });
  bool ready=false,busy=false,grid=false,snap=true,autoSave=true,multi=false;
  double viewZoom=1,nudgeStep=10;
  bool canvasAxisOnly=false,safeAxisOnly=false;
  Offset viewPan=Offset.zero,panStart=Offset.zero,canvasOrigin=Offset.zero;
  String layerQuery='',layerFilter='All',projectQuery='';
  // Workspace navigation is opt-in; empty/locked-layer drags must never pan.
  bool panMode=false,workspaceGesture=false;
  final canvasPointers=<int>{};
  Offset? canvasTouchDown;
  void canvasPointerDown(PointerDownEvent event){
    if(canvasPointers.isEmpty)canvasTouchDown=event.localPosition;
    canvasPointers.add(event.pointer);
  }
  void canvasPointerFinished(PointerEvent event){
    canvasPointers.remove(event.pointer);
    if(canvasPointers.isEmpty)canvasTouchDown=null;
  }
  Timer? saveTimer;
  String? gestureBefore,sliderBefore;
  Offset startPoint=Offset.zero;
  double startZoom=1,startCanvasZoom=1,startFit=1;
  Offset pinchFromCenter=Offset.zero;
  final starts=<String,Layer>{};
  int sequence=0;
  String? focusedLayerId;
  Layer? get active {
    if(selected.contains(focusedLayerId)){
      final focused=p.layers.where((l)=>l.id==focusedLayerId).firstOrNull;
      if(focused!=null)return focused;
    }
    return p.layers.reversed.where((l)=>selected.contains(l.id)).firstOrNull;
  }
  StudioRenderer get renderer=>StudioRenderer(p,images);
  String uid()=> 'l'+DateTime.now().microsecondsSinceEpoch.toString()+'_'+(sequence++).toString();
  @override void initState(){super.initState(); WidgetsBinding.instance.addObserver(this);load();}
  @override void didChangeAppLifecycleState(AppLifecycleState state){
    if(state!=AppLifecycleState.hidden&&state!=AppLifecycleState.paused)return;
    if(!ready||!autoSave||replacingProject)return;
    final continuousEdit=gestureBefore??sliderBefore;
    final current=continuousEdit==null?null:p.snapshot();
    if(saveTimer?.isActive!=true&&(continuousEdit==null||continuousEdit==current))return;
    saveTimer?.cancel();
    saveTimer=null;
    unawaited(persist());
  }
  @override void dispose(){styleFeedbackTimer?.cancel();WidgetsBinding.instance.removeObserver(this);saveTimer?.cancel();librarySearch.dispose();layerSearch.dispose();canvasRevision.dispose();guidePosition.dispose();for(final im in images.values){im.dispose();}super.dispose();}
  Future<File> storage()async=>File('${(await getApplicationDocumentsDirectory()).path}/typolab.json');
  Future<T?> settledDialog<T>({required BuildContext context,required WidgetBuilder builder})async{
    if(!mounted||!context.mounted)return null;
    final route=DialogRoute<T>(context:context,builder:builder);
    final result=await Navigator.of(context,rootNavigator:true).push(route);
    await route.completed;
    return result;
  }
  Future<T?> settledSheet<T>({required BuildContext context,required WidgetBuilder builder,bool isScrollControlled=false,bool useSafeArea=false,bool? showDragHandle})async{
    if(!mounted||!context.mounted)return null;
    ModalRoute<dynamic>? route;
    final result=await showModalBottomSheet<T>(context:context,isScrollControlled:isScrollControlled,useSafeArea:useSafeArea,showDragHandle:showDragHandle,builder:(ctx){route=ModalRoute.of(ctx);return builder(ctx);});
    await route?.completed;
    return result;
  }
  Future<void> hydrate(Project project,{Map<String,ui.Image>? target})async{
    final cache=target??images;
    for(final e in project.fonts.entries){
      try{final loader=FontLoader(e.key)..addFont(Future.value(ByteData.sublistView(base64Decode(e.value))));await loader.load();}catch(_){}
    }
    final retained=retainedImageIds(project);
    for(final e in project.assets.entries){
      if(!mounted)return;
      if(!retained.contains(e.key)||cache.containsKey(e.key))continue;
      try{final image=await decodeStudioImage(await compute(base64Decode,e.value),maxEdge:1536,maxPixels:2359296);if(!mounted){image.dispose();return;}cache[e.key]=image;}catch(_){}
    }
  }
  bool replacingProject=false;
  Future<void> replaceProject(Project next)async{
    if(replacingProject||!mounted)throw StateError('Another project is opening');
    saveTimer?.cancel();
    setState(()=>replacingProject=true);
    final fresh=<String,ui.Image>{};
    var installed=false;
    try{
      await saveQueue;
      if(!mounted)return;
      await hydrate(next,target:fresh);
      if(!mounted)return;
      final previous=images;
      setState((){p=next;images=fresh;copiedAppearance=null;appearanceProject=null;styleFeedback=null;styleFeedbackTimer?.cancel();selected.clear();focusedLayerId=null;multi=false;layerSearch.clear();layerQuery='';layerFilter='All';history.clear();viewZoom=1;viewPan=Offset.zero;panMode=false;workspaceGesture=false;canvasTouchDown=null;canvasPointers.clear();});
      installed=true;redraw();
      WidgetsBinding.instance.addPostFrameCallback((_){for(final im in previous.values){im.dispose();}});
    }finally{
      if(!installed){for(final im in fresh.values){im.dispose();}}
      if(mounted)setState(()=>replacingProject=false);
    }
  }
  Future<void> load()async{
    await loadWorkspacePreferences();
    if(!mounted)return;
    bool restored=false;
    try{
      final f=await storage();
      for(final candidate in [f,File('${f.path}.recovery')]){
        if(!await candidate.exists())continue;
        try{final next=Project.decode(await candidate.readAsString());if(!mounted)return;p=next;await hydrate(p);restored=true;if(candidate.path!=f.path)notice('Recovered previous autosave');break;}
        catch(_){continue;}
      }
    }catch(_){}
    if(!mounted)return;
    if(!restored&&p.layers.isEmpty&&p.name=='Untitled design'){
      final l=Layer(uid(),'text','Headline',540,610)..text='MAKE\nIT TYPE.'..size=142..w=950..weight=8;
      final s=Layer(uid(),'text','Caption',540,870)..text='T Y P O L A B   /   S T U D I O'..size=28..fill=0xffb9f56a..w=900..weight=5;
      p.layers=[l,s];selected.add(l.id);
    }
    await Future<void>.delayed(const Duration(milliseconds:450));
    if(mounted)setState(()=>ready=true);
  }
  Future<File> preferenceFile()async=>File('${(await getApplicationDocumentsDirectory()).path}/workspace_preferences.json');
  Future<void> loadWorkspacePreferences()async{
    try{final f=await preferenceFile();if(!await f.exists())return;final data=WorkspacePreferences.decode(await f.readAsString());
      if(!mounted)return;widget.appearance.value=(data.theme,data.accentColor);workspaceDensity=data.density;visionPreview=data.vision;layerThumbnails=data.thumbnails;quickActions=data.quickActions;autoSave=data.autoSave;snap=data.snap;grid=data.grid;showGuides=data.guides;recentColors..clear()..addAll(data.recentColors);
    }catch(_){}
  }
  WorkspacePreferences get workspacePreferences=>WorkspacePreferences(density:workspaceDensity,vision:visionPreview,thumbnails:layerThumbnails,quickActions:quickActions,autoSave:autoSave,snap:snap,grid:grid,guides:showGuides,recentColors:List.of(recentColors),theme:widget.appearance.value.$1,accentColor:widget.appearance.value.$2);
  void saveWorkspacePreferences(){
    final value=workspacePreferences.encode();
    preferenceQueue=preferenceQueue.then((_)async{try{final f=await preferenceFile(),tmp=File('${f.path}.tmp');await tmp.writeAsString(value,flush:true);await tmp.rename(f.path);}catch(_){}});
  }
  void openStudioSettings(){
    Navigator.of(context).push<void>(MaterialPageRoute<void>(builder:(_)=>StudioSettingsScreen(
      initial:workspacePreferences,
      onChanged:(next){
        if(!mounted)return;
        final autosaveChanged=autoSave!=next.autoSave;
        widget.appearance.value=(next.theme,next.accentColor);
        workspaceChange((){
          workspaceDensity=next.density;visionPreview=next.vision;layerThumbnails=next.thumbnails;
          quickActions=next.quickActions;autoSave=next.autoSave;snap=next.snap;grid=next.grid;showGuides=next.guides;
        });
        if(autosaveChanged){if(autoSave){scheduleSave();}else{saveTimer?.cancel();}}
      },
    )));
  }
  void workspaceChange(VoidCallback action){if(!mounted)return;setState(action);saveWorkspacePreferences();}
  void notice(String s){if(!mounted)return;final messenger=ScaffoldMessenger.maybeOf(context);if(messenger!=null)messenger.showSnackBar(SnackBar(content:Text(s),duration:const Duration(seconds:2)));}
  void scheduleSave(){if(!autoSave||!mounted||replacingProject)return;saveTimer?.cancel();saveTimer=Timer(const Duration(milliseconds:1200),()=>persist());}
  Future<void> saveQueue=Future<void>.value();
  Future<bool> persist(){
    final project=p;
    var saved=false;
    saveQueue=saveQueue.then((_)async{
      if(!mounted||!identical(project,p)||replacingProject)return;
      try{
        final document={...project.document(),'version':1,'assets':Map<String,String>.of(project.assets),'fonts':Map<String,String>.of(project.fonts)};
        final encoded=await compute<Map<String,dynamic>,String>(jsonEncode,document);
        if(!mounted||!identical(project,p))return;
        final f=await storage(),tmp=File('${f.path}.tmp');
        await tmp.writeAsString(encoded,flush:true);
        if(await f.exists()){
          final backup=File('${f.path}.recovery'),staged=File('${f.path}.recovery.tmp');
          await f.copy(staged.path);await staged.rename(backup.path);
        }
        await tmp.rename(f.path);saved=true;
      }catch(e){notice('Save failed: $e');}
    });
    return saveQueue.then((_)=>saved);
  }
  void change(VoidCallback action){
    if(!mounted)return;
    if(replacingProject)return;
    final before=p.snapshot();setState(action);redraw();history.record(before,p.snapshot());scheduleSave();
  }
  void update(void Function(Layer) action){if(!mounted)return;final l=active;if(l==null||l.locked)return;change(()=>action(l));}
  void updateAll(void Function(Layer) action)=>change(()=>p.layers.where((l)=>selected.contains(l.id)&&!l.locked).forEach(action));
  void cleanSelection()=>selected.removeWhere((id)=>!p.layers.any((l)=>l.id==id));
  void undo(bool redo){
    if(replacingProject||busy||libraryWorking)return;
    final result=redo?history.redo(p.snapshot()):history.undo(p.snapshot());
    if(result==null)return;setState((){p.restore(result);cleanSelection();});redraw();scheduleSave();
  }
  void add(String type,{String shape='Rectangle',String text='YOUR TEXT',String asset='',double? width,double? height,void Function(Layer)? configure}){
    if(!mounted||replacingProject)return;
    if(p.layers.length>=200){notice('Layer limit reached');return;}
    change((){
      final l=Layer(uid(),type,type=='shape'?shape:type=='sticker'?'Sticker':type=='image'?'Image':'Text',p.width/2,p.height/2)
        ..shape=shape..text=text..asset=asset..w=width??(type=='text'?p.width*.85:320)..h=height??320;
      if(type=='shape')l.fill=0xffb9f56a;
      if(type=='sticker'){
        l.size=150;
        final design = stickerById(shape);
        if (design != null){ l.name = design.label; l.fill = design.color.value; }
      }
      configure?.call(l);
      p.layers.add(l);selected..clear()..add(l.id);
      panel=type=='text'?'Text':type=='shape'?'Objects':'Layers'; inspectorVisible=true;
    });
  }
  void select(Layer l){
    setState((){
      focusedLayerId=l.id;
      if(multi){if(!selected.add(l.id))selected.remove(l.id);}
      else{selected.clear();selected.add(l.id);if(l.group.isNotEmpty){selected.addAll(p.layers.where((e)=>e.group==l.group).map((e)=>e.id));}}
    });
  }
  void duplicate(){
    change((){
      final copies=p.layers.where((l)=>selected.contains(l.id)&&!l.locked).map((l)=>Layer.fromJson(jsonDecode(jsonEncode(l.toJson())) as Map<String,dynamic>)..id=uid()..name='${l.name} copy'..x+=24..y+=24..group='').toList();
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
    if(busy||replacingProject||p.layers.length>=200){notice('Cannot add another layer right now');return;}
    final originalProject=p;
    try{
      final picked=await FilePicker.platform.pickFiles(type:FileType.image,withData:true);
      if(picked==null||!mounted||!identical(p,originalProject)||replacingProject)return;final file=picked.files.single;final bytes=file.bytes??await File(file.path!).readAsBytes();
      if(bytes.length>30*1024*1024){notice('Image must be under 30 MB');return;}
      final im=await decodeStudioImage(bytes,maxEdge:1536,maxPixels:2359296);if(!mounted){im.dispose();return;}final id=uid();final encoded=await compute(base64Encode,bytes);if(!mounted||!identical(originalProject,p)||replacingProject||p.layers.length>=200){im.dispose();return;}images[id]=im;p.assets[id]=encoded;
      final scale=math.min(p.width*.85/im.width,p.height*.85/im.height);
      if(mounted)add('image',asset:id,width:im.width*scale,height:im.height*scale);
    }catch(e){notice('Image import failed: $e');}
  }
  Future<void> pickStudioFont(Layer layer) async {
    final project = p;
    final result = await settledSheet<String>(
      context: context, isScrollControlled: true, useSafeArea: true,
      builder: (_) => StudioFontPicker(
        family: layer.font, layerText: layer.text, imported: List.of(project.fonts.keys),
      ),
    );
    if (result == null || !mounted || !identical(project, p) ||
        replacingProject || !p.layers.contains(layer) || layer.locked) return;
    if (result == StudioFontPicker.importAction) {
      await importFont(target: layer);
    } else if (result != layer.font) {
      change(() => layer.font = result);
    }
  }
  Future<void> importFont({Layer? target})async{
    final project=p;
    try{
      final picked=await FilePicker.platform.pickFiles(type:FileType.custom,allowedExtensions:['ttf','otf'],withData:true,allowMultiple:true);
      if(picked==null)return;
      String? last;int loaded=0;
      for(final file in picked.files){
        if(!mounted||!identical(p,project)||replacingProject)return;
        try{final bytes=file.bytes??await File(file.path!).readAsBytes();if(bytes.length>20*1024*1024)continue;
          final family=file.name.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'),'_')+'_'+uid();
          final loader=FontLoader(family)..addFont(Future.value(ByteData.sublistView(bytes)));await loader.load();
          final encoded=await compute(base64Encode,bytes);if(!mounted||!identical(p,project)||replacingProject)return;project.fonts[family]=encoded;last=family;loaded++;
        }catch(_){}
      }
      if(mounted&&identical(p,project)&&!replacingProject){if(last!=null){final layer=target??active;if(layer!=null&&p.layers.contains(layer)&&!layer.locked)change(()=>layer.font=last!);}setState((){});scheduleSave();notice('Loaded $loaded of ${picked.files.length} fonts');}
    }catch(e){notice('Font import failed: $e');}
  }
  bool projectTransferWorking = false;

  Future<void> importProject({bool verifyOnly = false}) async {
    if (projectTransferWorking || replacingProject || busy || libraryWorking) return;
    final current = p;
    setState(() => projectTransferWorking = true);
    try {
      // Android's MIME database does not know .tlp. Let the documented format
      // determine eligibility after the picker instead of hiding valid backups.
      final result = await FilePicker.platform.pickFiles(
        type: FileType.any, withData: false, allowMultiple: false,
      );
      if (result == null || !mounted || !identical(p, current)) return;
      final file = result.files.single;
      final path = file.path;
      final bytes = file.bytes ?? (path != null
          ? await readProjectFile(File(path))
          : throw const FormatException('File is unavailable. Download it to Files, then try again.'));
      final next = await compute(readEditableProject, bytes);
      await verifyProjectMedia(next);
      if (!mounted || !identical(p, current)) return;
      if (verifyOnly) {
        await settledDialog<void>(context: context, builder: (ctx) => AlertDialog(
          scrollable: true, title: const Text('Backup check passed'),
          content: Text('${next.name} · ${next.width} × ${next.height} px\n'
              '${next.layers.length} layers · ${next.assets.length} images · ${next.fonts.length} custom fonts\n\n'
              'This check did not replace your canvas. Use Import backup to open the design.'),
          actions: [FilledButton(onPressed: () => Navigator.pop(ctx), child: const Text('Done'))],
        ));
        return;
      }
      if (!await confirmNewCanvas('Open ${next.name}?')) return;
      if (!mounted || !identical(p, current)) return;
      await replaceProject(next);
      if (!mounted) return;
      scheduleSave();
      notice('Project opened');
    } catch (error) {
      if (!mounted) return;
      final detail = error is FormatException
          ? error.message
          : 'Could not read this file. Download it to Files and try again.';
      await settledDialog<void>(context: context, builder: (ctx) => AlertDialog(
        scrollable: true, title: const Text('Could not open backup'),
        content: Text('$detail\n\nYour current canvas was not replaced.'),
        actions: [FilledButton(onPressed: () => Navigator.pop(ctx), child: const Text('OK'))],
      ));
    } finally {
      if (mounted) setState(() => projectTransferWorking = false);
    }
  }
  Future<void> exportTextureTile(Layer l)async{
    if(busy||replacingProject||!isProceduralTexture(l.option('fillPattern','None')))return;
    final project=p,recipe=TextureRecipe.fromLayer(l);
    final size=await settledDialog<int>(context:context,builder:(ctx)=>SimpleDialog(title:const Text('Seamless PNG tile'),children:[
      const Padding(padding:EdgeInsets.fromLTRB(24,0,24,8),child:Text('Exports the unrotated repeating texture with its selected colors and opacity.')),
      for(final n in [256,512,1024])SimpleDialogOption(onPressed:()=>Navigator.pop(ctx,n),child:Text('$n × $n px')),
    ]));
    if(size==null||!mounted||!identical(project,p)||busy||replacingProject)return;
    setState(()=>busy=true);
    ui.Picture? picture;ui.Image? image;
    try{
      final recorder=ui.PictureRecorder(),canvas=Canvas(recorder);
      drawTextureTile(canvas,Rect.fromLTWH(0,0,size.toDouble(),size.toDouble()),recipe);
      picture=recorder.endRecording();image=await picture.toImage(size,size);
      final bytes=await image.toByteData(format:ui.ImageByteFormat.png);
      if(bytes==null)throw StateError('Tile encoder returned no bytes');
      await saveArtwork(bytes.buffer.asUint8List(bytes.offsetInBytes,bytes.lengthInBytes),'png');
    }catch(e){if(mounted)notice('Texture export: $e');}
    finally{image?.dispose();picture?.dispose();if(mounted)setState(()=>busy=false);}
  }
  Future<String?> saveArtwork(Uint8List bytes,String ext,{bool share=false,bool quiet=false})async{
    if(bytes.isEmpty)throw StateError('Export produced no data');
    final dir=await getTemporaryDirectory(),name=p.name.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'),'_');
    final filename='${name.isEmpty?'TypoLab':name.substring(0,math.min(60,name.length))}_${DateTime.now().microsecondsSinceEpoch}.$ext';
    final file=File('${dir.path}/$filename');
    try{
      await file.writeAsBytes(bytes,flush:true);
      final saved=await const MethodChannel('typolab/export').invokeMethod<String>('saveToDevice',{'path':file.path,'name':filename,'extension':ext});
      if(saved==null){if(!quiet)notice('Save cancelled');return null;}
      if(!quiet)notice('Saved to $saved');
      if(share&&mounted){try{await Share.shareXFiles([XFile(file.path)]);}catch(e){notice('Saved successfully; sharing failed: $e');}}
      return saved;
    }finally{if(!share){try{if(await file.exists())await file.delete();}catch(_){}}}
  }
  Future<void> shareFile(Uint8List bytes,String ext)async{
    final dir=await getTemporaryDirectory();
    final name=p.name.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'),'_');
    final file=File('${dir.path}/${name}_${DateTime.now().millisecondsSinceEpoch}.$ext');
    await file.writeAsBytes(bytes,flush:true);
    await Share.shareXFiles([XFile(file.path)]);
  }
  Future<void> saveProject({bool download = false}) async {
    if (projectTransferWorking || replacingProject || busy || libraryWorking) return;
    setState(() => projectTransferWorking = true);
    try {
      final document = {...p.document(), 'version': 1,
        'assets': Map<String,String>.of(p.assets), 'fonts': Map<String,String>.of(p.fonts)};
      final raw = await compute<Map<String,dynamic>,String>(jsonEncode, document);
      final bytes = await compute(encodeProjectArchive, raw);
      if (!mounted) return;
      if (download) {
        await saveArtwork(bytes, 'tlp');
      } else {
        await shareFile(bytes, 'tlp');
      }
    } catch (e) {
      if (mounted) notice('Project export failed: $e');
    } finally {
      if (mounted) setState(() => projectTransferWorking = false);
    }
  }
  Future<bool> confirmNewCanvas(String title)async{
    if(!mounted||replacingProject||libraryWorking||busy)return false;
    final project=p;
    final result=await settledDialog<String>(context:context,builder:(ctx)=>AlertDialog(
      scrollable:true,title:Text(title),
      content:const Text('Save an editable copy in My projects before replacing this canvas.'),
      actions:[
        TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('Cancel')),
        TextButton(onPressed:()=>Navigator.pop(ctx,'skip'),child:const Text('Continue without saving')),
        FilledButton.icon(onPressed:()=>Navigator.pop(ctx,'save'),icon:const Icon(Icons.save_outlined,size:18),label:const Text('Save & continue')),
      ],
    ));
    if(result==null||!mounted||!identical(p,project)||replacingProject||libraryWorking||busy)return false;
    if(result=='save'&&!await checkpoint())return false;
    return mounted&&identical(p,project)&&!replacingProject;
  }
  Future<void> newProject()async{
    if(!await confirmNewCanvas('New project?'))return;
    await replaceProject(Project()..name='New design');scheduleSave();
  }
  Future<void> openStudioPalette()async{
    if(busy||replacingProject)return;
    final project=p,layer=active;
    Uint8List? photo;
    if(layer?.type=='image'){
      final preview=images[layer!.asset];
      if(preview!=null){
        try {final data=await preview.toByteData(format:ui.ImageByteFormat.png);
          if(data!=null)photo=data.buffer.asUint8List(data.offsetInBytes,data.lengthInBytes);
        } catch(_) { photo=null; }
      }
    }
    if(!mounted||!identical(project,p)||busy||replacingProject)return;
    final output=await settledDialog<PaletteLabResult>(context:context,builder:(_)=>
      PaletteLabDialog(seed:layer?.fill??brandColors.firstOrNull??0xffb9f56a,background:p.bg,photoBytes:photo));
    if(output==null||!mounted||!identical(project,p)||replacingProject)return;
    final before=brandColors;
    final colors=<int>{...before,...output.colors}.take(40).toList();
    final added=colors.length-before.length;
    if(added<1){notice(before.length>=40?'Brand palette is full. Remove a swatch to add more.':'These colors are already saved.');return;}
    change(()=>p.extra['palette']=colors);
    notice('Added $added project swatches');
  }

  Future<void> openContactSheet()async{
    if(busy||replacingProject)return;
    final project=p,engine=renderer,space=Size(p.width.toDouble(),p.height.toDouble());
    final items=<StudioSheetItem>[
      for(final l in p.layers)
        if(l.visible&&!l.locked&&selected.contains(l.id))StudioSheetItem(l,bounds:MatrixUtils.transformRect(engine.matrix(l),engine.bounds(l))),
    ];
    if(items.isEmpty){notice('Select visible, unlocked layers first');return;}
    final free=200-p.layers.length;
    if(free<items.length){notice('Not enough free layers for the sheet');return;}
    final answer=await settledDialog<StudioSheetOptions>(context:context,builder:(_)=>
      StudioContactSheetDialog(size:space,items:items,maxLayers:free));
    if(answer==null||!mounted||!identical(project,p)||busy||replacingProject||p.width.toDouble()!=space.width||p.height.toDouble()!=space.height)return;
    if(items.any((e)=>!p.layers.contains(e.layer)||e.layer.locked))return;
    try{
      final generated=buildStudioContactSheet(space,items,answer,uid:uid,maxLayers:200-p.layers.length);
      if(generated.isEmpty)return;
      change((){
        p.layers.addAll(generated);
        selected..clear()..addAll(generated.map((e)=>e.id));
        panel='Layers';inspectorVisible=true;
      });
      notice('Editable contact sheet added · Undo available');
    } on FormatException catch(e){notice(e.message.toString());}
  }

  Map<String,int> exportSourceDemand(Project document,int w,int h){
    final engine=StudioRenderer(document,images),demand=<String,int>{};
    for(final l in document.layers){
      if(!l.visible||l.opacity<=0)continue;
      final ids=[l.asset,l.option('texture','')].where((x)=>x.isNotEmpty).toSet();
      if(ids.isEmpty)continue;
      final rect=MatrixUtils.transformRect(engine.matrix(l),engine.bounds(l));
      final plane=rect.width.abs()*w/document.width*rect.height.abs()*h/document.height;
      final crop=l.type=='image'?l.number('cropScale',1,1,5):1.0;
      final charge=(plane.isFinite?plane*crop*crop:w*h.toDouble()).clamp(16000,80000000).ceil();
      for(final id in ids){demand[id]=math.max(demand[id]??0,charge);}
    }
    return demand;
  }

  Future<void> openEditHistory()async{
    if(busy||replacingProject||libraryWorking)return;
    if(history.past.isEmpty&&history.future.isEmpty){notice('No edit history in this session');return;}
    final project=p;
    final past=List<String>.of(history.past),future=List<String>.of(history.future);
    final step=await settledDialog<int>(context:context,builder:(_)=>StudioHistoryDialog(past:past,future:future));
    if(step==null||!mounted||!identical(project,p)||busy||replacingProject||libraryWorking)return;
    final result=jumpStudioHistory(history,p.snapshot(),step);
    if(result==null)return;
    setState((){p.restore(result);cleanSelection();});redraw();scheduleSave();
  }

  Future<void> openBatchExport({({int width,int height})? initialOutput,int initialQuality=95,bool? initialTransparency})async{
    if(busy||replacingProject||libraryWorking)return;
    final project=p;
    final recipe=await settledDialog<StudioBatchRecipe>(context:context,builder:(_)=>
      StudioBatchDialog(width:p.width,height:p.height,transparent:initialTransparency??p.transparent,initialOutput:initialOutput,initialQuality:initialQuality));
    if(recipe==null||!mounted||!identical(project,p)||busy||replacingProject||!recipe.formats.every((f)=>validStudioOutput(recipe.width,recipe.height,format:f)))return;
    final document=Project()..restore(p.snapshot());document.assets.addAll(p.assets);
    final saved=<String>[],failed=<String>[];
    final limited=planExportImageMemory(exportSourceDemand(document,recipe.width,recipe.height)).limited;
    for(final format in recipe.formats){
      if(!mounted)return;
      final ok=await export(format,recipe.width,recipe.height,recipe.quality,recipe.transparent,300,false,snapshot:document,quiet:true);
      (ok?saved:failed).add(format);
    }
    if(!mounted)return;
    final details=limited&&saved.isNotEmpty?' · Some photo detail limited by memory':'';
    notice(failed.isEmpty?'Saved ${saved.length} files · ${saved.join(', ')}$details':
      'Saved ${saved.length}/${recipe.formats.length} files · Not saved: ${failed.join(', ')}$details');
  }

  Future<void> openAreaSelection(Layer layer)async{
    if(layer.locked||busy||replacingProject)return;
    final project=p,asset=layer.asset,image=images[asset];
    if(image==null){notice('Select a photo first');return;}
    final factor=math.min(1.0,700/math.max(layer.w,layer.h));
    final w=math.max(1,(layer.w*factor).round()),h=math.max(1,(layer.h*factor).round());
    final frame=Rect.fromLTWH(0,0,w.toDouble(),h.toDouble());
    final recorder=ui.PictureRecorder(),canvas=Canvas(recorder,frame);
    canvas.clipRect(frame);
    canvas.translate(frame.center.dx+layer.number('cropX',0,-1,1)*frame.width/2,frame.center.dy+layer.number('cropY',0,-1,1)*frame.height/2);
    canvas.scale(layer.number('cropScale',1,1,5));
    canvas.translate(-frame.center.dx,-frame.center.dy);
    paintImage(canvas:canvas,rect:frame,image:image,fit:layer.contain?BoxFit.contain:BoxFit.cover);
    final picture=recorder.endRecording();
    ui.Image? preview;
    try{
      preview=await picture.toImage(w,h);
      if(!mounted||!identical(project,p)||!p.layers.contains(layer)||layer.locked||layer.asset!=asset)return;
      final frameImage=preview;
      final result=await settledDialog<StudioAreaSelection>(context:context,builder:(_)=>
        StudioAreaSelectionDialog(preview:frameImage,initial:StudioAreaSelection.tryParse(layer.extra['areaSelection'])));
      if(result==null||!mounted||!identical(project,p)||!p.layers.contains(layer)||layer.locked||layer.asset!=asset)return;
      change(()=>layer.extra['areaSelection']=result.toJson());
      notice('Area mask applied · original photo kept');
    }catch(e){notice('Selection preview failed: $e');}
    finally{preview?.dispose();picture.dispose();}
  }

  Future<void> openStudioBarcode()async{
    if(busy||replacingProject)return;
    final project=p;
    final barcode=await showStudioBarcodeDialog(context);
    if(barcode==null||!mounted||!identical(project,p)||busy||replacingProject)return;
    try{insertEditableSvg(barcode.svg,label:barcode.title);}
    catch(e){notice('Barcode could not be added: $e');}
  }

  Future<void> exportDialog()async{
    final project=p;
    final request=await settledSheet<StudioExportRequest>(
      context:context,isScrollControlled:true,useSafeArea:true,
      builder:(_)=>StudioExportSheet(width:project.width,height:project.height,transparent:project.transparent,vectorCompatibility:(transparent)=>vectorDocumentIssue(project,transparent:transparent,allowText:true)),
    );
    if(request!=null&&mounted&&identical(project,p)){
      if(request.$1=='Batch'){await openBatchExport(initialOutput:(width:request.$2,height:request.$3),initialQuality:request.$4,initialTransparency:request.$5);return;}
      await export(request.$1,request.$2,request.$3,request.$4,request.$5,request.$6,request.$7);
    }
  }
  Future<bool> export(String format,int w,int h,int quality,bool transparent,double dpi,bool shareAfter,{Project? snapshot,bool quiet=false})async{
    if(busy)return false;
    if(!validStudioOutput(w,h,format:format)){
      if(!quiet)notice('That size is too large for $format. Try PNG or Largest safe size.');
      return false;
    }
    setState(()=>busy=true);
    final exportCache=<String,ui.Image>{};
    try{
      final document=snapshot??(Project()..restore(p.snapshot())..assets.addAll(p.assets)..fonts.addAll(p.fonts));
      if(format=='SVG Vector'){
        final issue=vectorDocumentIssue(document,transparent:transparent,allowText:true);
        if(issue!=null)throw FormatException('$issue. Use SVG · embedded image for appearance.');
        final outlines=await prepareTextOutlines(document);
        final svg=buildVectorDocument(document,w,h,transparent:transparent,textOutlines:outlines);
        return (await saveArtwork(Uint8List.fromList(utf8.encode(svg)),'svg',share:shareAfter,quiet:quiet))!=null;
      }
      final reduced=await prepareExportImages(document,exportCache,w,h,demand:exportSourceDemand(document,w,h));
      if(!mounted)return false;
      final engine=StudioRenderer(document,exportCache);
      final xScale=w/document.width,yScale=h/document.height;
      final scale=math.max(xScale,yScale);
      final halo=engine.rasterTileHalo(scale,transparent:format!='JPG'&&transparent);
      var bytes=await renderStudioPng(w,h,(canvas){
        canvas.scale(xScale,yScale);
        engine.paint(canvas,transparent:format=='JPG'?false:transparent);
      },halo:halo);
      for(final image in exportCache.values){image.dispose();}exportCache.clear();
      if(format=='JPG')bytes=await compute(encodeJpeg,(bytes,quality));
      if(format=='WEBP'){final encoded=await const MethodChannel('typolab/export').invokeMethod<Uint8List>('webp',{'png':bytes,'quality':quality,'lossless':transparent});if(encoded==null)throw StateError('WebP conversion failed');bytes=encoded;}
      if(format=='PDF'){final doc=pw.Document();final memory=pw.MemoryImage(bytes);
        doc.addPage(pw.Page(pageFormat:PdfPageFormat(w/dpi*72,h/dpi*72,marginAll:0),build:(_)=>pw.Image(memory,fit:pw.BoxFit.fill)));bytes=await doc.save();}
      String? saved;
      if(format=='SVG Artwork'){bytes=await compute(svgArtworkBytes,(bytes,w,h));saved=await saveArtwork(bytes,'svg',share:shareAfter,quiet:quiet);}
      else{saved=await saveArtwork(bytes,format.toLowerCase(),share:shareAfter,quiet:quiet);}
      if(saved!=null&&reduced&&!quiet)notice('Saved at requested dimensions; some photos were limited by the mobile memory budget.');
      return saved!=null;
    }catch(e){if(!quiet)notice('Export failed: $e');return false;}finally{for(final image in exportCache.values){image.dispose();}if(mounted)setState(()=>busy=false);}
  }
  void tapCanvas(TapUpDetails d,double zoom){
    if(panMode)return;
    final hit=renderer.hit((d.localPosition-canvasOrigin)/zoom);
    if(hit!=null){select(hit);}
    else if(!multi&&selected.isNotEmpty){setState((){selected.clear();focusedLayerId=null;});}
  }
  void gestureStart(ScaleStartDetails d,double zoom,double fit){

    // ScaleGestureRecognizer can start after the pointer crosses touch slop.
    // Hit-test the original down point so a fast drag of a small object
    // cannot be mistaken for a drag on empty workspace.
    final gesturePoint=d.pointerCount==1?(canvasTouchDown??d.localFocalPoint):d.localFocalPoint;
    canvasTouchDown=null;
    workspaceGesture=panMode;
    final local=(gesturePoint-canvasOrigin)/zoom;
    final hit=workspaceGesture?null:renderer.hit(local);
    if(hit!=null&&!selected.contains(hit.id))select(hit);
    guidePosition.value=null;starts.clear();if(hit!=null){for(final l in p.layers.where((l)=>selected.contains(l.id)&&l.visible&&!l.locked)){starts[l.id]=Layer.fromJson(l.toJson());}}
    gestureBefore=starts.isEmpty?null:p.snapshot();startPoint=workspaceGesture?d.localFocalPoint:gesturePoint;startZoom=viewZoom;panStart=viewPan;
    startFit=fit;startCanvasZoom=zoom;pinchFromCenter=startPoint-canvasOrigin-Offset(p.width*zoom/2,p.height*zoom/2);
    snapX..clear()..addAll([0.0,p.width/2,p.width.toDouble()]);
    snapY..clear()..addAll([0.0,p.height/2,p.height.toDouble()]);
    dragLocalBounds=null;
    if(snap&&p.flag('guideSnap')){
      final lines=StudioGuidePlan(p).lines(); snapX.addAll(lines.x); snapY.addAll(lines.y);
    }
    if(snap&&starts.length==1){
      final moving=p.layers.firstWhere((l)=>starts.containsKey(l.id));
      dragLocalBounds=renderer.bounds(moving);
      for(final sibling in p.layers.where((e)=>e.id!=moving.id&&e.visible)){
        final b=MatrixUtils.transformRect(renderer.matrix(sibling),renderer.bounds(sibling));
        snapX.addAll([b.left,b.center.dx,b.right]);snapY.addAll([b.top,b.center.dy,b.bottom]);
      }
    }
  }
  void gestureMove(ScaleUpdateDetails d,double zoom){
    if(starts.isEmpty){
      if(!workspaceGesture||!panMode)return;
      setState((){
        if(d.pointerCount>1)viewZoom=(startZoom*d.scale).clamp(.1,30).toDouble();
        final ratio=(startFit*viewZoom).clamp(.001,10)/startCanvasZoom;
        viewPan=panStart+d.localFocalPoint-startPoint+pinchFromCenter*(1-ratio);
      });
      return;
    }
    final delta=(d.localFocalPoint-startPoint)/startCanvasZoom;
    {
      for(final l in p.layers){final start=starts[l.id];if(start==null)continue;
        l.x=start.x+delta.dx;l.y=start.y+delta.dy;
        if(snap&&starts.length==1){
          final bb=MatrixUtils.transformRect(renderer.matrix(l),dragLocalBounds??renderer.bounds(l));
          final dx=[l.x-bb.left,0.0,l.x-bb.right],dy=[l.y-bb.top,0.0,l.y-bb.bottom];
          final xs=snapX,ys=snapY;
          (double,double?) closest(double value,List<double> targets,List<double> offsets){double best=value,dist=8/zoom;double? guide;for(final t in targets){for(final o in offsets){final v=t+o;if((v-value).abs()<dist){dist=(v-value).abs();best=v;guide=t;}}}return (best,guide);}
          final x=closest(l.x,xs,dx),y=closest(l.y,ys,dy);l.x=x.$1;l.y=y.$1;
          guidePosition.value=showGuides&&(x.$2!=null||y.$2!=null)?Offset(x.$2??-1,y.$2??-1):null;
        }
        if(d.pointerCount>1){l.scale=(start.scale*d.scale).clamp(.05,10).toDouble();l.rotation=(start.rotation+d.rotation*180/math.pi).clamp(-360,360).toDouble();}
      }
    }
    redraw();
  }
  void gestureEnd(ScaleEndDetails d){guidePosition.value=null;if(gestureBefore!=null){history.record(gestureBefore!,p.snapshot());gestureBefore=null;scheduleSave();setState((){});}starts.clear();workspaceGesture=false;}
  PopupMenuItem<String> canvasMenuItem(BuildContext ctx,String id,IconData icon,String label,{bool? checked}){
    final colors=Theme.of(ctx).colorScheme;
    return PopupMenuItem<String>(value:id,height:48,padding:const EdgeInsets.symmetric(horizontal:12),child:Row(children:[
      Icon(icon,size:19,color:checked==true?colors.primary:colors.onSurfaceVariant),const SizedBox(width:10),
      Expanded(child:Text(label,maxLines:1,overflow:TextOverflow.ellipsis,style:const TextStyle(fontSize:12,height:1.2))),
      if(checked!=null)Icon(checked?Icons.check_circle_outline:Icons.circle_outlined,size:16,color:checked?colors.primary:colors.outline),
    ]));
  }
  Widget viewport()=>LayoutBuilder(builder:(context,b){
    const viewTarget = 48.0;
    final colors = Theme.of(context).colorScheme;
    final fit=math.min((b.maxWidth-24)/p.width,(b.maxHeight-16)/p.height).clamp(.001,20).toDouble();
    final zoom=(fit*viewZoom).clamp(.001,10).toDouble();
    final size=Size(p.width*zoom,p.height*zoom);
    canvasOrigin=Offset((b.maxWidth-size.width)/2,(b.maxHeight-size.height)/2)+viewPan;
    return ColoredBox(color:const Color(0xff090b0d),child:Stack(clipBehavior:Clip.hardEdge,children:[
      Positioned(left:canvasOrigin.dx,top:canvasOrigin.dy,width:size.width,height:size.height,child:CustomPaint(painter:ArtPainter(renderer,Set.of(selected),grid,zoom,revision:canvasRevision,visionMode:visionPreview),
        foregroundPainter:p.flag('guideOn')?StudioGuidePainter(StudioGuidePlan(p),zoom):null)),
      Positioned.fill(child:IgnorePointer(child:CustomPaint(painter:SnapGuidePainter(guidePosition,canvasOrigin,zoom,Size(p.width.toDouble(),p.height.toDouble()))))),
      Positioned.fill(child:Listener(onPointerDown:canvasPointerDown,onPointerUp:canvasPointerFinished,onPointerCancel:canvasPointerFinished,child:GestureDetector(key:const ValueKey('canvas-gestures'),behavior:HitTestBehavior.opaque,onTapUp:(d)=>tapCanvas(d,zoom),onScaleStart:(d)=>gestureStart(d,zoom,fit),onScaleUpdate:(d)=>gestureMove(d,zoom),onScaleEnd:gestureEnd))),
      if(b.maxWidth>=viewTarget+4&&b.maxHeight>=viewTarget+4)
        PositionedDirectional(end:4,bottom:4,child:PopupMenuButton<String>(
          key:const ValueKey('workspace-zoom'),tooltip:'Canvas view',
          padding:EdgeInsets.zero,
          constraints:const BoxConstraints(minWidth:192,maxWidth:260),
          menuPadding:const EdgeInsets.symmetric(vertical:4),
          shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(14)),
          color:Theme.of(context).colorScheme.surfaceContainerHigh,
          onSelected:(value)async{
            if(value=='zoom'){
              final result=await settledDialog<int>(context:context,builder:(_)=>ExactZoomDialog(initialPercent:zoom*100));
              if(result!=null&&mounted)setState(()=>viewZoom=result/100/fit);
              return;
            }
            if(!mounted)return;setState((){
              if(value=='pan'){panMode=!panMode;workspaceGesture=false;}
              if(value=='grid'){grid=!grid;saveWorkspacePreferences();}
              if(value=='fit'){viewZoom=1;viewPan=Offset.zero;}
              if(value=='zoomIn')viewZoom=(viewZoom*1.25).clamp(.1,30).toDouble();
              if(value=='zoomOut')viewZoom=(viewZoom/1.25).clamp(.1,30).toDouble();
              if(value=='focus')inspectorVisible=!inspectorVisible;
            });
          },
          itemBuilder:(ctx)=>[
            PopupMenuItem<String>(
              enabled:false,height:36,padding:const EdgeInsets.symmetric(horizontal:12),
              child:Text('${p.width} × ${p.height} · ${(zoom*100).round()}%',
                key:const ValueKey('workspace-view-info'),
                maxLines:1,overflow:TextOverflow.ellipsis,
                style:TextStyle(fontSize:12,color:colors.onSurfaceVariant)),
            ),
            canvasMenuItem(ctx,'zoom',Icons.zoom_in_map,'Exact zoom'),
            canvasMenuItem(ctx,'fit',Icons.fit_screen_outlined,'Fit canvas'),
            canvasMenuItem(ctx,'zoomIn',Icons.zoom_in,'Zoom in'),
            canvasMenuItem(ctx,'zoomOut',Icons.zoom_out,'Zoom out'),
            const PopupMenuDivider(height:8),
            canvasMenuItem(ctx,'pan',Icons.pan_tool_alt_outlined,'Pan workspace',checked:panMode),
            canvasMenuItem(ctx,'grid',Icons.grid_on,'Grid overlay',checked:grid),
            canvasMenuItem(ctx,'focus',Icons.fullscreen,'Focus mode',checked:!inspectorVisible),
          ],
          child:SizedBox.square(dimension:viewTarget,child:Center(child:DecoratedBox(
            decoration:BoxDecoration(color:colors.surfaceContainerHigh.withOpacity(.94),borderRadius:BorderRadius.circular(10)),
            child:SizedBox.square(dimension:30,child:Icon(panMode?Icons.pan_tool_alt_outlined:Icons.lock_outline,size:16,color:colors.onSurface)),
          ))),
        )),
    ]));
  });
  Widget button(String label,IconData icon,VoidCallback? action,{Key? key})=>Tooltip(
    key:key,
    message:label,child:OutlinedButton(
      onPressed:action,
      style:OutlinedButton.styleFrom(
        shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(10)),
        backgroundColor:Theme.of(context).colorScheme.surfaceContainerLow,
        side:BorderSide(color:Theme.of(context).colorScheme.outlineVariant),
        minimumSize:const Size(48,48),
        padding:const EdgeInsets.symmetric(horizontal:10,vertical:8),
        visualDensity:VisualDensity.standard,
        tapTargetSize:MaterialTapTargetSize.padded,
      ),
      child:Row(mainAxisSize:MainAxisSize.min,children:[
        Icon(icon,size:16),const SizedBox(width:7),
        Flexible(child:ConstrainedBox(constraints:const BoxConstraints(maxWidth:220),child:Text(label,maxLines:2,overflow:TextOverflow.ellipsis,style:const TextStyle(fontSize:13,height:1.2)))),
      ]),
    ),
  );
  Widget title(String s)=>Padding(padding:const EdgeInsets.only(top:12,bottom:8),child:Text(s.toUpperCase(),style:TextStyle(fontSize:11,fontWeight:FontWeight.w700,letterSpacing:1.4,color:Theme.of(context).colorScheme.onSurfaceVariant)));
  Widget card(String name,List<Widget> Function() buildChildren){
    if(currentPropertyQuery.isNotEmpty&&!matchesStudioProperty(name,currentPropertyQuery))return const SizedBox.shrink();
    final defaults = {'Text':'Typography','Projects':'My projects','Objects':'Shapes','Canvas':'Canvas size','Finish':'Master color grading','Move':'Position & alignment','Style':active?.type=='image'?'Fill opacity':'Fill & gradient','FX':'Compositing','Setup':'App settings'};
    final expanded = (openSections.containsKey(panel) ? openSections[panel] : defaults[panel]) == name;
    final section = panel;
    final colors=Theme.of(context).colorScheme;
    final theme=Theme.of(context);
    final titleColor=expanded?colors.primary:colors.onSurface;
    final tileIcon=studioSectionIcons[name]??Icons.tune;
    return PropertyTile(
      key:ValueKey('$section-$name'),
      name:name,expanded:expanded,
      child:Tooltip(message:name,excludeFromSemantics:true,child:Material(
        color:expanded?Color.alphaBlend(colors.primary.withOpacity(.10),colors.surfaceContainerLow):colors.surfaceContainerLow,
        shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(11),side:BorderSide(color:expanded?colors.primary:colors.outlineVariant)),
        clipBehavior:Clip.antiAlias,
        child:Semantics(
          button:true,expanded:expanded,
          child:InkWell(
            onTap:()=>setState(()=>openSections[section]=expanded?null:name),
            child:Padding(
              padding:const EdgeInsets.symmetric(horizontal:10,vertical:6),
              child:Row(children:[
                SizedBox.square(dimension:24,child:DecoratedBox(
                  decoration:BoxDecoration(
                    color:expanded?colors.primaryContainer:colors.surfaceContainerHighest,
                    borderRadius:BorderRadius.circular(6),
                  ),
                  child:Icon(tileIcon,size:15,color:expanded?colors.onPrimaryContainer:colors.onSurfaceVariant),
                )),
                const SizedBox(width:8),
                Expanded(child:Text(name,maxLines:2,overflow:TextOverflow.ellipsis,
                  style:theme.textTheme.labelLarge?.copyWith(fontSize:12,fontWeight:expanded?FontWeight.w700:FontWeight.w500,color:titleColor,height:1.2))),
              ]),
            ),
          ),
        ),
      )),
      details:expanded?Card(
        key:ValueKey('$section-$name-controls'),
        margin:EdgeInsets.zero,clipBehavior:Clip.hardEdge,elevation:0,
        color:colors.surfaceContainer,
        shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(12),side:BorderSide(color:colors.outlineVariant)),
        child:Padding(
          padding:const EdgeInsets.all(10),
          child:Builder(builder:(_){
            final controls=buildChildren();
            return Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
              for(var i=0;i<controls.length;i++)...[if(i>0)const SizedBox(height:8),controls[i]],
            ]);
          }),
        ),
      ):null,
    );
  }
  Widget row(List<Widget> children){
    // Short button groups fill the inspector; long preset and swatch strips
    // retain horizontal scrolling instead of becoming tall button grids.
    final compact=children.isNotEmpty&&children.length<=4&&
      children.every((w)=>w is Tooltip&&w.child is OutlinedButton);
    return compact?BalancedPropertyActions(children:children):PropertyStrip(children:children);
  }
  Widget propertyGroupLabel(String label)=>Padding(padding:const EdgeInsets.only(top:4),child:Text(label,style:Theme.of(context).textTheme.labelMedium?.copyWith(fontWeight:FontWeight.w600,color:Theme.of(context).colorScheme.onSurfaceVariant)));
  Widget toggle(String name,bool value,ValueChanged<bool> cb)=>SwitchListTile(dense:true,contentPadding:EdgeInsets.zero,title:Text(name,maxLines:2,overflow:TextOverflow.ellipsis,style:const TextStyle(fontSize:13)),value:value,onChanged:cb);
  void finishSlider(){
    if(sliderBefore!=null){history.record(sliderBefore!,p.snapshot());sliderBefore=null;}
    scheduleSave();if(mounted)setState((){});
  }
  Widget range(String name,double value,double min,double max,void Function(Layer,double) setter,{double? reset,bool integer=false}){
    final l=active!;
    return LivePropertySlider(
      key:ValueKey('${l.id}-$name'),label:name,value:value,min:min,max:max,enabled:!l.locked,integer:integer,
      onStart:()=>sliderBefore=p.snapshot(),
      onLive:(v){if(p.layers.contains(l)&&!l.locked){setter(l,v);redraw();}},
      onEnd:finishSlider,
      onExact:()async{final v=await preciseValue(name,value,min,max);if(v!=null&&mounted&&p.layers.contains(l)&&!l.locked)change(()=>setter(l,v));},
      onReset:reset==null?null:()=>update((e)=>setter(e,reset)),
    );
  }
  Future<double?> preciseValue(String name,double value,double min,double max)async{
    final c=TextEditingController(text:value.toStringAsFixed(2));
    final v=await settledDialog<double>(context:context,builder:(ctx)=>AlertDialog(scrollable:true,insetPadding:const EdgeInsets.symmetric(horizontal:16,vertical:12),title:Text(name),content:Column(mainAxisSize:MainAxisSize.min,children:[
      TextField(controller:c,autofocus:true,keyboardType:const TextInputType.numberWithOptions(signed:true,decimal:true),decoration:InputDecoration(labelText:'Exact value',helperText:'Range: $min – $max')),
    ]),actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('Cancel')),FilledButton(onPressed:(){final n=double.tryParse(c.text);if(n!=null&&n.isFinite)Navigator.pop(ctx,n.clamp(min,max).toDouble());},child:const Text('Apply'))]));
    c.dispose();return v;
  }
  final recentColors=<int>[];
  Future<void> colorDialog(String title,int initial,ValueChanged<int> apply)async{
    final result=await settledDialog<int>(context:context,builder:(_)=>StudioColorDialog(title:title,initial:Color(initial),recent:List.of(recentColors)));
    if(result!=null&&mounted){recentColors.remove(result);recentColors.insert(0,result);if(recentColors.length>16)recentColors.removeLast();saveWorkspacePreferences();apply(result);}
  }
  Widget colorButton(String name,int value,ValueChanged<int> apply)=>ListTile(dense:true,contentPadding:EdgeInsets.zero,title:Text(name,maxLines:2,overflow:TextOverflow.ellipsis),trailing:Container(width:30,height:30,decoration:BoxDecoration(color:Color(value),border:Border.all(color:Theme.of(context).colorScheme.outline),borderRadius:BorderRadius.circular(8))),onTap:()=>colorDialog(name,value,apply));
  Future<void> editText(Layer l)async{
    final c=TextEditingController(text:l.text);
    final result=await settledDialog<String>(context:context,builder:(ctx)=>AlertDialog(scrollable:true,insetPadding:const EdgeInsets.symmetric(horizontal:16,vertical:12),title:const Text('Edit text'),content:TextField(controller:c,autofocus:true,minLines:2,maxLines:5,maxLength:1000,decoration:const InputDecoration(hintText:'Type here')),actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('Cancel')),FilledButton(onPressed:()=>Navigator.pop(ctx,c.text),child:const Text('Apply'))]));
    c.dispose();if(result!=null&&mounted&&p.layers.contains(l)&&!l.locked)change((){if(l.text!=result){l.extra.remove('richRuns');l.extra.remove('richSource');}l.text=result;});
  }
  Future<void> nameDialog(String initial,ValueChanged<String> apply)async{
    final c=TextEditingController(text:initial);
    final result=await settledDialog<String>(context:context,builder:(ctx)=>AlertDialog(title:const Text('Rename'),content:TextField(controller:c,autofocus:true,maxLength:80),actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('Cancel')),FilledButton(onPressed:()=>Navigator.pop(ctx,c.text.trim()),child:const Text('Save'))]));
    c.dispose();if(result!=null&&result.isNotEmpty&&mounted)apply(result);
  }
  List<Layer> get filteredLayers=>p.layers.reversed.where((l)=>(layerFilter=='All'||(layerFilter=='Locked'?l.locked:layerFilter=='Hidden'?!l.visible:layerFilter=='Selected'?selected.contains(l.id):l.type==layerFilter.toLowerCase()))&&l.name.toLowerCase().contains(layerQuery.trim().toLowerCase())).toList();
  Widget layerPreview(Layer l){
    final icon=switch(l.type){'text'=>Icons.text_fields,'image'=>Icons.image_outlined,'sticker'=>Icons.auto_awesome_outlined,'brush'=>Icons.draw,'qr'=>Icons.qr_code,_=>Icons.category_outlined};
    if(!layerThumbnails)return Icon(icon,size:19);
    final image=images[l.asset];
    return Container(width:34,height:34,clipBehavior:Clip.antiAlias,decoration:BoxDecoration(color:Theme.of(context).colorScheme.surfaceContainerHighest,borderRadius:BorderRadius.circular(7),border:Border.all(color:Theme.of(context).colorScheme.outlineVariant)),child:l.type=='image'&&image!=null?RawImage(image:image,fit:BoxFit.cover,filterQuality:FilterQuality.low):Icon(icon,color:l.type=='image'?Theme.of(context).colorScheme.onSurfaceVariant:Color(l.fill),size:19));
  }
  PopupMenuItem<VoidCallback> actionItem(String label, IconData icon, VoidCallback? action, {bool destructive=false}){
    final colors=Theme.of(context).colorScheme;
    final foreground=action==null?colors.onSurface.withOpacity(.38):destructive?colors.error:colors.onSurface;
    return PopupMenuItem<VoidCallback>(
      value:action,enabled:action!=null,height:48,
      padding:const EdgeInsets.symmetric(horizontal:12),
      child:Row(children:[
        Icon(icon,size:18,color:foreground),const SizedBox(width:12),
        Expanded(child:Text(label,style:TextStyle(color:foreground,fontSize:13))),
      ]),
    );
  }
  Widget selectionTools(){
    final editable=p.layers.where((l)=>selected.contains(l.id)&&!l.locked).toList();
    final visibleEditable=editable.where((l)=>l.visible).toList();
    final selectedLayers=p.layers.where((l)=>selected.contains(l.id)).toList();
    final matches=filteredLayers;
    final filtered=layerQuery.trim().isNotEmpty||layerFilter!='All';
    final canSelect=p.layers.any((l)=>l.visible&&!l.locked&&!selected.contains(l.id));
    final count=selected.length;
    final colors=Theme.of(context).colorScheme;
    return Row(
      key:const ValueKey('layer-selection'),
      mainAxisSize:MainAxisSize.min,
      children:[
        Tooltip(message:'Multi-select',excludeFromSemantics:true,child:Semantics(
          selected:multi,
          child:TextButton(
            onPressed:p.layers.isEmpty?null:()=>setState(()=>multi=!multi),
            style:TextButton.styleFrom(
              minimumSize:const Size(48,48),
              padding:const EdgeInsets.symmetric(horizontal:9),
              backgroundColor:multi?colors.primaryContainer:null,
              foregroundColor:multi?colors.onPrimaryContainer:colors.onSurface,
            ),
            child:Text(multi?'Done':'Select',style:const TextStyle(fontSize:12)),
          ),
        )),
        PopupMenuButton<VoidCallback>(
          tooltip:'Selection actions',icon:Icon(Icons.more_horiz,size:23,color:colors.primary),
          style:IconButton.styleFrom(backgroundColor:colors.surfaceContainerHigh),
          constraints:const BoxConstraints(minWidth:195,maxWidth:260),
          onSelected:(action)=>action(),
          itemBuilder:(_)=>[
            actionItem('Select all layers',Icons.select_all,
              p.layers.isEmpty||count==p.layers.length?null:()=>setState(()=>selected.addAll(p.layers.map((l)=>l.id)))),
            if(filtered)actionItem('Select matching layers',Icons.filter_list,
              matches.isEmpty||(count==matches.length&&matches.every((l)=>selected.contains(l.id)))
                ?null:()=>setState(()=>selected..clear()..addAll(matches.map((l)=>l.id)))),
            actionItem('Clear selection',Icons.deselect,count==0?null:()=>setState(()=>selected.clear())),
            actionItem('Select similar',Icons.filter_alt_outlined,active==null?null:selectSimilar),
            actionItem('Invert selection',Icons.flip_to_back,canSelect||count>0?invertSelection:null),
            actionItem('Isolate selection',Icons.center_focus_weak,count>0?isolateSelection:null),
            actionItem('Show all layers',Icons.visibility,p.layers.any((l)=>!l.visible&&!l.locked)?showAllLayers:null),
            actionItem('Duplicate',Icons.control_point_duplicate,editable.isEmpty||p.layers.length+editable.length>200?null:duplicate),
            actionItem('Bring to front',Icons.vertical_align_top,editable.isEmpty?null:()=>arrange(true)),
            actionItem('Send to back',Icons.vertical_align_bottom,editable.isEmpty?null:()=>arrange(false)),
            actionItem('Group',Icons.group_work_outlined,editable.length<2?null:group),
            actionItem('Ungroup',Icons.link_off,editable.any((l)=>l.group.isNotEmpty)?()=>updateAll((l)=>l.group=''):null),
            actionItem('Distribute horizontally',Icons.swap_horiz,editable.length<3?null:()=>distribute(true)),
            actionItem('Distribute vertically',Icons.swap_vert,editable.length<3?null:()=>distribute(false)),
            actionItem('Contact sheet',Icons.dashboard_outlined,count==0?null:openContactSheet),
            actionItem('Rasterize selection',Icons.layers_clear,visibleEditable.length<2?null:mergeSelected),
            actionItem('Boolean shapes',Icons.interests_outlined,visibleEditable.length<2 || visibleEditable.length>12 || !visibleEditable.every(isBooleanLayer)?null:booleanDialog),
            actionItem('Export SVG geometry',Icons.file_download_outlined,count==0?null:exportVectorSelection),
            const PopupMenuDivider(),
            actionItem('Hide selected layers',Icons.visibility_off_outlined,visibleEditable.isEmpty?null:()=>updateAll((l)=>l.visible=false)),
            actionItem('Show selected layers',Icons.visibility_outlined,
              editable.any((l)=>!l.visible)?()=>updateAll((l)=>l.visible=true):null),
            actionItem('Lock selected layers',Icons.lock_outline,editable.isEmpty?null:()=>updateAll((l)=>l.locked=true)),
            actionItem('Unlock selected layers',Icons.lock_open_outlined,
              selectedLayers.any((l)=>l.locked)?()=>change((){for(final l in selectedLayers){l.locked=false;}}):null),
            actionItem('Delete selected',Icons.delete_outline,editable.isEmpty?null:deleteSelected,destructive:true),
          ],
        ),
      ],
    );
  }
  Widget layerRow(Layer l){
    final colors=Theme.of(context).colorScheme;
    final isSelected=selected.contains(l.id);
    final i=p.layers.indexOf(l);
    void move(int delta){if(p.layers.contains(l)&&!l.locked)change((){
      final next=p.layers.indexOf(l)+delta;
      if(next>=0&&next<p.layers.length){p.layers.remove(l);p.layers.insert(next,l);}
    });}
    return Card(
      key:ValueKey(l.id),margin:const EdgeInsets.only(bottom:6),elevation:0,clipBehavior:Clip.antiAlias,
      color:isSelected?colors.primary.withOpacity(.12):colors.surfaceContainer,
      shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(10),
        side:BorderSide(color:isSelected?colors.primary.withOpacity(.6):Colors.transparent)),
      child:ListTile(
        dense:true,selected:isSelected,contentPadding:const EdgeInsetsDirectional.only(start:10,end:2),
        horizontalTitleGap:8,minLeadingWidth:24,onTap:()=>select(l),
        onLongPress:()=>nameDialog(l.name,(v){if(p.layers.contains(l))change(()=>l.name=v);}),
        leading:multi?SizedBox.square(dimension:34,child:Icon(
          isSelected?Icons.check_box_outlined:Icons.check_box_outline_blank,
          size:20,color:isSelected?colors.primary:colors.onSurfaceVariant,
        )):layerPreview(l),
        title:Text(l.name,maxLines:1,overflow:TextOverflow.ellipsis),
        subtitle:l.locked||l.group.isNotEmpty?Wrap(spacing:6,children:[
          if(l.locked)const Tooltip(message:'Locked',child:Icon(Icons.lock_outline,size:14)),
          if(l.group.isNotEmpty)const Tooltip(message:'Grouped',child:Icon(Icons.link,size:14)),
        ]):null,
        trailing:Row(mainAxisSize:MainAxisSize.min,children:[
          IconButton(tooltip:l.visible?'Hide layer':'Show layer',
            padding:EdgeInsets.zero,onPressed:()=>change(()=>l.visible=!l.visible),
            icon:Icon(l.visible?Icons.visibility_outlined:Icons.visibility_off_outlined,size:18,color:colors.onSurfaceVariant)),
          PopupMenuButton<VoidCallback>(
            tooltip:'Layer actions',icon:const Icon(Icons.more_vert,size:20),
            constraints:const BoxConstraints(minWidth:168,maxWidth:220),
            enabled:i>=0,onSelected:(action){if(p.layers.contains(l))action();},
            itemBuilder:(_)=>[
              actionItem('Rename',Icons.drive_file_rename_outline,()=>nameDialog(l.name,(v){if(p.layers.contains(l))change(()=>l.name=v);})),
              actionItem(l.locked?'Unlock layer':'Lock layer',l.locked?Icons.lock_open_outlined:Icons.lock_outline,()=>change(()=>l.locked=!l.locked)),
              actionItem('Move up',Icons.arrow_upward,l.locked||i==p.layers.length-1?null:()=>move(1)),
              actionItem('Move down',Icons.arrow_downward,l.locked||i==0?null:()=>move(-1)),
              actionItem('Delete layer',Icons.delete_outline,l.locked?null:()=>change((){if(!l.locked){p.layers.remove(l);selected.remove(l.id);}}),destructive:true),
            ],
          ),
        ]),
      ),
    );
  }
  Widget layerPanel(){
    final colors=Theme.of(context).colorScheme;
    final layers=filteredLayers;
    return Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      Padding(padding:const EdgeInsets.fromLTRB(2,2,2,8),child:Row(children:[
        Expanded(child:TextField(
          controller:layerSearch,textInputAction:TextInputAction.search,
          onChanged:(v)=>setState(()=>layerQuery=v),
          decoration:InputDecoration(prefixIcon:const Icon(Icons.search,size:19),hintText:'Search layers',isDense:true,
            suffixIcon:layerQuery.isEmpty?null:IconButton(
              tooltip:'Clear layer search',icon:const Icon(Icons.close,size:18),
              onPressed:()=>setState((){layerSearch.clear();layerQuery='';}),
            ),
          ),
        )),
        const SizedBox(width:4),
        PopupMenuButton<String>(
          tooltip:layerFilter=='All'?'Filter layers':'Filter layers: $layerFilter',
          icon:Icon(Icons.filter_list,size:21,color:layerFilter=='All'?null:colors.primary),
          initialValue:layerFilter,onSelected:(value)=>setState(()=>layerFilter=value),
          itemBuilder:(_)=>[
            for(final label in ['All','Text','Image','Shape','Sticker','Brush','QR','Locked','Hidden','Selected'])
              CheckedPopupMenuItem(value:label,checked:label==layerFilter,child:Text(label)),
          ],
        ),
        if(layerQuery.isEmpty&&layerFilter=='All')IconButton(
          tooltip:'Drag reorder',onPressed:p.layers.length<2?null:reorderDialog,icon:const Icon(Icons.reorder,size:21)),
      ])),
      if(layers.isEmpty)Padding(padding:const EdgeInsets.symmetric(horizontal:12,vertical:8),child:Column(
        crossAxisAlignment:CrossAxisAlignment.start,children:[
          Text(p.layers.isEmpty?'No layers yet.':'No layers match this search or filter.',
            style:TextStyle(color:colors.onSurfaceVariant)),
          if(p.layers.isEmpty)TextButton.icon(onPressed:addMenu,
            icon:const Icon(Icons.add,size:18),label:const Text('Add a layer'))
          else TextButton.icon(onPressed:()=>setState((){layerSearch.clear();layerQuery='';layerFilter='All';}),
            icon:const Icon(Icons.filter_alt_off_outlined,size:18),label:const Text('Reset search & filter')),
        ],
      )),
      for(final l in layers)layerRow(l),
    ]);
  }
  Widget textPanel(Layer l)=>PropertyGrid(children:[
    card('Typography',()=>[
      button('Edit text',Icons.edit_outlined,l.locked?null:()=>editText(l)),
      OutlinedButton(
        onPressed:l.locked?null:()=>pickStudioFont(l),
        style:OutlinedButton.styleFrom(
          padding:const EdgeInsets.symmetric(horizontal:12,vertical:10),
          minimumSize:const Size(48,56),
          backgroundColor:Theme.of(context).colorScheme.surfaceContainerLow,
          side:BorderSide(color:Theme.of(context).colorScheme.outlineVariant),
          shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(10)),
        ),
        child:Row(children:[
          const Icon(Icons.font_download_outlined,size:22),
          const SizedBox(width:10),
          Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,mainAxisSize:MainAxisSize.min,children:[
            Text('Font family',style:Theme.of(context).textTheme.labelSmall),
            Text(studioFontTitle(l.font),maxLines:2,overflow:TextOverflow.ellipsis,
              style:TextStyle(fontFamily:l.font,fontSize:16,height:1.2)),
          ])),
          const SizedBox(width:8),
          const Icon(Icons.tune,size:18),
        ]),
      ),
      if(l.type=='text')StudioIconActions(actions:[
        StudioIconAction('Copy text style',Icons.copy_outlined,copyAppearance),
        StudioIconAction('Paste text style',Icons.content_paste_rounded,l.locked||!canPasteAppearance?null:pasteAppearance),
      ]),
      range('Size',l.size,8,600,(e,v)=>e.size=v,reset:100),
      range('Weight',l.weight.toDouble(),0,8,(e,v)=>e.weight=v.round().clamp(0,8).toInt(),reset:7,integer:true),
      propertyGroupLabel('Alignment'),
      StudioIconActions(actions:[
        for(var i=0;i<4;i++)StudioIconAction(
          ['Align text left','Center text','Align text right','Justify text'][i],
          [Icons.format_align_left,Icons.format_align_center,Icons.format_align_right,Icons.format_align_justify][i],
          l.locked?null:(){final align=i;update((e)=>e.align=align);},selected:l.align==i,
        ),
      ]),
      propertyGroupLabel('Decoration'),
      StudioIconActions(actions:[
        StudioIconAction('Italic',Icons.format_italic,l.locked?null:()=>update((e)=>e.italic=!e.italic),selected:l.italic),
        StudioIconAction('Underline',Icons.format_underlined,l.locked?null:()=>update((e)=>e.underline=!e.underline),selected:l.underline),
        StudioIconAction('Strikethrough',Icons.format_strikethrough,l.locked?null:()=>update((e)=>e.extra['strike']=!e.flag('strike')),selected:l.flag('strike')),
      ]),
      propertyGroupLabel('Letter case'),
      BalancedPropertyActions(children:[
        button('UPPER',Icons.text_fields,l.locked?null:()=>update((e)=>e.text=e.text.toUpperCase())),
        button('lower',Icons.text_format,l.locked?null:()=>update((e)=>e.text=e.text.toLowerCase())),
        button('Title Case',Icons.title,l.locked?null:()=>update((e)=>e.text=e.text.split(' ').map((s)=>s.isEmpty?s:s[0].toUpperCase()+s.substring(1).toLowerCase()).join(' '))),
        button('Sentence case',Icons.short_text,l.locked?null:()=>update((e){final s=e.text.toLowerCase();e.text=s.isEmpty?s:s[0].toUpperCase()+s.substring(1);})),
      ]),
    ]),
    card('Text metrics',()=>[
      range('Text width',l.w,40,p.width.toDouble().clamp(40,8192).toDouble(),(e,v)=>e.w=v),
      pick('Bounding box',l.option('box','Wrap'),['Auto width','Wrap','Fixed box'],(v)=>update((e)=>e.extra['box']=v)),
      range('Tracking',l.spacing,-20,100,(e,v)=>e.spacing=v,reset:0),
      range('Line height',l.leading,.5,3,(e,v)=>e.leading=v,reset:1.2),
      extraRange(l,'Word spacing','wordSpacing',0,-20,100),
    ]),
    card('Curved text',()=>[
      pick('Curve mode',l.option('curveMode','Arc'),['Arc','Wave','Arch','Circle'],(v)=>update((e)=>e.extra['curveMode']=v)),
      range('Curve',l.curve,-180,180,(e,v)=>e.curve=v,reset:0),
      if(l.option('curveMode','Arc')=='Circle')extraRange(l,'Circle rotation','circleStart',0,-180,180),
    ]),
    if(l.type=='text'&&((l.curve.abs()<1&&l.option('curveMode','Arc')!='Circle')||l.text.contains('\n')))card('Text ornaments',()=>[
      pick('Placement',l.option('pxOrnament','None'),['None','Underline','Overline','Both'],(v)=>update((e)=>e.extra['pxOrnament']=v)),
      if(l.option('pxOrnament','None')!='None')...[
        pick('Line style',l.option('pxOrnamentStyle','Solid'),['Solid','Dash','Dot','Wave'],(v)=>update((e)=>e.extra['pxOrnamentStyle']=v)),
        colorButton('Line color',l.color('pxOrnamentColor',0xffffffff),(v)=>update((e)=>e.extra['pxOrnamentColor']=v)),
        extraRange(l,'Line thickness','pxOrnamentWidth',2,1,24),
        extraRange(l,'Line offset','pxOrnamentOffset',4,-40,80),
        extraRange(l,'End inset','pxOrnamentInset',0,0,.45),
        extraRange(l,'Line opacity','pxOrnamentOpacity',1,0,1),
      ],
    ]),
    if(l.type=='text')card('Text frames',()=>[
      pick('Layout',l.option('textFrameMode','Normal'),textFrameModes,(v)=>update((e)=>e.extra['textFrameMode']=v)),
      pick('Reading direction',l.option('textDirection','LTR'),['LTR','RTL'],(v)=>update((e)=>e.extra['textDirection']=v)),
      if(l.option('textFrameMode','Normal')=='Columns')...[
        extraRange(l,'Columns','frameColumns',2,2,4),
        extraRange(l,'Column gap','frameGap',24,0,200),
      ],
      if(l.option('textFrameMode','Normal')=='Initial cap')...[
        extraRange(l,'Initial size','frameCapSize',2.5,1.5,4),
        extraRange(l,'Initial gap','frameCapGap',12,0,100),
      ],
      if(l.option('textFrameMode','Normal')=='Sideways')toggle('Reverse rotation',l.flag('frameReverse'),(v)=>update((e)=>e.extra['frameReverse']=v)),
      if(wantsTextFrame(l))...[
        button('Reset frame layout',Icons.restart_alt,l.locked?null:()=>update((e){for(final k in textFrameKeys)e.extra.remove(k);})),
        if(!supportsTextFrame(l))const Text('This text uses normal layout. Frames support up to 4000 code units; stacked and initial-cap layouts support up to 120 Latin characters without line breaks or outer whitespace.',style:TextStyle(fontSize:12)),
        const Text('Frame layout takes priority over curves, warps and paths. Initial cap places the enlarged first letter beside the body block. Inline formatting is retained in Columns and Sideways.',style:TextStyle(fontSize:12)),
      ],
    ]),
    if(l.type=='text')card('Smart text layout',()=>[
      extraRange(l,'Frame height','fitHeight',240,24,8192),
      extraRange(l,'Maximum size','fitMaxSize',600,8,600),
      button('Fit text to frame',Icons.fit_screen_outlined,l.locked||!canFitText(l)?null:()=>fitTextToFrame(l)),
      button('Suggest readable fill',Icons.contrast,l.locked||!canSuggestContrast(l)?null:()=>suggestTextContrast(l)),
      const Text('Fit uses Text width and Frame height to find a font size. Contrast samples lower artwork, not the text itself. Use straight layout and solid fill for contrast.',style:TextStyle(fontSize:12)),
    ]),
    if(l.type=='text')card('Text warp',()=>[
      pick('Warp style',l.option('warpStyle','None'),warpStyles,(v)=>update((e){e.extra['warpStyle']=v;if(v!='None'){e.extra['textPathEnabled']=false;e.extra['textFrameMode']='Normal';}})),
      if(wantsTextWarp(l))...[
        extraRange(l,'Strength','warpStrength',.5,-1,1),
        if(l.option('warpStyle','None')=='Flag')...[
          extraRange(l,'Cycles','warpCycles',1,.5,3),
          extraRange(l,'Phase','warpPhase',0,0,360),
          toggle('Follow wave',l.extra['warpTangent']!=false,(v)=>update((e)=>e.extra['warpTangent']=v)),
        ],
        if(l.option('warpStyle','None')=='Arch')toggle('Follow curve',l.extra['warpTangent']!=false,(v)=>update((e)=>e.extra['warpTangent']=v)),
        button('Reset warp',Icons.restart_alt,l.locked?null:()=>update((e){for(final k in warpKeys)e.extra.remove(k);})),
        if(!supportsTextWarp(l))const Text('This text uses regular layout. Warps support single-line Latin text up to 120 characters.',style:TextStyle(fontSize:12)),
        const Text('Editable glyph deformation. Overrides the regular curve while active; path mode takes priority. Inline styles and ornaments use regular layout when warp is disabled.',style:TextStyle(fontSize:12)),
      ],
      if(l.flag('textPathEnabled')&&l.option('warpStyle','None')!='None')button('Use warp instead of path',Icons.transform,l.locked?null:()=>update((e)=>e.extra['textPathEnabled']=false)),
    ]),
    if(l.type=='text')card('Text on path',()=>[
      toggle('Enable custom path',l.flag('textPathEnabled'),(v)=>update((e){e.extra['textPathEnabled']=v;if(v)e.extra['textFrameMode']='Normal';if(v&&readNodes(e.extra['textPathNodes']).length<2)e.extra['textPathNodes']=defaultTextPath();})),
      if(l.flag('textPathEnabled'))...[
        button('Edit Bezier path',Icons.gesture,l.locked?null:()=>editTextPath(l)),
        extraRange(l,'Path width','textPathWidth',600,80,4096),
        extraRange(l,'Path height','textPathHeight',220,40,4096),
        pick('Alignment',l.option('textPathAlign','Center'),['Start','Center','End'],(v)=>update((e)=>e.extra['textPathAlign']=v)),
        extraRange(l,'Travel offset','textPathOffset',0,-1,1),
        extraRange(l,'Normal offset','textPathNormal',0,-200,200),
        toggle('Follow tangent',l.extra['textPathRotate']!=false,(v)=>update((e)=>e.extra['textPathRotate']=v)),
        toggle('Reverse path',l.flag('textPathReverse'),(v)=>update((e)=>e.extra['textPathReverse']=v)),
        toggle('Auto fit',l.extra['textPathFit']!=false,(v)=>update((e)=>e.extra['textPathFit']=v)),
        button('Reset path',Icons.restart_alt,l.locked?null:()=>update((e){for(final k in textPathKeys)e.extra.remove(k);e.extra['textPathEnabled']=true;e.extra['textPathNodes']=defaultTextPath();})),
        const Text('Single-line Latin text, up to 120 characters. Other scripts and multiline text use normal layout to preserve shaping. Inline word styles are not applied along a custom path.',style:TextStyle(fontSize:12)),
      ],
    ]),
    card('Variable font axes',()=>[toggle('Enable font variations',l.flag('fontAxes'),(v)=>update((e)=>e.extra['fontAxes']=v)),if(l.flag('fontAxes'))...[extraRange(l,'Weight axis','axisWeight',400,100,900),extraRange(l,'Width axis','axisWidth',100,50,200),extraRange(l,'Optical size','axisOptical',14,8,144),extraRange(l,'Slant axis','axisSlant',0,-20,0)],const Text('Axes affect only compatible variable fonts. In Font library, search “variable” to find bundled options.')]),
    card('Inline typography',()=>[button('Format selected text',Icons.format_bold,l.locked?null:()=>richEditor(l)),button('Clear inline formatting',Icons.format_clear,()=>update((e){e.extra.remove('richRuns');e.extra.remove('richSource');})),const Text('Style selected words with independent weight, italic, underline, size and color. Inline styles use straight text; gradient and texture fills override inline colors.')]),
    if(l.type=='text')card('Type Composer',()=>[
      button('Compose editable lettering',Icons.format_list_numbered,l.locked?null:openTypeComposer),
      const Text('Turn lines or words into an editable poster layout. The original text layer is kept.',style:TextStyle(fontSize:12)),
    ]),
    card('Batch text tools',()=>[button('Open batch text',Icons.find_replace,openBatchText),const Text('Edit many unlocked text layers in one undo step. Inline formatting is cleared on changed layers.')]),
    card('Text badge',()=>[toggle('Background',l.flag('badge'),(v)=>update((e)=>e.extra['badge']=v)),colorButton('Badge color',l.color('badgeColor',0x99000000),(v)=>update((e)=>e.extra['badgeColor']=v)),extraRange(l,'Corner radius','badgeRadius',16,0,500),for(final k in [('Left padding','padL'),('Right padding','padR'),('Top padding','padT'),('Bottom padding','padB')])extraRange(l,k.$1,k.$2,20,0,400),extraRange(l,'Border','badgeStroke',0,0,40),colorButton('Border color',l.color('badgeStrokeColor',0xffffffff),(v)=>update((e)=>e.extra['badgeStrokeColor']=v))]),
    card('Saved text styles',()=>[button('Save current style',Icons.bookmark_add_outlined,saveStyle),...savedStyles.map((s)=>button(s['name']?.toString()??'Style',Icons.style,()=>applyStyle(s)))]),
    card('Preset gallery',()=>[button('Browse editable text presets',Icons.auto_awesome_outlined,openTypePresets),const Text('Apply a style to the current text or create a new layer.',style:TextStyle(fontSize:12))]),
    card('Creative styles',()=>[for(final style in creativeStyles)Padding(padding:const EdgeInsets.only(bottom:6),child:ListTile(shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(10)),tileColor:Theme.of(context).colorScheme.surfaceContainerHighest,leading:Container(width:50,height:44,alignment:Alignment.center,decoration:BoxDecoration(color:Color(style.background),borderRadius:BorderRadius.circular(8)),child:Text('Aa',style:TextStyle(fontSize:20,fontWeight:FontWeight.w900,color:Color(style.foreground),fontStyle:style.italic?FontStyle.italic:FontStyle.normal))),title:Text(style.name),subtitle:Text(style.description,maxLines:2,overflow:TextOverflow.ellipsis),trailing:const Icon(Icons.chevron_right),onTap:l.locked?null:()=>update(style.apply)))]),
    card('Quick lettering',()=>[row([button('Bold',Icons.title,()=>update((e){e.weight=8;e.font='Poppins';e.depth=0;e.stroke=0;})),button('Outline',Icons.format_color_text,()=>update((e){e.stroke=7;e.strokeColor=0xff111111;e.fill=0xffffffff;})),button('Neon',Icons.bolt,()=>update((e){e.fill=0xffb9f56a;e.shadowColor=0xffb9f56a;e.shadow=30;e.shadowX=0;e.shadowY=0;})),button('3D',Icons.view_in_ar,()=>update((e){e.depth=20;e.tiltY=15;e.depthColor=0xff53732a;e.gradient=true;}))])])
  ]);
  bool canAlign(int count)=>p.layers.where((l)=>selected.contains(l.id)&&l.visible&&!l.locked).length>=count;
  void nudgeLayers(double dx,double dy)=>change(() {
    for(final layer in p.layers.where((l)=>selected.contains(l.id)&&l.visible&&!l.locked)){
      layer.x+=dx*nudgeStep;
      layer.y+=dy*nudgeStep;
    }
  });
  Widget movePanel(Layer l)=>PropertyGrid(children:[
    card('Position & alignment',()=>[
      StudioPositionControls(
        axisOnly:canvasAxisOnly,
        onMode:(value)=>setState(()=>canvasAxisOnly=value),
        target:'canvas',
        onAnchor:canAlign(1)?(anchor)=>alignToCanvas(anchor):null,
        onAxis:canAlign(1)?(axis)=>alignToCanvas(null,axis:axis):null,
        onNudge:canAlign(1)?(direction)=>nudgeLayers(direction.dx,direction.dy):null,
        step:nudgeStep,
        onStep:(step)=>setState(()=>nudgeStep=step),
      ),
      if(canAlign(2))...[
        title('Align layers to each other'),
        StudioAlignmentGrid.selection(onAxis:(axis)=>alignSelection(axis.id)),
      ],
      title('Exact position'),
      range('X',l.x,-p.width.toDouble(),p.width*2.0,(e,v)=>e.x=v),
      range('Y',l.y,-p.height.toDouble(),p.height*2.0,(e,v)=>e.y=v),
    ]),
    if(p.number('safeMargin',0,0,.45)>0)card('Safe area alignment',()=>[
      StudioPositionControls(
        axisOnly:safeAxisOnly,
        onMode:(value)=>setState(()=>safeAxisOnly=value),
        target:'safe area',
        onAnchor:canAlign(1)?(anchor)=>alignToCanvas(anchor,safe:true):null,
        onAxis:canAlign(1)?(axis)=>alignToCanvas(null,safe:true,axis:axis):null,
      ),
    ]),
    if(selected.length>1)card('Group selection',()=>[const Text('Apply a relative transform to selected unlocked layers around their shared center.'),row([button('Scale +10%',Icons.zoom_in,()=>transformSelection(1.1,0)),button('Scale −10%',Icons.zoom_out,()=>transformSelection(.9,0)),button('Rotate +15°',Icons.rotate_right,()=>transformSelection(1,15)),button('Rotate −15°',Icons.rotate_left,()=>transformSelection(1,-15)),button('Opacity −10%',Icons.remove_circle_outline,()=>updateAll((e)=>e.opacity=(e.opacity-.1).clamp(0,1).toDouble())),button('Opacity +10%',Icons.add_circle_outline,()=>updateAll((e)=>e.opacity=(e.opacity+.1).clamp(0,1).toDouble()))])]),
    if(l.type!='qr')card('Perspective warp',()=>[button('Edit four corners',Icons.transform,l.locked?null:()=>editPerspective(l)),button('Reset perspective',Icons.restart_alt,()=>update((e)=>e.extra.remove('perspectiveQuad'))),const Text('Drag four corners independently. The original layer stays editable. Perspective replaces 3D tilt while active.')]),
    card('Precise spacing',()=>[button('Arrange selected layers',Icons.space_bar,selected.length<2?null:openQuickLayout),const Text('Even or exact gaps between actual layer edges. Multi-select at least two layers.',style:TextStyle(fontSize:12))]),
    card('Motif studio',()=>[button('Create editable motif',Icons.scatter_plot_outlined,l.locked||!l.visible?null:openMotifStudio)]),
    card('Radial repeat',()=>[button('Create radial arrangement',Icons.blur_circular,l.locked?null:radialRepeatDialog),const Text('Duplicate the selected object around a circle. Original and copies remain editable.',style:TextStyle(fontSize:12))]),
    card('Quick transform',()=>[
      StudioIconActions(actions:[
        StudioIconAction('Fit layer to canvas',Icons.fit_screen_outlined,l.locked?null:()=>fitActive(false)),
        StudioIconAction('Fill canvas',Icons.crop_free,l.locked?null:()=>fitActive(true)),
        StudioIconAction('Rotate 90°',Icons.rotate_right,l.locked?null:()=>update((e)=>e.rotation=(e.rotation+90)%360)),
        StudioIconAction('Rotate −90°',Icons.rotate_left,l.locked?null:()=>update((e)=>e.rotation=(e.rotation-90)%360)),
        StudioIconAction('Mirror placement horizontally',Icons.flip,canAlign(1)?()=>mirrorSelection(true):null),
        StudioIconAction('Mirror placement vertically',Icons.flip,canAlign(1)?()=>mirrorSelection(false):null,quarterTurns:1),
      ]),
      row([button('Repeat grid',Icons.grid_on,l.locked?null:repeatGridDialog),button('Reset transform',Icons.restart_alt,l.locked?null:()=>update(resetLayerTransform))]),
    ]),
    card('Skew & proportions',()=>[extraRange(l,'Horizontal skew','skewX',0,-45,45),extraRange(l,'Vertical stretch','stretchY',1,.25,3),extraRange(l,'Horizontal stretch','stretchX',1,.25,3),button('Reset distortion',Icons.restart_alt,()=>update((e){for(final k in ['skewX','stretchX','stretchY'])e.extra.remove(k);})),const Text('Affine distortion works on text, photos, shapes and vector paths.')]),
    card('Transform',()=>[range('Scale',l.scale,.05,5,(e,v)=>e.scale=v,reset:1),range('Rotation',l.rotation,-360,360,(e,v)=>e.rotation=v,reset:0),
      if(l.type!='text'&&l.type!='sticker')... [toggle('Lock aspect ratio',l.flag('ratioLock'),(v)=>update((e)=>e.extra['ratioLock']=v)),range('Width',l.w,10,8192,(e,v){if(e.flag('ratioLock'))e.h=(e.h*v/e.w).clamp(1,8192).toDouble();e.w=v;}),range('Height',l.h,10,8192,(e,v){if(e.flag('ratioLock'))e.w=(e.w*v/e.h).clamp(1,8192).toDouble();e.h=v;})],
      StudioIconActions(actions:[
        StudioIconAction('Flip horizontally in place',Icons.flip,canAlign(1)?()=>updateAll((e)=>e.flipX=!e.flipX):null),
        StudioIconAction('Flip vertically in place',Icons.flip,canAlign(1)?()=>updateAll((e)=>e.flipY=!e.flipY):null,quarterTurns:1),
      ]),
      if(l.type=='image')button('Crop & image fit',Icons.crop,()=>showPanel('Objects',section:'Non-destructive crop'))])
  ]);
  Widget stylePanel(Layer l)=>l.type=='qr'?PropertyGrid(children:[
    button('Open QR properties',Icons.qr_code,()=>showPanel('Objects',section:'QR properties')),
  ]):PropertyGrid(children:[
    if(l.type=='sticker'&&stickerById(l.shape)!=null)card('Sticker size',()=>[
      range('Size',l.size,20,600,(e,v)=>e.size=v,reset:150),
    ]),
    if(['text','sticker','shape','image'].contains(l.type))card('Fill opacity',()=>[extraRange(l,'Fill opacity','fillOpacity',1,0,1),const Text('Changes the face or image without fading its outlines and outer effects.',style:TextStyle(fontSize:12))]),
    if(l.type!='image')card('Fill & gradient',()=>[colorButton('Primary color',l.fill,(v)=>update((e){e.fill=v;e.extra.remove('gradientColors');e.extra.remove('gradientStops');})),
      if(l.type!='qr'&&l.type!='brush')toggle('Gradient',l.gradient,(v)=>update((e)=>e.gradient=v)),
      if(l.gradient)... [colorButton('Secondary color',l.fill2,(v)=>update((e){e.fill2=v;e.extra.remove('gradientColors');e.extra.remove('gradientStops');})),range('Angle',l.gradientAngle,0,360,(e,v)=>e.gradientAngle=v,reset:0),pick('Gradient type',l.option('gradientType','Linear'),['Linear','Radial','Sweep','Mesh','Freeform'],(v)=>update((e)=>e.extra['gradientType']=v)),if(l.option('gradientType','Linear')=='Mesh')...[for(final item in [('Top left','meshTL',l.fill),('Top right','meshTR',l.fill2),('Bottom left','meshBL',0xfffa74bb),('Bottom right','meshBR',0xff3a66f6)])colorButton(item.$1,l.color(item.$2,item.$3),(v)=>update((e)=>e.extra[item.$2]=v))]else if(l.option('gradientType','Linear')=='Freeform')...[button('Edit gradient points',Icons.gradient,l.locked?null:()=>freeformDialog(l)),extraRange(l,'Blend falloff','freeformPower',2,1,5)]else...[button('Edit color stops',Icons.gradient,()=>gradientDialog(l)),extraRange(l,'Center X','gradientX',.5,0,1),extraRange(l,'Center Y','gradientY',.5,0,1),extraRange(l,'Spread','gradientSpread',1,.1,3),pick('Repeat',l.option('gradientRepeat','Clamp'),['Clamp','Repeat','Mirror'],(v)=>update((e)=>e.extra['gradientRepeat']=v))]],
    ]),
    if(['text','shape','sticker'].contains(l.type))card('Material studio',()=>[
      pick('Surface',l.option('materialType','None'),materialNames,(v)=>update((e)=>e.extra['materialType']=v)),
      if(hasMaterial(l))...[
        extraRange(l,'Light direction','materialAngle',90,0,360),
        extraRange(l,'Highlight position','materialPosition',.5,.3,.7),
        extraRange(l,'Highlight width','materialWidth',.12,.02,.28),
        extraRange(l,'Contrast','materialContrast',1,0,2),
        extraRange(l,'Tint strength','materialTintStrength',0,0,1),
        colorButton('Tint color',l.color('materialTint',0xffffffff),(v)=>update((e)=>e.extra['materialTint']=v)),
        extraRange(l,'Bevel width','materialBevel',4,0,24),
        extraRange(l,'Bevel strength','materialBevelStrength',.65,0,1),
        extraRange(l,'Bevel softness','materialSoftness',1,0,8),
        button('Reset material',Icons.restart_alt,l.locked?null:()=>update((e){for(final k in materialKeys)e.extra.remove(k);})),
        const Text('Material replaces the face fill while enabled. Existing gradient and texture settings are retained. Bevel is a simulated edge-lighting effect.',style:TextStyle(fontSize:12)),
      ],
    ]),
    if(['text','shape','sticker'].contains(l.type))card('Pattern studio',()=>[
      pick('Pattern',l.option('fillPattern','None'),patternNames,(v)=>update((e)=>e.extra['fillPattern']=v)),
      if(l.option('fillPattern','None')!='None')...[
        colorButton('Pattern color',l.color('fillPatternColor',0xffffffff),(v)=>update((e)=>e.extra['fillPatternColor']=v)),
        extraRange(l,'Spacing','fillPatternSpacing',36,6,240),extraRange(l,'Density','fillPatternDensity',.35,.05,.95),extraRange(l,'Opacity','fillPatternOpacity',.45,0,1),extraRange(l,'Rotation','fillPatternAngle',0,0,360),
        if(isProceduralTexture(l.option('fillPattern','None')))...[
          colorButton('Second color',l.color('fillPatternColor2',0xff23262b),(v)=>update((e)=>e.extra['fillPatternColor2']=v)),
          extraRange(l,'Seed','fillPatternSeed',137,0,9999),
          extraRange(l,'Detail','fillPatternDetail',.5,0,1),
          extraRange(l,'Contrast','fillPatternContrast',1,0,2),
          button('New seed',Icons.shuffle,l.locked?null:()=>update((e)=>e.extra['fillPatternSeed']=math.Random().nextInt(10000))),
          button('Save seamless tile',Icons.download_outlined,()=>exportTextureTile(l)),
          const Text('Repeats are bounded on large artwork. Tile export uses the exact texture recipe without artwork rotation.',style:TextStyle(fontSize:11)),
        ],
        button('Reset pattern',Icons.restart_alt,()=>update((e){for(final k in patternKeys)e.extra.remove(k);})),
      ],
    ]),
    if(l.type=='text'||l.type=='shape'||l.type=='sticker')card('Image texture',()=>[button(l.option('texture','').isEmpty?'Import texture':'Replace texture',Icons.texture,()=>chooseTexture(l)),if(l.option('texture','').isNotEmpty)...[extraRange(l,'Scale','textureScale',1,.1,5),extraRange(l,'Offset X','textureX',0,-1,1),extraRange(l,'Offset Y','textureY',0,-1,1),extraRange(l,'Rotation','textureRotate',0,-180,180),button('Remove texture',Icons.close,()=>update((e)=>e.extra.remove('texture')))] ]),
    card('Stroke & outline',()=>[
      if(l.type=='brush')range('Brush size',l.stroke,1,100,(e,v)=>e.stroke=v,reset:12)
      else range('Width',l.stroke,0,40,(e,v)=>e.stroke=v,reset:0),
      if(l.type!='brush')colorButton(l.flag('strokeGradient')?'Start color':'Stroke color',l.strokeColor,(v)=>update((e)=>e.strokeColor=v)),
      if(supportsBackdropGlass(l))pick('Alignment',l.option('shapeStrokeAlign','Center'),['Center','Inside','Outside'],(v)=>update((e)=>e.extra['shapeStrokeAlign']=v)),
      if(['text','sticker','shape','image'].contains(l.type))...[
        toggle('Gradient outline',l.flag('strokeGradient'),(v)=>update((e){e.extra['strokeGradient']=v;if(v&&e.stroke==0)e.stroke=4;})),
        if(l.flag('strokeGradient'))...[
          colorButton('End color',l.color('strokeGradientEnd',0xffb9f56a),(v)=>update((e)=>e.extra['strokeGradientEnd']=v)),
          extraRange(l,'Gradient angle','strokeGradientAngle',0,0,360),
        ],
      ],
      if(['shape','image','brush'].contains(l.type))...[
        toggle('Dashed stroke',l.flag('dashed'),(v)=>update((e)=>e.extra['dashed']=v)),
        if(l.flag('dashed'))...[
          extraRange(l,'Dash length','dashLength',24,2,200),
          extraRange(l,'Gap length','dashGap',12,2,200),
          extraRange(l,'Dash offset','dashOffset',0,0,400),
        ],
        pick('Line cap',l.option('lineCap','Round'),['Round','Butt','Square'],(v)=>update((e)=>e.extra['lineCap']=v)),
      ],
    ]),
    if(l.type!='brush'&&l.type!='qr')card('Multi-stroke',()=>[pick('Join',['Miter','Round','Bevel'][l.number('join',0,0,2).round()],['Miter','Round','Bevel'],(v)=>update((e)=>e.extra['join']=['Miter','Round','Bevel'].indexOf(v))),...effectRows(l,'outlines'),button('Add outline',Icons.add,()=>addEffect('outlines'))]),
    if(l.type=='shape'||(l.type=='text'||l.type=='sticker')&&(l.curve.abs()<1&&l.option('curveMode','Arc')!='Circle'||l.text.contains('\n')||stickerById(l.shape)!=null))card('Inner lighting',()=>[extraRange(l,'Highlight','innerHighlight',0,0,1),extraRange(l,'Shadow','innerShade',0,0,1),extraRange(l,'Edge width','innerWidth',8,1,50),extraRange(l,'Angle','innerAngle',135,0,360),extraRange(l,'Softness','innerSoftness',3,0,20),colorButton('Highlight color',l.color('innerLightColor',0xffffffff),(v)=>update((e)=>e.extra['innerLightColor']=v)),colorButton('Shadow color',l.color('innerShadeColor',0xff000000),(v)=>update((e)=>e.extra['innerShadeColor']=v))]),
    if(['text','sticker','shape'].contains(l.type))card('Long shadow',()=>[extraRange(l,'Length','longShadowLength',0,0,160),extraRange(l,'Direction','longShadowAngle',135,0,360),extraRange(l,'Opacity','longShadowOpacity',.8,0,1),colorButton('Shadow color',l.color('longShadowColor',0xff000000),(v)=>update((e)=>e.extra['longShadowColor']=v))]),
    card('Shadow',()=>[range('Softness',l.shadow,0,100,(e,v)=>e.shadow=v,reset:0),range('Offset X',l.shadowX,-150,150,(e,v)=>e.shadowX=v,reset:0),range('Offset Y',l.shadowY,-150,150,(e,v)=>e.shadowY=v,reset:0),colorButton('Shadow color',l.shadowColor,(v)=>update((e)=>e.shadowColor=v))]),
    if(l.type=='text'||l.type=='sticker')card('Multiple shadows & glow',()=>[...effectRows(l,'shadows'),button('Add shadow',Icons.add,()=>addEffect('shadows')),extraRange(l,'Glow radius','glow',0,0,100),extraRange(l,'Glow opacity','glowOpacity',.8,0,1),colorButton('Glow color',l.color('glowColor',0xffb9f56a),(v)=>update((e)=>e.extra['glowColor']=v))]),
    if(l.type=='text'||l.type=='sticker')card('Reflection',()=>[
      toggle('Enable reflection',l.flag('reflection'),(v)=>update((e)=>e.extra['reflection']=v)),
      if(l.flag('reflection'))...[
        extraRange(l,'Opacity','reflectionOpacity',.35,0,1),
        extraRange(l,'Offset','reflectionOffset',12,-200,500),
        extraRange(l,'Fade','reflectionFade',100,1,600),
        extraRange(l,'Horizontal offset','pxReflectionX',0,-400,400),
        extraRange(l,'Vertical size','pxReflectionScale',1,.15,2),
        extraRange(l,'Reflection blur','pxReflectionBlur',0,0,30),
        extraRange(l,'Tint amount','pxReflectionTintAmount',0,0,1),
        colorButton('Tint color',l.color('pxReflectionTint',0xffffffff),(v)=>update((e)=>e.extra['pxReflectionTint']=v)),
        toggle('Mirror horizontally',l.flag('pxReflectionMirrorX'),(v)=>update((e)=>e.extra['pxReflectionMirrorX']=v)),
        extraRange(l,'Fade curve','pxReflectionFadeCurve',1,.25,4),
      ],
    ]),
    if(l.type=='text'||l.type=='sticker')card('3D typography',()=>[
      range('Tilt X',l.tiltX,-60,60,(e,v){e.tiltX=v;if(v!=0)e.extra.remove('perspectiveQuad');},reset:0),
      range('Tilt Y',l.tiltY,-60,60,(e,v){e.tiltY=v;if(v!=0)e.extra.remove('perspectiveQuad');},reset:0),
      range('Extrusion depth',l.depth,0,60,(e,v)=>e.depth=v,reset:0),
      if(l.depth>=1)...[
        range('Light direction',l.light,0,360,(e,v)=>e.light=v,reset:135),
        colorButton('Depth color',l.depthColor,(v)=>update((e)=>e.depthColor=v)),
        toggle('Separate depth direction',l.flag('pxDepthSeparate'),(v)=>update((e)=>e.extra['pxDepthSeparate']=v)),
        if(l.flag('pxDepthSeparate'))extraRange(l,'Depth direction','pxDepthAngle',135,0,360),
        extraRange(l,'Depth color mix','pxDepthFade',.4,0,1),
        colorButton('End color',l.color('pxDepthEnd',0xff000000),(v)=>update((e)=>e.extra['pxDepthEnd']=v)),
        extraRange(l,'Far-end size','pxDepthTaper',1,.35,1.65),
        extraRange(l,'Twist','pxDepthTwist',0,-45,45),
        extraRange(l,'Step spacing','pxDepthSpacing',1,1,8),
      ],
    ]),
  ]);
  Widget layerToneProjectPanel(Layer l)=>card('Layer duotone',()=>[
    Wrap(spacing:6,runSpacing:6,children:[
      for(final (name,dark,light) in layerDuotoneLooks)ChoiceChip(
        label:Text(name),
        avatar:CircleAvatar(backgroundColor:Color(dark),child:CircleAvatar(radius:4,backgroundColor:Color(light))),
        selected:l.number('layerDuotone',0,0,1)>0&&l.color('layerToneDark',0xff17223b)==dark&&l.color('layerToneLight',0xffffbf69)==light,
        materialTapTargetSize:MaterialTapTargetSize.padded,
        onSelected:l.locked?null:(_)=>update((e)=>e.extra.addAll({
          'layerDuotone':e.number('layerDuotone',0,0,1)>0?e.number('layerDuotone',0,0,1):1.0,
          'layerToneDark':dark,'layerToneLight':light,
        })),
      ),
    ]),
    extraRange(l,'Duotone mix','layerDuotone',0,0,1),
    if(l.number('layerDuotone',0,0,1)>0)...[
      colorButton('Shadow ink',l.color('layerToneDark',0xff17223b),(v)=>update((e)=>e.extra['layerToneDark']=v)),
      colorButton('Highlight ink',l.color('layerToneLight',0xffffbf69),(v)=>update((e)=>e.extra['layerToneLight']=v)),
    ],
  ]);
  Widget layerLightProjectPanel(Layer l)=>card('Layer relight',()=>[
    extraRange(l,'Light strength','layerLight',0,0,1),
    if(hasLayerRelight(l))...[
      Wrap(spacing:6,runSpacing:6,children:[
        for(final mode in layerLightModes)ChoiceChip(
          label:Text(mode),
          avatar:Icon(mode=='Spotlight'?Icons.wb_sunny_outlined:Icons.wb_twilight,size:17),
          selected:l.option('layerLightMode','Directional')==mode,
          materialTapTargetSize:MaterialTapTargetSize.padded,
          onSelected:l.locked?null:(_)=>update((e)=>e.extra['layerLightMode']=mode),
        ),
      ]),
      if(l.option('layerLightMode','Directional')=='Spotlight')...[
        extraRange(l,'Light X','layerLightX',.35,0,1),
        extraRange(l,'Light Y','layerLightY',.30,0,1),
        extraRange(l,'Radius','layerLightRadius',.7,.1,1.6),
      ]else extraRange(l,'Light angle','layerLightAngle',45,0,360),
      extraRange(l,'Softness','layerLightSoftness',.7,.05,1),
      extraRange(l,'Shadow strength','layerShade',.35,0,1),
      colorButton('Light gel',l.color('layerLightInk',0xffffe5bc),(v)=>update((e)=>e.extra['layerLightInk']=v)),
      colorButton('Shadow gel',l.color('layerShadeInk',0xff2a183e),(v)=>update((e)=>e.extra['layerShadeInk']=v)),
    ],
  ]);
  Future<void> openGlassPresets(Layer l)async{
    final apply=await toolSheet('Glass presets',[
      for(final (index,name) in glassLooks.indexed)
        (name,[Icons.opacity,Icons.blur_on,Icons.dark_mode_outlined,Icons.ac_unit,Icons.auto_awesome_outlined][index],
          ()=>update((e)=>applyGlassLook(e,name))),
    ]);
    if(mounted&&identical(active,l)&&!replacingProject)apply?.call();
  }
  Widget glassPanel(Layer l)=>card('Backdrop glass',()=>[
    toggle('Enable backdrop glass',hasBackdropGlass(l),(v)=>update((e){
      if(v&&e.extra['glassEnabled']==null&&e.glass==0){applyGlassLook(e,'Frost');}
      else{
        if(e.extra['glassEnabled']==null&&e.glass>0){
          e.extra['glassUseFill']=glassUsesShapeFill(e);
          e.extra['glassRimOpacity']=e.number('glassRimOpacity',0,0,1);
        }
        e.extra['glassEnabled']=v;
      }
    })),
    button('Glass presets',Icons.auto_awesome_outlined,l.locked?null:()=>openGlassPresets(l)),
    if(hasBackdropGlass(l))...[
      toggle('Separate blur axes',l.flag('glassAxes'),(v)=>update((e){
        if(v&&!e.extra.containsKey('glassBlurY'))e.extra['glassBlurY']=e.glass;
        e.extra['glassAxes']=v;
      })),
      range(l.flag('glassAxes')?'Horizontal blur':'Backdrop blur',l.glass,0,60,(e,v)=>e.glass=v,reset:20),
      if(l.flag('glassAxes'))extraRange(l,'Vertical blur','glassBlurY',l.glass,0,60),
      extraRange(l,'Backdrop mix','glassMix',1,0,1),
      extraRange(l,'Backdrop saturation','glassSaturation',100,0,200),
      extraRange(l,'Backdrop brightness','glassBrightness',100,50,150),
      toggle('Use shape fill as tint',glassUsesShapeFill(l),(v)=>update((e)=>e.extra['glassUseFill']=v)),
      if(!glassUsesShapeFill(l))colorButton('Glass tint color',l.color('glassTintColor',0xffffffff),(v)=>update((e)=>e.extra['glassTintColor']=v)),
      extraRange(l,'Tint opacity','glassTintOpacity',glassUsesShapeFill(l) ? .27 : .15,0,1),
      colorButton('Rim color',l.color('glassRimColor',0xffffffff),(v)=>update((e)=>e.extra['glassRimColor']=v)),
      extraRange(l,'Rim opacity','glassRimOpacity',l.extra['glassEnabled']==null?0:.46,0,1),
      extraRange(l,'Rim width','glassRimWidth',2,0,24),
      extraRange(l,'Edge highlight','glassShine',0,0,1),
      if(l.number('glassShine',0,0,1)>0)extraRange(l,'Highlight angle','glassShineAngle',125,0,360),
      button('Reset to Frost',Icons.restart_alt,l.locked?null:()=>update((e)=>applyGlassLook(e,'Frost'))),
    ],
    const Text('Glass blurs the artwork below the shape. Gaussian blur softens the layer itself. Export PNG or PDF to preserve the glass effect.',style:TextStyle(fontSize:12)),
  ]);
  Widget fxPanel(Layer l)=>PropertyGrid(children:[
    card('Compositing',()=>[range('Opacity',l.opacity,0,1,(e,v)=>e.opacity=v,reset:1),
      selectValue<int>('Blend mode',l.blend,List.generate(blends.length,(i)=>i),
        (i)=>i==0?'Normal':blends[i].name,l.locked?null:(i)=>update((e)=>e.blend=i)),
      toggle('Clip to layer below',l.flag('clipBelow'),(v)=>update((e)=>e.extra['clipBelow']=v)),
      range('Gaussian blur',l.blur,0,60,(e,v)=>e.blur=v,reset:0),
      row([button('Reset compositing',Icons.restart_alt,l.locked?null:()=>update((e){
        e.opacity=1;e.blend=0;e.blur=0;e.extra.remove('clipBelow');
      }))])]),
    if(supportsBackdropGlass(l))glassPanel(l),
    if(l.type!='qr')...[
      layerToneProjectPanel(l),
      layerLightProjectPanel(l),
    ],
    if(l.type=='image')card('Image filters',()=>[
      selectValue<String>('Photo look',l.option('photoPreset','Original'),photoPresets,(name)=>name,
        l.locked?null:(name)=>update((e){if(name=='Original'){e.extra.remove('photoPreset');}else{e.extra['photoPreset']=name;}})),
      if(l.option('photoPreset','Original')!='Original')extraRange(l,'Filter intensity','photoIntensity',1,0,1),
    ]),
    if(l.type=='shape'||l.type=='image')card('Depth & lighting',()=>[extraRange(l,'Depth','objectDepth',0,0,50),extraRange(l,'Light direction','objectLight',135,0,360),colorButton('Side color',l.color('objectSide',0xff353b40),(v)=>update((e)=>e.extra['objectSide']=v)),extraRange(l,'Edge highlight','edgeLight',0,0,1)]),
    if(l.type=='image')card('Photo palette',()=>[button('Extract colors',Icons.palette_outlined,()=>openColorLab(photo:true))]),
    if(l.type=='image')card('Tone studio',()=>[button('Color, detail & retouch',Icons.tune,l.locked?null:()=>openToneStudio(l)),if(l.asset==l.option('toneOutput','')&&l.option('toneSource','').isNotEmpty)button('Reset tone adjustment',Icons.restart_alt,l.locked?null:()=>resetTone(l)),const Text('Reopen the saved recipe to edit from its unmodified source.',style:TextStyle(fontSize:12))]),
    if(l.type=='image')card('Photo Lab',()=>[button('Open Photo Lab',Icons.photo_filter,l.locked?null:()=>openPixelPhoto(l)),const Text('Offline color-key, crop and alpha tools. Apply keeps your original; Undo restores the previous edit.')]),
    if(l.type=='image')card('Photo enhancement',()=>[button('Auto levels',Icons.auto_fix_high,()=>enhancePhoto(l,'levels')),button('Sharpen details',Icons.details,()=>enhancePhoto(l,'sharpen')),extraRange(l,'Sharpen amount','sharpenAmount',.45,0,1),button('Pixelate photo',Icons.grid_on,()=>enhancePhoto(l,'pixelate')),extraRange(l,'Pixel block size','pixelAmount',12,2,80),button('Posterize photo',Icons.tonality,()=>enhancePhoto(l,'posterize')),extraRange(l,'Tonal levels','posterizeLevels',5,2,16),const Text('Creates an editable derived photo, with original retained. Auto levels and sharpening are local image-processing algorithms, not AI.')]),
    if(l.type=='image')card('Image tint & fade',()=>[extraRange(l,'Tint strength','overlayTint',0,0,1),colorButton('Tint color',l.color('overlayColor',0xffb9f56a),(v)=>update((e)=>e.extra['overlayColor']=v)),extraRange(l,'Edge fade','edgeFade',0,0,1),toggle('Directional fade',l.flag('directionalFade'),(v)=>update((e)=>e.extra['directionalFade']=v)),if(l.flag('directionalFade'))...[extraRange(l,'Fade angle','fadeAngle',90,0,360),extraRange(l,'Fade start','fadeStart',.35,0,.95),extraRange(l,'Fade strength','fadeStrength',1,0,1),toggle('Reverse fade',l.flag('fadeReverse'),(v)=>update((e)=>e.extra['fadeReverse']=v))]]),
    card('Color adjustment',()=>[extraRange(l,'Exposure','exposure',0,-2,2),extraRange(l,'Warmth','warmth',0,-100,100),extraRange(l,'Tint','tint',0,-100,100),extraRange(l,'Vibrance','vibrance',0,-100,100),range('Brightness',l.brightness,0,200,(e,v)=>e.brightness=v,reset:100),range('Contrast',l.contrast,0,200,(e,v)=>e.contrast=v,reset:100),range('Saturation',l.saturation,0,200,(e,v)=>e.saturation=v,reset:100),range('Hue',l.hue,0,360,(e,v)=>e.hue=v,reset:0)])
  ]);
  void resize(int w,int h){if(w<16||h<16||w>8192||h>8192){notice('Use 16–8192 pixels');return;}change((){if(p.flag('smartResize')){final sx=w/p.width,sy=h/p.height;for(final l in p.layers){l.x*=sx;l.y*=sy;l.scale=(l.scale*math.min(sx,sy)).clamp(.05,10).toDouble();}}p.width=w;p.height=h;viewZoom=1;viewPan=Offset.zero;});}
  Future<void> customSize()async{
    final w=TextEditingController(text:p.width.toString()),h=TextEditingController(text:p.height.toString());
    final ok=await settledDialog<bool>(context:context,builder:(ctx)=>AlertDialog(scrollable:true,insetPadding:const EdgeInsets.symmetric(horizontal:16,vertical:12),title:const Text('Canvas dimensions'),content:Column(mainAxisSize:MainAxisSize.min,children:[TextField(controller:w,keyboardType:TextInputType.number,decoration:const InputDecoration(labelText:'Width (px)')),const SizedBox(height:10),TextField(controller:h,keyboardType:TextInputType.number,decoration:const InputDecoration(labelText:'Height (px)'))]),actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Cancel')),FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('Apply'))]));
    if(ok==true&&mounted)resize(int.tryParse(w.text)??0,int.tryParse(h.text)??0);w.dispose();h.dispose();
  }
  Widget canvasPanel()=>PropertyGrid(children:[
    card('Canvas size',()=>[button('${p.width} × ${p.height} · Custom',Icons.aspect_ratio,customSize),toggle('Smart resize',p.flag('smartResize'),(v)=>change(()=>p.extra['smartResize']=v)),const SizedBox(height:8),
      row([for(final s in [('Instagram',1080,1350),('Story',1080,1920),('Square',1080,1080),('Thumbnail',1920,1080),('Facebook',1200,630),('Poster',1800,2400),('A4',2480,3508),('4K',3840,2160),('X header',1500,500),('LinkedIn',1584,396),('YouTube banner',2560,1440)])button('${s.$1} · ${s.$2}×${s.$3}',Icons.crop_free,()=>resize(s.$2,s.$3))])]),
    card('Background',()=>[toggle('Gradient background',p.flag('bgGradient'),(v)=>change(()=>p.extra['bgGradient']=v)),if(p.flag('bgGradient'))...[colorButton('Second color',p.color('bg2',0xff536735),(v)=>change(()=>p.extra['bg2']=v)),projectRange('Angle','bgAngle',90,0,360)],button('Image backdrop',Icons.image_outlined,backgroundImage),colorButton('Background color',p.bg,(v)=>change(()=>p.bg=v)),toggle('Transparent canvas',p.transparent,(v)=>change(()=>p.transparent=v))]),
    card('Composition guides',()=>[
      toggle('Show composition guides',p.flag('guideOn'),(v)=>change(()=>p.extra['guideOn']=v)),
      const Text('Editor only. Guides never appear in saved artwork.'),
      if(p.flag('guideOn'))...[
        for(final item in [('Center crosshair','Center'),('Rule of thirds','Thirds'),('Golden ratio','Golden'),('Corner diagonals','Diagonal'),
          ('Safe rectangle','Margins'),('Modular columns','Columns'),('Baseline grid','Baseline'),('Pixel coordinates','Coordinates'),
          ('Dashed lines','Dash'),('Snap to straight guides','Snap')])
          toggle(item.$1,p.flag('guide${item.$2}'),(v)=>change(()=>p.extra['guide${item.$2}']=v)),
        if(p.flag('guideMargins')||p.flag('guideColumns'))...[
          projectRange('Horizontal safe inset','guideMarginX',.08,0,.4),
          projectRange('Vertical safe inset','guideMarginY',.08,0,.4),
        ],
        if(p.flag('guideColumns'))...[
          projectRange('Column count','guideColumnCount',4,2,12,integer:true),
          projectRange('Gutter','guideGutter',.02,0,.05),
        ],
        if(p.flag('guideBaseline'))...[
          projectRange('Baseline spacing (px)','guideBaselineStep',32,8,240,integer:true),
          projectRange('Baseline offset (px)','guideBaselineOffset',0,0,240,integer:true),
        ],
        for(final axis in ['X','Y'])for(final i in [1,2])...[
          toggle('Custom $axis$i',p.flag('guide$axis${i}On'),(v)=>change(()=>p.extra['guide$axis${i}On']=v)),
          if(p.flag('guide$axis${i}On'))projectRange('$axis$i position','guide$axis$i',i==1 ? .25 : .75,0,1),
        ],
        colorButton('Guide color',p.color('guideColor',0xffb9f56a),(v)=>change(()=>p.extra['guideColor']=v)),
        projectRange('Guide opacity','guideOpacity',.62,.1,1),
        projectRange('Stroke width','guideWidth',1,1,4),
      ],
    ]),
    card('Background texture',()=>[
      pick('Texture',p.extra['bgTextureType']?.toString()??'None',['None',...textureNames],(v)=>change(()=>p.extra['bgTextureType']=v)),
      if(isProceduralTexture(p.extra['bgTextureType']?.toString()??'None'))...[
        colorButton('First color',p.color('bgTextureColor',0xffffffff),(v)=>change(()=>p.extra['bgTextureColor']=v)),
        colorButton('Second color',p.color('bgTextureColor2',0xff23262b),(v)=>change(()=>p.extra['bgTextureColor2']=v)),
        projectRange('Spacing','bgTextureSpacing',36,6,240),
        projectRange('Density','bgTextureDensity',.35,.05,.95),
        projectRange('Opacity','bgTextureOpacity',.45,0,1),
        projectRange('Rotation','bgTextureAngle',0,0,360),
        projectRange('Seed','bgTextureSeed',137,0,9999,integer:true),
        projectRange('Detail','bgTextureDetail',.5,0,1),
        projectRange('Contrast','bgTextureContrast',1,0,2),
        button('Save seamless tile',Icons.download_outlined,()=>exportTextureTile(backgroundTextureLayer(p))),
        button('Reset texture',Icons.restart_alt,()=>change((){for(final k in backgroundTextureKeys)p.extra.remove(k);})),
      ],
    ]),
    card('Background pattern',()=>[pick('Pattern',p.extra['bgPattern'] is String?p.extra['bgPattern'] as String:'None',['None','Dots','Grid','Diagonal'],(v)=>change(()=>p.extra['bgPattern']=v)),projectRange('Spacing','patternSpacing',48,8,200),projectRange('Thickness','patternWidth',2,1,20),projectRange('Opacity','patternOpacity',.2,0,1),colorButton('Pattern color',p.color('patternColor',0xffffffff),(v)=>change(()=>p.extra['patternColor']=v))]),
    card('Freeform background',()=>[toggle('Enable color points',p.flag('bgFreeform'),(v)=>change(()=>p.extra['bgFreeform']=v)),button('Edit background points',Icons.gradient,()=>freeformDialog(null)),projectRange('Blend falloff','bgFreeformPower',2,1,5)]),
    card('Mesh background',()=>[toggle('Four-corner gradient',p.flag('bgMesh'),(v)=>change(()=>p.extra['bgMesh']=v)),for(final item in [('Top left','bgMeshTL',p.bg),('Top right','bgMeshTR',0xff5876a7),('Bottom left','bgMeshBL',0xffca6299),('Bottom right','bgMeshBR',0xff222b53)])colorButton(item.$1,p.color(item.$2,item.$3),(v)=>change(()=>p.extra[item.$2]=v))]),
    card('Grid & safe zones',()=>[toggle('Grid overlay',grid,(v)=>workspaceChange(()=>grid=v)),toggle('Center and edge snapping',snap,(v)=>workspaceChange(()=>snap=v)),toggle('Show snap guides',showGuides,(v)=>workspaceChange(()=>showGuides=v)),projectRange('Rows','gridRows',8,1,50,integer:true),projectRange('Columns','gridCols',8,1,50,integer:true),projectRange('Safe margin','safeMargin',0,0,.45),row([button('Reels safe area',Icons.crop_free,()=>change((){p.extra['safeMargin']=.15;grid=true;})),button('Thumbnail safe area',Icons.crop_free,()=>change((){p.extra['safeMargin']=.05;grid=true;}))])])
  ]);
  Widget qrProperties(Layer l)=>card('QR properties',()=>[
    button('Edit QR content',Icons.edit_outlined,l.locked?null:()=>qrDialog(target:l)),
    range('Quiet zone (cells)',l.number('qrMargin',4,4,12),4,12,(e,v)=>e.extra['qrMargin']=v.round(),reset:4,integer:true),
    colorButton('QR ink',l.fill,(v)=>update((e)=>e.fill=v|0xff000000)),
    colorButton('QR background',l.fill2,(v)=>update((e)=>e.fill2=v|0xff000000)),
    button('Reset QR colors',Icons.restart_alt,l.locked?null:()=>update((e){e.fill=0xff000000;e.fill2=0xffffffff;})),
    const Text('Use dark ink on a light background. Test scanning after export.',style:TextStyle(fontSize:12)),
  ]);
  List<Widget> cornerControls(Layer l)=>[
    range('Corner radius',l.radius,0,500,(e,v){e.radius=v;for(final k in ['tl','tr','bl','br'])e.extra.remove(k);},reset:0),
    for(final k in [('Top left','tl'),('Top right','tr'),('Bottom left','bl'),('Bottom right','br')])extraRange(l,k.$1,k.$2,l.radius,0,500),
  ];
  Widget shapesPanel()=>PropertyGrid(children:[
    if(active?.type=='qr')qrProperties(active!),
    if(active?.type=='image')row([
      button('Crop',Icons.crop,()=>showPanel('Objects',section:'Non-destructive crop')),
      button('Mask',Icons.layers_outlined,()=>showPanel('Objects',section:'Erase & restore')),
      button('Photo effects',Icons.photo_filter,()=>showPanel('FX',section:'Color adjustment')),
    ]),
    card('Shapes',()=>[
      Text('${studioShapes.length} editable vector shapes'),
      button('Browse shapes',Icons.category_outlined,()=>openVectorLibrary(stickers:false)),
    ]),
    card('Stickers',()=>[
      Text('${studioStickers.length} offline vector stickers'),
      button('Browse stickers',Icons.auto_awesome_outlined,()=>openVectorLibrary(stickers:true)),
    ]),
    card('Creation tools',()=>[
      button('Browse creative tools',Icons.widgets_outlined,openCreativeTools),
      const SizedBox(height:4),
      const Text('Drawing, editable generators, typography and color tools.',style:TextStyle(fontSize:12)),
    ]),
    if(active?.type=='shape'&&active!.shape=='SVG path')card('SVG geometry',()=>[const Text('Imported vector curves remain scalable. Use Style and Move to edit fill, stroke and transforms.'),toggle('Disable fill',active!.flag('svgNoFill'),(v)=>update((e){e.extra['svgNoFill']=v;if(!v&&e.fill==0)e.fill=0xffb9f56a;})),button('Export SVG geometry',Icons.file_download_outlined,exportVectorSelection)]),
    if(active?.type=='shape'&&active!.shape=='Boolean path')card('Boolean geometry',()=>[const Text('Combined contours remain vector geometry. Edit their fill, outline and transform in Style and Move.'),button('Export SVG geometry',Icons.file_download_outlined,exportVectorSelection)]),
    if(active?.type=='shape'&&active!.shape=='Custom path')card('Vector path',()=>[button('Edit anchor points',Icons.gesture,()=>pathEditor(active!)),const Text('Move anchors or edit independent incoming and outgoing handles.')]),
    if(active?.type=='image')card('Erase & restore',()=>[
      button('Remove background color',Icons.auto_fix_high,()=>cutoutDialog(active!)),
      if(p.assets.containsKey(active!.option('originalAsset','')))
        button('Restore original image',Icons.restore,()=>update((e){final original=e.option('originalAsset','');if(p.assets.containsKey(original)){e.asset=original;e.extra.remove('originalAsset');}})),
      button('Paint image mask',Icons.brush_outlined,()=>maskEditor(active!)),
      button('Select area',Icons.select_all,()=>openAreaSelection(active!)),
      if(active!.extra['areaSelection']!=null)button('Clear area mask',Icons.close,()=>update((l)=>l.extra.remove('areaSelection'))),
      toggle('Invert mask',active!.flag('maskInvert'),(v)=>update((e)=>e.extra['maskInvert']=v)),
      extraRange(active!,'Mask strength','maskStrength',1,0,1),
      button('Clear mask',Icons.restart_alt,()=>update((e){for(final k in ['maskStrokes','maskInvert','maskStrength'])e.extra.remove(k);})),
      const Text('Mask strength blends the mask with the untouched image. Inversion reveals erased regions. Original pixels are preserved.',style:TextStyle(fontSize:12)),
    ]),
    if(active?.type=='image')card('Non-destructive crop',()=>[toggle('Fit image (contain)',active!.contain,(v)=>update((e)=>e.contain=v)),pick('Frame',active!.shape,['Rectangle','Circle','Star','Hexagon','Heart','Pill'],(v)=>update((e)=>e.shape=v)),extraRange(active!,'Crop zoom','cropScale',1,1,5),extraRange(active!,'Crop X','cropX',0,-1,1),extraRange(active!,'Crop Y','cropY',0,-1,1),if(active!.shape=='Rectangle')...cornerControls(active!),button('Reset crop',Icons.restart_alt,()=>update((e){e.extra.remove('cropScale');e.extra.remove('cropX');e.extra.remove('cropY');e.shape='Rectangle';e.contain=false;}))]),
    if(active?.type=='shape')card('Shape geometry',(){
      final l=active!;
      final star=['Star','Burst','Star burst'].contains(l.shape), burst=l.shape!='Star';
      return [
        button('Replace ${l.shape}',Icons.swap_horiz,l.locked?null:()=>openVectorLibrary(stickers:false,replacing:l)),
        if(l.shape=='Rectangle')...cornerControls(l),
        if(l.shape=='Polygon')range('Sides',l.number('polygonSides',6,3,24),3,24,(e,v)=>e.extra['polygonSides']=v.round(),reset:6,integer:true),
        if(l.shape=='Polygon'||star)extraRange(l,'Point angle','shapePointAngle',0,0,360),
        if(star)...[
          range('Points',l.number('points',burst?12:5,3,24),3,24,(e,v)=>e.extra['points']=v.round(),reset:burst?12:5,integer:true),
          extraRange(l,'Inner radius','innerRadius',burst ? .72 : .45,.05,.95),
        ],
        if(l.shape=='Line')extraRange(l,'Thickness','lineThickness',math.min(16.0,l.h),1,math.max(2.0,math.min(500.0,l.h))),
        if(l.shape=='Line')toggle('Square ends',l.flag('squareLineEnds'),(v)=>update((e)=>e.extra['squareLineEnds']=v)),
        if(l.shape=='Crescent')...[
          extraRange(l,'Cutout X','crescentX',.30,-.8,.8),
          extraRange(l,'Cutout Y','crescentY',-.12,-.8,.8),
        ],
        if(l.shape=='Trapezoid')extraRange(l,'Top inset','trapezoidInset',.20,0,.49),
        row([
          button('Size & transform',Icons.open_with,()=>showPanel('Move',section:'Transform')),
          button('Fill & gradient',Icons.palette_outlined,()=>showPanel('Style',section:'Fill & gradient')),
          if(supportsBackdropGlass(l))button('Backdrop glass',Icons.blur_on,()=>showPanel('FX',section:'Backdrop glass')),
        ]),
      ];
    }),
    if(active?.type=='shape'&&active!.shape=='Ring')card('Ring geometry',()=>[extraRange(active!,'Inner diameter','ringInner',.65,.05,.95)]),
  ]);
  Widget setupPanel()=>PropertyGrid(children:[
    card('Project',()=>[button(p.name,Icons.edit_outlined,()=>nameDialog(p.name,(v)=>change(()=>p.name=v))),const SizedBox(height:6),row([button('New',Icons.note_add_outlined,newProject),button('Save locally',Icons.save_outlined,()async{if(await persist())notice('Project saved locally');})])]),
    card('Recovery',()=>[button('Recover last autosave',Icons.history,recoverAutosave),button('Optimize project storage',Icons.cleaning_services_outlined,optimizeProjectStorage)]),
    card('Performance',()=>[pick('Preview quality',p.extra['previewQuality'] is String?p.extra['previewQuality'] as String:'Balanced',['Fast','Balanced','High'],(v)=>change(()=>p.extra['previewQuality']=v)),const Text('Fast reduces expensive preview effects. Export always uses full quality.',style:TextStyle(fontSize:12))]),
    card('Quick guide',()=>[for(final tip in studioGuide)ListTile(contentPadding:EdgeInsets.zero,leading:Icon(tip.$1,color:Theme.of(context).colorScheme.primary),title:Text(tip.$2),subtitle:Text(tip.$3))]),
    card('App settings',()=>[button('Open settings',Icons.settings_outlined,openStudioSettings,key:const ValueKey('open-settings'))]),
  ]);
  Widget pick(String label,String value,List<String> values,ValueChanged<String> cb) =>
    selectValue<String>(label,value,values,(entry)=>entry,cb);
  Widget selectValue<T>(String label,T value,List<T> options,String Function(T) display,ValueChanged<T>? changed) {
    if(options.isEmpty)return const SizedBox.shrink();
    final current=options.contains(value)?value:options.first;
    final openedProject=p, openedLayer=active;
    return OutlinedButton(
      onPressed:changed==null?null:()async{
        final next=await settledSheet<T>(context:context,useSafeArea:true,isScrollControlled:true,showDragHandle:true,
          builder:(ctx)=>SafeArea(top:false,child:ConstrainedBox(constraints:BoxConstraints(maxHeight:MediaQuery.sizeOf(ctx).height*.68),
            child:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
              Padding(padding:const EdgeInsets.fromLTRB(20,0,20,8),child:Text(label,style:Theme.of(ctx).textTheme.titleLarge)),
              const Divider(height:1),
              Flexible(child:ListView.builder(shrinkWrap:true,padding:const EdgeInsets.all(8),itemCount:options.length,itemBuilder:(ctx,i){
                final option=options[i], active=option==current;
                return ListTile(title:Text(display(option)),selected:active,shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(12)),
                  trailing:active?const Icon(Icons.check):null,onTap:()=>Navigator.pop(ctx,option));
              })),
            ]),
          )),
        );
        if(next!=null&&mounted&&identical(p,openedProject)&&identical(active,openedLayer)&&!replacingProject)changed(next);
      },
      style:OutlinedButton.styleFrom(
        padding:const EdgeInsets.symmetric(horizontal:12,vertical:9),
        minimumSize:const Size(48,52),
        shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(10)),
        backgroundColor:Theme.of(context).colorScheme.surfaceContainerLow,
        side:BorderSide(color:Theme.of(context).colorScheme.outlineVariant),
      ),
      child:Row(children:[
        Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          Text(label,maxLines:2,overflow:TextOverflow.ellipsis,style:Theme.of(context).textTheme.labelSmall),
          Text(display(current),maxLines:2,overflow:TextOverflow.ellipsis,style:Theme.of(context).textTheme.bodyMedium),
        ])),
        const SizedBox(width:8),const Icon(Icons.tune,size:18),
      ]),
    );
  }
  Widget extraRange(Layer l,String label,String key,double fallback,double min,double max)=>range(label,l.number(key,fallback,min,max),min,max,(e,v)=>e.extra[key]=v,reset:fallback);
  Widget projectRange(String label,String key,double fallback,double min,double max,{bool integer=false})=>LivePropertySlider(
    key:ValueKey('project-$key'),label:label,value:p.number(key,fallback,min,max),min:min,max:max,integer:integer,
    onStart:()=>sliderBefore=p.snapshot(),onLive:(v){p.extra[key]=integer?v.round():v;redraw();},onEnd:finishSlider,
    onExact:()async{final v=await preciseValue(label,p.number(key,fallback,min,max),min,max);if(v!=null&&mounted)change(()=>p.extra[key]=integer?v.round():v);},
    onReset:()=>change(()=>p.extra.remove(key)),
  );

  Future<void> openVectorLibrary({required bool stickers,Layer? replacing})async{
    if(replacingProject||busy)return;
    final project=p;
    final picked=await settledDialog<String>(
      context:context,builder:(_)=>StudioAssetPicker(stickers:stickers),
    );
    if(!mounted||picked==null||busy||replacingProject||!identical(project,p))return;
    if(stickers){
      final sticker=stickerById(picked);
      if(sticker!=null)add('sticker',shape:sticker.id,text:sticker.label);
    }else{
      final shape=studioShapeById(picked);
      if(shape==null)return;
      if(replacing!=null){
        if(!identical(active,replacing)||replacing.locked||replacing.shape==shape.id)return;
        update((e){
          e.shape=shape.id;
          for(final key in ['svgNoFill','pathClosed','nodes','contours','evenOdd','svgData','svgMatrix','svgBounds'])e.extra.remove(key);
        });
        return;
      }
      add('shape',shape:shape.id,width:320.0*math.min(1,shape.aspect),height:320.0*math.min(1,1/shape.aspect));
    }
  }

  Future<void> addMenu()async{
    final project=p;
    final actions=<StudioSheetAction>[
        ('Text',Icons.text_fields,()=>add('text')),('Curved text',Icons.title,()=>add('text',configure:(layer)=>layer.curve=65)),
        ('Photo',Icons.image_outlined,importImage),('Import SVG',Icons.insert_drive_file_outlined,importSvg),('Vector shape',Icons.category_outlined,()=>openVectorLibrary(stickers:false)),('Sticker',Icons.auto_awesome_outlined,()=>openVectorLibrary(stickers:true)),
        ('Freehand draw',Icons.draw,drawDialog),('Bezier pen',Icons.gesture,()=>pathEditor()),('QR code',Icons.qr_code,qrDialog),('Barcode',Icons.view_week_outlined,openStudioBarcode),('Badge Studio',Icons.verified_outlined,openBadgeStudio),('Current date',Icons.calendar_today,()=>add('text',text:DateTime.now().toIso8601String().split('T').first)),('Quotes',Icons.format_quote,quotes),
        ('Glass shape',Icons.blur_on,(){
          if(p.layers.length>=200){notice('Layer limit reached');return;}
          add('shape',width:360,height:240,configure:(e){e.radius=32;applyGlassLook(e,'Frost');});
          showPanel('FX',section:'Backdrop glass');
        }),
        ('Creative tools',Icons.widgets_outlined,openCreativeTools),
        ('Text preset',Icons.auto_awesome_outlined,openTypePresets),('Text frame',Icons.article_outlined,()=>showPanel('Text',section:'Text frames')),('Text on path',Icons.gesture,()=>showPanel('Text',section:'Text on path')),('Inline typography',Icons.format_bold,()=>showPanel('Text',section:'Inline typography')),('Batch text',Icons.find_replace,openBatchText),
        ('Repeat grid',Icons.grid_on,selected.isEmpty?null:repeatGridDialog),('Radial repeat',Icons.blur_circular,selected.isEmpty?null:radialRepeatDialog),('Motif studio',Icons.scatter_plot_outlined,selected.isEmpty?null:openMotifStudio),('Type Composer',Icons.format_list_numbered,selected.isEmpty?null:openTypeComposer),
        ('Color harmony',Icons.palette_outlined,openColorHarmony),('Palette Lab',Icons.color_lens_outlined,openStudioPalette),('Freeform gradient',Icons.gradient,()=>showPanel('Style',section:'Fill & gradient')),('Pattern studio',Icons.pattern,()=>showPanel('Style',section:'Pattern studio')),
        ('Cutout',Icons.auto_fix_high,active?.type=='image'?()=>cutoutDialog(active!):null),('Tone studio',Icons.equalizer,active?.type=='image'?()=>openToneStudio(active!):null),('Photo Lab',Icons.photo_filter,active?.type=='image'?()=>openPixelPhoto(active!):null)
    ];
    final action=await toolSheet('Add to canvas',actions,searchable:true,
      scrollKey:const ValueKey('add-menu-scroll'));
    if(mounted&&identical(project,p)&&!replacingProject)action?.call();
  }
  Future<void> openCreativeTools() async {
    final project=p;
    final layer=active;
    final canEdit=layer!=null&&!layer.locked;
    final result=await toolSheet('Creative tools',<StudioSheetAction>[
      ('Photo',Icons.image_outlined,importImage),
      ('Import SVG',Icons.file_open_outlined,importSvg),
      ('Freehand draw',Icons.draw,drawDialog),
      ('Bezier pen',Icons.gesture,()=>pathEditor()),
      ('QR code',Icons.qr_code,qrDialog),
      ('Barcode',Icons.view_week_outlined,openStudioBarcode),
      ('Badge Studio',Icons.verified_outlined,openBadgeStudio),
      ('Current date',Icons.calendar_today,()=>add('text',text:DateTime.now().toIso8601String().split('T').first)),
      ('Quotes',Icons.format_quote,quotes),
      ('Text presets',Icons.auto_awesome_outlined,openTypePresets),
      ('Type Composer',Icons.format_list_numbered,canEdit&&layer.type=='text'?openTypeComposer:null),
      ('Batch text',Icons.find_replace,openBatchText),
      ('Color Lab',Icons.colorize,openColorLab),
      ('Palette Lab',Icons.palette_outlined,openStudioPalette),
      ('Color harmony',Icons.palette,openColorHarmony),
      ('Pattern Studio',Icons.pattern,canEdit?()=>showPanel('Style',section:'Pattern studio'):null),
      ('Freeform gradient',Icons.gradient,canEdit&&['text','shape','sticker'].contains(layer.type)?()=>freeformDialog(layer):null),
      ('Repeat grid',Icons.grid_on,canEdit?repeatGridDialog:null),
      ('Radial repeat',Icons.blur_circular,canEdit?radialRepeatDialog:null),
      ('Motif Studio',Icons.scatter_plot_outlined,canEdit&&layer.visible?openMotifStudio:null),
      ('Photo Lab',Icons.photo_filter,canEdit&&layer.type=='image'?()=>openPixelPhoto(layer):null),
    ],searchable:true);
    if(mounted&&identical(project,p)&&!replacingProject)result?.call();
  }
  Future<void> openBadgeStudio() async {
    if(busy||replacingProject)return;
    final project=p;
    final spec=await settledDialog<BadgeDesign>(context:context,builder:(_)=>BadgeStudioDialog(document:project));
    if(spec==null||!mounted||!identical(project,p)||busy||replacingProject)return;
    try{
      final layers=buildBadge(project,spec,uid);
      change((){
        p.layers.addAll(layers);
        selected..clear()..addAll(layers.map((e)=>e.id));
        focusedLayerId=layers.first.id;
        panel='Layers';inspectorVisible=true;
      });
      notice('Editable badge added · Undo available');
    }on FormatException catch(e){notice(e.message);}
  }
  Future<void> quotes()async{
    final values=['Make it happen.','Less, but better.','Create something today.','Progress over perfection.','Dream. Design. Do.','Stay curious.'];
    final result=await settledDialog<String>(context:context,builder:(ctx)=>SimpleDialog(title:const Text('Quote library'),children:values.map((v)=>SimpleDialogOption(onPressed:()=>Navigator.pop(ctx,v),child:Text(v))).toList()));
    if(result!=null&&mounted)add('text',text:result);
  }
  Future<void> qrDialog({Layer? target})async{
    if(replacingProject||busy||target?.locked==true)return;
    if(target==null&&p.layers.length>=200){notice('Layer limit reached');return;}
    final project=p;
    final c=TextEditingController(text:target?.text);
    var recovery=target?.option('qrRecovery','Medium')??'Medium';
    if(!studioQrRecovery.containsKey(recovery))recovery='Medium';
    String? error;
    final result=await settledDialog<(String,String)>(context:context,builder:(ctx)=>StatefulBuilder(
      builder:(ctx,local)=>AlertDialog(
        scrollable:true,insetPadding:const EdgeInsets.symmetric(horizontal:16,vertical:12),
        title:Text(target==null?'QR Studio':'Edit QR code'),
        content:Column(mainAxisSize:MainAxisSize.min,children:[
          TextField(controller:c,maxLength:500,minLines:2,maxLines:4,
            decoration:InputDecoration(labelText:'URL or text',errorText:error),
            onChanged:(_){if(error!=null)local(()=>error=null);}),
          const SizedBox(height:8),
          DropdownButtonFormField<String>(value:recovery,isExpanded:true,
            decoration:const InputDecoration(labelText:'Error recovery'),
            items:[for(final level in studioQrRecovery.keys)DropdownMenuItem(value:level,child:Text(level))],
            onChanged:(v){if(v!=null)local((){recovery=v;error=null;});}),
        ]),
        actions:[
          TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('Cancel')),
          FilledButton(onPressed:(){
            final value=c.text.trim();
            if(value.isEmpty){local(()=>error='Enter a URL or text');return;}
            try{studioQrImage(value,recovery);}
            catch(_){local(()=>error='Shorten the content or lower error recovery');return;}
            Navigator.pop(ctx,(value,recovery));
          },child:Text(target==null?'Generate':'Apply')),
        ],
      ),
    ));
    c.dispose();
    if(result==null||!mounted||!identical(project,p)||replacingProject||busy)return;
    if(target!=null){
      if(!p.layers.contains(target)||target.locked)return;
      change((){target.text=result.$1;target.extra['qrRecovery']=result.$2;});
      return;
    }
    if(p.layers.length>=200){notice('Layer limit reached');return;}
    change((){
      final size=math.min(400.0,math.min(p.width,p.height)*.8);
      final layer=Layer(uid(),'qr','QR code',p.width/2,p.height/2)
        ..text=result.$1..w=size..h=size..fill=0xff000000..fill2=0xffffffff;
      layer.extra['qrRecovery']=result.$2;
      p.layers.add(layer);
      selected..clear()..add(layer.id);
      panel='Objects';inspectorVisible=true;propertyQuery='';
      openSections['Objects']='QR properties';
    });
  }
  Future<void> freeformDialog(Layer? layer)async{
    if(busy||layer?.locked==true)return;
    final project=p;
    final initial=layer==null?readGradientPoints(project.extra['bgFreeformPoints'],fallback:[project.bg,0xff5876a7,0xffca6299,0xff222b53]):readGradientPoints(layer.extra['freeformPoints'],fallback:[layer.fill,layer.fill2,0xfffa74bb,0xff3a66f6]);
    final result=await settledDialog<FreeformResult>(context:context,builder:(_)=>FreeformGradientDialog(initial:initial,power:layer==null?project.number('bgFreeformPower',2,1,5):layer.number('freeformPower',2,1,5)));
    if(result==null||!mounted||!identical(project,p)||layer!=null&&(!p.layers.contains(layer)||layer.locked))return;
    change((){
      if(layer==null){p.extra['bgFreeform']=true;p.extra['bgFreeformPoints']=result.points.map((n)=>n.toJson()).toList();p.extra['bgFreeformPower']=result.power;}
      else{layer.gradient=true;layer.extra['gradientType']='Freeform';layer.extra['freeformPoints']=result.points.map((n)=>n.toJson()).toList();layer.extra['freeformPower']=result.power;}
    });
  }
  Future<void> editPerspective(Layer layer)async{
    if(layer.locked||busy)return;
    final project=p;
    final original=Layer.fromJson(jsonDecode(jsonEncode(layer.toJson())) as Map<String,dynamic>);
    original.x=0;original.y=0;original.rotation=0;original.scale=1;original.tiltX=0;original.tiltY=0;original.flipX=false;original.flipY=false;original.opacity=1;original.blend=0;original.blur=0;
    original.extra.remove('stretchX');original.extra.remove('stretchY');original.extra.remove('skewX');original.extra.remove('perspectiveQuad');
    final engine=StudioRenderer(project,images,preview:true),bounds=engine.bounds(original);
    if(bounds.isEmpty){notice('Layer has no measurable artwork');return;}
    final result=await settledDialog<List<List<double>>>(context:context,builder:(_)=>PerspectiveDialog(
      initial:readQuad(layer.extra['perspectiveQuad']),aspect:bounds.width/math.max(1,bounds.height),
      drawArtwork:(canvas,rect,quad){
        original.extra['perspectiveQuad']=encodeQuad(quad);
        canvas.save();canvas.translate(rect.left,rect.top);canvas.scale(rect.width/bounds.width,rect.height/bounds.height);canvas.translate(-bounds.left,-bounds.top);
        engine.layer(canvas,original);canvas.restore();
      }));
    if(result==null||!mounted||!identical(p,project)||!p.layers.contains(layer)||layer.locked)return;
    final points=readQuad(result);
    change((){if(isIdentityQuad(points)){layer.extra.remove('perspectiveQuad');}else{layer.extra['perspectiveQuad']=encodeQuad(points);layer.tiltX=0;layer.tiltY=0;}});
  }
  Future<void> richEditor(Layer layer)async{
    if(layer.locked)return;
    final result=await settledDialog<RichEditResult>(context:context,builder:(_)=>RichTypeDialog(text:layer.text,runs:richRuns(layer)));
    if(result==null||!mounted||!p.layers.contains(layer)||layer.locked)return;
    change((){layer.text=result.text;layer.curve=0;layer.extra['curveMode']='Arc';layer.extra['richSource']=result.text;layer.extra['richRuns']=result.runs;});
  }
  Future<void> importSvg()async{
    if(busy)return;final project=p;
    try{
      final picked=await FilePicker.platform.pickFiles(type:FileType.custom,allowedExtensions:['svg'],withData:true);
      if(picked==null||!mounted||!identical(project,p))return;
      final file=picked.files.single,bytes=file.bytes??await File(file.path!).readAsBytes();
      if(bytes.length>1024*1024)throw const FormatException('SVG limit is 1 MB');
      insertEditableSvg(utf8.decode(bytes));
    }catch(e){notice('SVG import failed: $e');}
  }
  void insertEditableSvg(String raw,{String? label}){
      final items=parseEditableSvg(raw);
      if(items.isEmpty)throw const FormatException('No supported vector geometry');
      if(p.layers.length+items.length>200){notice('Layer limit reached');return;}
      var bounds=items.first.bounds;
      for(final item in items.skip(1)){bounds=bounds.expandToInclude(item.bounds);}
      final scale=math.min(p.width*.82/math.max(1,bounds.width),p.height*.82/math.max(1,bounds.height));
      final groupId=uid();
      change((){
        selected.clear();
        for(final item in items){
          final b=item.bounds;
          final layer=Layer(uid(),'shape',label??item.name,p.width/2+(b.center.dx-bounds.center.dx)*scale,p.height/2+(b.center.dy-bounds.center.dy)*scale)
            ..shape='SVG path'..w=b.width..h=b.height..scale=scale.clamp(.05,10).toDouble()..fill=item.fill..strokeColor=item.strokeColor..stroke=item.stroke.clamp(0,40).toDouble()..opacity=item.opacity..group=items.length>1?groupId:'';
          layer.extra.addAll(item.extra);
          // Use frame dimensions to preserve placement even for very small or large SVG source units.
          final ratio=scale/layer.scale;layer.w=(layer.w*ratio).clamp(1,8192).toDouble();layer.h=(layer.h*ratio).clamp(1,8192).toDouble();layer.stroke=(item.stroke*ratio).clamp(0,40).toDouble();
          if(layer.flag('dashed')){for(final k in ['dashLength','dashGap','dashOffset']){layer.extra[k]=layer.number(k,0)*ratio;}}
          p.layers.add(layer);selected.add(layer.id);
        }
        panel='Objects';openSections['Objects']='SVG geometry';propertyQuery='';inspectorVisible=true;
      });
      notice(label==null?'Imported ${items.length} editable SVG shapes':'$label added as editable vectors');
  }
  bool isBooleanLayer(Layer l)=>l.type=='shape'&&!l.flag('svgNoFill')&&!(l.shape=='Custom path'&&l.extra['pathClosed']==false)&&l.tiltX==0&&l.tiltY==0&&!hasPerspective(l);
  Future<void> booleanDialog()async{
    final layers=p.layers.where((l)=>selected.contains(l.id)&&!l.locked&&l.visible).toList();
    if(layers.length<2||layers.length>12||!layers.every(isBooleanLayer)){notice('Select 2–12 visible unlocked closed 2D shapes');return;}
    final project=p;
    final choice=await settledDialog<String>(context:context,builder:(ctx)=>SimpleDialog(title:const Text('Combine vector shapes'),children:[
      const Padding(padding:EdgeInsets.all(16),child:Text('Creates a new combined layer. Originals are hidden, not deleted. Subtract cuts upper shapes from the bottom shape.')),
      for(final option in ['Union','Subtract','Intersect','Exclude'])SimpleDialogOption(onPressed:()=>Navigator.pop(ctx,option),child:Text(option))
    ]));
    if(choice==null||!mounted||!identical(project,p)||layers.any((l)=>!p.layers.contains(l)))return;
    if(p.layers.length>=200){notice('Layer limit reached');return;}
    try{
      final engine=renderer;
      Path geometry(Layer l)=>engine.shape(l,engine.bounds(l)).transform(engine.matrix(l).storage);
      final op=switch(choice){'Subtract'=>PathOperation.difference,'Intersect'=>PathOperation.intersect,'Exclude'=>PathOperation.xor,_=>PathOperation.union};
      var combined=geometry(layers.first);
      for(final layer in layers.skip(1)){combined=Path.combine(op,combined,geometry(layer));}
      final bounds=combined.getBounds();
      if(bounds.width<1||bounds.height<1||bounds.width>8192||bounds.height>8192){notice('Empty or oversized result');return;}
      final contours=sampleContours(combined,bounds);
      if(contours.isEmpty){notice('Empty result');return;}
      change((){
        final output=Layer(uid(),'shape',choice+' shape',bounds.center.dx,bounds.center.dy)..shape='Boolean path'..w=bounds.width..h=bounds.height..fill=layers.first.fill;
        output.extra['contours']=contours;output.extra['evenOdd']=combined.fillType==PathFillType.evenOdd;
        final index=p.layers.indexOf(layers.last)+1;
        for(final l in layers){l.visible=false;}
        p.layers.insert(index,output);selected..clear()..add(output.id);
        panel='Objects';openSections['Objects']='Boolean geometry';propertyQuery='';inspectorVisible=true;
      });
    }catch(e){notice('Combine failed: $e');}
  }
  Future<void> exportVectorSelection()async{
    final shapes=p.layers.where((l)=>selected.contains(l.id)&&l.visible&&l.type=='shape').toList();
    if(shapes.isEmpty){notice('Select visible vector shapes first');return;}
    if(shapes.any((l)=>l.tiltX!=0||l.tiltY!=0||hasPerspective(l))){notice('Reset 3D tilt and perspective before exporting SVG geometry');return;}
    final project=p;
    final confirmed=await settledDialog<bool>(context:context,builder:(ctx)=>AlertDialog(title:const Text('Export SVG geometry'),content:const Text('Exports selected vector shapes with solid fills, opacity and basic strokes. Curves are sampled into vector contours. Text, photos, gradients, textures and advanced effects are not included.'),actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Cancel')),FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('Export SVG'))]));
    if(confirmed!=true||!mounted||!identical(project,p))return;
    try{
      final engine=renderer,svg=StringBuffer('<svg xmlns="http://www.w3.org/2000/svg" width="${p.width}" height="${p.height}" viewBox="0 0 ${p.width} ${p.height}">');
      String hex(int v)=>'#'+(v&0xffffff).toRadixString(16).padLeft(6,'0');
      String alpha(int v)=>(((v>>24)&255)/255).toStringAsFixed(4);
      for(final l in shapes){
        final path=engine.shape(l,engine.bounds(l)),data=svgPathData(path);
        if(data.isEmpty)continue;
        final open=(l.shape=='Custom path'&&l.extra['pathClosed']==false)||l.flag('svgNoFill');
        final dash=l.flag('dashed')?' stroke-dasharray="${l.number('dashLength',24,2,200)} ${l.number('dashGap',12,2,200)}" stroke-dashoffset="${-l.number('dashOffset',0,0,400)}"':'';
        final sx=l.scale*l.number('stretchX',1,.25,3)*(l.flipX?-1:1),sy=l.scale*l.number('stretchY',1,.25,3)*(l.flipY?-1:1);
        svg.write('<path d="$data" transform="translate(${l.x} ${l.y}) rotate(${l.rotation}) scale($sx $sy) skewX(${l.number('skewX',0,-45,45)})" fill="${open?'none':hex(l.fill)}" fill-opacity="${alpha(l.fill)}" fill-rule="${path.fillType==PathFillType.evenOdd?'evenodd':'nonzero'}" stroke="${l.stroke>0?hex(l.strokeColor):'none'}" stroke-opacity="${alpha(l.strokeColor)}" stroke-width="${l.stroke}" stroke-linecap="${l.option('lineCap','Round').toLowerCase()=='square'?'square':l.option('lineCap','Round')=='Butt'?'butt':'round'}" stroke-linejoin="round" opacity="${l.opacity}"$dash/>');
      }
      svg.write('</svg>');
      await saveArtwork(Uint8List.fromList(utf8.encode(svg.toString())),'svg');
    }catch(e){notice('SVG export failed: $e');}
  }
  Future<void> editTextPath(Layer layer)async{
    if(layer.locked||busy||replacingProject)return;
    final project=p;
    final nodes=readNodes(layer.extra['textPathNodes']);
    final result=await settledDialog<VectorEditResult>(context:context,builder:(_)=>VectorPathDialog(initial:nodes.length>=2?nodes:defaultTextPath(),closed:false,allowClosed:false,title:'Text path'));
    if(result==null||!mounted||!identical(project,p)||!p.layers.contains(layer)||layer.locked||replacingProject)return;
    change((){layer.extra['textPathEnabled']=true;layer.extra['textPathNodes']=result.nodes;});
  }
  Future<void> pathEditor([Layer? layer])async{
    if(layer?.locked==true||busy)return;
    final project=p;
    final result=await settledDialog<VectorEditResult>(context:context,builder:(_)=>VectorPathDialog(initial:layer==null?const []:readNodes(layer.extra['nodes']),closed:layer?.extra['pathClosed']!=false));
    if(result==null||!mounted||!identical(project,p))return;
    if(layer!=null){
      if(!p.layers.contains(layer)||layer.locked)return;
      change((){layer.extra['nodes']=result.nodes;layer.extra['pathClosed']=result.closed;if(!result.closed&&layer.stroke<=0)layer.stroke=4;});
    }else{
      if(p.layers.length>=200){notice('Layer limit reached');return;}
      change((){
        final side=math.min(p.width,p.height)*.75;
        final l=Layer(uid(),'shape','Bezier path',p.width/2,p.height/2)..shape='Custom path'..w=side..h=side..fill=0xffb9f56a..strokeColor=0xffb9f56a..stroke=result.closed?0:4;
        l.extra['nodes']=result.nodes;l.extra['pathClosed']=result.closed;
        p.layers.add(l);selected..clear()..add(l.id);panel='Objects';openSections['Objects']='Vector path';inspectorVisible=true;propertyQuery='';
      });
    }
  }
  Future<void> maskEditor(Layer layer)async{
    final source=images[layer.asset];if(source==null||layer.locked||busy)return;
    final project=p;
    final previewLayer=Layer.fromJson(jsonDecode(jsonEncode(layer.toJson())) as Map<String,dynamic>)
      ..x=0..y=0..scale=1..rotation=0..tiltX=0..tiltY=0..flipX=false..flipY=false..opacity=1..blend=0..blur=0..shadow=0..stroke=0;
    previewLayer.extra.remove('maskStrokes');previewLayer.extra.remove('maskInvert');previewLayer.extra.remove('maskStrength');previewLayer.extra.remove('fillOpacity');previewLayer.extra.remove('outlines');previewLayer.extra.remove('perspectiveQuad');previewLayer.extra.remove('stretchX');previewLayer.extra.remove('stretchY');previewLayer.extra.remove('skewX');previewLayer.extra.remove('objectDepth');previewLayer.extra.remove('edgeLight');
    final result=await settledDialog<List<Map<String,dynamic>>>(context:context,builder:(_)=>ImageMaskDialog(
      aspect:layer.w/layer.h,initial:readMaskStrokes(layer.extra['maskStrokes']),inverted:layer.flag('maskInvert'),strength:layer.number('maskStrength',1,0,1),
      paintImage:(canvas,rect){
        canvas.save();canvas.translate(rect.center.dx,rect.center.dy);canvas.scale(rect.width/layer.w,rect.height/layer.h);
        StudioRenderer(project,{layer.asset:source},preview:true).layer(canvas,previewLayer);
        canvas.restore();
      }));
    if(result!=null&&mounted&&identical(project,p)&&p.layers.contains(layer)&&!layer.locked)change(()=>layer.extra['maskStrokes']=result);
  }
  Future<void> drawDialog()async{
    final result=await settledDialog<List<List<List<double>>>>(context:context,builder:(ctx)=>const DrawingDialog());
    if(result==null||result.isEmpty||!mounted)return;
    add('brush',width:p.width*.8,height:p.width*.8);update((l){l.name='Freehand drawing';l.stroke=12;l.extra['paths']=result;});
    setState(()=>panel='Style');
  }
  void deleteSelected()=>change((){p.layers.removeWhere((l)=>selected.contains(l.id)&&!l.locked);cleanSelection();});
  void alignToCanvas(AlignAnchor? anchor,{bool safe=false,SelectionAxis? axis}){
    final engine=renderer;
    final targets=<Layer,Rect>{};
    for(final l in p.layers.where((l)=>selected.contains(l.id)&&l.visible&&!l.locked)){
      final b=MatrixUtils.transformRect(engine.matrix(l),engine.bounds(l));
      if(b.isFinite&&!b.isEmpty)targets[l]=b;
    }
    if(targets.isEmpty)return;
    final union=targets.values.reduce((a,b)=>a.expandToInclude(b));
    final inset=safe?p.number('safeMargin',0,0,.45):0.0;
    final area=Rect.fromLTRB(p.width*inset,p.height*inset,p.width*(1-inset),p.height*(1-inset));
    final shift=axis?.translation(union,area)??anchor!.translation(union,area);
    if(shift==Offset.zero)return;
    change((){for(final layer in targets.keys){layer.x+=shift.dx;layer.y+=shift.dy;}});
  }
  void transformSelection(double scale,double degrees){
    final layers=p.layers.where((l)=>selected.contains(l.id)&&!l.locked).toList();
    if(layers.length<2)return;
    final center=Offset(layers.fold<double>(0,(s,l)=>s+l.x)/layers.length,layers.fold<double>(0,(s,l)=>s+l.y)/layers.length);
    final angle=rad(degrees),co=math.cos(angle),si=math.sin(angle);
    change((){for(final l in layers){final delta=Offset(l.x,l.y)-center;l.x=center.dx+scale*(delta.dx*co-delta.dy*si);l.y=center.dy+scale*(delta.dx*si+delta.dy*co);l.scale=(l.scale*scale).clamp(.05,10).toDouble();l.rotation=(l.rotation+degrees)%360;}});
  }
  void distribute(bool horizontal){
    final items=p.layers.where((l)=>selected.contains(l.id)&&!l.locked).toList()..sort((a,b)=>(horizontal?a.x:a.y).compareTo(horizontal?b.x:b.y));
    if(items.length<3){notice('Select three or more layers');return;}
    final first=horizontal?items.first.x:items.first.y,last=horizontal?items.last.x:items.last.y;
    change((){for(var i=1;i<items.length-1;i++){final pos=first+(last-first)*i/(items.length-1);if(horizontal){items[i].x=pos;}else{items[i].y=pos;}}});
  }
  Future<void> reorderDialog()async{
    final items=p.layers.reversed.toList();
    final result=await settledDialog<bool>(context:context,builder:(ctx)=>StatefulBuilder(builder:(ctx,local)=>AlertDialog(
      scrollable:true,insetPadding:const EdgeInsets.symmetric(horizontal:16,vertical:12),
      title:const Text('Reorder layers'),
      content:SizedBox(width:300,height:math.min(320.0,MediaQuery.sizeOf(ctx).height*.44),
        child:ReorderableListView(
          buildDefaultDragHandles:false,
          onReorder:(old,next)=>local((){if(next>old)next--;final l=items.removeAt(old);items.insert(next,l);}),
          children:[for(var i=0;i<items.length;i++)ListTile(
            key:ValueKey(items[i].id),title:Text(items[i].name,maxLines:1,overflow:TextOverflow.ellipsis),
            leading:ReorderableDragStartListener(index:i,child:const Tooltip(
              message:'Drag to reorder',child:SizedBox(width:48,height:48,child:Icon(Icons.drag_handle)))),
          )],
        ),
      ),
      actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Cancel')),
        FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('Apply'))],
    )));
    if(result==true&&mounted)change(()=>p.layers=items.reversed.toList());
  }
  Future<void> mergeSelected()async{
    final chosen=p.layers.where((l)=>selected.contains(l.id)&&!l.locked&&l.visible).toList();
    if(chosen.length<2){notice('Select at least two visible unlocked layers');return;}
    if(p.width*p.height>20000000){notice('Canvas too large to rasterize');return;}
    final indexes=chosen.map((l)=>p.layers.indexOf(l)).toList();
    if(indexes.last-indexes.first+1!=indexes.length){notice('Select adjacent layers to preserve stack order');return;}
    final scratch=Project()..width=p.width..height=p.height..transparent=true..layers=chosen;
    setState(()=>busy=true);ui.Image? output;
    final exportCache=<String,ui.Image>{};scratch.assets.addAll(p.assets);
    try{await prepareExportImages(scratch,exportCache,p.width,p.height);if(!mounted)return;output=await StudioRenderer(scratch,exportCache).renderImage(p.width,p.height,true);final data=await output.toByteData(format:ui.ImageByteFormat.png);if(data==null)throw StateError('No image');
      final id=uid(),bytes=data.buffer.asUint8List(data.offsetInBytes,data.lengthInBytes);final previewImage=await decodeStudioImage(bytes,maxEdge:1536,maxPixels:2359296);final encoded=await compute(base64Encode,bytes);if(!mounted){previewImage.dispose();return;}p.assets[id]=encoded;images[id]=previewImage;
      if(mounted)change((){final index=indexes.first;p.layers.removeWhere(chosen.contains);final l=Layer(uid(),'image','Merged layers',p.width/2,p.height/2)..asset=id..w=p.width.toDouble()..h=p.height.toDouble();p.layers.insert(index,l);selected..clear()..add(l.id);});
    }catch(e){notice('Rasterize failed: $e');}finally{output?.dispose();for(final image in exportCache.values){image.dispose();}if(mounted)setState(()=>busy=false);}
  }
  Future<void> backgroundImage()async{
    final before=p.layers.map((l)=>l.id).toSet();await importImage();
    final l=p.layers.where((l)=>!before.contains(l.id)&&l.type=='image').firstOrNull;
    if(l==null||!mounted)return;
    change((){l.x=p.width/2;l.y=p.height/2;l.w=p.width.toDouble();l.h=p.height.toDouble();l.locked=true;l.name='Image backdrop';p.layers.remove(l);p.layers.insert(0,l);});
    setState(()=>panel='Canvas');
  }
  List<Map<String,dynamic>> get savedStyles=>p.extra['styles'] is List?(p.extra['styles'] as List).whereType<Map>().map((e)=>Map<String,dynamic>.from(e)).toList():[];
  Future<void> saveStyle()async{
    final l=active;if(l==null)return;await nameDialog(l.name,(name){final styles=savedStyles;if(styles.length>=40){notice('Style limit reached');return;}styles.add({'name':name,'layer':l.toJson()});change(()=>p.extra['styles']=styles);});
  }
  void applyStyle(Map<String,dynamic> s){
    final l=active;if(l==null||l.locked)return;
    try{final src=Layer.fromJson(Map<String,dynamic>.from(s['layer'] as Map));final target=src.toJson();for(final k in ['id','type','name','text','x','y','w','h','group','asset','visible','locked','rotation','scale','flipX','flipY']){target[k]=l.toJson()[k];}
      final result=Layer.fromJson(target);change(()=>p.layers[p.layers.indexOf(l)]=result);
    }catch(e){notice('Invalid style');}
  }
  void addEffect(String key){
    update((l){final list=l.effects(key);if(list.length>=12)return;list.add(key=='outlines'?{'color':0xff000000,'width':12.0}:{'color':0x99000000,'blur':20.0,'x':10.0,'y':10.0});l.extra[key]=list;});
  }
  void setEffect(String key,int i,String prop,dynamic value){update((l){final list=l.effects(key);if(i>=list.length)return;list[i][prop]=value;l.extra[key]=list;});}
  List<Widget> effectRows(Layer l,String key){
    final list=l.effects(key);
    return [for(var i=0;i<list.length;i++)...[
      Row(children:[Expanded(child:Text('${key=='outlines'?'Outline':'Shadow'} ${i+1}')),IconButton(tooltip:'Remove effect',onPressed:()=>update((e){final items=e.effects(key)..removeAt(i);e.extra[key]=items;}),icon:const Icon(Icons.delete_outline,size:18))]),
      colorButton('Color',list[i]['color'] is int?list[i]['color'] as int:0xff000000,(v)=>setEffect(key,i,'color',v)),
      for(final k in key=='outlines'?[('width',1.0,100.0)]:[('blur',0.0,100.0),('x',-150.0,150.0),('y',-150.0,150.0)])
        range(k.$1,(list[i][k.$1] is num?(list[i][k.$1] as num).toDouble():10.0),k.$2,k.$3,(e,v){final items=e.effects(key);items[i][k.$1]=v;e.extra[key]=items;})
    ]];
  }
  Future<void> gradientDialog(Layer l)async{
    final raw=l.extra['gradientColors'];final colors=raw is List&&raw.whereType<int>().length>=2?raw.whereType<int>().take(24).toList():[l.fill,l.fill2];
    final old=l.extra['gradientStops'];
    final stops=old is List&&old.length==colors.length&&old.every((x)=>x is num)?old.map((x)=>(x as num).toDouble().clamp(0,1).toDouble()).toList():List.generate(colors.length,(i)=>i/(colors.length-1));
    final ok=await settledDialog<bool>(context:context,builder:(ctx)=>StatefulBuilder(builder:(ctx,local)=>AlertDialog(title:const Text('Gradient stops'),content:SizedBox(width:300,child:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:[
      for(var i=0;i<colors.length;i++)...[
        Row(children:[Expanded(child:colorButton('Stop ${i+1}',colors[i],(v)=>local(()=>colors[i]=v))),if(colors.length>2)IconButton(onPressed:()=>local((){colors.removeAt(i);stops.removeAt(i);}),icon:const Icon(Icons.remove_circle_outline))]),
        Slider(value:stops[i],min:0,max:1,onChanged:(v)=>local(()=>stops[i]=v))
      ],
      if(colors.length<24)button('Add stop',Icons.add,()=>local((){colors.add(0xffffffff);stops.add(.5);}))
    ]))),actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Cancel')),FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('Apply'))])));
    if(ok==true&&mounted){final order=List.generate(colors.length,(i)=>i)..sort((a,b)=>stops[a].compareTo(stops[b]));update((e){e.gradient=true;e.extra['gradientColors']=order.map((i)=>colors[i]).toList();e.extra['gradientStops']=order.map((i)=>stops[i]).toList();});}
  }
  Widget finishPanel()=>PropertyGrid(children:[
    card('Master color grading',()=>[for(final k in [('Brightness','brightness',100.0,0.0,200.0),('Contrast','contrast',100.0,0.0,200.0),('Saturation','saturation',100.0,0.0,200.0),('Hue','hue',0.0,-180.0,180.0),('Warmth','warmth',0.0,-100.0,100.0)])projectRange(k.$1,k.$2,k.$3,k.$4,k.$5),
      row([button('B&W',Icons.filter_b_and_w,()=>change(()=>p.extra['saturation']=0)),button('Vintage',Icons.filter_vintage,()=>change((){p.extra['warmth']=35;p.extra['saturation']=75;p.extra['contrast']=90;})),button('Reset grading',Icons.restart_alt,()=>change(()=>['brightness','contrast','saturation','hue','warmth'].forEach(p.extra.remove)))])]),
    card('Vignette',()=>[projectRange('Intensity','vignette',0,0,1),projectRange('Midpoint','vignetteMid',.55,0,.95),colorButton('Color',p.color('vignetteColor',0xff000000),(v)=>change(()=>p.extra['vignetteColor']=v))]),
    card('Film grain',()=>[projectRange('Amount','grain',0,0,1),projectRange('Grain size (px)','grainSize',2,1,20,integer:true),toggle('Color grain',p.flag('colorGrain'),(v)=>change(()=>p.extra['colorGrain']=v)),const Text('Raise Amount to see the effect. Zoom in to judge fine grain.',style:TextStyle(fontSize:12))]),
    card('Color wash',()=>[projectRange('Strength','colorWash',0,0,1),colorButton('Wash color',p.color('washColor',0xff7a5cff),(v)=>change(()=>p.extra['washColor']=v))]),
    card('Scanlines',()=>[projectRange('Opacity','scanlines',0,0,1),projectRange('Spacing','scanSpacing',10,2,100)]),
    card('Halftone dots',()=>[projectRange('Opacity','halftone',0,0,1),projectRange('Spacing','dotSpacing',24,6,100),projectRange('Dot size','dotSize',.35,.05,.95),colorButton('Dot color',p.color('dotColor',0xff000000),(v)=>change(()=>p.extra['dotColor']=v))]),
    card('Optical bloom',()=>[projectRange('Intensity','bloomAmount',0,0,1),projectRange('Radius','bloomRadius',20,1,80),projectRange('Highlight threshold','bloomThreshold',.65,0,.95),const Text('Soft glow from bright areas of your artwork. Higher thresholds preserve dark details.')]),
    card('RGB split',()=>[projectRange('Separation','rgbDistance',0,0,60),projectRange('Direction','rgbAngle',0,0,360),projectRange('Strength','rgbStrength',1,0,1),const Text('Red and blue channels shift around green. Applied to opaque artwork; disabled in transparent exports to protect alpha.')]),
    card('Duotone',()=>[projectRange('Strength','duotoneAmount',0,0,1),colorButton('Shadow color',p.color('duotoneDark',0xff17223b),(v)=>change(()=>p.extra['duotoneDark']=v)),colorButton('Highlight color',p.color('duotoneLight',0xffffbf69),(v)=>change(()=>p.extra['duotoneLight']=v))]),
    card('Light leak',()=>[projectRange('Amount','lightLeak',0,0,1),projectRange('Horizontal center','leakX',.8,0,1),projectRange('Vertical center','leakY',.2,0,1),projectRange('Radius','leakRadius',.7,.1,2),colorButton('Light color',p.color('leakColor',0xffff8b45),(v)=>change(()=>p.extra['leakColor']=v))])
  ]);
  Future<void> openMotifStudio() async {
    final source = active, project = p;
    if (source == null || source.locked || !source.visible || busy || replacingProject) return;
    final free = 200 - p.layers.length;
    if (free <= 0) { notice('Layer limit reached'); return; }
    final result = await settledDialog<MotifSpec>(context:context,builder:(_)=>MotifDialog(
      available:free,canvasSize:Size(project.width.toDouble(),project.height.toDouble()),
      allowPalette:['text','shape','sticker'].contains(source.type) && !source.gradient && source.option('texture','').isEmpty,
    ));
    if(result==null||!mounted||!identical(p,project)||!p.layers.contains(source)||source.locked||busy||replacingProject)return;
    if(p.layers.length+result.count>200){notice('Layer limit reached');return;}
    final anchor = result.anchor==MotifAnchor.layer?Offset(source.x,source.y):Offset(p.width/2,p.height/2);
    change((){
      final copies = makeMotifCopies(source,result,anchor,uid);
      final at = p.layers.indexOf(source) + (result.behind ? 0 : 1);
      p.layers.insertAll(at,copies);
      selected..clear()..addAll(copies.map((e)=>e.id));
      panel='Layers'; inspectorVisible=true;
    });
    notice('${result.count} editable motif copies added');
  }

  Future<void> openTypeComposer() async {
    final source=active,project=p;
    if(source==null||source.type!='text'||source.locked||busy||replacingProject)return;
    if(p.layers.length>198){notice('Free up at least two layer slots');return;}
    final spec=await settledDialog<TypeComposition>(context:context,builder:(_)=>
      TypeComposerDialog(document:project,source:source,images:images));
    if(spec==null||!mounted||!identical(p,project)||!p.layers.contains(source)||source.locked||busy||replacingProject)return;
    try{
      final layers=composeType(project,source,spec,uid);
      change((){
        p.layers.insertAll(p.layers.indexOf(source)+1,layers);
        if(spec.hideSource)source.visible=false;
        selected..clear()..addAll(layers.map((l)=>l.id));
        panel='Layers';inspectorVisible=true;
      });
      notice('${layers.length} editable text layers added · Undo available');
    } on FormatException catch(e){notice(e.message);}
  }

  Future<void> openBatchText() async {
    final project=p;
    final eligible = p.layers.where((e)=>e.type=='text'&&!e.locked).toList();
    if (eligible.isEmpty){notice('Add an unlocked text layer first');return;}
    final selection = Set<String>.of(selected);
    final first = eligible.where((item)=>selection.contains(item.id)).firstOrNull;
    final result = await settledDialog<TextBatchSpec>(context:context,builder:(_)=>BatchTextDialog(
      canUseSelection:first!=null,sample:(first??eligible.first).text,
    ));
    if(result==null||!mounted||!identical(p,project)||replacingProject||busy)return;
    final targets=p.layers.where((l)=>l.type=='text'&&!l.locked&&(!result.selectedOnly||selection.contains(l.id))).toList();
    final updates=<Layer,String>{};
    for (var i=0;i<targets.length;i++){
      final next=batchText(targets[i].text,result,i);
      if(next!=targets[i].text)updates[targets[i]]=next;
    }
    if(updates.isEmpty){notice('No text changed');return;}
    change((){
      for(final entry in updates.entries){
        entry.key.text=entry.value;
        entry.key.extra.remove('richRuns');
        entry.key.extra.remove('richSource');
      }
    });
    notice('Updated ${updates.length} text layers · Undo available');
  }

  void resetTone(Layer l){
    if(l.locked||l.asset!=l.option('toneOutput',''))return;
    final source=l.option('toneSource','');
    if(!p.assets.containsKey(source)||!images.containsKey(source)){notice('Tone source unavailable');return;}
    change((){l.asset=source;for(final k in ['toneSource','toneOutput','toneRecipe'])l.extra.remove(k);});
  }
  Future<void> openToneStudio(Layer layer)async{
    if(layer.locked||busy||replacingProject)return;
    final project=p,oldAsset=layer.asset;
    final editable=oldAsset==layer.option('toneOutput','')&&p.assets.containsKey(layer.option('toneSource',''));
    final sourceId=editable?layer.option('toneSource',''):oldAsset;
    final encodedSource=p.assets[sourceId];if(encodedSource==null){notice('Photo unavailable');return;}
    try{
      final source=await compute(base64Decode,encodedSource);
      if(!mounted||!identical(project,p)||!p.layers.contains(layer)||layer.asset!=oldAsset||layer.locked||busy||replacingProject)return;
      final result=await settledDialog<ToneRecipe>(context:context,builder:(_)=>ToneStudioDialog(source:source,initial:editable?ToneRecipe.fromJson(layer.extra['toneRecipe']):const ToneRecipe()));
      if(result==null||!mounted||!identical(project,p)||!p.layers.contains(layer)||layer.asset!=oldAsset||layer.locked||busy||replacingProject)return;
      setState(()=>busy=true);
      ui.Image? decoded;
      try{
        final rendered=await compute(renderTone,ToneJob(source,result));
        decoded=await decodeStudioImage(rendered.bytes,maxEdge:1536,maxPixels:2359296);
        final encoded=await compute(base64Encode,rendered.bytes);
        if(!mounted||!identical(project,p)||!p.layers.contains(layer)||layer.asset!=oldAsset||layer.locked)return;
        final id=uid();images[id]=decoded;decoded=null;
        change((){p.assets[id]=encoded;layer.extra.putIfAbsent('originalAsset',()=>sourceId);layer.extra['toneSource']=sourceId;layer.extra['toneOutput']=id;layer.extra['toneRecipe']=result.toJson();layer.asset=id;});
        notice('Tone recipe saved');
      }finally{decoded?.dispose();if(mounted)setState(()=>busy=false);}
    }catch(e){notice('Tone studio: $e');}
  }
  Future<void> openPixelPhoto(Layer layer) async {
    if(layer.locked||busy||replacingProject)return;
    final project=p,source=p.assets[layer.asset],oldAsset=layer.asset;
    if(source==null){notice('Image unavailable');return;}
    Uint8List initial;
    try {initial=await compute(base64Decode,source);}
    catch(_){notice('Image could not be decoded');return;}
    if(!mounted||!identical(p,project)||!p.layers.contains(layer)||layer.asset!=oldAsset||layer.locked||busy)return;
    final output=await settledDialog<Uint8List>(context:context,builder:(_)=>PixelPhotoDialog(source:initial));
    if(output==null||!mounted||!identical(p,project)||!p.layers.contains(layer)||layer.asset!=oldAsset||layer.locked||busy)return;
    setState(()=>busy=true);
    ui.Image? decoded;
    try{
      decoded=await decodeStudioImage(output,maxEdge:1536,maxPixels:2359296);
      final encoded=await compute(base64Encode,output);
      if(!mounted||!identical(p,project)||!p.layers.contains(layer)||layer.asset!=oldAsset||layer.locked)return;
      final id=uid();
      images[id]=decoded;decoded=null;
      change((){
        p.assets[id]=encoded;layer.extra.putIfAbsent('originalAsset',()=>oldAsset);layer.asset=id;
      });
      notice('Photo Lab applied · original kept');
    }catch(e){notice('Photo Lab could not apply: $e');}
    finally{decoded?.dispose();if(mounted)setState(()=>busy=false);}
  }

  Future<void> enhancePhoto(Layer layer,String operation)async{
    if(busy||layer.locked)return;
    final project=p,source=p.assets[layer.asset];
    if(source==null){notice('Image unavailable');return;}
    setState(()=>busy=true);ui.Image? processed;
    try{
      final result=await compute(processPhoto,PhotoRequest(source,operation,operation=='pixelate'?layer.number('pixelAmount',12,2,80):operation=='posterize'?layer.number('posterizeLevels',5,2,16):layer.number('sharpenAmount',.45,0,1)));
      processed=await decodeStudioImage(result,maxEdge:1536,maxPixels:2359296);
      final encoded=await compute(base64Encode,result);
      if(!mounted||!identical(project,p)||!p.layers.contains(layer)||layer.locked)return;
      final id=uid();images[id]=processed!;processed=null;p.assets[id]=encoded;
      change((){layer.extra.putIfAbsent('originalAsset',()=>layer.asset);layer.asset=id;});
      notice(switch(operation){'levels'=>'Auto levels applied','pixelate'=>'Pixelation applied','posterize'=>'Posterization applied',_=>'Sharpening applied'});
    }catch(e){notice('Photo enhancement failed: $e');}finally{processed?.dispose();if(mounted)setState(()=>busy=false);}
  }
  Future<void> chooseTexture(Layer layer)async{
    final project=p;
    try{
      final picked=await FilePicker.platform.pickFiles(type:FileType.image,withData:true);
      if(picked==null||!mounted||!identical(project,p)||!p.layers.contains(layer)||layer.locked)return;
      final f=picked.files.single,bytes=f.bytes??await File(f.path!).readAsBytes();
      if(bytes.length>20*1024*1024){notice('Texture limit is 20 MB');return;}
      final image=await decodeStudioImage(bytes,maxEdge:1536,maxPixels:2359296);
      final encoded=await compute(base64Encode,bytes);
      if(!mounted||!identical(project,p)||!p.layers.contains(layer)){image.dispose();return;}
      final id=uid();images[id]=image;p.assets[id]=encoded;
      change(()=>layer.extra['texture']=id);
    }catch(e){notice('Texture import failed: $e');}
  }
  Future<void> cutoutDialog(Layer layer)async{
    if(layer.locked||busy)return;
    final project=p,source=p.assets[layer.asset];
    if(source==null){notice('Image not available');return;}
    var color=0xffffffff;double tolerance=40,feather=18;bool borderOnly=true,auto=true;
    final ok=await settledDialog<bool>(context:context,builder:(ctx)=>StatefulBuilder(builder:(ctx,local)=>AlertDialog(title:const Text('Background color removal'),content:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:[
      const Text('Remove a solid or near-solid background. Auto samples the image corners. This is not AI segmentation.'),
      SwitchListTile(title:const Text('Auto sample corners'),value:auto,onChanged:(v)=>local(()=>auto=v)),
      if(!auto)colorButton('Key color',color,(v)=>local(()=>color=v)),
      Text('Tolerance: ${tolerance.round()}'),Slider(min:0,max:180,value:tolerance,onChanged:(v)=>local(()=>tolerance=v)),
      Text('Feather: ${feather.round()}'),Slider(min:0,max:100,value:feather,onChanged:(v)=>local(()=>feather=v)),
      SwitchListTile(title:const Text('Only edge-connected areas'),value:borderOnly,onChanged:(v)=>local(()=>borderOnly=v)),
    ])),actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Cancel')),FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('Apply'))])));
    if(ok!=true||!mounted||!identical(project,p)||!p.layers.contains(layer))return;
    setState(()=>busy=true);
    ui.Image? processed;
    try{
      final bytes=await compute(removeBackgroundColor,CutoutRequest(source,color,tolerance,feather,borderOnly,auto));
      processed=await decodeStudioImage(bytes,maxEdge:1536,maxPixels:2359296);
      final encoded=await compute(base64Encode,bytes);
      if(!mounted||!identical(project,p)||!p.layers.contains(layer))return;
      final id=uid();images[id]=processed!;processed=null;p.assets[id]=encoded;
      change((){layer.extra.putIfAbsent('originalAsset',()=>layer.asset);layer.asset=id;});
      notice('Background removed. Original retained.');
    }catch(e){notice('Cutout failed: $e');}finally{processed?.dispose();if(mounted)setState(()=>busy=false);}
  }
  Future<void> optimizeProjectStorage()async{
    if(busy||replacingProject||libraryWorking)return;
    final project=p,keep=retainedImageIds(project);
    final unused=project.assets.keys.where((id)=>!keep.contains(id)).toList();
    if(unused.isEmpty){notice('No unused images to remove');return;}
    final ok=await settledDialog<bool>(context:context,builder:(ctx)=>AlertDialog(
      title:const Text('Optimize project storage?'),
      content:Text('Remove ${unused.length} unused image assets and clear undo/redo history. Current layers, original photos and saved project versions are preserved.'),
      actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Cancel')),FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('Optimize'))],
    ));
    if(ok!=true||!mounted||!identical(project,p)||replacingProject)return;
    final retained=retainedImageIds(project),discarded=<ui.Image>[];
    setState((){
      for(final id in project.assets.keys.where((id)=>!retained.contains(id)).toList()){
        project.assets.remove(id);final image=images.remove(id);if(image!=null)discarded.add(image);
      }
      history.clear();
    });
    redraw();WidgetsBinding.instance.addPostFrameCallback((_){for(final image in discarded){image.dispose();}});
    if(await persist())notice('Project storage optimized');
  }
  Future<void> recoverAutosave()async{
    try{final f=await storage(),backup=File('${f.path}.recovery');if(!await backup.exists()){notice('No recovery snapshot');return;}final next=Project.decode(await backup.readAsString());await replaceProject(next);if(!mounted)return;if(await persist())notice('Recovered previous autosave');}catch(e){notice('Recovery failed: $e');}
  }
  Future<Directory> projectDir()async{final dir=Directory('${(await getApplicationDocumentsDirectory()).path}/projects');await dir.create(recursive:true);return dir;}
  void refreshLibrary(){
    if(!mounted)return;
    final pending=versions();
    setState((){savedVersions=pending;});
  }
  Future<bool> checkpoint()async{
    if(libraryWorking||busy||replacingProject)return false;
    setState(()=>libraryWorking=true);
    try{
      final snapshot=Project()..restore(p.snapshot());snapshot.assets.addAll(p.assets);snapshot.fonts.addAll(p.fonts);
      final document={...snapshot.document(),'version':1,'assets':snapshot.assets,'fonts':snapshot.fonts},name=snapshot.name;
      Uint8List? thumbnail;
      try{final scale=256/math.max(snapshot.width,snapshot.height);final image=await StudioRenderer(snapshot,images,preview:true).renderImage(math.max(1,(snapshot.width*scale).round()),math.max(1,(snapshot.height*scale).round()),snapshot.transparent);try{final data=await image.toByteData(format:ui.ImageByteFormat.png);if(data!=null)thumbnail=data.buffer.asUint8List(data.offsetInBytes,data.lengthInBytes);}finally{image.dispose();}}catch(_){}
      final raw=await compute<Map<String,dynamic>,String>(jsonEncode,document);
      final dir=await projectDir(),bytes=await compute(encodeProjectArchive,raw);
      await ProjectLibrary(dir).save(bytes,name,thumbnail:thumbnail);
      notice('Project version saved');refreshLibrary();return true;
    }catch(e){notice('Version save failed: $e');return false;}
    finally{if(mounted)setState(()=>libraryWorking=false);}
  }
  Future<List<LibraryEntry>> versions()async=>ProjectLibrary(await projectDir()).entries();
  Future<void> manageVersion(LibraryEntry entry,String action)async{
    if(libraryWorking||busy)return;
    final store=ProjectLibrary(await projectDir());
    if(!mounted)return;
    String? input;
    if(action=='Rename'||action=='Category'){
      final c=TextEditingController(text:action=='Rename'?entry.name:entry.category);
      input=await settledDialog<String>(context:context,builder:(ctx)=>AlertDialog(title:Text(action=='Rename'?'Rename saved design':'Set category'),content:TextField(controller:c,maxLength:80,autofocus:true,decoration:InputDecoration(hintText:action=='Rename'?'Design name':'Example: Thumbnails')),actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('Cancel')),FilledButton(onPressed:()=>Navigator.pop(ctx,c.text.trim()),child:const Text('Save'))]));
      c.dispose();if(input==null||!mounted)return;if(action=='Rename'&&input.isEmpty)return;
    }
    if(action=='Delete'){
      final ok=await settledDialog<bool>(context:context,builder:(ctx)=>AlertDialog(title:const Text('Delete saved version?'),content:Text('Remove “${entry.name}” from the local library? The open canvas is not affected.'),actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Cancel')),FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('Delete'))]));
      if(ok!=true||!mounted)return;
    }
    setState(()=>libraryWorking=true);
    try{
      switch(action){
        case 'Rename':await store.update(entry,name:input);break;
        case 'Category':await store.update(entry,category:input);break;
        case 'Favorite':await store.update(entry,favorite:!entry.favorite);break;
        case 'Duplicate':await store.duplicate(entry);break;
        case 'Share':await Share.shareXFiles([XFile(entry.file.path)]);break;
        case 'Delete':await store.delete(entry);break;
      }
      refreshLibrary();
    }catch(e){notice('Library action failed: $e');}finally{if(mounted)setState(()=>libraryWorking=false);}
  }
  Future<void> openVersion(LibraryEntry entry)async{
    if(libraryWorking||busy)return;
    final ok=await settledDialog<bool>(context:context,builder:(ctx)=>AlertDialog(title:Text('Open ${entry.name}?'),content:const Text('Opening this version replaces the current canvas. Save a version first if you want to keep your current work.'),actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Cancel')),FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('Open'))]));
    if(ok!=true||!mounted)return;
    setState(()=>libraryWorking=true);
    try{
      final bytes=await entry.file.readAsBytes();
      if(bytes.length>100*1024*1024)throw const FormatException('Project too large');
      final raw=await compute(decodeProjectArchive,bytes);
      final next=Project.decode(raw)..name=entry.name;
      await replaceProject(next);if(!mounted)return;scheduleSave();notice('Project version opened');
    }catch(e){notice('Open failed: $e');}finally{if(mounted)setState(()=>libraryWorking=false);}
  }
  bool canFitText(Layer l)=>l.type=='text'&&l.text.trim().isNotEmpty&&!wantsTextFrame(l)&&!l.flag('textPathEnabled')&&!wantsTextWarp(l)&&l.curve.abs()<1&&l.option('curveMode','Arc')!='Circle';
  bool canSuggestContrast(Layer l)=>canFitText(l)&&!l.gradient&&!hasMaterial(l)&&l.option('texture','').isEmpty&&!hasFillPattern(l)&&!l.flag('badge')&&richRuns(l).every((r)=>r['color']==null)&&l.blend==0&&l.opacity==1&&l.number('fillOpacity',1)==1;
  void fitTextToFrame(Layer l){
    if(l.locked||!canFitText(l)||busy||replacingProject)return;
    final scratch=Layer.fromJson(jsonDecode(jsonEncode(l.toJson())) as Map<String,dynamic>);
    scratch.extra['box']='Wrap';
    final width=math.max(1.0,l.w),height=l.number('fitHeight',240,24,8192),maxSize=l.number('fitMaxSize',600,8,600);
    final engine=StudioRenderer(p,images);
    final result=largestFittingSize(maxSize,(size){
      scratch.size=size;final painter=engine.textPainter(scratch,scratch.text);
      final fits=painter.height<=height&&painter.computeLineMetrics().every((line)=>line.width<=width+.01);
      painter.dispose();return fits;
    });
    if(result==null){notice('Text cannot fit at the minimum 8 px size');return;}
    change((){l.size=result;l.extra['box']='Wrap';});
    notice('Fitted text to ${result.toStringAsFixed(1)} px');
  }
  Future<void> suggestTextContrast(Layer l)async{
    if(l.locked||!canSuggestContrast(l)||busy||replacingProject||libraryWorking)return;
    final project=p,index=p.layers.indexOf(l);if(index<0)return;
    setState(()=>busy=true);ui.Image? capture;
    try{
      final snapshot=Project()..restore(project.snapshot());
      snapshot.layers=snapshot.layers.take(index).toList();
      final scale=math.min(1.0,384/math.max(snapshot.width,snapshot.height)),w=math.max(1,(snapshot.width*scale).round()),h=math.max(1,(snapshot.height*scale).round());
      capture=await StudioRenderer(snapshot,images,preview:true).renderImage(w,h,snapshot.transparent);
      final data=await capture.toByteData(format:ui.ImageByteFormat.rawStraightRgba);if(data==null)throw StateError('Unable to sample lower artwork');
      final engine=StudioRenderer(project,images),bounds=engine.bounds(l),matrix=engine.matrix(l),samples=<int>[];
      final pixels=data.buffer.asUint8List(data.offsetInBytes,data.lengthInBytes);
      for(var y=0;y<9;y++){for(var x=0;x<9;x++){
        final pos=MatrixUtils.transformPoint(matrix,Offset(bounds.left+bounds.width*(x+.5)/9,bounds.top+bounds.height*(y+.5)/9));
        if(!pos.dx.isFinite||!pos.dy.isFinite||pos.dx<0||pos.dy<0||pos.dx>=p.width||pos.dy>=p.height)continue;
        final px=(pos.dx/p.width*w).floor(),py=(pos.dy/p.height*h).floor();
        samples.add(sampleColor(pixels,w,h,px,py,0));
      }}
      if(samples.isEmpty){notice('Text is outside the artwork');return;}
      final result=contrastSuggestion(samples);
      if(!mounted||!identical(p,project)||!p.layers.contains(l)||l.locked)return;
      final accepted=await settledDialog<bool>(context:context,builder:(ctx)=>AlertDialog(scrollable:true,title:const Text('Suggested text contrast'),content:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
        Container(height:64,alignment:Alignment.center,decoration:BoxDecoration(color:Color(result.color),border:Border.all(color:Theme.of(ctx).colorScheme.outline),borderRadius:BorderRadius.circular(8)),child:Text(result.color==0xff000000?'Black':'White',style:TextStyle(color:result.color==0xff000000?Colors.white:Colors.black,fontWeight:FontWeight.bold))),
        const SizedBox(height:8),Text('Estimated lower-background contrast: ${result.score.toStringAsFixed(2)}:1 (10th percentile).'),
        const Text('Transparent areas are evaluated on white. Upper layers, final text effects and background variation may change readability. This is a suggestion, not an accessibility certification.',style:TextStyle(fontSize:12)),
      ]),actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Cancel')),FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('Apply fill'))]));
      if(accepted==true&&mounted&&identical(project,p)&&p.layers.contains(l)&&!l.locked){change(()=>l.fill=result.color);notice('Suggested text fill applied');}
    }catch(e){if(mounted)notice('Contrast: $e');}
    finally{capture?.dispose();if(mounted)setState(()=>busy=false);}
  }
  Future<void> openColorLab({bool photo=false})async{
    if(busy||replacingProject||libraryWorking)return;
    final project=p,layer=active;
    final source=photo&&layer?.type=='image'?images[layer!.asset]:null;
    if(photo&&source==null){notice('Select a photo layer first');return;}
    setState(()=>busy=true);
    ui.Image? sample;
    try{
      final sw=source?.width??p.width,sh=source?.height??p.height,scale=math.min(1.0,384/math.max(sw,sh));
      final w=math.max(1,(sw*scale).round()),h=math.max(1,(sh*scale).round());
      if(source!=null){
        final recorder=ui.PictureRecorder(),canvas=Canvas(recorder);
        canvas.drawImageRect(source,Rect.fromLTWH(0,0,sw.toDouble(),sh.toDouble()),Rect.fromLTWH(0,0,w.toDouble(),h.toDouble()),Paint()..filterQuality=FilterQuality.medium);
        final picture=recorder.endRecording();try{sample=await picture.toImage(w,h);}finally{picture.dispose();}
      }else{
        final snapshot=Project()..restore(project.snapshot());
        sample=await StudioRenderer(snapshot,images,preview:true).renderImage(w,h,snapshot.transparent);
      }
      final captured=sample!;
      final data=await captured.toByteData(format:ui.ImageByteFormat.rawStraightRgba);
      if(data==null)throw StateError('Unable to sample artwork');
      final pixels=data.buffer.asUint8List(data.offsetInBytes,data.lengthInBytes);
      final palette=await compute(extractPalette,pixels);
      if(!mounted||!identical(p,project)||replacingProject)return;
      final result=await settledDialog<ColorLabResult>(context:context,builder:(_)=>ColorLabDialog(image:captured,pixels:pixels,palette:palette,canApply:layer!=null&&!layer.locked,title:photo?'Photo color lab':'Artwork color lab'));
      if(result==null||!mounted||!identical(p,project)||replacingProject)return;
      if(result.applyToLayer&&layer!=null&&p.layers.contains(layer)&&!layer.locked){
        change(()=>layer.fill=result.colors.first);notice('Sampled fill applied');
      }else{
        change(()=>p.extra['palette']=<int>{...brandColors,...result.colors}.take(40).toList());
        notice('Colors added to brand palette');
      }
    }catch(e){if(mounted)notice('Color lab: $e');}
    finally{sample?.dispose();if(mounted)setState(()=>busy=false);}
  }
  Future<void> openColorReplacement()async{
    if(busy||replacingProject||libraryWorking)return;
    final project=p;
    final colors=editableColorCounts(p);
    if(colors.isEmpty){notice('No editable design colors');return;}
    final result=await settledDialog<ColorSwapResult>(context:context,builder:(_)=>ColorSwapDialog(colors:colors));
    if(result==null||!mounted||!identical(p,project)||replacingProject)return;
    int count=0;
    change(()=>count=replaceEditableColors(project,result.from,result.to));
    notice('Replaced $count stored color values');
  }
  Future<void> openColorHarmony()async{
    final project=p;
    final result=await settledDialog<List<int>>(context:context,builder:(_)=>HarmonyDialog(initial:Color(active?.fill??p.bg)));
    if(result==null||!mounted||!identical(p,project)||replacingProject)return;
    change(()=>p.extra['palette']=<int>{...brandColors,...result}.take(40).toList());
    notice('Harmony colors added to brand palette');
  }
  List<int> get brandColors=>p.extra['palette'] is List?(p.extra['palette'] as List).whereType<int>().take(40).toList():[0xffb9f56a,0xff101215,0xffffffff];
  Future<void> applyStarter(StarterDesign template)async{
    if(!await confirmNewCanvas('Use ${template.name}?'))return;
    final next=Project()..name=template.name..width=template.width..height=template.height..bg=template.bg;
    final w=template.width.toDouble(),h=template.height.toDouble();
    final graphic=Layer(uid(),'shape','Accent shape',w*.77,h*.34)..w=w*.56..h=w*.56..shape=template.shape..fill=template.accent..opacity=.24..rotation=15;
    final heading=Layer(uid(),'text','Headline',w*.50,h*.45)..text=template.headline..w=w*.84..size=w*.102..weight=8..fill=0xfff7f8f8..leading=.98;
    final subtitle=Layer(uid(),'text','Subtitle',w*.50,h*.71)..text=template.subtitle..w=w*.85..size=w*.027..weight=5..fill=template.accent..spacing=2;
    final line=Layer(uid(),'shape','Accent line',w*.50,h*.63)..shape='Rectangle'..w=w*.25..h=8..radius=4..fill=template.accent;
    next.layers=[graphic,heading,line,subtitle];await replaceProject(next);
    if(!mounted)return;setState((){selected.add(heading.id);panel='Text';inspectorVisible=true;});scheduleSave();
  }
  Widget projectsPanel()=>PropertyGrid(children:[
    card('Project backups',()=>[
      const Text('Editable .tlp files keep layers, photos and imported fonts.',style:TextStyle(fontSize:12)),
      BalancedPropertyActions(children: [
        button('Import backup',Icons.folder_open_outlined,projectTransferWorking?null:importProject),
        button('Save to Downloads',Icons.download_outlined,projectTransferWorking?null:()=>saveProject(download:true)),
        button('Check backup',Icons.fact_check_outlined,projectTransferWorking?null:()=>importProject(verifyOnly:true)),
        button('Share .tlp',Icons.ios_share,projectTransferWorking?null:saveProject),
      ]),
      if(projectTransferWorking)const LinearProgressIndicator(),
    ]),
    card('My projects',()=>[row([button('New',Icons.note_add_outlined,newProject),button('Save version',Icons.save_outlined,checkpoint)]),
      TextField(controller:librarySearch,onChanged:(v)=>setState(()=>projectQuery=v),decoration:const InputDecoration(prefixIcon:Icon(Icons.search),hintText:'Search designs or categories')),
      if(libraryWorking)const LinearProgressIndicator(),
      row([FilterChip(label:const Text('Favorites'),avatar:const Icon(Icons.star_border,size:16),selected:favoritesOnly,onSelected:(v)=>setState(()=>favoritesOnly=v)),button('Refresh',Icons.refresh,libraryWorking?null:refreshLibrary)]),
      pick('Sort by',librarySort,['Recent','Oldest','Name','Size'],(v)=>setState(()=>librarySort=v)),
      FutureBuilder<List<LibraryEntry>>(future:savedVersions??=versions(),builder:(ctx,snapshot){
        if(snapshot.hasError)return const Text('Could not read saved projects');
        if(!snapshot.hasData)return const LinearProgressIndicator();
        final entries=snapshot.data!;
        final categories=['All',...(entries.map((e)=>e.category).where((c)=>c.isNotEmpty&&c!='All').toSet().toList()..sort())];
        final category=categories.contains(libraryCategory)?libraryCategory:'All';
        final files=filterLibrary(entries,query:projectQuery,category:category,favoritesOnly:favoritesOnly,sort:librarySort);
        return Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
          row([for(final c in categories)ChoiceChip(label:Text(c,maxLines:1,overflow:TextOverflow.ellipsis),selected:category==c,onSelected:(_)=>setState(()=>libraryCategory=c))]),
          Padding(padding:const EdgeInsets.symmetric(vertical:6),child:Text('${files.length} saved designs',style:TextStyle(fontSize:12,color:Theme.of(context).colorScheme.onSurfaceVariant))),
          if(files.isEmpty)const Padding(padding:EdgeInsets.all(12),child:Text('No matching saved designs. Save a version to add one.')),
          for(final entry in files)ListTile(dense:true,contentPadding:const EdgeInsets.symmetric(horizontal:4),leading:entry.thumbnail==null?Icon(entry.favorite?Icons.star:Icons.description_outlined,color:entry.favorite?accent:null):SizedBox(width:48,height:48,child:Stack(fit:StackFit.expand,children:[ClipRRect(borderRadius:BorderRadius.circular(6),child:Image.file(entry.thumbnail!,fit:BoxFit.contain,cacheWidth:144,errorBuilder:(_,__,___)=>const Icon(Icons.description_outlined))),if(entry.favorite)const Positioned(right:0,bottom:0,child:Icon(Icons.star,color:accent,size:16))])),title:Text(entry.name,maxLines:1,overflow:TextOverflow.ellipsis),subtitle:Text('${entry.category.isEmpty?'Uncategorized':entry.category} · ${(entry.bytes/1024/1024).toStringAsFixed(2)} MB · ${entry.modified.toLocal().toString().split(' ').first}',maxLines:2,overflow:TextOverflow.ellipsis),onTap:libraryWorking?null:()=>openVersion(entry),trailing:PopupMenuButton<String>(enabled:!libraryWorking,tooltip:'Saved design actions',onSelected:(v)=>manageVersion(entry,v),itemBuilder:(_)=>[for(final item in [('Rename','Rename'),('Category','Set category'),('Favorite',entry.favorite?'Remove favorite':'Add favorite'),('Duplicate','Duplicate'),('Share','Share .tlp'),('Delete','Delete')])PopupMenuItem(value:item.$1,child:Text(item.$2))])),
        ]);
      })]),
    card('Color lab',()=>[
      button('Sample artwork',Icons.colorize,()=>openColorLab()),
      button('Replace design color',Icons.swap_horiz,openColorReplacement),
      const Text('Sample the artwork. Exact color replacement affects editable design properties, not photo pixels or locked layers.',style:TextStyle(fontSize:12)),
    ]),
    card('Color harmony',()=>[button('Generate palette',Icons.palette_outlined,openColorHarmony),const Text('Create a coordinated local brand palette from a selected color.',style:TextStyle(fontSize:12))]),
    card('Brand palette',()=>[button('Palette Lab',Icons.palette_outlined,openStudioPalette),row([for(final c in brandColors)InkWell(onTap:()=>update((l)=>l.fill=c),onLongPress:()=>change((){final values=brandColors..remove(c);p.extra['palette']=values;}),child:Container(width:36,height:36,decoration:BoxDecoration(color:Color(c),border:Border.all(color:Theme.of(context).colorScheme.outline),shape:BoxShape.circle))),button('Add color',Icons.add,()=>colorDialog('Brand color',0xffffffff,(v)=>change((){final colors=brandColors;if(colors.length<40&&!colors.contains(v))colors.add(v);p.extra['palette']=colors;})))]),const Text('Tap to apply; long press to remove.')]),
    card('Starter designs',()=>[const Text('Editable compositions, not flattened images.'),for(final template in starterDesigns)ListTile(tileColor:Theme.of(context).colorScheme.surfaceContainerHighest,shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(10)),leading:Container(width:46,height:46,decoration:BoxDecoration(gradient:LinearGradient(colors:[Color(template.bg),Color(template.accent)]),borderRadius:BorderRadius.circular(8)),child:const Icon(Icons.auto_awesome,size:20)),title:Text(template.name),subtitle:Text('${template.width} × ${template.height}'),onTap:()=>applyStarter(template))]),
  ]);
  Widget properties(){
    final l=active;
    Widget child;
    switch(panel){
      case 'Layers':child=layerPanel();break;
      case 'Canvas':child=canvasPanel();break;
      case 'Shapes':
      case 'Objects':child=shapesPanel();break;
      case 'Projects':child=projectsPanel();break;
      case 'Finish':child=finishPanel();break;
      case 'Setup':child=setupPanel();break;
      default:
        if(l==null&&panel=='Text'){
          child=PropertyGrid(children:[
            card('Preset gallery',()=>[button('Browse editable text presets',Icons.auto_awesome_outlined,openTypePresets)]),
            card('Add text',()=>[button('Create text layer',Icons.text_fields,()=>add('text'))]),
          ]);
        }
        else if(l==null){child=const Center(child:Padding(padding:EdgeInsets.all(24),child:Text('Select a layer on the canvas or in Layers.')));}
        else if(panel=='Text'&&(l.type=='text'||(l.type=='sticker'&&stickerById(l.shape)==null))){child=textPanel(l);}
        else if(panel=='Move'){child=movePanel(l);}
        else if(panel=='Style'){child=stylePanel(l);}
        else if(panel=='FX'){child=fxPanel(l);}
        else{child=Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
          Text('Typography applies to text layers. For ${l.name}, use its own controls.'),const SizedBox(height:10),
          button('Text presets',Icons.auto_awesome_outlined,openTypePresets),
          if(l.type=='sticker')button('Sticker style',Icons.palette_outlined,()=>showPanel('Style',section:'Sticker size')),
          button('Add text',Icons.add,()=>add('text')),
        ]);}
    }
    final colors=Theme.of(context).colorScheme;
    return Material(color:colors.surface,child:LayoutBuilder(builder:(ctx,limits){
      final compactHeight=limits.maxHeight<190;
      if(limits.maxHeight<65)return Center(child:Text(panel,maxLines:1,overflow:TextOverflow.ellipsis));
      return ClipRect(child:Column(children:[
      Padding(padding:const EdgeInsets.fromLTRB(12,0,4,0),child:Row(children:[
        Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,mainAxisSize:MainAxisSize.min,children:[
          Text(panel,maxLines:1,overflow:TextOverflow.ellipsis,style:Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight:FontWeight.w600)),
          if(panel=='Layers')Semantics(liveRegion:true,child:Text('${selected.length} selected',
            maxLines:1,overflow:TextOverflow.ellipsis,
            style:Theme.of(context).textTheme.labelSmall?.copyWith(color:colors.onSurfaceVariant)))
          else if(!compactHeight&&l!=null)Text(l.name,maxLines:1,overflow:TextOverflow.ellipsis,style:Theme.of(context).textTheme.labelSmall?.copyWith(color:colors.onSurfaceVariant)),
        ])),
        if(panel!='Layers'&&l?.locked==true)IconButton(tooltip:'Layer locked · Open Layers',onPressed:()=>showPanel('Layers'),icon:const Icon(Icons.lock_outline,size:18,color:Colors.orangeAccent)),
        if(panel=='Layers')selectionTools(),
        if(panel!='Layers'&&!compactHeight)IconButton(
          tooltip:'Collapse property section',
          onPressed:()=>setState(()=>openSections[panel]=null),
          icon:const Icon(Icons.remove,size:18)),
        if(panel!='Layers')IconButton(tooltip:'Search property sections',onPressed:searchSections,icon:Icon(Icons.search,size:19,color:currentPropertyQuery.isEmpty?null:colors.primary)),
        IconButton(tooltip:'Hide inspector',onPressed:()=>setState(()=>inspectorVisible=false),icon:const Icon(Icons.unfold_less,size:20)),
      ])),
      const Divider(height:1),
      Expanded(child:ClipRect(child:SingleChildScrollView(
        key:PageStorageKey('inspector-$panel'),
        padding:const EdgeInsets.fromLTRB(8,6,8,14),
        clipBehavior:Clip.hardEdge,
        child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
          if(currentPropertyQuery.isNotEmpty&&panel!='Layers')ListTile(dense:true,title:Text('Sections: $currentPropertyQuery',maxLines:1,overflow:TextOverflow.ellipsis),trailing:IconButton(tooltip:'Clear section search',onPressed:()=>setState(()=>propertyQuery=''),icon:const Icon(Icons.close,size:18))),

          child,
        ]),
      ))),
    ]));}));
  }
  Future<void> searchSections()async{
    final searchedPanel=panel;
    final c=TextEditingController(text:currentPropertyQuery);
    final result=await settledDialog<String>(context:context,builder:(ctx)=>AlertDialog(title:const Text('Find property section'),content:TextField(controller:c,autofocus:true,decoration:const InputDecoration(hintText:'Example: gradient, shadow, crop')),actions:[TextButton(onPressed:()=>Navigator.pop(ctx,''),child:const Text('Clear')),FilledButton(onPressed:()=>Navigator.pop(ctx,c.text.trim()),child:const Text('Find'))]));
    c.dispose();if(result!=null&&mounted&&searchedPanel==panel)setState((){propertyQuery=result;propertyQueryPanel=panel;});
  }
  bool get canPasteAppearance=>copiedAppearance!=null&&identical(p,appearanceProject)&&
    p.layers.any((layer)=>selected.contains(layer.id)&&!layer.locked&&layer.type==copiedAppearance!['type']);
  void showStyleFeedback(String label){
    styleFeedbackTimer?.cancel();
    setState(()=>styleFeedback=label);
    styleFeedbackTimer=Timer(const Duration(seconds:2),(){
      if(mounted)setState(()=>styleFeedback=null);
    });
  }
  void copyAppearance(){
    final l=active;if(l==null)return;setState((){copiedAppearance=captureAppearance(l);appearanceProject=p;});showStyleFeedback(l.type=='text'?'Text style copied':'Appearance copied');
  }
  void pasteAppearance(){
    final style=copiedAppearance;if(style==null||!identical(p,appearanceProject)){notice('Copy an appearance in this project first');return;}
    final targets=p.layers.where((l)=>selected.contains(l.id)&&!l.locked&&l.type==style['type']).toList();
    if(targets.isEmpty){notice('Select an unlocked layer of the same type');return;}
    change((){for(final l in targets){final index=p.layers.indexOf(l);p.layers[index]=applyAppearance(l,style);}});showStyleFeedback(targets.length==1?'Style pasted':'Style pasted to ${targets.length} layers');
  }
  void isolateSelection(){
    if(selected.isEmpty)return;
    change((){for(final l in p.layers){if(!l.locked)l.visible=selected.contains(l.id);}});
    notice('Selection isolated · Undo restores visibility');
  }
  void showAllLayers()=>change((){for(final l in p.layers){if(!l.locked)l.visible=true;}});
  void alignSelection(String edge){
    final axis=SelectionAxis.values.where((option)=>option.id==edge).firstOrNull;
    if(axis==null)return;
    final targets=p.layers.where((l)=>selected.contains(l.id)&&l.visible&&!l.locked);
    final engine=renderer,rects=<Layer,Rect>{};
    for(final layer in targets){
      final bounds=MatrixUtils.transformRect(engine.matrix(layer),engine.bounds(layer));
      if(bounds.isFinite&&!bounds.isEmpty)rects[layer]=bounds;
    }
    if(rects.length<2){notice('Select at least two visible unlocked layers');return;}
    final union=rects.values.reduce((a,b)=>a.expandToInclude(b));
    change((){
      for(final entry in rects.entries){
        final delta=axis.translation(entry.value,union);
        entry.key.x+=delta.dx;
        entry.key.y+=delta.dy;
      }
    });
  }
  Future<void> layerActions()async{
    final l=active;if(l==null)return;
    final action=await toolSheet(l.name,<StudioSheetAction>[
                if(l.type=='qr')('Edit QR code',Icons.qr_code,l.locked?null:()=>qrDialog(target:l)),
                if(l.type=='text')('Edit text',Icons.edit_outlined,l.locked?null:()=>editText(l)),
                if(l.type=='image')('Crop',Icons.crop,()=>showPanel('Objects',section:'Non-destructive crop')),
                ('Copy appearance',Icons.copy,copyAppearance),
                ('Paste appearance',Icons.content_paste,canPasteAppearance?pasteAppearance:null),
                ('Duplicate',Icons.control_point_duplicate,l.locked?null:duplicate),
                ('Isolate selection',Icons.center_focus_weak,isolateSelection),
                ('Delete selected',Icons.delete_outline,l.locked?null:deleteSelected),
    ]);
    if(mounted&&p.layers.contains(l))action?.call();
  }
  Future<void> openTypePresets() async {
    if(busy||replacingProject||libraryWorking)return;
    final project=p,source=active;
    final editable=source!=null&&source.type=='text'&&!source.locked;
    if(!editable&&p.layers.length>=200){notice('Layer limit reached');return;}
    final preset=await settledDialog<StudioTypePreset>(context:context,builder:(_)=>const StudioTypePresetDialog());
    if(preset==null||!mounted||!identical(project,p)||busy||replacingProject)return;
    if(editable){
      final target=source!;
      if(!p.layers.contains(target)||target.locked)return;
      change(()=>preset.apply(target));
    } else {
      if(p.layers.length>=200){notice('Layer limit reached');return;}
      change((){
        final l=Layer(uid(),'text',preset.name,p.width/2,p.height/2)
          ..text='Your headline'..w=p.width*.8;
        preset.apply(l);
        p.layers.add(l);
        selected..clear()..add(l.id);
        panel='Text';inspectorVisible=true;openSections['Text']='Typography';
      });
    }
    notice('${preset.name} applied · Text stays editable');
  }

  Future<void> openQuickLayout() async {
    if(busy||replacingProject)return;
    final project=p,engine=renderer;
    final layers=p.layers.where((l)=>l.visible&&!l.locked&&selected.contains(l.id)).toList();
    if(layers.length<2){notice('Multi-select at least two visible unlocked layers');return;}
    if(layers.any((l)=>l.tiltX.abs()>.001||l.tiltY.abs()>.001)){notice('Reset 3D tilt on selected layers before using exact spacing');return;}
    final items=<QuickLayoutItem>[];
    for(final l in layers){
      final b=MatrixUtils.transformRect(engine.matrix(l),engine.bounds(l));
      if(!b.isEmpty&&b.isFinite)items.add(QuickLayoutItem(id:l.id,bounds:b));
    }
    if(items.length<2){notice('Not enough layers with valid bounds');return;}
    final moves=await settledDialog<Map<String,Offset>>(context:context,builder:(_)=>
      QuickLayoutDialog(items:items,canvasSize:Size(p.width.toDouble(),p.height.toDouble())));
    if(moves==null||moves.isEmpty||!mounted||!identical(p,project)||replacingProject||busy)return;
    if(layers.any((l)=>!p.layers.contains(l)||l.locked))return;
    change((){
      for(final l in layers){
        final d=moves[l.id];
        if(d!=null&&d.isFinite){l.x+=d.dx;l.y+=d.dy;}
      }
    });
    notice('Layer layout applied · Undo available');
  }

  Future<VoidCallback?> toolSheet(String heading,List<StudioSheetAction> items,
    {bool searchable=false,Key? scrollKey})=>settledSheet<VoidCallback>(
      context:context,isScrollControlled:true,useSafeArea:true,showDragHandle:false,
      builder:(_)=>StudioToolSheet(title:heading,actions:items,searchable:searchable,scrollKey:scrollKey),
    );

  Future<void> quickTools()async{
    final project=p;
    final items=<(String,IconData,VoidCallback?)>[
      ('Text presets',Icons.auto_awesome_outlined,openTypePresets),
      ('Edit history',Icons.history,openEditHistory),
      ('Creative tools',Icons.widgets_outlined,openCreativeTools),
      ('Batch export',Icons.collections_outlined,openBatchExport),
      ('Barcode',Icons.view_week_outlined,openStudioBarcode),
      ('Precise spacing',Icons.space_bar,selected.length<2?null:openQuickLayout),
      ('Composition guides',Icons.grid_on,()=>showPanel('Canvas',section:'Composition guides')),
      ('Palette Lab',Icons.palette_outlined,openStudioPalette),
      ('Editable contact sheet',Icons.dashboard_outlined,selected.isEmpty?null:openContactSheet),
      ('Fit canvas',Icons.fit_screen_outlined,()=>setState((){viewZoom=1;viewPan=Offset.zero;})),
      ('Deselect',Icons.deselect,selected.isEmpty?null:()=>setState(()=>selected.clear())),
      ('Save project version',Icons.save_outlined,checkpoint),
      ('Batch text',Icons.find_replace,openBatchText),
      ('Type Composer',Icons.format_list_numbered,openTypeComposer),
      ('Badge Studio',Icons.verified_outlined,openBadgeStudio),
      ('QR code',Icons.qr_code,qrDialog),
      ('Freehand draw',Icons.draw,drawDialog),
      ('Bezier pen',Icons.gesture,()=>pathEditor()),
      ('Import SVG',Icons.file_upload_outlined,importSvg),
      ('Import photo',Icons.add_photo_alternate_outlined,importImage),
      ('Repeat grid',Icons.grid_on,selected.isEmpty?null:repeatGridDialog),
      ('Radial repeat',Icons.blur_circular,selected.isEmpty?null:radialRepeatDialog),
      ('Motif studio',Icons.scatter_plot_outlined,selected.isEmpty?null:openMotifStudio),
      ('Freeform gradient',Icons.gradient,()=>showPanel('Style',section:'Fill & gradient')),
      ('Pattern studio',Icons.pattern,()=>showPanel('Style',section:'Pattern studio')),
      ('Material studio',Icons.layers_outlined,()=>showPanel('Style',section:'Material studio')),
      ('Color lab',Icons.colorize,openColorLab),
      ('Color harmony',Icons.palette_outlined,openColorHarmony),
      ('Master grading',Icons.color_lens_outlined,()=>showPanel('Finish',section:'Master color grading')),
      ('Vignette',Icons.vignette,()=>showPanel('Finish',section:'Vignette')),
      ('Film grain',Icons.blur_on,()=>showPanel('Finish',section:'Film grain')),
      ('Optical bloom',Icons.brightness_5,()=>showPanel('Finish',section:'Optical bloom')),
      ('RGB split',Icons.filter_3,()=>showPanel('Finish',section:'RGB split')),
      ('Duotone',Icons.invert_colors,()=>showPanel('Finish',section:'Duotone')),
      ('Light leak',Icons.highlight,()=>showPanel('Finish',section:'Light leak')),
      ('Grid & safe zones',Icons.border_outer,()=>showPanel('Canvas',section:'Grid & safe zones')),
      ('Canvas size',Icons.crop,()=>showPanel('Canvas',section:'Canvas size')),
      ('Background',Icons.wallpaper_outlined,()=>showPanel('Canvas',section:'Background')),
      ('Project library',Icons.folder_open,()=>showPanel('Projects')),
      ('Saved styles',Icons.bookmarks_outlined,()=>showPanel('Text',section:'Saved text styles')),
      ('Typography',Icons.text_fields,()=>showPanel('Text',section:'Typography')),
      ('Text frames',Icons.article_outlined,()=>showPanel('Text',section:'Text frames')),
      ('Text warp',Icons.waves,()=>showPanel('Text',section:'Text warp')),
      ('Text on path',Icons.gesture,()=>showPanel('Text',section:'Text on path')),
      ('Position',Icons.my_location,()=>showPanel('Move',section:'Position & alignment')),
      ('Skew & stretch',Icons.aspect_ratio,()=>showPanel('Move',section:'Skew & proportions')),
      ('Perspective warp',Icons.transform,active==null||active!.locked||active!.type=='qr'?null:()=>editPerspective(active!)),
      ('Align left',Icons.format_align_left,selected.length<2?null:()=>alignSelection('left')),
      ('Align center',Icons.format_align_center,selected.length<2?null:()=>alignSelection('centerX')),
      ('Align right',Icons.format_align_right,selected.length<2?null:()=>alignSelection('right')),
      ('Align top',Icons.vertical_align_top,selected.length<2?null:()=>alignSelection('top')),
      ('Align middle',Icons.vertical_align_center,selected.length<2?null:()=>alignSelection('centerY')),
      ('Align bottom',Icons.vertical_align_bottom,selected.length<2?null:()=>alignSelection('bottom')),
      ('Copy appearance',Icons.copy,active==null?null:copyAppearance),
      ('Paste appearance',Icons.content_paste,canPasteAppearance?pasteAppearance:null),
      ('Isolate selection',Icons.center_focus_weak,selected.isEmpty?null:isolateSelection),
      ('Show all layers',Icons.visibility,showAllLayers),
      ('Duplicate layer',Icons.control_point_duplicate,active==null?null:duplicate),
      ('Delete selected',Icons.delete_outline,selected.isEmpty?null:deleteSelected),
      ('Focus mode',Icons.fullscreen,()=>setState(()=>inspectorVisible=!inspectorVisible)),
      ('App settings',Icons.settings_outlined,openStudioSettings),
      ('Recover autosave',Icons.restore,recoverAutosave),
      ('Optimize storage',Icons.cleaning_services_outlined,optimizeProjectStorage),
    ];
    final picked=await toolSheet('Quick tools',items,searchable:true);
    if(mounted&&identical(project,p)&&!replacingProject)picked?.call();
  }

  Widget bottomTools(){
    final colors=Theme.of(context).colorScheme;
    StudioNavEntry panelEntry(String name)=>StudioNavEntry(name,icons[panels.indexOf(name)],(){
      if(panel==name&&inspectorVisible){setState(()=>inspectorVisible=false);}else{showPanel(name);}
    });
    final entries=<StudioNavEntry>[
      StudioNavEntry('Add',Icons.add_circle_outline,addMenu,tooltip:'Add object'),
      StudioNavEntry('Quick',Icons.widgets_outlined,quickTools,tooltip:'Quick tools'),
      panelEntry('Layers'),panelEntry('Text'),
      panelEntry('Move'),panelEntry('Objects'),panelEntry('Style'),panelEntry('FX'),panelEntry('Canvas'),
      panelEntry('Finish'),panelEntry('Projects'),panelEntry('Setup'),
      if(quickActions)StudioNavEntry('Actions',Icons.more_horiz,active==null?null:layerActions),
    ];
    return Material(color:colors.surface,child:StudioBottomNav(
      key:const ValueKey('bottom-tool-navigation'),entries:entries,selected:inspectorVisible?panel:null,
    ));
  }
  void selectSimilar(){final layer=active;if(layer==null)return;setState(()=>selected..clear()..addAll(p.layers.where((l)=>l.type==layer.type&&l.visible&&!l.locked).map((l)=>l.id)));}
  void invertSelection(){final next=p.layers.where((l)=>l.visible&&!l.locked&&!selected.contains(l.id)).map((l)=>l.id).toList();setState(()=>selected..clear()..addAll(next));}
  void fitActive(bool cover){
    final l=active;if(l==null||l.locked)return;
    final engine=renderer,box=MatrixUtils.transformRect(engine.matrix(l),engine.bounds(l));
    if(box.isEmpty||!box.width.isFinite||!box.height.isFinite)return;
    final factor=cover?math.max(p.width/box.width,p.height/box.height):math.min(p.width/box.width,p.height/box.height);
    change((){l.scale=(l.scale*factor).clamp(.05,5).toDouble();final adjusted=MatrixUtils.transformRect(engine.matrix(l),engine.bounds(l));if(adjusted.center.dx.isFinite&&adjusted.center.dy.isFinite){l.x+=p.width/2-adjusted.center.dx;l.y+=p.height/2-adjusted.center.dy;}});
  }
  void mirrorSelection(bool horizontal)=>updateAll((l){if(horizontal){l.x=p.width-l.x;l.flipX=!l.flipX;l.rotation=-l.rotation;}else{l.y=p.height-l.y;l.flipY=!l.flipY;l.rotation=-l.rotation;}});
  Future<void> radialRepeatDialog()async{
    final l=active;if(l==null||l.locked||busy||replacingProject)return;
    final project=p;
    final result=await settledDialog<RadialRepeatResult>(context:context,builder:(_)=>RadialRepeatDialog(initialRadius:math.min(p.width,p.height)*.25));
    if(result==null||!mounted||!identical(p,project)||!p.layers.contains(l)||l.locked||replacingProject)return;
    if(p.layers.length+result.count-1>200){notice('Arrangement exceeds the 200-layer limit');return;}
    change((){
      final copies=radialLayerCopies(l,result,uid);
      p.layers.addAll(copies);selected..clear()..add(l.id)..addAll(copies.map((e)=>e.id));panel='Layers';inspectorVisible=true;
    });
  }
  Future<void> repeatGridDialog()async{
    final l=active;if(l==null||l.locked)return;
    final project=p,engine=renderer,b=MatrixUtils.transformRect(engine.matrix(l),engine.bounds(l));
    if(b.isEmpty||!b.width.isFinite||!b.height.isFinite){notice('Layer has invalid bounds');return;}
    final result=await settledDialog<(int,int,double,double)>(context:context,builder:(_)=>RepeatGridDialog(width:b.width,height:b.height));
    if(result==null||!mounted||!identical(project,p)||!p.layers.contains(l)||l.locked)return;
    final (columns,rows,gapX,gapY)=result;
    if(p.layers.length+columns*rows-1>200){notice('Grid exceeds the 200-layer limit');return;}
    change((){final copies=repeatLayerGrid(l,columns,rows,b.width+gapX,b.height+gapY,uid);p.layers.addAll(copies);selected..clear()..add(l.id)..addAll(copies.map((e)=>e.id));panel='Layers';});
  }
  Future<void> commandSearch()async{
    final layer=active;
    final commands=<StudioCommand>[
      for(final name in panels)StudioCommand(name,'Open inspector · properties',icons[panels.indexOf(name)],()=>showPanel(name)),
      StudioCommand('Add text','Typography',Icons.text_fields,()=>add('text')),
      StudioCommand('Batch text','Find, replace and number text layers',Icons.find_replace,openBatchText),
      StudioCommand('Text presets','Browse editable type styles',Icons.auto_awesome_outlined,openTypePresets),
      if(selected.length>=2)StudioCommand('Precise spacing','Place layers with equal visual gaps',Icons.space_bar,openQuickLayout),
      StudioCommand('Import photo','Image',Icons.image_outlined,importImage),
      StudioCommand('Bezier pen','Vector path',Icons.gesture,()=>pathEditor()),
      StudioCommand('Freehand draw','Brush',Icons.draw,drawDialog),
      StudioCommand('QR code','Generate',Icons.qr_code,qrDialog),
      StudioCommand('Import SVG','Vector',Icons.file_open,importSvg),
      StudioCommand('Save version','Project library',Icons.save_outlined,checkpoint),
      StudioCommand('Project backups','Import, check, download or share an editable .tlp',Icons.folder_zip_outlined,()=>showPanel('Projects',section:'Project backups')),
      StudioCommand('Export artwork','PNG JPG WebP PDF SVG',Icons.ios_share,exportDialog),
      StudioCommand('Batch export','Save PNG, JPG and WebP together',Icons.collections_outlined,openBatchExport),
      StudioCommand('Edit history','Jump to a previous or newer edit',Icons.history,openEditHistory),
      StudioCommand('Barcode','Offline retail barcode',Icons.view_week_outlined,openStudioBarcode),
      StudioCommand('Browse shapes','Editable offline geometry library',Icons.category_outlined,()=>openVectorLibrary(stickers:false)),
      if(active!=null)StudioCommand('Layer blur and opacity','Gaussian blur, blend mode and clipping',Icons.blur_linear_outlined,()=>showPanel('FX',section:'Compositing')),
      if(active!=null&&supportsBackdropGlass(active!))StudioCommand('Backdrop glass','Frosted shape with tint and rim',Icons.blur_on,()=>showPanel('FX',section:'Backdrop glass')),
      StudioCommand('Browse stickers','Search vector icons and decals',Icons.auto_awesome_outlined,()=>openVectorLibrary(stickers:true)),
      StudioCommand('Creative tools','Drawing, type, editable assets and color',Icons.widgets_outlined,openCreativeTools),
      StudioCommand('Badge Studio','Editable badges, seals, labels and crests',Icons.verified_outlined,openBadgeStudio),
      StudioCommand('Fit workspace','Reset zoom and pan',Icons.fit_screen_outlined,()=>setState((){viewZoom=1;viewPan=Offset.zero;})),
      StudioCommand('Focus mode','Toggle inspector',Icons.fullscreen,()=>setState(()=>inspectorVisible=!inspectorVisible)),
      StudioCommand('Show all layers','Restore unlocked layer visibility',Icons.visibility,showAllLayers),
      StudioCommand('Palette Lab','Offline harmonies, gradients and contrast',Icons.palette_outlined,openStudioPalette),
      StudioCommand('App settings','Theme, accent, autosave and workspace',Icons.settings_outlined,openStudioSettings),
      StudioCommand('Grid and safe zones','Rows, columns, margin and snapping',Icons.border_outer,()=>showPanel('Canvas',section:'Grid & safe zones')),
      StudioCommand('Composition guides','Thirds, columns and custom guides',Icons.grid_on,()=>showPanel('Canvas',section:'Composition guides')),
      if(selected.isNotEmpty)StudioCommand('Contact sheet','Editable grid with cards and labels',Icons.dashboard_outlined,openContactSheet),
      if(layer!=null&&!layer.locked)...[
        StudioCommand('Copy appearance','Copy fill stroke and effects',Icons.copy,copyAppearance),
        if(canPasteAppearance)StudioCommand('Paste appearance','Apply to similar selected layers',Icons.content_paste,pasteAppearance),
        StudioCommand('Isolate selection','Hide other unlocked layers',Icons.center_focus_weak,isolateSelection),
        StudioCommand('Repeat grid','Duplicate selected layer',Icons.grid_on,repeatGridDialog),
        StudioCommand('Radial repeat','Circular layer duplication',Icons.blur_circular,radialRepeatDialog),
        if(layer.type=='text')StudioCommand('Type Composer','Turn lines or words into editable poster typography',Icons.format_list_numbered,openTypeComposer),
        if(layer.visible)StudioCommand('Motif studio','Editable procedural designs and layout',Icons.scatter_plot_outlined,openMotifStudio),
        if(layer.type=='image')StudioCommand('Photo crop and fit','Frame, zoom and image placement',Icons.crop,()=>showPanel('Objects',section:'Non-destructive crop')),
        if(layer.type=='image')StudioCommand('Image masks','Paint, erase and select areas',Icons.layers_outlined,()=>showPanel('Objects',section:'Erase & restore')),
        if(layer.type=='qr')StudioCommand('Edit QR code','Change content and error recovery',Icons.qr_code,()=>qrDialog(target:layer)),
        if(layer.type=='image')StudioCommand('Photo Lab','Crop, color key, alpha and effects',Icons.photo_filter,()=>openPixelPhoto(layer)),
        StudioCommand('Fit layer to canvas','Transform',Icons.fit_screen_outlined,()=>fitActive(false)),
        if(layer.type!='qr')StudioCommand('Perspective warp','Four corners',Icons.transform,()=>editPerspective(layer)),
        if(['text','shape','sticker'].contains(layer.type))StudioCommand('Freeform gradient','Color points',Icons.gradient,()=>freeformDialog(layer)),
        StudioCommand('Duplicate','Layer action',Icons.copy,duplicate),
      ],
    ];
    final action=await settledSheet<VoidCallback>(context:context,isScrollControlled:true,useSafeArea:true,showDragHandle:true,builder:(_)=>CommandSearchSheet(commands:commands));
    if(mounted)action?.call();
  }
  Widget editorActions()=>Row(mainAxisSize:MainAxisSize.min,children:[
    const SizedBox(width:4),
    IconButton(key:const ValueKey('editor-undo'),tooltip:'Undo',onPressed:history.past.isEmpty||busy||libraryWorking||replacingProject?null:()=>undo(false),icon:const Icon(Icons.undo_outlined,size:21)),
    IconButton(key:const ValueKey('editor-redo'),tooltip:'Redo',onPressed:history.future.isEmpty||busy||libraryWorking||replacingProject?null:()=>undo(true),icon:const Icon(Icons.redo_outlined,size:21)),
    IconButton(tooltip:'Command search',onPressed:commandSearch,icon:const Icon(Icons.search,size:21)),
    if(MediaQuery.sizeOf(context).width>=430)IconButton(tooltip:'Deselect',onPressed:selected.isEmpty?null:()=>setState(()=>selected.clear()),icon:const Icon(Icons.deselect,size:20)),
    Semantics(container:true,label:'Export artwork',button:true,enabled:!busy,onTap:busy?null:exportDialog,excludeSemantics:true,child:IconButton(tooltip:'Export',onPressed:busy?null:exportDialog,icon:const Icon(Icons.ios_share_outlined,size:21))),
  ]);
  @override Widget build(BuildContext context){
    if(!ready)return const Scaffold(body:Center(child:Column(mainAxisSize:MainAxisSize.min,children:[StudioMark(),SizedBox(height:18),Text('TYPOLAB',style:TextStyle(fontSize:26,letterSpacing:5,fontWeight:FontWeight.w800)),SizedBox(height:8),Text('DESIGN / TYPE / CREATE',style:TextStyle(fontSize:10,letterSpacing:3))])));
    return Scaffold(appBar:AppBar(toolbarHeight:56,titleSpacing:12,title:Row(children:[
      Expanded(child:InkWell(onTap:()=>nameDialog(p.name,(v)=>change(()=>p.name=v)),child:Column(crossAxisAlignment:CrossAxisAlignment.start,mainAxisSize:MainAxisSize.min,children:[const Text('TypoLab',maxLines:1,overflow:TextOverflow.ellipsis,style:TextStyle(fontWeight:FontWeight.w800,fontSize:16,height:1.1)),Text(p.name,maxLines:1,overflow:TextOverflow.ellipsis,style:TextStyle(fontSize:10,height:1.1,color:Theme.of(context).colorScheme.onSurfaceVariant))]))),
    ]),actions:[editorActions()]),
    bottomNavigationBar:MediaQuery.viewInsetsOf(context).bottom==0?SafeArea(top:false,child:AbsorbPointer(
      absorbing:busy||libraryWorking||replacingProject,child:bottomTools(),
    )):null,
    body:SafeArea(top:false,child:Stack(children:[
      LayoutBuilder(builder:(ctx,b){
        final art = RepaintBoundary(key:const ValueKey('artboard'),child:viewport());
        final screen=MediaQuery.sizeOf(ctx);
        final landscape=screen.width>=580&&screen.width>screen.height*1.15;
        final keyboard=MediaQuery.viewInsetsOf(ctx).bottom>0;
        final fraction = keyboard && !landscape ? .20 : workspaceDensity=='Canvas first' ? .65:workspaceDensity=='Controls first' ? .34:(b.maxHeight < 560 ? .48 : .53);
        final inspectorWidth=(b.maxWidth*(workspaceDensity=='Canvas first' ? .34:workspaceDensity=='Controls first' ? .51:.42)).clamp(260.0,440.0).toDouble();
        // Preserve the same widget ancestry during IME and inspector transitions.
        return Stack(fit:StackFit.expand,children:[
          Flex(direction:landscape?Axis.horizontal:Axis.vertical,children:[
            Expanded(flex:inspectorVisible?(landscape?58:(fraction*100).round()):100,child:Stack(fit:StackFit.expand,children:[
              art,
              if(styleFeedback case final label?)Positioned(top:8,left:8,right:8,child:IgnorePointer(
                child:Align(alignment:Alignment.topCenter,child:Semantics(liveRegion:true,
                  child:Material(color:Theme.of(context).colorScheme.inverseSurface,borderRadius:BorderRadius.circular(20),
                    child:Padding(padding:const EdgeInsets.symmetric(horizontal:12,vertical:6),
                      child:Text(label,maxLines:2,overflow:TextOverflow.ellipsis,textAlign:TextAlign.center,
                        style:TextStyle(fontSize:12,color:Theme.of(context).colorScheme.onInverseSurface)),
                    ),
                  ),
                )),
              )),
            ])),

            if(inspectorVisible)...[
              if(landscape)const VerticalDivider(width:1)else const Divider(height:1),
              if(landscape)SizedBox(width:inspectorWidth,child:properties())else Expanded(flex:100-(fraction*100).round(),child:properties()),
            ],
          ]),
        ]);
      }),
      if(busy||libraryWorking||replacingProject)const Positioned.fill(child:ColoredBox(color:Colors.black87,child:Center(child:Column(mainAxisSize:MainAxisSize.min,children:[CircularProgressIndicator(),SizedBox(height:16),Text('Rendering artwork…',style:TextStyle(color:Colors.white))]))))
    ])));
  }
}
/// A clipped, single-line toolbar. Intrinsic control widths are preserved.

class StudioNavEntry{
  const StudioNavEntry(this.label,this.icon,this.action,{this.tooltip});
  final String label;final IconData icon;final VoidCallback? action;final String? tooltip;
}
class StudioBottomNav extends StatefulWidget{
  const StudioBottomNav({super.key,required this.entries,required this.selected});
  final List<StudioNavEntry> entries;
  final String? selected;
  @override State<StudioBottomNav> createState()=>_StudioBottomNavState();
}
class _StudioBottomNavState extends State<StudioBottomNav>{
  final keys=<String,GlobalKey>{};

  @override void didUpdateWidget(covariant StudioBottomNav old){
    super.didUpdateWidget(old);
    if(old.selected==widget.selected||widget.selected==null)return;
    WidgetsBinding.instance.addPostFrameCallback((_){
      if(!mounted)return;
      final target=keys[widget.selected]?.currentContext;
      if(target!=null)Scrollable.ensureVisible(target,duration:const Duration(milliseconds:180),alignment:.5);
    });
  }

  @override Widget build(BuildContext context){
    final colors=Theme.of(context).colorScheme;
    return SingleChildScrollView(
      key:const ValueKey('studio-toolbar-scroll'),
      primary:false,scrollDirection:Axis.horizontal,clipBehavior:Clip.hardEdge,
      padding:const EdgeInsets.symmetric(horizontal:10,vertical:6),
      child:Row(mainAxisSize:MainAxisSize.min,children:[
        for(var i=0;i<widget.entries.length;i++)...[
          if(i>0)const SizedBox(width:6),
          Builder(builder:(context){
            final e=widget.entries[i];
            final active=e.label==widget.selected;
            final label=e.tooltip??'${e.label} tools';
            final fg=e.action==null?colors.onSurface.withOpacity(.38):active?colors.primary:colors.onSurfaceVariant;
            return Tooltip(
              key:keys.putIfAbsent(e.label,()=>GlobalKey()),message:label,excludeFromSemantics:true,
              child:Semantics(
                label:label,button:true,selected:active,enabled:e.action!=null,onTap:e.action,
                child:ExcludeSemantics(child:Material(
                  color:active?colors.primary.withOpacity(.13):Colors.transparent,
                  borderRadius:BorderRadius.circular(12),
                  child:InkWell(
                    key:ValueKey('nav-${e.label}'),borderRadius:BorderRadius.circular(12),onTap:e.action,
                    child:ConstrainedBox(
                      constraints:const BoxConstraints(minWidth:48,minHeight:48),
                      child:Padding(
                        padding:const EdgeInsets.symmetric(horizontal:8,vertical:5),
                        child:Column(mainAxisSize:MainAxisSize.min,mainAxisAlignment:MainAxisAlignment.center,children:[
                          Icon(e.icon,size:20,color:fg),
                          const SizedBox(height:3),
                          Text(e.label,maxLines:1,style:TextStyle(fontSize:10,color:fg,fontWeight:active?FontWeight.w700:FontWeight.w500)),
                        ]),
                      ),
                    ),
                  ),
                )),
              ),
            );
          }),
        ],
      ]),
    );
  }
}
class PropertyTile extends StatelessWidget{
  const PropertyTile({super.key,required this.name,required this.expanded,required this.child,this.details});
  final String name;final bool expanded;final Widget child;final Widget? details;
  @override Widget build(BuildContext context)=>child;
}
/// Uniform section tiles. Opening a section reveals a separate full-width control
/// surface below its row, without resizing any of the grid tiles.
class PropertyGrid extends StatelessWidget{
  const PropertyGrid({super.key,required this.children});
  final List<Widget> children;
  @override Widget build(BuildContext context)=>LayoutBuilder(builder:(ctx,box){
    final width=box.maxWidth;
    final scaler=MediaQuery.textScalerOf(ctx);
    const gap=8.0;
    final minTile=136+math.max(0.0,scaler.scale(12)-12)*6;
    final columns=width>=math.max(620,minTile*3+gap*2)?3:width>=minTile*2+gap?2:1;
    final tileHeight=math.max(54.0,scaler.scale(24)*1.2+16);
    final rows=<Widget>[],pending=<PropertyTile>[];
    void flush(){
      if(pending.isEmpty)return;
      // Stretch incomplete rows to the same left/right edges as complete rows.
      final unit=(width-gap*(pending.length-1))/pending.length;
      rows.add(Row(crossAxisAlignment:CrossAxisAlignment.start,children:[
        for(var i=0;i<pending.length;i++)...[
          if(i>0)const SizedBox(width:gap),
          SizedBox(width:unit,height:tileHeight,child:pending[i]),
        ],
      ]));
      for(final tile in pending){
        if(tile.expanded&&tile.details!=null)rows.add(SizedBox(width:width,child:tile.details!));
      }
      pending.clear();
    }
    for(final child in children){
      if(child is SizedBox&&child.width==0&&child.height==0)continue;
      if(child is PropertyTile){
        pending.add(child);
        if(pending.length==columns)flush();
      }else{
        flush();rows.add(SizedBox(width:width,child:child));
      }
    }
    flush();
    if(rows.isEmpty&&children.isNotEmpty)return Padding(
      padding:const EdgeInsets.symmetric(horizontal:8,vertical:16),
      child:Text('No matching sections',style:TextStyle(color:Theme.of(ctx).colorScheme.onSurfaceVariant)),
    );
    return Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[for(var i=0;i<rows.length;i++)...[if(i>0)const SizedBox(height:gap),rows[i]]]);
  });
}

/// Full-width action rows, including an unpaired final button.
class BalancedPropertyActions extends StatelessWidget {
  const BalancedPropertyActions({super.key,required this.children});
  final List<Widget> children;
  @override
  Widget build(BuildContext context)=>LayoutBuilder(builder:(context,box){
    const gap=8.0;
    final scaled=MediaQuery.textScalerOf(context).scale(13);
    final two=box.maxWidth>=2*(118+math.max(0.0,scaled-13)*6)+gap;
    final columns=two?2:1;
    return Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      for(var start=0;start<children.length;start+=columns)...[
        if(start>0)const SizedBox(height:gap),
        Row(children:[
          for(var i=start;i<math.min(start+columns,children.length);i++)...[
            if(i>start)const SizedBox(width:gap),
            Expanded(child:children[i]),
          ],
        ]),
      ],
    ]);
  });
}

class SnapGuidePainter extends CustomPainter{
  SnapGuidePainter(this.position,this.origin,this.zoom,this.artSize):super(repaint:position);
  final ValueNotifier<Offset?> position;
  final Offset origin;
  final double zoom;
  final Size artSize;
  @override void paint(Canvas canvas,Size size){
    final point=position.value;if(point==null)return;
    final pen=Paint()..color=const Color(0xffff62cc)..strokeWidth=1;
    canvas.save();canvas.clipRect(origin&(artSize*zoom));
    if(point.dx>=0){final x=origin.dx+point.dx*zoom;canvas.drawLine(Offset(x,origin.dy),Offset(x,origin.dy+artSize.height*zoom),pen);}
    if(point.dy>=0){final y=origin.dy+point.dy*zoom;canvas.drawLine(Offset(origin.dx,y),Offset(origin.dx+artSize.width*zoom,y),pen);}
    canvas.restore();
  }
  @override bool shouldRepaint(covariant SnapGuidePainter old)=>old.origin!=origin||old.zoom!=zoom||old.artSize!=artSize||old.position!=position;
}

/// Slider owns transient UI state; the expensive inspector rebuild happens on commit.
class LivePropertySlider extends StatefulWidget{
  const LivePropertySlider({super.key,required this.label,required this.value,required this.min,required this.max,required this.onStart,required this.onLive,required this.onEnd,required this.onExact,this.onReset,this.enabled=true,this.integer=false});
  final String label;
  final double value,min,max;
  final bool enabled,integer;
  final VoidCallback onStart,onEnd,onExact;
  final ValueChanged<double> onLive;
  final VoidCallback? onReset;
  @override State<LivePropertySlider> createState()=>_LivePropertySliderState();
}
class _LivePropertySliderState extends State<LivePropertySlider>{
  late double live=widget.value;
  bool dragging=false;
  @override void didUpdateWidget(covariant LivePropertySlider old){super.didUpdateWidget(old);if(!dragging)live=widget.value;}
  @override Widget build(BuildContext context){
    final value=live.clamp(widget.min,widget.max).toDouble();
    final enabled=widget.enabled&&widget.max>widget.min;
    return Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      Row(children:[
        Expanded(child:Text(widget.label,maxLines:2,overflow:TextOverflow.ellipsis,style:const TextStyle(fontSize:12))),
        Tooltip(message:'Set exact ${widget.label}',child:InkWell(onTap:enabled?widget.onExact:null,borderRadius:BorderRadius.circular(6),child:Container(padding:const EdgeInsets.symmetric(horizontal:8,vertical:6),decoration:BoxDecoration(color:Theme.of(context).colorScheme.surfaceContainerHighest,borderRadius:BorderRadius.circular(6)),child:Text(
          value.toStringAsFixed(widget.integer?0:widget.max<=10?2:value==value.roundToDouble()?0:1),style:TextStyle(color:Theme.of(context).colorScheme.primary,fontSize:12))))),
        if(widget.onReset!=null)IconButton(tooltip:'Reset ${widget.label}',visualDensity:VisualDensity.compact,onPressed:enabled?widget.onReset:null,icon:const Icon(Icons.restart_alt,size:16)),
      ]),
      Slider(value:value,min:widget.min,max:widget.max,divisions:widget.integer&&enabled?(widget.max-widget.min).round():null,
        onChangeStart:enabled?(_){dragging=true;widget.onStart();}:null,
        onChanged:enabled?(v){setState(()=>live=v);widget.onLive(v);}:null,
        onChangeEnd:enabled?(_){dragging=false;widget.onEnd();}:null),
    ]);
  }
}

class PropertyStrip extends StatefulWidget{
  const PropertyStrip({super.key,required this.children});
  final List<Widget> children;
  @override State<PropertyStrip> createState()=>_PropertyStripState();
}
class _PropertyStripState extends State<PropertyStrip>{
  final controller=ScrollController();
  @override void dispose(){controller.dispose();super.dispose();}
  @override Widget build(BuildContext context){
    if(widget.children.isEmpty)return const SizedBox.shrink();
    final behavior=ScrollConfiguration.of(context).copyWith(
      dragDevices:{PointerDeviceKind.touch,PointerDeviceKind.mouse,PointerDeviceKind.stylus,PointerDeviceKind.trackpad,PointerDeviceKind.invertedStylus},
      scrollbars:false,
    );
    return ClipRect(child:ScrollConfiguration(behavior:behavior,child:SingleChildScrollView(
        controller:controller,primary:false,scrollDirection:Axis.horizontal,clipBehavior:Clip.hardEdge,
        physics:const ClampingScrollPhysics(),
        padding:const EdgeInsets.only(bottom:4),
        child:Row(mainAxisSize:MainAxisSize.min,children:[
          for(var i=0;i<widget.children.length;i++)...[
            if(i>0)const SizedBox(width:6),
            widget.children[i],
          ],
        ]),
    )));
  }
}

class DrawingDialog extends StatefulWidget{
  const DrawingDialog({super.key});
  @override State<DrawingDialog> createState()=>_DrawingDialogState();
}
class _DrawingDialogState extends State<DrawingDialog>{
  final paths=<List<List<double>>>[];
  @override Widget build(BuildContext context)=>AlertDialog(title:const Text('Freehand drawing'),content:SizedBox(width:300,height:300,child:LayoutBuilder(builder:(ctx,b){
    final s=math.min(b.maxWidth,b.maxHeight);
    List<double> pt(Offset p)=>[(p.dx/s-.5).clamp(-.5,.5).toDouble(),(p.dy/s-.5).clamp(-.5,.5).toDouble()];
    return Center(child:SizedBox.square(dimension:s,child:GestureDetector(onPanStart:(d)=>setState(()=>paths.add([pt(d.localPosition)])),onPanUpdate:(d)=>setState((){if(paths.isNotEmpty&&paths.last.length<4000)paths.last.add(pt(d.localPosition));}),child:CustomPaint(painter:DrawingPreview(paths),child:const ColoredBox(color:Colors.transparent)))));
  })),actions:[TextButton(onPressed:()=>setState(()=>paths.clear()),child:const Text('Clear')),TextButton(onPressed:()=>Navigator.pop(context),child:const Text('Cancel')),FilledButton(onPressed:()=>Navigator.pop(context,paths),child:const Text('Add'))]);
}
class DrawingPreview extends CustomPainter{
  DrawingPreview(this.paths);
  final List<List<List<double>>> paths;
  @override void paint(Canvas c,Size size){c.drawRect(Offset.zero&size,Paint()..color=const Color(0xff22262b));final p=Paint()..color=Colors.white..strokeWidth=4..strokeCap=StrokeCap.round..strokeJoin=StrokeJoin.round..style=PaintingStyle.stroke;
    for(final pts in paths){if(pts.isEmpty)continue;final path=Path()..moveTo((pts.first[0]+.5)*size.width,(pts.first[1]+.5)*size.height);for(final pt in pts.skip(1)){path.lineTo((pt[0]+.5)*size.width,(pt[1]+.5)*size.height);}c.drawPath(path,p);}
  }
  @override bool shouldRepaint(covariant DrawingPreview oldDelegate)=>true;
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
