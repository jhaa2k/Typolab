import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:typolab/model.dart';
import 'package:typolab/type_preset_catalog.dart';

void main(){
  test('56 presets apply unique editable appearance without replacing a layer',(){
    final signatures=<String>{};
    expect(studioTypePresets.length,56);
    expect(studioTypePresets.map((p)=>p.name).toSet().length,56);
    final nonAppearanceKeys=['id','type','name','text','asset','group','x','y','w','h','size','scale','rotation','flipX','flipY','tiltX','tiltY','curve','opacity','visible','locked'];
    for(final preset in studioTypePresets){
      final layer=Layer('base','text','Existing label',37,52)
        ..text='हिन्दी • Original'
        ..rotation=14..scale=1.1
        ..extra={'richRuns':<Map<String,Object>>[{'start':0,'end':1}],'customUnrelatedKey':123};
      final original=layer.toJson();
      preset.apply(layer);
      final edited=layer.toJson();
      for(final key in nonAppearanceKeys){ expect(edited[key],original[key],reason:'${preset.name} changed $key'); }
      expect(layer.extra['richRuns'],isNotEmpty);
      expect(layer.extra['customUnrelatedKey'],123);
      final clean=Map<String,dynamic>.of(edited);
      clean.removeWhere((k,_)=>nonAppearanceKeys.contains(k)||k.toLowerCase().contains('color')||k=='fill'||k=='fill2');
      final extra=Map<String,dynamic>.of(layer.extra);
      extra.removeWhere((k,_)=>k.toLowerCase().contains('color')||k.startsWith('mesh'));
      clean['extra']=extra;
      signatures.add(jsonEncode(clean));
      expect(Layer.fromJson(Map<String,dynamic>.from(jsonDecode(jsonEncode(edited)) as Map)).toJson(), edited);
    }
    expect(signatures.length,56);
  });

  test('switching presets clears old recipe effects and never mutates locked layers',(){
    final layer=Layer('base','text','Locked title',0,0)..locked=true;
    final before=jsonEncode(layer.toJson());
    studioTypePresets.first.apply(layer);
    expect(jsonEncode(layer.toJson()),before);
    layer.locked=false;
    studioTypePresets.firstWhere((p)=>p.name=='Glass Steps').apply(layer);
    expect(layer.depth,greaterThan(0));
    expect(layer.flag('reflection'),isTrue);
    studioTypePresets.first.apply(layer);
    expect(layer.depth,0);
    expect(layer.flag('reflection'),isFalse);
  });

  test('search combines words and respects category',(){
    expect(searchStudioTypePresets('   Bright electric ' ).single.name,'Ion Display');
    expect(searchStudioTypePresets('   Bright electric ',category:'Sport'),isEmpty);
    expect(searchStudioTypePresets('',category:'Minimal'),hasLength(8));
  });

  testWidgets('compact gallery searches and returns an editable preset', (tester) async {
    tester.view.devicePixelRatio=1;
    tester.view.physicalSize=const Size(280,520);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    StudioTypePreset? selected;
    await tester.pumpWidget(MaterialApp(home:Builder(builder:(context)=>Scaffold(
      body:TextButton(onPressed:()async{
        selected=await showDialog<StudioTypePreset>(context:context,builder:(_)=>const StudioTypePresetDialog());
      },child:const Text('Open catalog'))))));
    await tester.tap(find.text('Open catalog'));
    await tester.pumpAndSettle();
    expect(tester.takeException(),isNull);
    await tester.enterText(find.byKey(const ValueKey('preset-search')),'Bare Caption');
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('preset-Bare Caption')));
    await tester.pumpAndSettle();
    expect(selected?.name,'Bare Caption');
    expect(tester.takeException(),isNull);
  });
}

