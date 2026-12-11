import 'dart:math' as math;

const visionModes=['Normal','Protanopia','Deuteranopia','Tritanopia','Grayscale'];
/// Approximate sRGB-channel simulation; not a diagnostic model.
List<double>? visionMatrix(String mode)=>switch(mode){
  'Protanopia'=>[.152286,1.052583,-.204868,0,0,.114503,.786281,.099216,0,0,-.003882,-.048116,1.051998,0,0,0,0,0,1,0],
  'Deuteranopia'=>[.367322,.860646,-.227968,0,0,.280085,.672501,.047413,0,0,-.011820,.042940,.968881,0,0,0,0,0,1,0],
  'Tritanopia'=>[1.255528,-.076749,-.178779,0,0,-.078411,.930809,.147602,0,0,.004733,.691367,.303900,0,0,0,0,0,1,0],
  'Grayscale'=>[.2126,.7152,.0722,0,0,.2126,.7152,.0722,0,0,.2126,.7152,.0722,0,0,0,0,0,1,0],
  _=>null,
};
double? largestFittingSize(double maximum,bool Function(double) fits){
  final max=maximum.clamp(8,600).toDouble();
  if(!fits(8))return null;
  if(fits(max))return max;
  double low=8,high=max;
  for(var i=0;i<14;i++){final mid=(low+high)/2;if(fits(mid)){low=mid;}else{high=mid;}}
  return (low*10).floor()/10;
}
double sampleLuminance(int argb){
  final alpha=((argb>>24)&255)/255;
  double linear(int component){
    final c=(component/255)*alpha+1-alpha;
    return c<=.04045?c/12.92:math.pow((c+.055)/1.055,2.4).toDouble();
  }
  return .2126*linear((argb>>16)&255)+.7152*linear((argb>>8)&255)+.0722*linear(argb&255);
}
class ContrastSuggestion{
  const ContrastSuggestion(this.color,this.score);
  final int color;final double score;
}
ContrastSuggestion contrastSuggestion(List<int> samples){
  if(samples.isEmpty)return const ContrastSuggestion(0xff000000,1);
  final luminances=samples.map(sampleLuminance).toList();
  double score(bool white){
    final ratios=luminances.map((l)=>white?1.05/(l+.05):(l+.05)/.05).toList()..sort();
    return ratios[((ratios.length-1)*.1).floor()];
  }
  final black=score(false),white=score(true);
  return white>black?ContrastSuggestion(0xffffffff,white):ContrastSuggestion(0xff000000,black);
}
