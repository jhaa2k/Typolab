import 'dart:io';
import 'dart:convert';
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
 test('portable backup restores editable geometry and embedded media without relying on its extension',()async{
   final dir=await Directory.systemTemp.createTemp('typolab-portable-');
   try {
     final p=Project()..name='Layered thumbnail';
     p.layers.addAll([
       Layer('photo','image','Photo',50,50)..asset='photo-a',
       Layer('headline','text','Headline',120,160)..font='Custom'..text='Edit me',
       Layer('pane','shape','Glass',120,160)..glass=30,
     ]);
     p.assets['photo-a']=base64Encode([1,2,3]);
     p.fonts['Custom']=base64Encode([4,5,6]);
     final portable=File('${dir.path}/download.bin')
       ..writeAsBytesSync(encodeProjectArchive(p.encode()));
     final opened=readEditableProject(await readProjectFile(portable));
     expect(opened.encode(),p.encode());
     expect(readEditableProject(Uint8List.fromList(utf8.encode(p.encode()))).name,p.name);
     expect(()=>readEditableProject(Uint8List(0)),throwsFormatException);
     expect(()=>readEditableProject(Uint8List.fromList([137,80,78,71])),throwsFormatException);
     expect(()=>readEditableProject(portable.readAsBytesSync().sublist(0,28)),throwsFormatException);
   } finally { await dir.delete(recursive:true); }
 });
 test('history caps large retained snapshots',(){
   final h=History(),s=List.filled(1024*1024,'a').join();
   for(var i=0;i<10;i++){h.record('$s$i','different');}
   expect(h.past.length,lessThan(7));expect(h.undo('current'),endsWith('9'));
 });
}
