import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'model.dart';

const textureNames=['Noise','Marble','Wood grain','Paper','Brushed metal','Voronoi'];
const textureExtraKeys=['fillPatternColor2','fillPatternSeed','fillPatternDetail','fillPatternContrast'];
bool isProceduralTexture(String name)=>textureNames.contains(name);
double _unit(num x)=>x.clamp(0,1).toDouble();
double _wrap(double x)=>x-x.floor();
class TextureRecipe{
  const TextureRecipe({required this.kind,this.first=0xffffffff,this.second=0xff23262b,this.seed=137,this.detail=.5,this.contrast=1,this.density=.35,this.opacity=.45});
  final String kind;
  final int first,second,seed;
  final double detail,contrast,density,opacity;
  factory TextureRecipe.fromLayer(Layer l)=>TextureRecipe(kind:l.option('fillPattern','None'),first:l.color('fillPatternColor',0xffffffff),second:l.color('fillPatternColor2',0xff23262b),seed:l.number('fillPatternSeed',137,0,9999).round(),detail:l.number('fillPatternDetail',.5,0,1),contrast:l.number('fillPatternContrast',1,0,2),density:l.number('fillPatternDensity',.35,.05,.95),opacity:l.number('fillPatternOpacity',.45,0,1));
}
/// All fields are periodic in both axes, including the seed lattice.
class TextureField{
  TextureField(this.recipe);
  final TextureRecipe recipe;
  double hash(int x,int y,int period,int salt){
    final a=x%period,b=y%period;
    var h=(a*374761393+b*668265263+recipe.seed*1274126177+salt*2246822519)&0xffffffff;
    h=((h^(h>>13))*1274126177)&0xffffffff;
    return (h^(h>>16))/4294967295;
  }
  double noise(double u,double v,int period,int salt){
    final x=u*period,y=v*period,ix=x.floor(),iy=y.floor();
    final fx=x-ix,fy=y-iy,s=fx*fx*(3-2*fx),t=fy*fy*(3-2*fy);
    final a=hash(ix,iy,period,salt),b=hash(ix+1,iy,period,salt),c=hash(ix,iy+1,period,salt),d=hash(ix+1,iy+1,period,salt);
    return (a+(b-a)*s)*(1-t)+(c+(d-c)*s)*t;
  }
  double cells(double u,double v,int count){
    final x=u*count,y=v*count,ix=x.floor(),iy=y.floor();
    double nearest=10,second=10;
    for(var dy=-1;dy<=1;dy++){for(var dx=-1;dx<=1;dx++){
      final xx=ix+dx,yy=iy+dy,px=xx+.15+.7*hash(xx,yy,count,11),py=yy+.15+.7*hash(xx,yy,count,23);
      final distance=math.sqrt((x-px)*(x-px)+(y-py)*(y-py));
      if(distance<nearest){second=nearest;nearest=distance;}else if(distance<second){second=distance;}
    }}
    return _unit((second-nearest)*2.5);
  }
  double sample(double u,double v){
    u=_wrap(u);v=_wrap(v);
    final detail=recipe.detail,frequency=3+(detail*4+recipe.density*3).round(),fine=frequency*3;
    final low=noise(u,v,frequency,1),high=noise(u,v,fine,2),mix=.7*low+.3*high;
    final tau=math.pi*2,lines=3+(recipe.density*9).round();
    final value=switch(recipe.kind){
      'Noise'=>.3*low+.7*high,
      'Marble'=>math.pow(.5+.5*math.sin(tau*(u*lines+v+mix*(.6+detail*1.8))),4).toDouble(),
      'Wood grain'=>.5+.5*math.sin(tau*(v*lines+low*(.7+detail*1.5)+high*.12)),
      'Paper'=>.72+.18*low-.30*high,
      'Brushed metal'=>.48+.32*math.sin(tau*(v*lines+low*.15))+.15*noise(u,v,frequency*4,7),
      'Voronoi'=>cells(u,v,frequency),
      _=>mix,
    };
    return _unit(.5+(value-.5)*recipe.contrast);
  }
  Color color(double u,double v){
    final mixed=Color.lerp(Color(recipe.second),Color(recipe.first),sample(u,v))!;
    return mixed.withOpacity(mixed.opacity*recipe.opacity);
  }
}
/// Repeated mesh tile; one mesh is reused for every repeat within the draw.
/// Fixed geometry resolution makes preview and artwork export consistent.
void drawTextureTile(Canvas c,Rect rect,TextureRecipe recipe){
  if(rect.isEmpty||!rect.isFinite)return;
  const n=40;
  final field=TextureField(recipe),positions=<Offset>[],colors=<Color>[],indices=<int>[];
  for(var y=0;y<=n;y++){for(var x=0;x<=n;x++){
    final u=x/n,v=y/n;positions.add(Offset(rect.left+rect.width*u,rect.top+rect.height*v));colors.add(field.color(u,v));
  }}
  for(var y=0;y<n;y++){for(var x=0;x<n;x++){final i=y*(n+1)+x;indices.addAll([i,i+1,i+n+1,i+1,i+n+2,i+n+1]);}}
  final mesh=ui.Vertices(ui.VertexMode.triangles,positions,colors:colors,indices:indices);
  try{c.drawVertices(mesh,BlendMode.modulate,Paint()..color=Colors.white);}finally{mesh.dispose();}
}
void drawProceduralTexture(Canvas c,Rect bounds,Layer l){
  if(bounds.isEmpty||!bounds.isFinite)return;
  final span=math.sqrt(bounds.width*bounds.width+bounds.height*bounds.height);
  final period=math.max(l.number('fillPatternSpacing',36,6,240)*4,span/6);
  final count=(span/period/2).ceil();
  final recipe=TextureRecipe.fromLayer(l);
  final recorder=ui.PictureRecorder(),tileCanvas=Canvas(recorder);
  drawTextureTile(tileCanvas,Rect.fromLTWH(0,0,period,period),recipe);
  final tile=recorder.endRecording();
  c.save();c.clipRect(bounds);c.translate(bounds.center.dx,bounds.center.dy);c.rotate(rad(l.number('fillPatternAngle',0,0,360)));
  try{
    for(var y=-count;y<count;y++){for(var x=-count;x<count;x++){
      c.save();c.translate(x*period,y*period);c.drawPicture(tile);c.restore();
    }}
  }finally{c.restore();tile.dispose();}
}
const backgroundTextureKeys=['bgTextureType','bgTextureColor','bgTextureColor2','bgTextureSpacing','bgTextureDensity','bgTextureOpacity','bgTextureAngle','bgTextureSeed','bgTextureDetail','bgTextureContrast'];
Layer backgroundTextureLayer(Project p){
  final l=Layer('background-texture','shape','Background texture',0,0);
  final map={'bgTextureType':'fillPattern','bgTextureColor':'fillPatternColor','bgTextureColor2':'fillPatternColor2','bgTextureSpacing':'fillPatternSpacing','bgTextureDensity':'fillPatternDensity','bgTextureOpacity':'fillPatternOpacity','bgTextureAngle':'fillPatternAngle','bgTextureSeed':'fillPatternSeed','bgTextureDetail':'fillPatternDetail','bgTextureContrast':'fillPatternContrast'};
  for(final e in map.entries){if(p.extra.containsKey(e.key))l.extra[e.value]=p.extra[e.key];}
  return l;
}
void drawBackgroundTexture(Canvas c,Rect bounds,Project p){
  if(!isProceduralTexture(p.extra['bgTextureType']?.toString()??'None'))return;
  final l=backgroundTextureLayer(p);
  if(l.number('fillPatternOpacity',.45,0,1)>0)drawProceduralTexture(c,bounds,l);
}
