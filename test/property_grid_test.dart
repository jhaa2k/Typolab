import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:typolab/main.dart';
import 'package:typolab/studio_icon_actions.dart';
void main(){
 testWidgets('property grid keeps every tile uniform and details full width',(tester) async{
   await tester.pumpWidget(MaterialApp(home:Scaffold(body:SizedBox(width:300,child:PropertyGrid(children:[
     for(final name in ['One','Two','Three','Four','Five','Six'])PropertyTile(key:ValueKey(name),name:name,expanded:name=='Three',child:const SizedBox(height:50),details:name=='Three'?const SizedBox(key:ValueKey('expanded-details'),height:100):null),
   ])))));
   expect(tester.getSize(find.byKey(const ValueKey('One'))).width,closeTo(146,.1));
   expect(tester.getTopLeft(find.byKey(const ValueKey('One'))).dy,tester.getTopLeft(find.byKey(const ValueKey('Two'))).dy);
   expect(tester.getTopLeft(find.byKey(const ValueKey('Two'))).dx-tester.getTopRight(find.byKey(const ValueKey('One'))).dx,8);
   final tileSize=tester.getSize(find.byKey(const ValueKey('One')));
   for(final name in ['Two','Three','Four','Five','Six']){expect(tester.getSize(find.byKey(ValueKey(name))),tileSize);}
   expect(tester.getSize(find.byKey(const ValueKey('expanded-details'))).width,300);
   expect(tester.getTopLeft(find.byKey(const ValueKey('expanded-details'))).dy,greaterThanOrEqualTo(tester.getBottomLeft(find.byKey(const ValueKey('Four'))).dy));
   expect(tester.takeException(),isNull);
 });
 testWidgets('typography actions fit narrow and scaled layouts',(tester) async{
   var taps=0;
   for(final (width,scale) in [(300.0,1.0),(220.0,2.0)]){
     await tester.pumpWidget(MaterialApp(home:Scaffold(body:MediaQuery(
       data:MediaQueryData(textScaler:TextScaler.linear(scale)),
       child:Align(alignment:Alignment.topLeft,child:SizedBox(width:width,child:BalancedPropertyActions(children:[
         for(var i=0;i<4;i++)OutlinedButton(key:ValueKey('case-$i'),onPressed:()=>taps++,child:Text('Case $i')),
       ]))),
     ))));
     final first=tester.getSize(find.byKey(const ValueKey('case-0')));
     for(var i=1;i<4;i++)expect(tester.getSize(find.byKey(ValueKey('case-$i'))).width,first.width);
     expect(first.width,closeTo(width==300?146:220,.1));
     await tester.tap(find.byKey(const ValueKey('case-0')));
     expect(tester.takeException(),isNull);
   }
   expect(taps,2);
 });
 testWidgets('icon actions remain equally sized and callable',(tester) async{
   var taps=0;
   for(final width in [300.0,160.0]){
     await tester.pumpWidget(MaterialApp(home:Scaffold(body:Align(alignment:Alignment.topLeft,
       child:SizedBox(width:width,child:StudioIconActions(actions:[
         for(var i=0;i<4;i++)StudioIconAction('Alignment $i',Icons.format_align_left,()=>taps++,selected:i==0),
       ])),
     ))));
     final buttons=find.byType(IconButton);
     expect(buttons,findsNWidgets(4));
     final size=tester.getSize(buttons.first);
     expect(size.width,greaterThanOrEqualTo(48));
     expect(size.height,48);
     for(var i=1;i<4;i++)expect(tester.getSize(buttons.at(i)),size);
     await tester.tap(buttons.last);
     expect(tester.takeException(),isNull);
   }
   expect(taps,2);
 });
 testWidgets('horizontal strip has no visible scrollbar widget',(tester) async{
   await tester.pumpWidget(MaterialApp(home:Scaffold(body:PropertyStrip(children:[for(var i=0;i<20;i++)const SizedBox(width:100,height:40)]))));
   expect(find.byType(Scrollbar),findsNothing);expect(find.byType(SingleChildScrollView),findsOneWidget);
 });
}
