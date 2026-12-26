import 'dart:convert';
import 'dart:typed_data';
import 'package:characters/characters.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'model.dart';
import 'renderer.dart';
import 'studio_font_catalog.dart';
import 'rich_type.dart';
import 'text_frames.dart';
import 'text_warp.dart';
import 'pixel_typography.dart';

/// Explicit gating: unsupported typography is never silently rasterized or lost.
String? vectorTextIssue(Layer layer) {
  if(layer.text.length>2000)return 'split long text into smaller layers';
  if(layer.curve.abs()>=1||layer.option('curveMode','Arc')=='Circle'||
      layer.flag('textPathEnabled')||wantsTextFrame(layer)||wantsTextWarp(layer)) {
    return 'curved, path, warp or frame typography';
  }
  if(richRuns(layer).isNotEmpty)return 'inline formatted text';
  if(layer.option('textDirection','LTR')!='LTR'||layer.align==3)return 'right-to-left or justified text';
  if(layer.flag('badge')||layer.underline||layer.flag('strike')||usesPixelOrnaments(layer))return 'text decorations or badge';
  if(layer.depth>0||layer.flag('reflection')||layer.number('glow',0)>0||layer.effects('shadows').isNotEmpty){
    return 'text extrusion, reflection, glow or shadow';
  }
  // Color emoji or emoji sequences do not necessarily have outline glyphs.
  if(layer.text.runes.any((n)=>n>0xffff||n==0x200d||n==0xfe0f))return 'emoji or unsupported supplementary glyphs';
  if((layer.spacing!=0||layer.number('wordSpacing',0)!=0)&&
      layer.text.runes.any((n)=>n>0x024f))return 'custom spacing in complex-script text';
  return null;
}

/// Native text is laid out by the same TextPainter used in the canvas.
/// The native font outline is placed on its actual visual line baseline.
List<Map<String,Object>> textOutlineRuns(StudioRenderer engine,Layer layer){
  final painter=engine.textPainter(layer,layer.text);
  final runs=<Map<String,Object>>[];
  try{
    final metrics=painter.computeLineMetrics();
    final adjusted=layer.spacing!=0||layer.number('wordSpacing',0)!=0;
    for(final line in metrics){
      final position=painter.getPositionForOffset(Offset(line.left+line.width/2,line.baseline-line.ascent/2));
      final range=painter.getLineBoundary(position);
      if(!range.isValid||range.end>layer.text.length)continue;
      final value=layer.text.substring(range.start,range.end).trimRight();
      if(value.trim().isEmpty||line.width<=0)continue;
      if(!adjusted){
        runs.add({'text':value,'x':line.left-painter.width/2,'baseline':line.baseline-painter.height/2,'width':line.width});
      } else {
        var start=range.start;
        for(final glyph in value.characters){
          final end=start+glyph.length;
          if(glyph.trim().isNotEmpty){
            final boxes=painter.getBoxesForSelection(TextSelection(baseOffset:start,extentOffset:end));
            if(boxes.isNotEmpty&&boxes.first.right>boxes.first.left){
              final box=boxes.first;
              runs.add({'text':glyph,'x':box.left-painter.width/2,'baseline':line.baseline-painter.height/2,'width':box.right-box.left});
            }
          }
          start=end;
        }
      }
    }
    return runs;
  }finally{painter.dispose();}
}

typedef TextPathRequest=Future<String?> Function(Map<String,Object?> arguments);
Future<Map<String,String>> prepareTextOutlines(Project document,{TextPathRequest? request, AssetBundle? bundle})async{
  final assets=bundle??rootBundle;
  final call=request??((args)=>const MethodChannel('typolab/export').invokeMethod<String>('textOutline',args));
  final engine=StudioRenderer(document,{});
  final output=<String,String>{};
  List<dynamic>? manifest;
  var total=0;
  for(final layer in document.layers.where((l)=>l.visible&&l.opacity>0&&l.type=='text')){
    final problem=vectorTextIssue(layer);
    if(problem!=null)throw FormatException('${layer.name}: $problem. Use SVG · embedded image for appearance.');
    final runs=textOutlineRuns(engine,layer);
    if(runs.isEmpty){if(layer.text.trim().isNotEmpty)throw FormatException('${layer.name}: no outlineable text.');output[layer.id]='';continue;}
    final weight=(layer.weight+1)*100;
    Uint8List? bytes;
    final imported=document.fonts[layer.font];
    if(imported!=null){bytes=base64Decode(imported);}
    else if(!['sans-serif','serif','monospace'].contains(layer.font)){
      manifest??=jsonDecode(await assets.loadString('FontManifest.json')) as List<dynamic>;
      final families=manifest.whereType<Map>().where((entry)=>entry['family']==layer.font).toList();
      if(families.isEmpty)throw FormatException('${layer.name}: selected font is unavailable for outlining.');
      final fonts=(families.first['fonts'] as List).whereType<Map>().toList();
      int score(Map font)=>((font['style']=='italic')==layer.italic?0:10000)+((font['weight'] as num? ??400).toInt()-weight).abs();
      fonts.sort((a,b)=>score(a).compareTo(score(b)));
      final data=await assets.load(fonts.first['asset'] as String);
      bytes=data.buffer.asUint8List(data.offsetInBytes,data.lengthInBytes);
    }
    final axes=layer.flag('fontAxes')?"'wght' ${layer.number('axisWeight',400,100,900)},'wdth' ${layer.number('axisWidth',100,50,200)},'opsz' ${layer.number('axisOptical',14,8,144)},'slnt' ${layer.number('axisSlant',0,-20,0)}":null;
    final path=await call({'text':layer.text,'font':bytes,'family':layer.font,'weight':weight,'italic':layer.italic,'size':layer.size,'variable':studioVariableWeightFamilies.contains(layer.font),'axes':axes,'runs':runs});
    if(path==null||path.isEmpty)throw FormatException('${layer.name}: font outlines unavailable.');
    if(!RegExp(r'^[MLZ0-9eE. +\-]+$').hasMatch(path))throw const FormatException('Invalid native outline data');
    total+=path.length;if(total>12000000)throw const FormatException('Outline export exceeds safe memory limit. Split the design.');
    output[layer.id]=path;
  }
  return output;
}
