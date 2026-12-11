import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:typolab/document_svg.dart';
import 'package:typolab/model.dart';
import 'package:xml/xml.dart';
void main(){
 test('vector document preserves shapes, gradients, dimensions and opacity',(){
   final p=Project()..width=640..height=480;
   final l=Layer('a','shape','Gradient',100,80)..shape='Rectangle'..gradient=true..opacity=.5;
   l.extra['gradientType']='Radial';p.layers.add(l);
   final doc=XmlDocument.parse(buildVectorDocument(p,1280,960,transparent:false));
   expect(doc.rootElement.getAttribute('width'),'1280');
   expect(doc.findAllElements('radialGradient'),hasLength(1));
   expect(doc.findAllElements('path').single.getAttribute('opacity'),'0.5');
   expect(doc.findAllElements('rect'),hasLength(1));
   final transparent=XmlDocument.parse(buildVectorDocument(p,640,480,transparent:true));
   expect(transparent.findAllElements('rect'),isEmpty);
 });
 test('unsupported artwork is rejected rather than lost',(){
   final p=Project()..layers=[Layer('a','text','Headline',50,50)];
   expect(()=>buildVectorDocument(p,100,100,transparent:false),throwsFormatException);
   final svg=utf8.decode(svgArtworkBytes((Uint8List.fromList([1,2,3]),100,100)));
   expect(svg,contains('data:image/png;base64,AQID'));
   expect(XmlDocument.parse(svg).findAllElements('image'),hasLength(1));
 });
}
