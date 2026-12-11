import 'dart:io';
import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:typolab/project_library.dart';
import 'package:typolab/model.dart';
void main(){
 test('local library preserves archives and supports metadata, copies and deletion',()async{
   final dir=await Directory.systemTemp.createTemp('typolab-library-');
   try{
     final store=ProjectLibrary(dir),p=Project()..name='Original';
     await store.save(encodeProjectArchive(p.encode()),p.name,thumbnail:Uint8List.fromList([1,2,3]));
     final original=(await store.entries()).single;expect(original.thumbnail,isNotNull);
     await store.update(original,name:'Thumbnail',category:'YouTube',favorite:true);
     final renamed=(await store.entries()).single;
     expect(renamed.name,'Thumbnail');
     expect(filterLibrary([renamed],query:'youtube',favoritesOnly:true),hasLength(1));
     expect(Project.decode(decodeProjectArchive(await renamed.file.readAsBytes())).name,'Original');
     await store.duplicate(renamed);
     final entries=await store.entries();expect(entries,hasLength(2));expect(entries.every((e)=>e.thumbnail!=null),true);expect(entries.where((e)=>e.favorite),hasLength(1));
     await store.delete(renamed);expect(await store.entries(),hasLength(1));
   }finally{await dir.delete(recursive:true);}
 });
 test('history caps large retained snapshots',(){
   final h=History(),s=List.filled(1024*1024,'a').join();
   for(var i=0;i<10;i++){h.record('$s$i','different');}
   expect(h.past.length,lessThan(7));expect(h.undo('current'),endsWith('9'));
 });
}
