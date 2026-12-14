import 'dart:math' as math;
import 'dart:typed_data';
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
// A bounded multiresolution filter for motion trails. Pixels in the pyramid
// are premultiplied so clear parts of a PNG cannot leave coloured fringes.
class _MotionMip {
  _MotionMip(this.width,this.height):pixels=Uint8List(width*height*4);
  final int width,height;
  final Uint8List pixels;

  factory _MotionMip.halfImage(img.Image image){
    // Keep only the reduced levels; the original already occupies memory.
    final result=_MotionMip((image.width+1)~/2,(image.height+1)~/2);
    var i=0;
    for(var y=0;y<result.height;y++){
      for(var x=0;x<result.width;x++){
        final left=2*x,right=math.min(left+1,image.width-1);
        final top=2*y,bottom=math.min(top+1,image.height-1);
        double r=0,g=0,b=0,a=0;
        void add(int x,int y){
          final p=image.getPixel(x,y),weight=p.aNormalized.toDouble()*63.75;
          r+=p.rNormalized*weight;g+=p.gNormalized*weight;b+=p.bNormalized*weight;a+=weight;
        }
        add(left,top);add(right,top);add(left,bottom);add(right,bottom);
        result.pixels[i++]=r.round();result.pixels[i++]=g.round();
        result.pixels[i++]=b.round();result.pixels[i++]=a.round();
      }
    }
    return result;
  }

  _MotionMip half(){
    final next=_MotionMip((width+1)~/2,(height+1)~/2);
    for(var y=0;y<next.height;y++){
      final top=2*y*width,bottom=math.min(2*y+1,height-1)*width;
      for(var x=0;x<next.width;x++){
        final left=2*x,right=math.min(left+1,width-1);
        final a=(top+left)*4,b=(top+right)*4,c=(bottom+left)*4,d=(bottom+right)*4;
        final dest=(y*next.width+x)*4;
        for(var k=0;k<4;k++){
          next.pixels[dest+k]=(pixels[a+k]+pixels[b+k]+pixels[c+k]+pixels[d+k]+2)~/4;
        }
      }
    }
    return next;
  }

  Rgba sample(double x,double y,int level){
    final scale=1<<level;
    // Level N texel centres are at (2^N - 1)/2 in the original image.
    x=((x+.5)/scale-.5).clamp(0.0,width-1.0).toDouble();
    y=((y+.5)/scale-.5).clamp(0.0,height-1.0).toDouble();
    final ix=x.floor(),iy=y.floor(),jx=math.min(ix+1,width-1),jy=math.min(iy+1,height-1);
    final fx=x-ix,fy=y-iy;
    final a=(iy*width+ix)*4,b=(iy*width+jx)*4,c=(jy*width+ix)*4,d=(jy*width+jx)*4;
    final wa=(1-fx)*(1-fy)/255,wb=fx*(1-fy)/255,wc=(1-fx)*fy/255,wd=fx*fy/255;
    double read(int k)=>pixels[a+k]*wa+pixels[b+k]*wb+pixels[c+k]*wc+pixels[d+k]*wd;
    return (read(0),read(1),read(2),read(3));
  }
}

class OpticalSampler{
  OpticalSampler(this.source,this.options):cx=(source.width-1)*options.centerX,cy=(source.height-1)*options.centerY,extent=math.max(1.0,math.sqrt(source.width*source.width+source.height*source.height)/2){
    if(options.blur<=0)return;
    for(var count=3;count<=_maxTaps;count+=2){
      _kernels[count]=List.generate(count,(i){
        // Midpoint-sampled, rounded exposure profile: no hard copies at the ends.
        final t=(i+.5)/count-.5,a=t*options.blur*.65;
        final weight=math.exp(-10*t*t);
        return options.mode=='Spin'?(math.cos(a),math.sin(a),weight):(1+a,0.0,weight);
      });
      _weights[count]=_kernels[count]!.fold(0.0,(sum,t)=>sum+t.$3);
    }
  }
  static const _maxTaps=21;
  final img.Image source;final PhotoOptics options;final double cx,cy,extent;
  final _kernels=<int,List<(double,double,double)>>{};
  final _weights=<int,double>{};
  final _mips=<_MotionMip>[];

