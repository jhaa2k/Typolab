import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/foundation.dart';
import 'model.dart';

(int,int) boundedImageSize(int width,int height,{required int maxEdge,required int maxPixels}){
  if(width<1||height<1||maxEdge<1||maxPixels<1)throw const FormatException('Invalid image dimensions');
  final scale=math.min(1.0,math.min(maxEdge/math.max(width,height),math.sqrt(maxPixels/(width*height))));
  return (math.max(1,(width*scale).floor()),math.max(1,(height*scale).floor()));
}
Future<ui.Image> decodeStudioImage(Uint8List bytes,{required int maxEdge,required int maxPixels})async{
  final buffer=await ui.ImmutableBuffer.fromUint8List(bytes);
  ui.ImageDescriptor? descriptor;ui.Codec? codec;
  try{
    descriptor=await ui.ImageDescriptor.encoded(buffer);
    final target=boundedImageSize(descriptor.width,descriptor.height,maxEdge:maxEdge,maxPixels:maxPixels);
    codec=await descriptor.instantiateCodec(targetWidth:target.$1,targetHeight:target.$2);
    return (await codec.getNextFrame()).image;
  }finally{codec?.dispose();descriptor?.dispose();buffer.dispose();}
}
Set<String> referencedImages(Project project){
  final ids=<String>{};
  for(final l in project.layers){
    if(!l.visible||l.opacity<=0)continue;
    if(l.asset.isNotEmpty)ids.add(l.asset);
    final texture=l.option('texture','');if(texture.isNotEmpty)ids.add(texture);
  }
  return ids;
}
Set<String> retainedImageIds(Project project){
  final ids=<String>{};
  for(final l in project.layers){
    for(final id in [l.asset,l.option('texture',''),l.option('originalAsset','')]){if(id.isNotEmpty)ids.add(id);}
  }
  // Saved appearance presets may reference reusable assets; retain conservatively.
  void scan(dynamic value){if(value is String&&project.assets.containsKey(value)){ids.add(value);}else if(value is Map){for(final v in value.values){scan(v);}}else if(value is List){for(final v in value){scan(v);}}}
  scan(project.extra);for(final l in project.layers){scan(l.extra);}return ids;
}
int exportImagePixelBudget(int count)=>math.max(250000,math.min(20000000,24000000~/math.max(1,count)));
Future<void> prepareExportImages(Project project,Map<String,ui.Image> cache,int width,int height)async{
  final edge=math.max(2048,math.min(8192,math.max(width,height)));
  // Retain original source bytes; temporary decoded images are disposed by caller.
  final ids=referencedImages(project),budget=exportImagePixelBudget(ids.length);
  for(final id in ids){
    final source=project.assets[id];if(source==null)throw StateError('Missing image asset: $id');
    final bytes=await compute(base64Decode,source);
    cache[id]=await decodeStudioImage(bytes,maxEdge:edge,maxPixels:budget);
  }
}
