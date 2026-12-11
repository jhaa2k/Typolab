import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:typolab/model.dart';
import 'package:typolab/studio_color_picker.dart';
import 'package:typolab/workspace_tools.dart';
void main(){
 test('radial repeat preserves original and independent metadata',(){
   final l=Layer('a','shape','Original',100,0)..rotation=10;l.extra['test']=[1];
   var id=0;final copies=radialLayerCopies(l,const RadialRepeatResult(4,100,0,true),()=>'${id++}');
   expect(copies.length,3);expect(copies.first.x,closeTo(0,.001));expect(copies.first.y,closeTo(100,.001));expect(copies.first.rotation,100);
   expect(copies.last.x,closeTo(0,.001));expect(copies.last.y,closeTo(-100,.001));expect(l.x,100);
   (copies.first.extra['test'] as List).add(2);expect(l.extra['test'],[1]);
 });
 testWidgets('compact picker hides precise controls and applies valid hex',(tester)async{
   tester.view.devicePixelRatio=1;tester.view.physicalSize=const Size(320,600);
   addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
   int? result;
   await tester.pumpWidget(MaterialApp(home:Builder(builder:(context)=>Scaffold(body:TextButton(onPressed:()async{result=await showDialog<int>(context:context,builder:(_)=>const StudioColorDialog(title:'Color',initial:Colors.red));},child:const Text('Open'))))));
   await tester.tap(find.text('Open'));await tester.pumpAndSettle();
   expect(find.text('Saturation'),findsNothing);
   await tester.enterText(find.byKey(const ValueKey('studio-hex')),'FF123456');await tester.pumpAndSettle();
   await tester.ensureVisible(find.text('Apply'));await tester.tap(find.text('Apply'));await tester.pumpAndSettle();expect(result,0xff123456);expect(tester.takeException(),isNull);
 });
}