  bool _outside(double x,double y)=>x<0||y<0||x>source.width-1||y>source.height-1;

  Rgba _read(double x,double y,int level,double mix){
    if(options.transparent&&_outside(x,y))return (0,0,0,0);
    if(level==0&&mix==0)return _readOriginal(x,y);
    while(_mips.length<level+(mix>0?1:0)){
      _mips.add(_mips.isEmpty?_MotionMip.halfImage(source):_mips.last.half());
    }
    final low=level==0?_readOriginal(x,y):_mips[level-1].sample(x,y,level);
    if(mix==0)return low;
    final high=_mips[level].sample(x,y,level+1);
    return (low.$1+(high.$1-low.$1)*mix,low.$2+(high.$2-low.$2)*mix,
      low.$3+(high.$3-low.$3)*mix,low.$4+(high.$4-low.$4)*mix);
  }

  Rgba _readOriginal(double x,double y){
    final maxX=(source.width-1).toDouble(),maxY=(source.height-1).toDouble();
    x=x.clamp(0,maxX).toDouble();y=y.clamp(0,maxY).toDouble();
    final ix=x.floor(),iy=y.floor(),jx=math.min(ix+1,source.width-1),jy=math.min(iy+1,source.height-1),fx=x-ix,fy=y-iy;
    double r=0,g=0,b=0,a=0;
    void add(int px,int py,double weight){
      if(weight<=0)return;
      final p=source.getPixel(px,py),w=p.aNormalized.toDouble()*weight;
      a+=w;r+=p.rNormalized*w;g+=p.gNormalized*w;b+=p.bNormalized*w;
    }
    add(ix,iy,(1-fx)*(1-fy));add(jx,iy,fx*(1-fy));add(ix,jy,(1-fx)*fy);add(jx,jy,fx*fy);
    return (r,g,b,a);
  }

  Rgba sample(int x,int y){
    final dx=(x-cx)/options.zoom,dy=(y-cy)/options.zoom,rr=(dx*dx+dy*dy)/(extent*extent);
    final factor=math.max(.05,1+options.distortion*rr),bx=dx*factor,by=dy*factor;
    final trail=options.blur==0?0.0:math.sqrt(bx*bx+by*by)*options.blur*.65;
    final count=trail<=.5?1:math.min(_maxTaps,math.max(3,2*(trail/2.5).ceil()+1));
    // Adjacent taps cover one another, even for long trails on full-size photos.
    // Blend adjacent mip levels to avoid hard bands as radius increases.
    final lod=count==1?0.0:math.max(0.0,math.log(math.max(1.0,trail/count*1.35))/math.ln2);
    final level=lod.floor(),mix=lod-level;
    double r=0,g=0,b=0,a=0;
    void accumulate(double px,double py,double weight){
      final base=_read(cx+px,cy+py,level,mix);
      var red=base.$1,blue=base.$3;
      if(options.aberration!=0&&base.$4>0){
        final plus=1+options.aberration,minus=1-options.aberration;
        final rp=_read(cx+px*plus,cy+py*plus,level,mix),bp=_read(cx+px*minus,cy+py*minus,level,mix);
        if(rp.$4>0)red=rp.$1/rp.$4*base.$4;
        if(bp.$4>0)blue=bp.$3/bp.$4*base.$4;
      }
      a+=base.$4*weight;r+=red*weight;g+=base.$2*weight;b+=blue*weight;
    }
    if(count==1){
      accumulate(bx,by,1);
    }else{
      for(final tap in _kernels[count]!){
        accumulate(bx*tap.$1-by*tap.$2,bx*tap.$2+by*tap.$1,tap.$3);
      }
    }
    return a<=0?(0,0,0,0):(r/a,g/a,b/a,_unit(a/(_weights[count]??1)));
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
