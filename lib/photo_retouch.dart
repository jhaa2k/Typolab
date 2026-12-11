import 'dart:math' as math;
import 'package:image/image.dart' as img;

const maxRetouchDabs=120;
double _unit(num v)=>v.clamp(0,1).toDouble();
int _byte(num v)=>(_unit(v)*255).round();
double _read(dynamic map,String key,double fallback,double lo,double hi){
  final v=map is Map?map[key]:null;
  return v is num&&v.isFinite?v.toDouble().clamp(lo,hi).toDouble():fallback;
}
double _luma(num r,num g,num b)=>.2126*r+.7152*g+.0722*b;
class PhotoDetail{
  const PhotoDetail({this.denoise=0,this.edge=.6,this.sharp=0,this.radius=.003,this.threshold=.02});
  final double denoise,edge,sharp,radius,threshold;
  bool get active=>denoise>0||sharp>0;
  Map<String,dynamic> toJson()=>{'denoise':denoise,'edge':edge,'sharp':sharp,'radius':radius,'threshold':threshold};
  factory PhotoDetail.fromJson(dynamic raw)=>PhotoDetail(denoise:_read(raw,'denoise',0,0,1),edge:_read(raw,'edge',.6,0,1),sharp:_read(raw,'sharp',0,0,2),radius:_read(raw,'radius',.003,.001,.01),threshold:_read(raw,'threshold',.02,0,.2));
}
img.Image renderDetail(img.Image source,PhotoDetail d){
  if(!d.active)return source;
  final out=img.Image(width:source.width,height:source.height,numChannels:4);
  final radius=math.max(1,(math.min(source.width,source.height)*d.radius).round());
  for(var y=0;y<source.height;y++){for(var x=0;x<source.width;x++){
    final p=source.getPixel(x,y),a=p.aNormalized.toDouble();
    final r=p.rNormalized.toDouble(),g=p.gNormalized.toDouble(),b=p.bNormalized.toDouble();
    if(a<=0){out.setPixelRgba(x,y,0,0,0,0);continue;}
    double sr=r*a*4,sg=g*a*4,sb=b*a*4,w=a*4,br=sr,bg=sg,bb=sb,bw=w;
    final lum=_luma(r,g,b);
    void add(int xx,int yy){
      final v=source.getPixel(xx.clamp(0,source.width-1).toInt(),yy.clamp(0,source.height-1).toInt());
      final alpha=v.aNormalized.toDouble(),diff=(lum-_luma(v.rNormalized,v.gNormalized,v.bNormalized)).abs();
      final weight=alpha/(1+diff*diff*d.edge*100);
      sr+=v.rNormalized*weight;sg+=v.gNormalized*weight;sb+=v.bNormalized*weight;w+=weight;
      br+=v.rNormalized*alpha;bg+=v.gNormalized*alpha;bb+=v.bNormalized*alpha;bw+=alpha;
    }
    add(x-radius,y);add(x+radius,y);add(x,y-radius);add(x,y+radius);
    double channel(double v,double sum,double blur){
      final smoothed=v+(sum/w-v)*d.denoise,delta=v-blur/bw;
      return smoothed+(delta.abs()>d.threshold?delta*d.sharp:0);
    }
    out.setPixelRgba(x,y,_byte(channel(r,sr,br)),_byte(channel(g,sg,bg)),_byte(channel(b,sb,bb)),_byte(a));
  }}
  return out;
}
class RetouchDab{
  const RetouchDab({required this.x,required this.y,required this.sx,required this.sy,this.radius=.025,this.softness=.7,this.opacity=1,this.heal=false,this.stroke=0});
  final double x,y,sx,sy,radius,softness,opacity;final bool heal;final int stroke;
  Map<String,dynamic> toJson()=>{'x':x,'y':y,'sx':sx,'sy':sy,'radius':radius,'softness':softness,'opacity':opacity,'heal':heal,'stroke':stroke};
}
List<RetouchDab> readRetouchDabs(dynamic raw){
  if(raw is! List)return [];
  return raw.whereType<Map>().where((m)=>['x','y','sx','sy'].every((k)=>m[k] is num&&(m[k] as num).isFinite&&(m[k] as num)>=0&&(m[k] as num)<=1)).take(maxRetouchDabs).map((m)=>RetouchDab(x:_read(m,'x',0,0,1),y:_read(m,'y',0,0,1),sx:_read(m,'sx',0,0,1),sy:_read(m,'sy',0,0,1),radius:_read(m,'radius',.025,.005,.06),softness:_read(m,'softness',.7,0,1),opacity:_read(m,'opacity',1,0,1),heal:m['heal']==true,stroke:_read(m,'stroke',0,0,1000000).round())).toList();
}
img.Image renderRetouch(img.Image source,List<RetouchDab> raw){
  final dabs=readRetouchDabs(raw.map((d)=>d.toJson()).toList());
  if(dabs.isEmpty)return source;
  final out=img.Image.from(source),w=source.width,h=source.height;
  for(final d in dabs){
    final tx=(d.x*(w-1)).round(),ty=(d.y*(h-1)).round(),sx=(d.sx*(w-1)).round(),sy=(d.sy*(h-1)).round();
    final radius=math.max(1,(math.min(w,h)*d.radius).round()),inner=radius*(1-d.softness);
    double localLuma(int x,int y){
      double sum=0,weight=0;
      for(final dy in [-radius~/2,0,radius~/2]){for(final dx in [-radius~/2,0,radius~/2]){
        final p=source.getPixel((x+dx).clamp(0,w-1).toInt(),(y+dy).clamp(0,h-1).toInt()),a=p.aNormalized.toDouble();
        sum+=_luma(p.rNormalized,p.gNormalized,p.bNormalized)*a;weight+=a;
      }}
      return weight>0?sum/weight:0;
    }
    final correction=d.heal?(localLuma(tx,ty)-localLuma(sx,sy)).clamp(-.35,.35).toDouble():0.0;
    for(var yy=math.max(0,ty-radius);yy<=math.min(h-1,ty+radius);yy++){
      for(var xx=math.max(0,tx-radius);xx<=math.min(w-1,tx+radius);xx++){
        final dx=xx-tx,dy=yy-ty,distance=math.sqrt(dx*dx+dy*dy);
        if(distance>radius||sx+dx<0||sx+dx>=w||sy+dy<0||sy+dy>=h)continue;
        final sample=source.getPixel(sx+dx,sy+dy),target=out.getPixel(xx,yy);
        final feather=d.softness==0||distance<=inner?1.0:_unit((radius-distance)/(radius-inner));
        final t=feather*feather*(3-2*feather)*d.opacity*sample.aNormalized;
        if(t<=0)continue;
        double blend(num a,num b)=>a.toDouble()+(_unit(b+correction)-a.toDouble())*t.toDouble();
        // Preserve the target alpha; transparent source pixels never overwrite.
        out.setPixelRgba(xx,yy,_byte(blend(target.rNormalized,sample.rNormalized)),_byte(blend(target.gNormalized,sample.gNormalized)),_byte(blend(target.bNormalized,sample.bNormalized)),_byte(target.aNormalized));
      }
    }
  }
  return out;
}
