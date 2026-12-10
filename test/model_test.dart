import 'package:flutter_test/flutter_test.dart';
import 'package:typolab/model.dart';
void main(){
  test('Project roundtrip preserves layer effects, assets and group',(){
    final p=Project()..width=1920..height=1080;
    p.layers.add(Layer('a','text','Heading',0,0)..text='Hello'..depth=20..gradient=true..group='g');
    p.assets['a']='data';
    final q=Project.decode(p.encode());
    expect(q.width,1920);expect(q.layers.single.x,0);expect(q.layers.single.depth,20);
    expect(q.layers.single.group,'g');expect(q.assets['a'],'data');
  });
  test('History undo redo includes canvas resize',(){
    final p=Project(),h=History();final before=p.snapshot();p.width=720;
    h.record(before,p.snapshot());p.restore(h.undo(p.snapshot())!);expect(p.width,1080);
    p.restore(h.redo(p.snapshot())!);expect(p.width,720);
  });
  test('Rejects unsupported project version',(){expect(()=>Project.decode('{"version":2}'),throwsFormatException);});
}
