import 'package:flutter_test/flutter_test.dart';
import 'package:typolab/model.dart';
import 'package:typolab/workspace_tools.dart';
void main(){
 test('grid repeat creates independent editable layers',(){
   final l=Layer('original','shape','Shape',10,20);l.extra['test']=[1,2];var id=0;
   final copies=repeatLayerGrid(l,3,2,100,80,()=>'${id++}');
   expect(copies.length,5);expect(copies.last.x,210);expect(copies.last.y,100);
   (copies.first.extra['test'] as List).add(3);expect(l.extra['test'],[1,2]);expect(copies.map((e)=>e.id).toSet().length,5);
 });
 test('reset transform preserves content and position',(){
   final l=Layer('a','text','Title',10,20)..rotation=45..scale=2..flipX=true;
   l.extra['perspectiveQuad']=[1];resetLayerTransform(l);
   expect(l.rotation,0);expect(l.scale,1);expect(l.flipX,false);expect(l.x,10);expect(l.extra.containsKey('perspectiveQuad'),false);
 });
}
