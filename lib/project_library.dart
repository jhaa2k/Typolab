import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:archive/archive.dart';
import 'package:flutter/foundation.dart';
import 'image_memory.dart';
import 'model.dart';

const maxProjectBytes = 100 * 1024 * 1024;

Future<Uint8List> readProjectFile(File file) async {
  final stream = await file.open();
  try {
    final length = await stream.length();
    if (length == 0) throw const FormatException('This backup file is empty.');
    if (length > maxProjectBytes) throw const FormatException('Project is larger than 100 MB.');
    final bytes = await stream.read(length + 1);
    if (bytes.length != length) throw const FormatException('The backup changed while it was being read.');
    return bytes;
  } finally {
    await stream.close();
  }
}

Project readEditableProject(Uint8List bytes) {
  if (bytes.isEmpty) throw const FormatException('This backup file is empty.');
  final String raw;
  try {
    raw = decodeProjectArchive(bytes);
  } on FormatException {
    rethrow;
  } catch (_) {
    throw const FormatException('The backup archive is damaged or incomplete.');
  }
  try {
    return Project.decode(raw.startsWith('\uFEFF') ? raw.substring(1) : raw);
  } catch (_) {
    throw const FormatException('Choose a TypoLab .tlp backup or an older TypoLab project file. An artwork image is not an editable backup.');
  }
}

/// Checks that a portable project can decode its embedded media without
/// replacing the canvas or registering custom fonts in the running editor.
Future<void> verifyProjectMedia(Project project) async {
  final namesByAsset = <String, Set<String>>{};
  for (final layer in project.layers) {
    for (final id in [layer.asset, layer.option('texture', ''),
      layer.option('originalAsset', ''),
      if (layer.asset == layer.option('toneOutput', '')) layer.option('toneSource', '')]) {
      if (id.isNotEmpty) (namesByAsset[id] ??= {}).add(layer.name);
    }
  }

  String label(String value) {
    final cleaned = value.replaceAll(RegExp(r'[\x00-\x1f\x7f]'), ' ');
    return cleaned.length <= 120 ? cleaned : '${cleaned.substring(0, 117)}…';
  }

  String assetLabel(String id) {
    final names = namesByAsset[id];
    return names == null
        ? label(id)
        : '${names.take(3).map(label).join(', ')} (${label(id)})';
  }

  for (final id in namesByAsset.keys) {
    if (!project.assets.containsKey(id)) {
      throw FormatException('Missing embedded image: ${assetLabel(id)}.');
    }
  }

  for (final entry in project.assets.entries) {
    try {
      final bytes = await compute(base64Decode, entry.value);
      // Decode sequentially and dispose immediately; no preview cache growth.
      final image = await decodeStudioImage(bytes, maxEdge: 256, maxPixels: 65536);
      image.dispose();
    } catch (_) {
      throw FormatException('Unreadable embedded image: ${assetLabel(entry.key)}.');
    }
  }

  for (final entry in project.fonts.entries) {
    if (!await compute(_hasValidFontTables, entry.value)) {
      throw FormatException('Unreadable embedded font: ${label(entry.key)}.');
    }
  }
}

bool _hasValidFontTables(String encoded) {
  try {
    if (encoded.length > ((20 * 1024 * 1024 + 2) ~/ 3) * 4) return false;
    final bytes = base64Decode(encoded);
    if (bytes.length < 12 || bytes.length > 20 * 1024 * 1024) return false;
    final data = ByteData.sublistView(bytes);
    final kind = data.getUint32(0);
    const openType = 0x4f54544f; // OTTO (CFF/CFF2).
    if (kind != 0x00010000 && kind != 0x74727565 && kind != openType) return false;
    final count = data.getUint16(4);
    final directoryEnd = 12 + 16 * count;
    if (count == 0 || directoryEnd > bytes.length) return false;
    final tables = <String, int>{};
    for (var index = 0; index < count; index++) {
      final at = 12 + index * 16;
      final name = String.fromCharCodes(bytes.sublist(at, at + 4));
      final offset = data.getUint32(at + 8);
      final length = data.getUint32(at + 12);
      if (offset < directoryEnd || offset > bytes.length ||
          length > bytes.length - offset || tables.containsKey(name)) {
        return false;
      }
      tables[name] = length;
    }
    if ((tables['head'] ?? 0) < 54 || (tables['cmap'] ?? 0) < 4 ||
        (tables['maxp'] ?? 0) < 6 || (tables['name'] ?? 0) < 6) return false;
    return kind == openType
        ? (tables['CFF '] ?? tables['CFF2'] ?? 0) > 0
        : tables.containsKey('glyf') && (tables['loca'] ?? 0) >= 2;
  } on FormatException {
    return false;
  }
}

Uint8List encodeProjectArchive(String raw){
  final bytes = utf8.encode(raw);
  if (bytes.length > maxProjectBytes) {
    throw const FormatException('This editable project exceeds the 100 MB backup limit.');
  }
  final archive=Archive()..addFile(ArchiveFile('project.json',bytes.length,bytes));
  return Uint8List.fromList(ZipEncoder().encodeBytes(archive));
}
String decodeProjectArchive(Uint8List bytes){
  if(bytes.length>maxProjectBytes)throw const FormatException('Project is larger than 100 MB.');
  if(bytes.length>=2&&bytes[0]==80&&bytes[1]==75){
    final zip=ZipDecoder().decodeBytes(bytes);
    final file=zip.files.where((f)=>f.name=='project.json').firstOrNull;
    if(file==null||file.size>maxProjectBytes)throw const FormatException('Invalid project bundle');
    final content = file.content;
    if(content.length>maxProjectBytes)throw const FormatException('Project is larger than 100 MB.');
    if (content.length != file.size ||
        (file.crc32 != null && getCrc32(content) != file.crc32)) {
      throw const FormatException('The backup archive is damaged or incomplete.');
    }
    return utf8.decode(content);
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
