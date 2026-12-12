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
}
