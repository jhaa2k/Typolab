import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:typolab/model.dart';
import 'package:typolab/workspace_tools.dart';
void main(){
 test('workspace preferences round trip and validate',(){
  const p=WorkspacePreferences(density:'Canvas first',grid:true,quickActions:false,autoSave:false);
  final restored=WorkspacePreferences.decode(p.encode());
  expect(restored.density,'Canvas first');expect(restored.grid,true);expect(restored.quickActions,false);expect(restored.autoSave,false);
  expect(WorkspacePreferences.decode('{"density":7,"snap":9}').snap,true);
 });
 test('appearance migration preserves older saved workspace settings',(){
  final old=WorkspacePreferences.decode('{"grid":true,"theme":"unknown","accentColor":-1}');
  expect(old.theme,ThemeMode.dark);
  expect(old.accentColor,0xffb9f56a);
  final current=old.copyWith(theme:ThemeMode.system,accentColor:0xff5abaf8);
  final loaded=WorkspacePreferences.decode(current.encode());
  expect(loaded.theme,ThemeMode.system);
  expect(loaded.accentColor,0xff5abaf8);
  expect(loaded.grid,isTrue);
 });
 test('appearance paste keeps content geometry and independent extras',(){
  final source=Layer('a','image','Source',10,20)..fill=0xff000000..opacity=.4;
  source.extra['gradientColors']=[1,2];source.extra['maskStrokes']=[1];source.asset='source';
  final target=Layer('b','image','Target',90,120)..asset='target'..rotation=15;
  target.extra['maskStrokes']=[2];target.extra['gradientRepeat']='Repeat';
  final copy=applyAppearance(target,captureAppearance(source));
  expect(copy.id,'b');expect(copy.x,90);expect(copy.rotation,15);expect(copy.asset,'target');expect(copy.opacity,.4);expect(copy.extra['maskStrokes'],[2]);expect(copy.extra.containsKey('gradientRepeat'),false);
  (copy.extra['gradientColors'] as List).add(3);expect(source.extra['gradientColors'],[1,2]);
 });
 test('text style preserves text, position, layout paths and inline runs',(){
  final source=Layer('a','text','Source',10,20)
    ..text='Source content'..font='Sora'..size=70..weight=8..italic=true
    ..fill=0xffae8030..stroke=3..shadow=9;
  source.extra.addAll({'strike':true,'fontAxes':true,'axisWeight':680,'glowOpacity':.42,'richRuns':['source'], 'textPathEnabled':false});
  final target=Layer('b','text','Target',90,120)
    ..text='Target content'..rotation=15..scale=1.5..w=293..h=83..group='group';
  target.extra.addAll({'richRuns':['target'],'textPathEnabled':true,'wordSpacing':12});
  final style=captureAppearance(source);
  source.font='Poppins';
  final copy=applyAppearance(target,style);
  expect(copy.font,'Sora');expect(copy.size,70);expect(copy.weight,8);expect(copy.italic,true);
  expect(copy.fill,0xffae8030);expect(copy.stroke,3);expect(copy.shadow,9);
  expect(copy.extra['axisWeight'],680);expect(copy.extra['glowOpacity'],.42);
  expect(copy.extra.containsKey('wordSpacing'),false);
  expect(copy.id,'b');expect(copy.name,'Target');expect(copy.text,'Target content');
  expect([copy.x,copy.y,copy.rotation,copy.scale,copy.w,copy.h],[90,120,15,1.5,293,83]);
  expect(copy.group,'group');expect(copy.extra['richRuns'],['target']);expect(copy.extra['textPathEnabled'],true);
  expect(applyAppearance(target..locked=true,style),same(target));
  final wrong=Layer('c','shape','Rectangle',0,0);
  expect(applyAppearance(wrong,style),same(wrong));
 });
}
