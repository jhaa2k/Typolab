import 'dart:math' as math;
import 'package:image/image.dart' as img;

double _unit(num x)=>x.clamp(0,1).toDouble();
double _num(dynamic map,String key,double fallback,double min,double max){
  final v=map is Map?map[key]:null;
  return v is num&&v.isFinite?v.toDouble().clamp(min,max).toDouble():fallback;
}
class PhotoOptics{
  const PhotoOptics({this.distortion=0,this.zoom=1,this.aberration=0,this.blur=0,this.centerX=.5,this.centerY=.5,this.mode='Zoom',this.transparent=false});
  final double distortion,zoom,aberration,blur,centerX,centerY;
  final String mode;final bool transparent;
  bool get active=>distortion!=0||zoom!=1||aberration!=0||blur!=0;
  Map<String,dynamic> toJson()=>{'distortion':distortion,'zoom':zoom,'aberration':aberration,'blur':blur,'centerX':centerX,'centerY':centerY,'mode':mode,'transparent':transparent};
  factory PhotoOptics.fromJson(dynamic raw)=>PhotoOptics(distortion:_num(raw,'distortion',0,-.6,.6),zoom:_num(raw,'zoom',1,1,2),aberration:_num(raw,'aberration',0,-.04,.04),blur:_num(raw,'blur',0,0,1),centerX:_num(raw,'centerX',.5,0,1),centerY:_num(raw,'centerY',.5,0,1),mode:raw is Map&&raw['mode']=='Spin'?'Spin':'Zoom',transparent:raw is Map&&raw['transparent']==true);
}
typedef Rgba=(double,double,double,double);
class OpticalSampler{
  OpticalSampler(this.source,this.options):cx=(source.width-1)*options.centerX,cy=(source.height-1)*options.centerY,extent=math.max(1.0,math.sqrt(source.width*source.width+source.height*source.height)/2){
    final count=options.blur==0?1:5;
    for(var i=0;i<count;i++){
      final t=count==1?0.0:i/(count-1)-.5,a=t*options.blur*.65;
      taps.add(options.mode=='Spin'?(math.cos(a),math.sin(a)):(1+t*options.blur*.65,0.0));
    }
  }
  final img.Image source;final PhotoOptics options;final double cx,cy,extent;
  final taps=<(double,double)>[];
  Rgba _read(double x,double y){
    final maxX=(source.width-1).toDouble(),maxY=(source.height-1).toDouble();
    if(options.transparent&&(x<0||y<0||x>maxX||y>maxY))return (0,0,0,0);
    x=x.clamp(0,maxX).toDouble();y=y.clamp(0,maxY).toDouble();
    final ix=x.floor(),iy=y.floor(),jx=math.min(ix+1,source.width-1),jy=math.min(iy+1,source.height-1),fx=x-ix,fy=y-iy;
    double r=0,g=0,b=0,a=0;
    void add(int px,int py,double weight){
      if(weight<=0)return;
      final p=source.getPixel(px,py),w=p.aNormalized.toDouble()*weight;
      a+=w;r+=p.rNormalized*w;g+=p.gNormalized*w;b+=p.bNormalized*w;
    }
    add(ix,iy,(1-fx)*(1-fy));add(jx,iy,fx*(1-fy));add(ix,jy,(1-fx)*fy);add(jx,jy,fx*fy);
    return a<=0?(0,0,0,0):(r/a,g/a,b/a,a);
  }
  Rgba sample(int x,int y){
    final dx=(x-cx)/options.zoom,dy=(y-cy)/options.zoom,rr=(dx*dx+dy*dy)/(extent*extent);
    final factor=math.max(.05,1+options.distortion*rr),bx=dx*factor,by=dy*factor;
    double r=0,g=0,b=0,a=0;
    for(final tap in taps){
      final px=bx*tap.$1-by*tap.$2,py=bx*tap.$2+by*tap.$1;
      final base=_read(cx+px,cy+py);
      var red=base.$1,blue=base.$3;
      if(options.aberration!=0&&base.$4>0){
        final plus=1+options.aberration,minus=1-options.aberration;
        final rp=_read(cx+px*plus,cy+py*plus),bp=_read(cx+px*minus,cy+py*minus);
        if(rp.$4>0)red=rp.$1;
        if(bp.$4>0)blue=bp.$3;
      }
      a+=base.$4;r+=red*base.$4;g+=base.$2*base.$4;b+=blue*base.$4;
    }
    return a<=0?(0,0,0,0):(r/a,g/a,b/a,a/taps.length);
  }
}
class PhotoBalance{
  const PhotoBalance({this.channels=const [0,0,0,0,0,0,0,0,0],this.preserveLuma=true,this.shadowHue=220,this.highlightHue=40,this.shadowStrength=0,this.highlightStrength=0,this.split=0});
  final List<double> channels;final bool preserveLuma;
  final double shadowHue,highlightHue,shadowStrength,highlightStrength,split;
  bool get active=>channels.any((v)=>v!=0)||shadowStrength>0||highlightStrength>0;
  Map<String,dynamic> toJson()=>{'channels':channels,'preserveLuma':preserveLuma,'shadowHue':shadowHue,'highlightHue':highlightHue,'shadowStrength':shadowStrength,'highlightStrength':highlightStrength,'split':split};
  factory PhotoBalance.fromJson(dynamic raw){
    final values=raw is Map?raw['channels']:null;
    return PhotoBalance(channels:List.generate(9,(i){final v=values is List&&i<values.length?values[i]:null;return v is num&&v.isFinite?v.toDouble().clamp(-1,1).toDouble():0.0;}),preserveLuma:raw is! Map||raw['preserveLuma']!=false,shadowHue:_num(raw,'shadowHue',220,0,360),highlightHue:_num(raw,'highlightHue',40,0,360),shadowStrength:_num(raw,'shadowStrength',0,0,1),highlightStrength:_num(raw,'highlightStrength',0,0,1),split:_num(raw,'split',0,-1,1));
  }
}
double _luma(double r,double g,double b)=>.2126*r+.7152*g+.0722*b;
(double,double,double) _hue(double h){
  final q=(h%360)/60,x=1-(q%2-1).abs();
  return switch(q.floor()){0=>(1.0,x,0.0),1=>(x,1.0,0.0),2=>(0.0,1.0,x),3=>(0.0,x,1.0),4=>(x,0.0,1.0),_=>(1.0,0.0,x)};
}
class BalanceTransform{
  BalanceTransform(this.options):shadow=_hue(options.shadowHue),highlight=_hue(options.highlightHue);
  final PhotoBalance options;final (double,double,double) shadow,highlight;
  (double,double,double) apply(double r,double g,double b){
    final y=_luma(r,g,b),s=(1-y)*(1-y),m=2*y*(1-y),h=y*y,channels=options.channels;
    double offset(int i)=>.35*(channels[i]*s+channels[3+i]*m+channels[6+i]*h);
    var rr=r+offset(0),gg=g+offset(1),bb=b+offset(2);
    if(options.preserveLuma){final delta=y-_luma(rr,gg,bb);rr+=delta;gg+=delta;bb+=delta;}
    final t=_unit(y+options.split*.4),sw=(1-t)*(1-t)*options.shadowStrength*.55,hw=t*t*options.highlightStrength*.55;
    final sl=_luma(shadow.$1,shadow.$2,shadow.$3),hl=_luma(highlight.$1,highlight.$2,highlight.$3);
    rr+=sw*(shadow.$1-sl)+hw*(highlight.$1-hl);
    gg+=sw*(shadow.$2-sl)+hw*(highlight.$2-hl);
    bb+=sw*(shadow.$3-sl)+hw*(highlight.$3-hl);
    return (_unit(rr),_unit(gg),_unit(bb));
  }
}
