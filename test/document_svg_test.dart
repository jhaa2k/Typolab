import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:typolab/svg_text_outline.dart';
import 'package:typolab/renderer.dart';
import 'package:typolab/document_svg.dart';
import 'package:typolab/model.dart';
import 'package:xml/xml.dart';
void main(){
 TestWidgetsFlutterBinding.ensureInitialized();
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
 test('straight text exports as font-independent paths with transform and no embedded image',()async{
   final p=Project()..width=640..height=480;
   final l=Layer('a','text','Headline',200,150)..font='sans-serif'..text='YOUR TEXT'..w=1800..size=42..rotation=12..opacity=.8;
   p.layers.add(l);
   final requests=<Map<String,Object?>>[];
   final outlines=await prepareTextOutlines(p,request:(args)async{
     requests.add(args);
     return 'M0 0L10 0L10 20L0 20ZM3 3L3 17L7 17L7 3Z';
   });
   expect(requests,hasLength(1));
   expect(requests.first['family'],'sans-serif');
   final runs=requests.first['runs'] as List;
   expect((runs.first as Map)['text'],'YOUR TEXT');
   final doc=XmlDocument.parse(buildVectorDocument(p,640,480,transparent:true,textOutlines:outlines));
   expect(doc.findAllElements('text'),isEmpty);
   expect(doc.findAllElements('image'),isEmpty);
   final path=doc.findAllElements('path').single;
   expect(path.getAttribute('d'),startsWith('M0 0'));
   expect(path.getAttribute('transform'),startsWith('matrix('));
   expect(path.getAttribute('opacity'),'0.8');
 });
 test('multiline text occupies distinct baselines and original text is not changed',(){
   final p=Project();final l=Layer('t','text','Text',100,120)..font='sans-serif'..text='MAKE\nIT TYPE.'..w=1000..size=42;
   p.layers.add(l);
   final runs=textOutlineRuns(StudioRenderer(p,{}),l);
   expect(runs.map((r)=>r['text']).toList(),['MAKE','IT TYPE.']);
   expect(runs[1]['baseline'] as double,greaterThan(runs[0]['baseline'] as double));
   expect(l.text,'MAKE\nIT TYPE.');
 });
 test('unsupported text is preflighted rather than silently omitted',(){
   final p=Project()..layers=[Layer('a','text','Headline',50,50)..curve=30];
   expect(vectorDocumentIssue(p,transparent:true,allowText:true),contains('curved'));
   expect(()=>buildVectorDocument(p,100,100,transparent:true,textOutlines:{}),throwsFormatException);
 });
 test('unsupported artwork is rejected rather than lost',(){
   final p=Project()..layers=[Layer('a','text','Headline',50,50)];
   expect(()=>buildVectorDocument(p,100,100,transparent:false),throwsFormatException);
   final svg=utf8.decode(svgArtworkBytes((Uint8List.fromList([1,2,3]),100,100)));
   expect(svg,contains('data:image/png;base64,AQID'));
   expect(XmlDocument.parse(svg).findAllElements('image'),hasLength(1));
 });
}
