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
  test('Advanced properties survive project and undo roundtrip',(){
    final p=Project();final l=Layer('a','text','Text',20,30);
    l.extra={'gradientColors':[0xffff0000,0xff00ff00,0xff0000ff],'gradientStops':[0.0,.5,1.0],'badge':true,'outlines':[{'width':12.0,'color':0xff000000}]};
    p.layers.add(l);p.extra={'vignette':.5,'gridRows':12};
    final q=Project.decode(p.encode());expect(q.layers.single.flag('badge'),true);expect(q.layers.single.effects('outlines').single['width'],12.0);expect(q.number('vignette',0),.5);
    final h=History(),before=q.snapshot();q.extra['vignette']=.8;h.record(before,q.snapshot());q.restore(h.undo(q.snapshot())!);expect(q.number('vignette',0),.5);
  });
  test('Rejects unsupported project version',(){expect(()=>Project.decode('{"version":2}'),throwsFormatException);});
}
