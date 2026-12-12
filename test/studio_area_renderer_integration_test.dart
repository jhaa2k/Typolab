import 'dart:ui' as ui;
import 'package:flutter_test/flutter_test.dart';
import 'package:typolab/model.dart';
import 'package:typolab/renderer.dart';
import 'package:typolab/studio_area_selection.dart';

void main(){
  testWidgets('saved area selection clips an image in raster export without touching the source',(tester)async{
    await tester.runAsync(()async{
      final recorder=ui.PictureRecorder();
      final canvas=ui.Canvas(recorder);
      canvas.drawColor(const ui.Color(0xffff0000),ui.BlendMode.src);
      final picture=recorder.endRecording(),source=await picture.toImage(64,64);
      picture.dispose();
      final doc=Project()..width=64..height=64..transparent=true;
      final layer=Layer('photo','image','Photo',32,32)..asset='source'..w=64..h=64;
      layer.extra['areaSelection']=StudioAreaSelection(
        shape:StudioSelectionShape.rectangle,
        points:const [ui.Offset(.25,.25),ui.Offset(.75,.75)],
      ).toJson();
      doc.layers.add(layer);
      final restored=Project()..restore(doc.snapshot());
      final rendered=await StudioRenderer(restored,{'source':source}).renderImage(64,64,true);
      try{
        final pixels=(await rendered.toByteData(format:ui.ImageByteFormat.rawRgba))!;
        int alphaAt(int x,int y)=>pixels.getUint8((y*64+x)*4+3);
        expect(alphaAt(32,32),255);expect(alphaAt(3,3),0);
        final original=(await source.toByteData(format:ui.ImageByteFormat.rawRgba))!;
        expect(original.getUint8((3*64+3)*4+3),255);
      }finally{rendered.dispose();source.dispose();}
    });
  });
}
