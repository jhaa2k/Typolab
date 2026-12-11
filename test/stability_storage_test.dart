import 'package:flutter_test/flutter_test.dart';
import 'package:typolab/model.dart';
import 'package:typolab/image_memory.dart';
import 'package:typolab/workspace_tools.dart';
void main(){
 test('export ignores invisible images; storage preserves originals and style assets',(){
   final p=Project();
   final a=Layer('a','image','Photo',0,0)..asset='photo';
   a.extra['originalAsset']='original';
   final b=Layer('b','image','Hidden',0,0)..asset='hidden'..visible=false;
   p.layers=[a,b];p.assets.addAll({'photo':'x','original':'x','hidden':'x','style':'x','unused':'x'});
   p.extra['styles']=[{'layer':{'extra':{'texture':'style'}}}];
   expect(referencedImages(p),{'photo'});
   expect(retainedImageIds(p),{'photo','original','hidden','style'});
 });
 test('export source budget scales with image count',(){
   expect(exportImagePixelBudget(1),20000000);
   expect(exportImagePixelBudget(6),4000000);
   expect(exportImagePixelBudget(200),250000);
 });
 test('recent colors persist and invalid entries are ignored',(){
   final p=WorkspacePreferences.decode(const WorkspacePreferences(recentColors:[0xff123456,0x00123456]).encode());
   expect(p.recentColors,[0xff123456,0x00123456]);
   expect(WorkspacePreferences.decode('{"recentColors":[-1,3,3,"bad",4294967296]}').recentColors,[3]);
 });
}
