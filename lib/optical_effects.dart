import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'model.dart';

List<double>? duotoneMatrix(Project p) => buildDuotoneMatrix(
  p.number('duotoneAmount',0,0,1),
  Color(p.color('duotoneDark',0xff17223b)),
  Color(p.color('duotoneLight',0xffffbf69)),
);
List<double>? buildDuotoneMatrix(double amount, Color dark, Color light){
  if(amount<=0)return null;
  final lo=[dark.red,dark.green,dark.blue],hi=[light.red,light.green,light.blue];
  const luminance=[.2126,.7152,.0722];
  return [
    for(var row=0;row<3;row++)...[
      for(var col=0;col<3;col++)(row==col?1-amount:0.0)+amount*(hi[row]-lo[row])/255*luminance[col],
      0.0,amount*lo[row],
    ],
    0.0,0.0,0.0,1.0,0.0,
  ];
}
List<double> bloomThresholdMatrix(double threshold){
  final t=threshold.clamp(0,.95).toDouble(),k=1/(1-t);
  return [1,0,0,0,0,0,1,0,0,0,0,0,1,0,0,.2126*k,.7152*k,.0722*k,1,-255*k];
}
List<double> channelMatrix(int channel)=>[
  channel==0?1.0:0.0,0,0,0,0,
  0,channel==1?1.0:0.0,0,0,0,
  0,0,channel==2?1.0:0.0,0,0,
  0,0,0,1,0,
];
void drawOpticalArtwork(Canvas c,Rect r,ui.Picture picture,Project p,{required bool transparent,bool preview=false,double previewZoom=1}){
  final strength=p.number('rgbStrength',1,0,1),distance=transparent?0.0:p.number('rgbDistance',0,0,60);
  c.drawPicture(picture);
  if(distance>0&&strength>0){
    final a=rad(p.number('rgbAngle',0,0,360)),shift=Offset(math.cos(a)*distance,math.sin(a)*distance);
    c.saveLayer(r,Paint()..color=Colors.white.withOpacity(strength));
    for(var i=0;i<3;i++){
      final delta=shift*(i-1).toDouble();
      c.saveLayer(r,Paint()..blendMode=(i==0?BlendMode.srcOver:BlendMode.plus)..colorFilter=ColorFilter.matrix(channelMatrix(i)));
      c.save();c.translate(delta.dx,delta.dy);c.drawPicture(picture);c.restore();c.restore();
    }
    c.restore();
  }
  final bloom=p.number('bloomAmount',0,0,1);
  if(bloom<=0)return;
  final radius=p.number('bloomRadius',20,1,80);
  final sigma=preview?math.min(radius/2,16/math.max(.08,previewZoom)):radius/2;
  c.saveLayer(r,Paint()..color=Colors.white.withOpacity(bloom)..blendMode=(transparent?BlendMode.srcOver:BlendMode.screen)..imageFilter=ui.ImageFilter.blur(sigmaX:sigma,sigmaY:sigma));
  c.saveLayer(r,Paint()..colorFilter=ColorFilter.matrix(bloomThresholdMatrix(p.number('bloomThreshold',.65,0,.95))));
  c.drawPicture(picture);c.restore();c.restore();
}
