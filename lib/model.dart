import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/material.dart';

const accent = Color(0xffb9f56a);
const blends = [BlendMode.srcOver, BlendMode.multiply, BlendMode.screen,
  BlendMode.overlay, BlendMode.darken, BlendMode.lighten, BlendMode.colorDodge,
  BlendMode.colorBurn, BlendMode.hardLight, BlendMode.softLight,
  BlendMode.difference, BlendMode.exclusion, BlendMode.hue,
  BlendMode.saturation, BlendMode.color, BlendMode.luminosity];

class Layer {
  Layer(this.id, this.type, this.name, this.x, this.y);
  String id, type, name;
  String text = 'YOUR TEXT', font = 'sans-serif', shape = 'Rectangle', asset = '', group = '';
  double x, y, w = 400, h = 240, size = 100, scale = 1, rotation = 0,
      opacity = 1, spacing = 0, leading = 1.2, radius = 0, stroke = 0,
      shadow = 0, shadowX = 8, shadowY = 12, blur = 0, curve = 0,
      depth = 0, tiltX = 0, tiltY = 0, gradientAngle = 0, light = 135,
      brightness = 100, contrast = 100, saturation = 100, hue = 0, glass = 0;
  int fill = 0xffffffff, fill2 = 0xffb9f56a, strokeColor = 0xff000000,
      shadowColor = 0x99000000, depthColor = 0xff404040, weight = 7, align = 1, blend = 0;
  bool visible = true, locked = false, flipX = false, flipY = false,
      gradient = false, italic = false, underline = false, contain = false;
  Map<String,dynamic> extra={};
  double number(String k,double fallback,[double lo=-10000,double hi=10000]) {
    final v=extra[k];return v is num&&v.isFinite?v.toDouble().clamp(lo,hi).toDouble():fallback;
  }
  bool flag(String k)=>extra[k]==true;
  String option(String k,String fallback)=>extra[k] is String?extra[k] as String:fallback;
  int color(String k,int fallback)=>extra[k] is int?(extra[k] as int).clamp(0,0xffffffff).toInt():fallback;
  List<Map<String,dynamic>> effects(String k)=>extra[k] is List?(extra[k] as List).whereType<Map>().take(12).map((e)=>Map<String,dynamic>.from(e)).toList():[];
  Map<String,dynamic> toJson() => {
    'extra':extra,
    'id':id,'type':type,'name':name,'text':text,'font':font,'shape':shape,'asset':asset,'group':group,
    'x':x,'y':y,'w':w,'h':h,'size':size,'scale':scale,'rotation':rotation,'opacity':opacity,
    'spacing':spacing,'leading':leading,'radius':radius,'stroke':stroke,'shadow':shadow,
    'shadowX':shadowX,'shadowY':shadowY,'blur':blur,'curve':curve,'depth':depth,'tiltX':tiltX,'tiltY':tiltY,
    'gradientAngle':gradientAngle,'light':light,'brightness':brightness,'contrast':contrast,'saturation':saturation,
    'hue':hue,'glass':glass,'fill':fill,'fill2':fill2,'strokeColor':strokeColor,'shadowColor':shadowColor,
    'depthColor':depthColor,'weight':weight,'align':align,'blend':blend,'visible':visible,'locked':locked,
    'flipX':flipX,'flipY':flipY,'gradient':gradient,'italic':italic,'underline':underline,'contain':contain
  };
  factory Layer.fromJson(Map<String,dynamic> j) {
    double d(String k,double v,double lo,double hi) => (j[k] is num && (j[k] as num).isFinite) ? (j[k] as num).toDouble().clamp(lo,hi).toDouble() : v;
    int i(String k,int v,int lo,int hi) => j[k] is int ? (j[k] as int).clamp(lo,hi).toInt() : v;
    String s(String k,String v) => j[k] is String ? j[k] as String : v;
    bool b(String k,bool v) => j[k] is bool ? j[k] as bool : v;
    final l=Layer(s('id',''),s('type','text'),s('name','Layer'),d('x',0,-32000,32000),d('y',0,-32000,32000));
    if(l.id.isEmpty || !['text','shape','image','sticker','brush','qr'].contains(l.type)) throw const FormatException('Invalid layer');
    l.extra=j['extra'] is Map?Map<String,dynamic>.from(j['extra'] as Map):{};
    return l..text=s('text','YOUR TEXT')..font=s('font','sans-serif')..shape=s('shape','Rectangle')
      ..asset=s('asset','')..group=s('group','')..w=d('w',400,1,8192)..h=d('h',240,1,8192)
      ..size=d('size',100,8,600)..scale=d('scale',1,.05,10)..rotation=d('rotation',0,-360,360)
      ..opacity=d('opacity',1,0,1)..spacing=d('spacing',0,-20,100)..leading=d('leading',1.2,.5,3)
      ..radius=d('radius',0,0,2048)..stroke=d('stroke',0,0,40)..shadow=d('shadow',0,0,100)
      ..shadowX=d('shadowX',8,-150,150)..shadowY=d('shadowY',12,-150,150)..blur=d('blur',0,0,60)
      ..curve=d('curve',0,-180,180)..depth=d('depth',0,0,60)..tiltX=d('tiltX',0,-60,60)..tiltY=d('tiltY',0,-60,60)
      ..gradientAngle=d('gradientAngle',0,0,360)..light=d('light',135,0,360)..brightness=d('brightness',100,0,200)
      ..contrast=d('contrast',100,0,200)..saturation=d('saturation',100,0,200)..hue=d('hue',0,0,360)..glass=d('glass',0,0,60)
      ..fill=i('fill',0xffffffff,0,0xffffffff)..fill2=i('fill2',0xffb9f56a,0,0xffffffff)
      ..strokeColor=i('strokeColor',0xff000000,0,0xffffffff)..shadowColor=i('shadowColor',0x99000000,0,0xffffffff)
      ..depthColor=i('depthColor',0xff404040,0,0xffffffff)..weight=i('weight',7,0,8)..align=i('align',1,0,3)..blend=i('blend',0,0,blends.length-1)
      ..visible=b('visible',true)..locked=b('locked',false)..flipX=b('flipX',false)..flipY=b('flipY',false)
      ..gradient=b('gradient',false)..italic=b('italic',false)..underline=b('underline',false)..contain=b('contain',false);
  }
}

