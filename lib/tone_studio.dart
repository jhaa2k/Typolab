import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'cube_lut.dart';
import 'photo_optics.dart';
import 'photo_retouch.dart';
import 'dart:math' as math;
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image/image.dart' as img;

class ToneBand{
  const ToneBand({this.hue=0,this.saturation=0,this.lightness=0});
  final double hue,saturation,lightness;
  bool get active=>hue!=0||saturation!=0||lightness!=0;
  Map<String,dynamic> toJson()=>{'hue':hue,'saturation':saturation,'lightness':lightness};
  factory ToneBand.fromJson(dynamic raw){
    double get(String key,double min,double max){final x=raw is Map?raw[key]:null;return x is num&&x.isFinite?x.toDouble().clamp(min,max).toDouble():0;}
    return ToneBand(hue:get('hue',-90,90),saturation:get('saturation',-1,1),lightness:get('lightness',-1,1));
  }
}
class ToneRecipe{
  const ToneRecipe({this.black=0,this.white=1,this.gamma=1,this.curve=const [.25,.5,.75],this.redCurve=const [.25,.5,.75],this.greenCurve=const [.25,.5,.75],this.blueCurve=const [.25,.5,.75],this.lutData='',this.lutName='',this.lutIntensity=1,this.band=0,this.hue=0,this.saturation=0,this.lightness=0,this.bands,this.optics=const PhotoOptics(),this.balance=const PhotoBalance(),this.detail=const PhotoDetail(),this.retouch=const []});
  final double black,white,gamma,hue,saturation,lightness;
  final List<double> curve,redCurve,greenCurve,blueCurve;
  final String lutData,lutName;
  final double lutIntensity;
  final int band;
  final List<ToneBand>? bands;
  final PhotoOptics optics;final PhotoBalance balance;final PhotoDetail detail;final List<RetouchDab> retouch;
  List<ToneBand> get effectiveBands=>bands??List.generate(6,(i)=>i==band?ToneBand(hue:hue,saturation:saturation,lightness:lightness):const ToneBand());
  Map<String,dynamic> toJson()=>{'black':black,'white':white,'gamma':gamma,'curve':curve,'redCurve':redCurve,'greenCurve':greenCurve,'blueCurve':blueCurve,'lutData':lutData,'lutName':lutName,'lutIntensity':lutIntensity,'band':band,'hue':hue,'saturation':saturation,'lightness':lightness,'bands':effectiveBands.map((b)=>b.toJson()).toList(),'optics':optics.toJson(),'balance':balance.toJson(),'detail':detail.toJson(),'retouch':retouch.map((d)=>d.toJson()).toList()};
  factory ToneRecipe.fromJson(dynamic data){
    if(data is! Map)return const ToneRecipe();
    double n(String key,double fallback,double lo,double hi){final v=data[key];return v is num&&v.isFinite?v.toDouble().clamp(lo,hi).toDouble():fallback;}
    final black=n('black',0,0,.95),white=n('white',1,black+.01,1);
    List<double> points(String key){final raw=data[key];return raw is List&&raw.length==3&&raw.every((v)=>v is num&&v.isFinite)?(raw.map((v)=>(v as num).toDouble().clamp(0,1).toDouble()).toList()..sort()):[.25,.5,.75];}
    final dataValue=data['lutData'],nameValue=data['lutName'],rawBands=data['bands'];
    return ToneRecipe(black:black,white:white,gamma:n('gamma',1,.2,3),curve:points('curve'),redCurve:points('redCurve'),greenCurve:points('greenCurve'),blueCurve:points('blueCurve'),lutData:dataValue is String&&dataValue.length<=maxCubeTextLength?dataValue:'',lutName:nameValue is String?nameValue.substring(0,math.min(120,nameValue.length)):'',lutIntensity:n('lutIntensity',1,0,1),band:n('band',0,0,5).round(),hue:n('hue',0,-90,90),saturation:n('saturation',0,-1,1),lightness:n('lightness',0,-1,1),bands:rawBands is List&&rawBands.length==6?rawBands.map(ToneBand.fromJson).toList():null,optics:PhotoOptics.fromJson(data['optics']),balance:PhotoBalance.fromJson(data['balance']),detail:PhotoDetail.fromJson(data['detail']),retouch:readRetouchDabs(data['retouch']));
  }
}
double _unit(num x)=>x.clamp(0,1).toDouble();
int _byte(num x)=>(x*255).round().clamp(0,255).toInt();
List<int> channelTable(List<double> curve){
  final points=[0.0,...curve,1.0];
  return List.generate(256,(i){final x=i/255*4,s=math.min(3,x.floor()),t=x-s;return _byte(points[s]+(points[s+1]-points[s])*t);});
}
List<int> toneTable(ToneRecipe raw){
  final r=ToneRecipe.fromJson(raw.toJson()),points=[0.0,...r.curve,1.0];
  return List.generate(256,(i){
    final x=math.pow(_unit((i/255-r.black)/(r.white-r.black)),1/r.gamma).toDouble()*4;
    final segment=math.min(3,x.floor()),t=x-segment;
    return _byte(points[segment]+(points[segment+1]-points[segment])*t);
  });
}
class ToneJob{
  const ToneJob(this.source,this.recipe);
  final Uint8List source;final ToneRecipe recipe;
}
class ToneRender{
  const ToneRender(this.bytes,this.histogram);
  final Uint8List bytes;final List<int> histogram;
}
img.Image _decode(Uint8List source){
  if(source.length>48*1024*1024)throw const FormatException('Photo exceeds 48 MB');
  final decoder=img.findDecoderForData(source),info=decoder?.startDecode(source);
  if(decoder==null||info==null||info.width<1||info.height<1||info.width*info.height>12000000)throw const FormatException('Use a supported image up to 12 megapixels');
  final frame=decoder.decodeFrame(0);
  if(frame==null)throw const FormatException('Could not decode photo');
  return img.bakeOrientation(frame);
}
Uint8List toneThumbnail(Uint8List source){
  final image=_decode(source);
  final scaled=math.max(image.width,image.height)<=480?image:image.width>=image.height?img.copyResize(image,width:480,interpolation:img.Interpolation.linear):img.copyResize(image,height:480,interpolation:img.Interpolation.linear);
  return img.encodePng(scaled);
}
ToneRender renderTone(ToneJob job){
  final source=_decode(job.source),r=ToneRecipe.fromJson(job.recipe.toJson()),table=toneTable(r);
  final rt=channelTable(r.redCurve),gt=channelTable(r.greenCurve),bt=channelTable(r.blueCurve);
  final lut=r.lutData.isNotEmpty&&r.lutIntensity>0?parseCube(r.lutData):null;
  final out=img.Image(width:source.width,height:source.height,numChannels:4);
  final optics=r.optics.active?OpticalSampler(source,r.optics):null;
  final balance=r.balance.active?BalanceTransform(r.balance):null;
  final bands=r.effectiveBands,selective=bands.any((b)=>b.active),histogram=List<int>.filled(64,0);
  for(var y=0;y<source.height;y++){for(var x=0;x<source.width;x++){
    final p=source.getPixel(x,y);
    final pixel=optics?.sample(x,y)??(p.rNormalized.toDouble(),p.gNormalized.toDouble(),p.bNormalized.toDouble(),p.aNormalized.toDouble());
    final alpha=_byte(pixel.$4);
    var red=rt[table[_byte(pixel.$1)]]/255,green=gt[table[_byte(pixel.$2)]]/255,blue=bt[table[_byte(pixel.$3)]]/255;
    if(selective&&alpha>0){
      final high=math.max(red,math.max(green,blue)),low=math.min(red,math.min(green,blue)),delta=high-low;
      var light=(high+low)/2;
      if(delta>1e-6){
        var h=(high==red?((green-blue)/delta)%6:high==green?(blue-red)/delta+2:(red-green)/delta+4)*60;
        h=(h+360)%360;
        var sat=delta/(1-(2*light-1).abs());
        double hueShift=0,satShift=0,lightShift=0;
        for(var i=0;i<6;i++){
          final band=bands[i];if(!band.active)continue;
          final distance=(((h-i*60+540)%360)-180).abs(),t=_unit(1-distance/60),weight=t*t*(3-2*t);
          hueShift+=band.hue*weight;satShift+=band.saturation*weight;lightShift+=band.lightness*weight;
        }
        h=(h+hueShift+360)%360;sat=_unit(sat+satShift);light=_unit(light+lightShift);
        final chroma=(1-(2*light-1).abs())*sat,q=h/60,second=chroma*(1-(q%2-1).abs()),m=light-chroma/2;
        final (rr,gg,bb)=switch(q.floor()){0=>(chroma,second,0.0),1=>(second,chroma,0.0),2=>(0.0,chroma,second),3=>(0.0,second,chroma),4=>(second,0.0,chroma),_=>(chroma,0.0,second)};
        red=rr+m;green=gg+m;blue=bb+m;
      }
    }
    if(balance!=null&&alpha>0){final graded=balance.apply(red,green,blue);red=graded.$1;green=graded.$2;blue=graded.$3;}
    if(lut!=null&&alpha>0){final mapped=lut.sample(red,green,blue);red+=(mapped.$1-red)*r.lutIntensity;green+=(mapped.$2-green)*r.lutIntensity;blue+=(mapped.$3-blue)*r.lutIntensity;}
    out.setPixelRgba(x,y,_byte(red),_byte(green),_byte(blue),alpha);
    if(alpha>0)histogram[((.2126*red+.7152*green+.0722*blue)*63).round().clamp(0,63).toInt()]++;
  }}
  final detailed=r.detail.active?renderDetail(out,r.detail):out;
  final finalImage=r.retouch.isNotEmpty?renderRetouch(detailed,r.retouch):detailed;
  if(!identical(finalImage,out)){
    histogram.fillRange(0,64,0);
    for(final p in finalImage){if(p.aNormalized>0){histogram[((.2126*p.rNormalized+.7152*p.gNormalized+.0722*p.bNormalized)*63).round().clamp(0,63).toInt()]++;}}
  }
  return ToneRender(img.encodePng(finalImage),histogram);
}
class ToneStudioDialog extends StatefulWidget{
  const ToneStudioDialog({super.key,required this.source,required this.initial});
  final Uint8List source;final ToneRecipe initial;
  @override State<ToneStudioDialog> createState()=>_ToneStudioDialogState();
}
class _ToneStudioDialogState extends State<ToneStudioDialog>{
  late ToneRecipe recipe=widget.initial;
  Uint8List? thumbnail,preview;
  List<int> histogram=const [];
  String section='Levels',curveChannel='Master';
  int balanceRange=1;
  bool pickSource=true,heal=false;
  Offset? sourcePoint,strokeOrigin,cursor;
  double brushRadius=.025,brushSoftness=.7,brushOpacity=1;
  final draft=<RetouchDab>[];
  int strokeId=0;
  void editDetail(String key,double value)=>edit({'detail':{...recipe.detail.toJson(),key:value}});
  void undoRetouch(){if(recipe.retouch.isEmpty)return;final id=recipe.retouch.last.stroke;edit({'retouch':recipe.retouch.where((d)=>d.stroke!=id).map((d)=>d.toJson()).toList()});}
  void editOptics(String key,dynamic value)=>edit({'optics':{...recipe.optics.toJson(),key:value}});
  void editBalance(String key,dynamic value)=>edit({'balance':{...recipe.balance.toJson(),key:value}});
  void editBalanceChannel(int channel,double value){final values=List<double>.of(recipe.balance.channels);values[balanceRange*3+channel]=value;editBalance('channels',values);}
  bool importingLut=false;
  late int selectedBand=recipe.band;
  ToneBand get currentBand=>recipe.effectiveBands[selectedBand];
  void editBand(String key,double value){final values=recipe.effectiveBands.map((b)=>b.toJson()).toList();values[selectedBand][key]=value;edit({'bands':values,'band':selectedBand});}
  String? lutError;
  String get curveKey=>switch(curveChannel){'Red'=>'redCurve','Green'=>'greenCurve','Blue'=>'blueCurve',_=>'curve'};
  List<double> get selectedCurve=>switch(curveChannel){'Red'=>recipe.redCurve,'Green'=>recipe.greenCurve,'Blue'=>recipe.blueCurve,_=>recipe.curve};
  Future<void> importLut()async{
    if(importingLut)return;
    setState((){importingLut=true;lutError=null;});
    try{
      final picked=await FilePicker.platform.pickFiles(type:FileType.custom,allowedExtensions:['cube'],withData:false);
      if(picked==null||!mounted)return;
      final file=picked.files.single;
      if(file.path==null||file.size>maxCubeTextLength)throw const FormatException('LUT exceeds 2 MB or cannot be read');
      final disk=File(file.path!);
      if(await disk.length()>maxCubeTextLength)throw const FormatException('LUT exceeds 2 MB');
      final source=utf8.decode(await disk.readAsBytes());
      final size=await compute(validateCube,source);
      if(!mounted)return;
      edit({'lutData':source,'lutName':'${file.name} · $size³','lutIntensity':1.0});
    }catch(e){if(mounted)setState(()=>lutError=e.toString());}
    finally{if(mounted)setState(()=>importingLut=false);}
  }
  String? error;
  bool original=false,running=false,queued=false;
  Timer? debounce;
  int revision=0;
  @override void initState(){super.initState();strokeId=recipe.retouch.fold<int>(0,(id,d)=>math.max(id,d.stroke+1));prepare();}
  Future<void> prepare()async{
    try{final result=await compute(toneThumbnail,widget.source);if(!mounted)return;final info=img.PngDecoder().startDecode(result);if(info!=null)previewSize=Size(info.width.toDouble(),info.height.toDouble());setState(()=>thumbnail=result);refresh();}
    catch(e){if(mounted)setState(()=>error=e.toString());}
  }
  void edit(Map<String,dynamic> values){
    setState(()=>recipe=ToneRecipe.fromJson({...recipe.toJson(),...values}));
    revision++;debounce?.cancel();debounce=Timer(const Duration(milliseconds:180),refresh);
  }
  Future<void> refresh()async{
    final source=thumbnail;if(source==null||!mounted)return;
    if(running){queued=true;return;}
    running=true;final version=revision;
    try{final result=await compute(renderTone,ToneJob(source,recipe));if(mounted&&version==revision)setState((){preview=result.bytes;histogram=result.histogram;error=null;});}
    catch(e){if(mounted&&version==revision)setState(()=>error=e.toString());}
    finally{running=false;if(mounted&&queued){queued=false;refresh();}}
  }
  Offset? normalized(Offset p,Size size,Size imageSize){
    final fitted=applyBoxFit(BoxFit.contain,imageSize,size).destination,rect=Alignment.center.inscribe(fitted,Offset.zero&size);
    if(!rect.contains(p))return null;
    return Offset((p.dx-rect.left)/rect.width,(p.dy-rect.top)/rect.height);
  }
  void startStroke(Offset p){
    if(pickSource||sourcePoint==null){setState((){sourcePoint=p;pickSource=false;cursor=null;});return;}
    strokeOrigin=p;draft.clear();addDab(p);
  }
  void addDab(Offset p){
    final origin=strokeOrigin,source=sourcePoint;if(origin==null||source==null)return;
    final last=draft.lastOrNull;
    final aspect=previewSize.width/previewSize.height;
    final sx=aspect>=1?aspect:1.0,sy=aspect>=1?1.0:1/aspect;
    final start=last==null?p:Offset(last.x,last.y);
    final length=math.sqrt(math.pow((p.dx-start.dx)*sx,2)+math.pow((p.dy-start.dy)*sy,2));
    final count=last==null?1:math.min(240,math.max(1,(length/(brushRadius*.6)).ceil()));
    if(last!=null&&length<brushRadius*.25)return;
    setState((){
      for(var i=1;i<=count&&recipe.retouch.length+draft.length<maxRetouchDabs;i++){
        final target=Offset.lerp(start,p,i/count)!,sample=source+target-origin;
        if(sample.dx<0||sample.dx>1||sample.dy<0||sample.dy>1)continue;
        draft.add(RetouchDab(x:target.dx,y:target.dy,sx:sample.dx,sy:sample.dy,radius:brushRadius,softness:brushSoftness,opacity:brushOpacity,heal:heal,stroke:strokeId));
      }
      cursor=p;
    });
  }
  void finishStroke(){
    if(draft.isNotEmpty){final values=[...recipe.retouch,...draft].map((d)=>d.toJson()).toList();draft.clear();strokeId++;edit({'retouch':values});}
    setState(()=>strokeOrigin=null);
  }
  Size previewSize=const Size(1,1);
  Widget photoPreview(Uint8List bytes){
    if(section!='Retouch'||thumbnail==null)return Image.memory(bytes,fit:BoxFit.contain,gaplessPlayback:true);
    return LayoutBuilder(builder:(ctx,b){
      final size=Size(b.maxWidth,b.maxHeight);
      return GestureDetector(behavior:HitTestBehavior.opaque,
        onTapUp:(d){final p=normalized(d.localPosition,size,previewSize);if(p!=null){startStroke(p);finishStroke();}},
        onPanStart:(d){final p=normalized(d.localPosition,size,previewSize);if(p!=null)startStroke(p);},
        onPanUpdate:(d){final p=normalized(d.localPosition,size,previewSize);if(p!=null)addDab(p);},
        onPanEnd:(_)=>finishStroke(),onPanCancel:finishStroke,
        child:Stack(fit:StackFit.expand,children:[
          Image.memory(bytes,fit:BoxFit.contain,gaplessPlayback:true),
          IgnorePointer(child:CustomPaint(painter:_RetouchMarkers(previewSize,sourcePoint,cursor,brushRadius))),
        ]));
    });
  }
  @override void dispose(){debounce?.cancel();super.dispose();}
  Widget control(String label,double v,double min,double max,ValueChanged<double> change)=>Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
    Text('$label · ${v.toStringAsFixed(2)}',style:const TextStyle(fontSize:12)),
    Slider(min:min,max:max,value:v.clamp(min,max).toDouble(),onChanged:change),
  ]);
  @override Widget build(BuildContext context){
    final bytes=original?thumbnail:preview??thumbnail;
    final h=MediaQuery.sizeOf(context).height;
    return AlertDialog(
      insetPadding:const EdgeInsets.symmetric(horizontal:12,vertical:10),title:const Text('Tone studio'),
      content:SizedBox(width:390,height:(h*.57).clamp(100,490).toDouble(),child:Column(children:[
        Expanded(flex:2,child:bytes==null?Center(child:Text(error??'Preparing preview…')):photoPreview(bytes)),
        if(h>=400)SizedBox(height:42,width:double.infinity,child:CustomPaint(painter:_Histogram(histogram,Theme.of(context).colorScheme.primary))),
        SizedBox(height:48,child:ListView(scrollDirection:Axis.horizontal,children:[
          for(final name in ['Levels','Curve','HSL','Balance','Optics','Detail','Retouch','LUT'])Padding(padding:const EdgeInsets.only(right:5),child:ChoiceChip(label:Text(name),selected:section==name,onSelected:(_)=>setState((){section=name;if(name=='Retouch')original=false;}))),
          FilterChip(label:const Text('Original'),selected:original,onSelected:section=='Retouch'?null:(v)=>setState(()=>original=v)),
        ])),
        Expanded(flex:3,child:ListView(key:ValueKey(section),children:[
          if(error!=null)Text(error!,style:TextStyle(color:Theme.of(context).colorScheme.error)),
          if(section=='Levels')...[
            control('Black point',recipe.black,0,.95,(v)=>edit({'black':math.min(v,recipe.white-.01)})),
            control('White point',recipe.white,.01,1,(v)=>edit({'white':math.max(v,recipe.black+.01)})),
            control('Gamma',recipe.gamma,.2,3,(v)=>edit({'gamma':v})),
          ]else if(section=='Curve')...[
            SizedBox(height:46,child:ListView(scrollDirection:Axis.horizontal,children:[for(final name in ['Master','Red','Green','Blue'])Padding(padding:const EdgeInsets.only(right:5),child:ChoiceChip(label:Text(name),selected:curveChannel==name,onSelected:(_)=>setState(()=>curveChannel=name)))])),
            SizedBox(height:90,child:CustomPaint(painter:_CurvePreview(selectedCurve,switch(curveChannel){'Red'=>Colors.redAccent,'Green'=>Colors.greenAccent,'Blue'=>Colors.blueAccent,_=>Theme.of(context).colorScheme.primary}))),
            for(var i=0;i<3;i++)control(['Shadows','Midtones','Highlights'][i],selectedCurve[i],0,1,(v){final points=List<double>.of(selectedCurve);points[i]=v.clamp(i==0?0:points[i-1],i==2?1:points[i+1]).toDouble();edit({curveKey:points});}),
            TextButton(onPressed:()=>edit({curveKey:[.25,.5,.75]}),child:const Text('Reset channel')),
          ]else if(section=='Balance')...[
            const Text('Color balance',style:TextStyle(fontWeight:FontWeight.w600)),
            SizedBox(height:48,child:ListView(scrollDirection:Axis.horizontal,children:[
              for(var i=0;i<3;i++)Padding(padding:const EdgeInsets.only(right:5),child:ChoiceChip(label:Text(['Shadows','Midtones','Highlights'][i]),selected:balanceRange==i,onSelected:(_)=>setState(()=>balanceRange=i))),
            ])),
            for(var i=0;i<3;i++)control(['Cyan / Red','Magenta / Green','Yellow / Blue'][i],recipe.balance.channels[balanceRange*3+i],-1,1,(v)=>editBalanceChannel(i,v)),
            SwitchListTile(contentPadding:EdgeInsets.zero,title:const Text('Preserve luminance'),value:recipe.balance.preserveLuma,onChanged:(v)=>editBalance('preserveLuma',v)),
            const Divider(),const Text('Split toning',style:TextStyle(fontWeight:FontWeight.w600)),
            control('Shadow hue',recipe.balance.shadowHue,0,360,(v)=>editBalance('shadowHue',v)),
            control('Shadow intensity',recipe.balance.shadowStrength,0,1,(v)=>editBalance('shadowStrength',v)),
            control('Highlight hue',recipe.balance.highlightHue,0,360,(v)=>editBalance('highlightHue',v)),
            control('Highlight intensity',recipe.balance.highlightStrength,0,1,(v)=>editBalance('highlightStrength',v)),
            control('Tonal balance',recipe.balance.split,-1,1,(v)=>editBalance('split',v)),
            TextButton(onPressed:()=>edit({'balance':const PhotoBalance().toJson()}),child:const Text('Reset balance')),
          ]else if(section=='Optics')...[
            const Text('Lens distortion',style:TextStyle(fontWeight:FontWeight.w600)),
            control('Distortion',recipe.optics.distortion,-.6,.6,(v)=>editOptics('distortion',v)),
            control('Zoom compensation',recipe.optics.zoom,1,2,(v)=>editOptics('zoom',v)),
            control('Chromatic aberration',recipe.optics.aberration,-.04,.04,(v)=>editOptics('aberration',v)),
            const Divider(),const Text('Radial blur',style:TextStyle(fontWeight:FontWeight.w600)),
            SizedBox(height:48,child:ListView(scrollDirection:Axis.horizontal,children:[
              for(final mode in ['Zoom','Spin'])Padding(padding:const EdgeInsets.only(right:5),child:ChoiceChip(label:Text(mode),selected:recipe.optics.mode==mode,onSelected:(_)=>editOptics('mode',mode))),
            ])),
            control('Blur strength',recipe.optics.blur,0,1,(v)=>editOptics('blur',v)),
            control('Center X',recipe.optics.centerX,0,1,(v)=>editOptics('centerX',v)),
            control('Center Y',recipe.optics.centerY,0,1,(v)=>editOptics('centerY',v)),
            SwitchListTile(contentPadding:EdgeInsets.zero,title:const Text('Transparent outside image'),value:recipe.optics.transparent,onChanged:(v)=>editOptics('transparent',v)),
            TextButton(onPressed:()=>edit({'optics':const PhotoOptics().toJson()}),child:const Text('Reset optics')),
            const Text('Five-tap radial blur; full-size processing may take longer on large photos. Original source is retained.',style:TextStyle(fontSize:11)),
          ]else if(section=='Detail')...[
            const Text('Edge-aware smoothing',style:TextStyle(fontWeight:FontWeight.w600)),
            control('Noise reduction',recipe.detail.denoise,0,1,(v)=>editDetail('denoise',v)),
            control('Edge protection',recipe.detail.edge,0,1,(v)=>editDetail('edge',v)),
            const Divider(),const Text('Unsharp mask',style:TextStyle(fontWeight:FontWeight.w600)),
            control('Amount',recipe.detail.sharp,0,2,(v)=>editDetail('sharp',v)),
            control('Radius (% short side)',recipe.detail.radius*100,.1,1,(v)=>editDetail('radius',v/100)),
            control('Threshold',recipe.detail.threshold,0,.2,(v)=>editDetail('threshold',v)),
            TextButton(onPressed:()=>edit({'detail':const PhotoDetail().toJson()}),child:const Text('Reset detail')),
            const Text('Local four-neighbor detail filter; radius scales with image size. Alpha remains unchanged.',style:TextStyle(fontSize:11)),
          ]else if(section=='Retouch')...[
            Text(pickSource||sourcePoint==null?'Tap the preview to choose a source point.':'Paint over the target area. The source offset follows each stroke.',style:const TextStyle(fontSize:12)),
            Wrap(spacing:6,runSpacing:4,children:[
              ChoiceChip(label:const Text('Clone'),selected:!heal,onSelected:(_)=>setState(()=>heal=false)),
              ChoiceChip(label:const Text('Heal'),selected:heal,onSelected:(_)=>setState(()=>heal=true)),
              ActionChip(avatar:const Icon(Icons.colorize,size:18),label:const Text('Pick source'),onPressed:()=>setState(()=>pickSource=true)),
              ActionChip(label:const Text('Undo stroke'),onPressed:recipe.retouch.isEmpty?null:undoRetouch),
            ]),
            control('Brush radius (% short side)',brushRadius*100,.5,6,(v)=>setState(()=>brushRadius=v/100)),
            control('Softness',brushSoftness,0,1,(v)=>setState(()=>brushSoftness=v)),
            control('Opacity',brushOpacity,0,1,(v)=>setState(()=>brushOpacity=v)),
            Text('${recipe.retouch.length} / $maxRetouchDabs brush samples',style:const TextStyle(fontSize:11)),
            TextButton(onPressed:()=>edit({'retouch':[]}),child:const Text('Clear retouch strokes')),
            const Text('Source is the graded image before retouching. Healing approximately matches local brightness. Changes preview after each stroke; use a new source for another area.',style:TextStyle(fontSize:11)),
          ]else if(section=='LUT')...[
            OutlinedButton.icon(onPressed:importingLut?null:importLut,icon:const Icon(Icons.file_open),label:Text(importingLut?'Reading LUT…':'Import .cube LUT')),
            if(lutError!=null)Text(lutError!,style:TextStyle(color:Theme.of(context).colorScheme.error)),
            if(recipe.lutData.isNotEmpty)...[
              Text(recipe.lutName,maxLines:2,overflow:TextOverflow.ellipsis),
              control('LUT intensity',recipe.lutIntensity,0,1,(v)=>edit({'lutIntensity':v})),
              TextButton(onPressed:()=>edit({'lutData':'','lutName':'','lutIntensity':1.0}),child:const Text('Remove LUT')),
            ],
            const Text('3D .cube, 2–33 grid points per axis. Local processing only.',style:TextStyle(fontSize:11)),
          ]else...[
            const Text('Independent selective hue ranges'),
            SizedBox(height:46,child:ListView(scrollDirection:Axis.horizontal,children:[
              for(var i=0;i<6;i++)Padding(padding:const EdgeInsets.only(right:5),child:ChoiceChip(label:Text(['Red','Yellow','Green','Cyan','Blue','Magenta'][i]),selected:selectedBand==i,onSelected:(_)=>setState(()=>selectedBand=i))),
            ])),
            control('Hue shift',currentBand.hue,-90,90,(v)=>editBand('hue',v)),
            control('Saturation',currentBand.saturation,-1,1,(v)=>editBand('saturation',v)),
            control('Lightness',currentBand.lightness,-1,1,(v)=>editBand('lightness',v)),
            TextButton(onPressed:(){final values=recipe.effectiveBands.map((b)=>b.toJson()).toList();values[selectedBand]=const ToneBand().toJson();edit({'bands':values});},child:const Text('Reset range')),
          ],
        ])),
      ])),
      actions:[TextButton(onPressed:()=>edit(const ToneRecipe().toJson()),child:const Text('Reset')),TextButton(onPressed:()=>Navigator.pop(context),child:const Text('Cancel')),FilledButton(onPressed:thumbnail==null||importingLut?null:()=>Navigator.pop(context,recipe),child:const Text('Apply'))],
    );
  }
}
class _RetouchMarkers extends CustomPainter{
  _RetouchMarkers(this.image,this.source,this.cursor,this.radius);
  final Size image;final Offset? source,cursor;final double radius;
  @override void paint(Canvas c,Size size){
    final rect=Alignment.center.inscribe(applyBoxFit(BoxFit.contain,image,size).destination,Offset.zero&size);
    final r=rect.shortestSide*radius;
    void marker(Offset? point,Color color){
      if(point==null)return;final p=Offset(rect.left+rect.width*point.dx,rect.top+rect.height*point.dy);
      c.drawCircle(p,r,Paint()..style=PaintingStyle.stroke..strokeWidth=2..color=color);
      c.drawLine(p-const Offset(5,0),p+const Offset(5,0),Paint()..color=color);
      c.drawLine(p-const Offset(0,5),p+const Offset(0,5),Paint()..color=color);
    }
    marker(source,Colors.cyanAccent);marker(cursor,Colors.white);
  }
  @override bool shouldRepaint(covariant _RetouchMarkers old)=>old.image!=image||old.source!=source||old.cursor!=cursor||old.radius!=radius;
}
class _Histogram extends CustomPainter{
  _Histogram(this.values,this.color);final List<int> values;final Color color;
  @override void paint(Canvas c,Size size){
    if(values.isEmpty)return;final peak=values.reduce(math.max);if(peak==0)return;
    final w=size.width/values.length,paint=Paint()..color=color.withOpacity(.7);
    for(var i=0;i<values.length;i++){final h=math.sqrt(values[i]/peak)*size.height;c.drawRect(Rect.fromLTWH(i*w,size.height-h,math.max(1.0,w-1),h),paint);}
  }
  @override bool shouldRepaint(covariant _Histogram old)=>old.values!=values||old.color!=color;
}
class _CurvePreview extends CustomPainter{
  _CurvePreview(this.points,this.color);final List<double> points;final Color color;
  @override void paint(Canvas c,Size size){
    final guide=Paint()..color=Colors.white24..strokeWidth=1;
    c.drawLine(Offset(0,size.height),Offset(size.width,0),guide);
    final p=Path()..moveTo(0,size.height);
    for(var i=0;i<3;i++){p.lineTo(size.width*(i+1)/4,size.height*(1-points[i]));}
    p.lineTo(size.width,0);c.drawPath(p,Paint()..color=color..strokeWidth=2..style=PaintingStyle.stroke);
  }
  @override bool shouldRepaint(covariant _CurvePreview old)=>old.points!=points||old.color!=color;
}
