import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:archive/archive.dart';

Uint8List encodeProjectArchive(String raw){
  final bytes=utf8.encode(raw),archive=Archive()..addFile(ArchiveFile('project.json',bytes.length,bytes));
  return Uint8List.fromList(ZipEncoder().encodeBytes(archive));
}
String decodeProjectArchive(Uint8List bytes){
  if(bytes.length>100*1024*1024)throw const FormatException('Project too large');
  if(bytes.length>=2&&bytes[0]==80&&bytes[1]==75){
    final zip=ZipDecoder().decodeBytes(bytes);
    final file=zip.files.where((f)=>f.name=='project.json').firstOrNull;
    if(file==null||file.size>100*1024*1024)throw const FormatException('Invalid project bundle');
    return utf8.decode(file.content as List<int>);
  }
  return utf8.decode(bytes);
}
class LibraryEntry{
  const LibraryEntry(this.file,this.name,this.category,this.favorite,this.modified,this.bytes,{this.thumbnail});
  final File? thumbnail;
  final File file;final String name,category;final bool favorite;final DateTime modified;final int bytes;
}
class ProjectLibrary{
  ProjectLibrary(this.directory);
  final Directory directory;
  String baseName(File f)=>f.uri.pathSegments.last.replaceFirst(RegExp(r'\.tlp$'),'');
  File metadata(File f)=>File('${f.path}.meta.json');
  File thumbnailFor(File f)=>File('${f.path}.preview.png');
  Future<Map<String,dynamic>> readMetadata(File f)async{
    try{final raw=await metadata(f).readAsString();if(raw.length>16384)return {};return Map<String,dynamic>.from(jsonDecode(raw) as Map);}catch(_){return {};}
  }
  Future<void> writeMetadata(File f,Map<String,dynamic> data)async{
    final target=metadata(f),tmp=File('${target.path}.tmp');
    await tmp.writeAsString(jsonEncode(data),flush:true);
    await tmp.rename(target.path);
  }
  Future<List<LibraryEntry>> entries()async{
    await directory.create(recursive:true);
    final result=<LibraryEntry>[];
    await for(final entity in directory.list(followLinks:false)){
      if(entity is! File||!entity.path.endsWith('.tlp'))continue;
      try{
        final stat=await entity.stat(),data=await readMetadata(entity),thumb=thumbnailFor(entity);
        result.add(LibraryEntry(entity,data['name'] is String?data['name'] as String:baseName(entity),data['category'] is String?data['category'] as String:'',data['favorite']==true,stat.modified,stat.size,thumbnail:await thumb.exists()?thumb:null));
      }catch(_){}
    }
    result.sort((a,b)=>b.modified.compareTo(a.modified));return result;
  }
  Future<File> uniqueFile(String name)async{
    await directory.create(recursive:true);
    var safe=name.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'),'_');
    if(safe.isEmpty)safe='Design';if(safe.length>40)safe=safe.substring(0,40);
    final id=DateTime.now().microsecondsSinceEpoch;var attempt=0;
    File f;
    do{f=File('${directory.path}/${safe}_${id}_${attempt++}.tlp');}while(await f.exists());
    return f;
  }
  Future<void> save(Uint8List bytes,String name,{Uint8List? thumbnail})async{
    final f=await uniqueFile(name),tmp=File('${f.path}.tmp');
    await tmp.writeAsBytes(bytes,flush:true);await tmp.rename(f.path);
    await writeMetadata(f,{'name':name,'category':'','favorite':false});
    if(thumbnail!=null&&thumbnail.length<=1024*1024)await thumbnailFor(f).writeAsBytes(thumbnail,flush:true);
  }
  Future<void> update(LibraryEntry e,{String? name,String? category,bool? favorite})async{
    if(!await e.file.exists())throw const FileSystemException('Saved design no longer exists');
    await writeMetadata(e.file,{'name':name??e.name,'category':category??e.category,'favorite':favorite??e.favorite});
  }
  Future<void> duplicate(LibraryEntry e)async{
    final name='${e.name} copy',f=await uniqueFile(name),tmp=File('${f.path}.tmp');
    await e.file.copy(tmp.path);await tmp.rename(f.path);
    await writeMetadata(f,{'name':name,'category':e.category,'favorite':false});
    final thumb=thumbnailFor(e.file);if(await thumb.exists())await thumb.copy(thumbnailFor(f).path);
  }
  Future<void> delete(LibraryEntry e)async{
    await e.file.delete();final meta=metadata(e.file),thumb=thumbnailFor(e.file);if(await meta.exists())await meta.delete();if(await thumb.exists())await thumb.delete();
  }
}
List<LibraryEntry> filterLibrary(List<LibraryEntry> entries,{String query='',String category='All',bool favoritesOnly=false,String sort='Recent'}){
  final q=query.trim().toLowerCase();
  final result=entries.where((e)=>(!favoritesOnly||e.favorite)&&(category=='All'||e.category==category)&&(e.name.toLowerCase().contains(q)||e.category.toLowerCase().contains(q))).toList();
  result.sort((a,b)=>switch(sort){'Oldest'=>a.modified.compareTo(b.modified),'Name'=>a.name.toLowerCase().compareTo(b.name.toLowerCase()),'Size'=>b.bytes.compareTo(a.bytes),_=>b.modified.compareTo(a.modified)});
  return result;
}
