import 'package:flutter_test/flutter_test.dart';
import 'package:typolab/smart_assist.dart';
import 'package:typolab/workspace_tools.dart';
void main(){
 test('fit returns largest safe size or explicit failure',(){
   expect(largestFittingSize(600,(s)=>s<=42.3),closeTo(42.3,.11));
   expect(largestFittingSize(100,(_)=>true),100);
   expect(largestFittingSize(100,(_)=>false),isNull);
 });
 test('contrast chooses readable black or white and transparent white matte',(){
   expect(contrastSuggestion([0xffffffff]).color,0xff000000);
   expect(contrastSuggestion([0xff000000]).color,0xffffffff);
   expect(contrastSuggestion([0x00000000]).score,closeTo(21,.01));
   expect(contrastSuggestion([0xff000000,0xffffffff]).score,1);
 });
 test('vision matrices preserve alpha and preferences validate',(){
   expect(visionMatrix('Normal'),isNull);
   for(final mode in visionModes.skip(1)){
     final matrix=visionMatrix(mode)!;expect(matrix.length,20);expect(matrix.sublist(15),[0,0,0,1,0]);
   }
   expect(WorkspacePreferences.decode(const WorkspacePreferences(vision:'Tritanopia').encode()).vision,'Tritanopia');
   expect(WorkspacePreferences.decode('{"vision":"invalid"}').vision,'Normal');
 });
}
