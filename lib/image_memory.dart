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
    if(l.asset.isNotEmpty)ids.add(l.asset);
    final texture=l.option('texture','');if(texture.isNotEmpty)ids.add(texture);
  }
  return ids;
}
Future<void> prepareExportImages(Project project,Map<String,ui.Image> cache,int width,int height)async{
  final edge=math.max(2048,math.min(8192,math.max(width,height)));
  // Retain original source bytes; temporary decoded images are disposed by caller.
  for(final id in referencedImages(project)){
    final source=project.assets[id];if(source==null)continue;
    final bytes=await compute(base64Decode,source);
    cache[id]=await decodeStudioImage(bytes,maxEdge:edge,maxPixels:20000000);
  }
}