class Project {
  Project();
  int width=1080,height=1350,bg=0xff15191e;
  String name='Untitled design';
  bool transparent=false;
  List<Layer> layers=[];
  Map<String,dynamic> extra={};
  double number(String k,double fallback,[double lo=-10000,double hi=10000]){final v=extra[k];return v is num&&v.isFinite?v.toDouble().clamp(lo,hi).toDouble():fallback;}
  bool flag(String k)=>extra[k]==true;
  int color(String k,int fallback)=>extra[k] is int?(extra[k] as int).clamp(0,0xffffffff).toInt():fallback;
  final Map<String,String> assets={},fonts={};
  Map<String,dynamic> document()=>{'width':width,'height':height,'bg':bg,'name':name,'transparent':transparent,'extra':extra,'layers':layers.map((l)=>l.toJson()).toList()};
  String snapshot()=>jsonEncode(document());
  void restore(String json) {
    final j=jsonDecode(json) as Map<String,dynamic>;
    final w=j['width'] as int,h=j['height'] as int;
    if(w<16||h<16||w>8192||h>8192) throw const FormatException('Canvas must be 16–8192 px');
    final ls=(j['layers'] as List).map((e)=>Layer.fromJson(Map<String,dynamic>.from(e as Map))).toList();
    if(ls.length>200||ls.map((l)=>l.id).toSet().length!=ls.length) throw const FormatException('Invalid layer stack');
    width=w;height=h;bg=j['bg'] as int;name=j['name'] as String;transparent=j['transparent']==true;layers=ls;extra=j['extra'] is Map?Map<String,dynamic>.from(j['extra'] as Map):{};
  }
  String encode()=>jsonEncode({...document(),'version':1,'assets':assets,'fonts':fonts});
  factory Project.decode(String raw){
    final j=jsonDecode(raw) as Map<String,dynamic>;
    if(j['version']!=1) throw const FormatException('Unsupported project version');
    final p=Project()..restore(raw);
    p.assets.addAll(Map<String,String>.from(j['assets'] as Map? ?? {}));
    p.fonts.addAll(Map<String,String>.from(j['fonts'] as Map? ?? {}));
    return p;
  }
}

class History {
  final List<String> past=[],future=[];
  static const maxHistoryUnits=6*1024*1024;
  void trim(List<String> entries){int total=entries.fold(0,(sum,v)=>sum+v.length);while(entries.length>1&&(entries.length>60||total>maxHistoryUnits)){total-=entries.removeAt(0).length;}}
  void record(String before,String after){
    if(before==after)return;
    past.add(before);trim(past);future.clear();
  }
  String? undo(String current){if(past.isEmpty)return null;future.add(current);trim(future);return past.removeLast();}
  String? redo(String current){if(future.isEmpty)return null;past.add(current);trim(past);return future.removeLast();}
  void clear(){past.clear();future.clear();}
}

double rad(double degrees)=>degrees*math.pi/180;
