import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:typolab/main.dart';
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
 testWidgets('horizontal strip has no visible scrollbar widget',(tester) async{
   await tester.pumpWidget(MaterialApp(home:Scaffold(body:PropertyStrip(children:[for(var i=0;i<20;i++)const SizedBox(width:100,height:40)]))));
   expect(find.byType(Scrollbar),findsNothing);expect(find.byType(SingleChildScrollView),findsOneWidget);
 });
}
