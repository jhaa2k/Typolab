import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:typolab/main.dart';
void main(){
 testWidgets('property grid uses compact columns and full width expanded card',(tester) async{
   await tester.pumpWidget(MaterialApp(home:Scaffold(body:SizedBox(width:300,child:PropertyGrid(children:[
     for(final name in ['One','Two','Three'])PropertyTile(key:ValueKey(name),name:name,expanded:name=='Three',child:const SizedBox(height:50)),
   ])))));
   expect(tester.getSize(find.byKey(const ValueKey('One'))).width,closeTo(146.5,.1));
   expect(tester.getTopLeft(find.byKey(const ValueKey('One'))).dy,tester.getTopLeft(find.byKey(const ValueKey('Two'))).dy);
   expect(tester.getSize(find.byKey(const ValueKey('Three'))).width,300);
   expect(tester.takeException(),isNull);
 });
 testWidgets('horizontal strip has no visible scrollbar widget',(tester) async{
   await tester.pumpWidget(MaterialApp(home:Scaffold(body:PropertyStrip(children:[for(var i=0;i<20;i++)const SizedBox(width:100,height:40)]))));
   expect(find.byType(Scrollbar),findsNothing);expect(find.byType(SingleChildScrollView),findsOneWidget);
 });
}
