import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:characters/characters.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'model.dart';
import 'pattern_studio.dart';
import 'procedural_textures.dart';
import 'text_path.dart';
import 'material_studio.dart';
import 'text_warp.dart';
import 'smart_assist.dart';
import 'text_frames.dart';
import 'stickers.dart';
import 'studio_shape_library.dart';
import 'creative_tools.dart';
import 'vector_tools.dart';
import 'svg_import.dart';
import 'rich_type.dart';
import 'studio_effects.dart';
import 'studio_layer_fx.dart';
import 'optical_effects.dart';
import 'perspective.dart';
import 'freeform_gradient.dart';
import 'pixel_typography.dart';
import 'studio_area_selection.dart';
import 'studio_qr.dart';
import 'studio_font_catalog.dart';
import 'studio_glass.dart';
import 'studio_film_grain.dart';

class StudioRenderer {
  StudioRenderer(this.project,this.images,{this.preview=false,this.previewZoom=1});
  final bool preview;
  final double previewZoom;
  final _bounds=<String,Rect>{};
  final Project project;
  final Map<String,ui.Image> images;
  TextPainter textPainter(Layer l,String text,{Paint? foreground,Color? color,bool inlineColors=false,bool pathGlyph=false,double? layoutWidth,double? fontSize}){
    final automaticWeight = !l.flag('fontAxes') && studioVariableWeightFamilies.contains(l.font);
    final base=TextStyle(
      fontFamily:l.font,fontSize:fontSize??l.size,fontWeight:FontWeight.values[l.weight],
      fontVariations:l.flag('fontAxes')?[ui.FontVariation('wght',l.number('axisWeight',400,100,900)),ui.FontVariation('wdth',l.number('axisWidth',100,50,200)),ui.FontVariation('opsz',l.number('axisOptical',14,8,144)),ui.FontVariation('slnt',l.number('axisSlant',0,-20,0))]:automaticWeight?[ui.FontVariation('wght',(100*(l.weight+1)).toDouble())]:null,
      fontStyle:l.italic?FontStyle.italic:FontStyle.normal,
      decoration:TextDecoration.combine([if(l.underline)TextDecoration.underline,if(l.flag('strike'))TextDecoration.lineThrough]),wordSpacing:l.number('wordSpacing',0,-20,100),
      height:l.leading,letterSpacing:l.spacing,
      color:foreground==null?(color??Color(l.fill)):null,foreground:foreground);
    final rich=!pathGlyph&&text==l.text&&(wantsTextFrame(l)||wantsTextWarp(l)||l.flag('textPathEnabled')||l.curve.abs()<1&&l.option('curveMode','Arc')!='Circle'||l.text.contains('\n'))?richRuns(l):<Map<String,dynamic>>[];
    return TextPainter(text:rich.isEmpty?TextSpan(text:text,style:base):richSpan(text,base,rich,inlineColors:inlineColors,weightAxis:automaticWeight),
      textDirection:l.option('textDirection','LTR')=='RTL'?TextDirection.rtl:TextDirection.ltr,textAlign:l.align==0?TextAlign.left:l.align==1?TextAlign.center:l.align==2?TextAlign.right:TextAlign.justify)
      ..layout(minWidth:layoutWidth??(!pathGlyph&&l.option('box','Wrap')=='Fixed box'?l.w:0),maxWidth:layoutWidth??(pathGlyph||l.option('box','Wrap')=='Auto width'?double.infinity:math.max(1.0,l.w)));
  }
  StudioSticker? _sticker(Layer l) => l.type == 'sticker' ? stickerById(l.shape) : null;
  final _warpLayouts=<String,WarpLayout>{};
  WarpLayout warpLayout(Layer l)=>_warpLayouts.putIfAbsent(l.id,(){
    final glyphs=l.text.characters.toList(),sizes=<Size>[];
    for(final glyph in glyphs){final t=textPainter(l,glyph,pathGlyph:true);sizes.add(Size(t.width,t.height));t.dispose();}
    return layoutWarp(l,glyphs,sizes);
  });
  final _frameLayouts=<String,TextFrameLayout>{};
  TextFrameLayout frameLayout(Layer l)=>_frameLayouts.putIfAbsent(l.id,()=>layoutTextFrame(l,(text,width,size)=>textPainter(l,text,layoutWidth:width,fontSize:size)));
  Rect bounds(Layer l)=>_bounds.putIfAbsent(l.id,()=>_measure(l));
  Rect _measure(Layer l){
    if (_sticker(l) != null) {
      final artwork = Rect.fromCenter(center: Offset.zero, width: l.size, height: l.size);
      return l.flag('badge') ? Rect.fromLTRB(artwork.left-l.number('padL',20,0,400),artwork.top-l.number('padT',12,0,400),artwork.right+l.number('padR',20,0,400),artwork.bottom+l.number('padB',12,0,400)) : artwork;
    }
    if(l.type=='text'||l.type=='sticker'){
      final t=textPainter(l,l.text);
      final b=Rect.fromCenter(center:Offset.zero,width:t.width+8,height:t.height+8);t.dispose();
      final tBounds=usesTextFrame(l)?frameLayout(l).bounds.inflate(8):wantsTextFrame(l)?b:usesTextWarp(l)?warpLayout(l).bounds.inflate(8):wantsTextWarp(l)?b:usesCustomTextPath(l)?customTextPath(l).getBounds().inflate(l.size*2+ l.number('textPathNormal',0,-200,200).abs()):l.flag('textPathEnabled')?b:l.option('curveMode','Arc')=='Circle'?Rect.fromCenter(center:Offset.zero,width:math.max(l.size*2,b.width/math.pi+l.size*2),height:math.max(l.size*2,b.width/math.pi+l.size*2)):l.curve.abs()>1?b.inflate(l.size+l.curve.abs()*1.2):b;
      return l.flag('badge')?Rect.fromLTRB(tBounds.left-l.number('padL',20,0,400),tBounds.top-l.number('padT',12,0,400),tBounds.right+l.number('padR',20,0,400),tBounds.bottom+l.number('padB',12,0,400)):tBounds;
    }
    return Rect.fromCenter(center:Offset.zero,width:l.w,height:l.h);
  }
  Matrix4 matrix(Layer l){
    final warp=perspectiveMatrix(bounds(l),readQuad(l.extra['perspectiveQuad']));
    return Matrix4.identity()
    ..setEntry(3,2,.0007)
    ..translate(l.x,l.y)
    ..rotateZ(rad(l.rotation))
    ..rotateX(rad(warp==null?l.tiltX:0))
    ..rotateY(rad(warp==null?l.tiltY:0))
    ..scale(l.scale*l.number('stretchX',1,.25,3)*(l.flipX?-1:1),l.scale*l.number('stretchY',1,.25,3)*(l.flipY?-1:1))
    ..multiply(Matrix4.identity()..setEntry(0,1,math.tan(rad(l.number('skewX',0,-45,45)))))
    ..multiply(warp??Matrix4.identity());
  }
  Layer? hit(Offset point){
    for(final l in project.layers.reversed){
      if(!l.visible||l.locked||l.opacity<=0)continue;
      final inverse=Matrix4.tryInvert(planarMatrix(matrix(l)));
      if(inverse==null)continue;
      final b=bounds(l),local=MatrixUtils.transformPoint(inverse,point);
      final openPath=(l.shape=='Custom path'&&l.extra['pathClosed']==false)||l.flag('svgNoFill');
      // Filled shapes and photo frames honor their actual silhouette, so a ring
      // hole or a circle's empty corner does not steal the layer underneath.
      if(['shape','image'].contains(l.type)&&!openPath){
        if(b.contains(local)&&shape(l,b).contains(local))return l;
      }else if(b.contains(local)){return l;}
    }return null;
  }
  Path shape(Layer l,Rect r){
    final libraryShape=studioLibraryShapePath(l.shape,r);
    if(libraryShape!=null)return libraryShape;
    final p=Path();
    switch(l.shape){
      case 'SVG path':return importedSvgPath(l.extra,r);
      case 'Boolean path':return contourPath(l.extra['contours'],r,evenOdd:l.flag('evenOdd'));
      case 'Custom path':return vectorPath(readNodes(l.extra['nodes']),r,l.extra['pathClosed']!=false);
      case 'Circle':p.addOval(r);break;
      case 'Ring':p.fillType=PathFillType.evenOdd;p.addOval(r);final k=l.number('ringInner',.65,.05,.95);p.addOval(Rect.fromCenter(center:r.center,width:r.width*k,height:r.height*k));break;
      case 'Cross':p.addPolygon([Offset(r.left+r.width*.35,r.top),Offset(r.left+r.width*.65,r.top),Offset(r.left+r.width*.65,r.top+r.height*.35),Offset(r.right,r.top+r.height*.35),Offset(r.right,r.top+r.height*.65),Offset(r.left+r.width*.65,r.top+r.height*.65),Offset(r.left+r.width*.65,r.bottom),Offset(r.left+r.width*.35,r.bottom),Offset(r.left+r.width*.35,r.top+r.height*.65),Offset(r.left,r.top+r.height*.65),Offset(r.left,r.top+r.height*.35),Offset(r.left+r.width*.35,r.top+r.height*.35)],true);break;
      case 'Crescent':return Path.combine(PathOperation.difference,Path()..addOval(r),Path()..addOval(r.shift(Offset(r.width*l.number('crescentX',.30,-.8,.8),r.height*l.number('crescentY',-.12,-.8,.8)))));
      case 'Shield':p.addPolygon([r.topLeft,r.topRight,Offset(r.right,r.top+r.height*.62),Offset(r.center.dx,r.bottom),Offset(r.left,r.top+r.height*.62)],true);break;
      case 'Chevron':p.addPolygon([r.topLeft,Offset(r.left+r.width*.45,r.top),Offset(r.right,r.center.dy),Offset(r.left+r.width*.45,r.bottom),r.bottomLeft,Offset(r.left+r.width*.55,r.center.dy)],true);break;
      case 'Trapezoid':final inset=r.width*l.number('trapezoidInset',.2,0,.49);p.addPolygon([Offset(r.left+inset,r.top),Offset(r.right-inset,r.top),r.bottomRight,r.bottomLeft],true);break;
      case 'Burst':
      case 'Star burst':
        final count=l.number('points',12,3,24).round()*2;for(var i=0;i<count;i++){final a=i*2*math.pi/count-math.pi/2+rad(l.number('shapePointAngle',0,0,360)),k=i.isOdd?l.number('innerRadius',.72,.05,.95):1.0;final v=Offset(r.center.dx+math.cos(a)*r.width*k/2,r.center.dy+math.sin(a)*r.height*k/2);if(i==0){p.moveTo(v.dx,v.dy);}else{p.lineTo(v.dx,v.dy);}}p.close();break;
      case 'Pill':p.addRRect(RRect.fromRectAndRadius(r,Radius.circular(math.min(r.width,r.height)/2)));break;
      case 'Arrow':p.addPolygon([Offset(r.left,r.top+r.height*.35),Offset(r.center.dx,r.top+r.height*.35),Offset(r.center.dx,r.top),Offset(r.right,r.center.dy),Offset(r.center.dx,r.bottom),Offset(r.center.dx,r.bottom-r.height*.35),Offset(r.left,r.bottom-r.height*.35)],true);break;
      case 'Blob':p.moveTo(r.left,r.center.dy);p.cubicTo(r.left,r.top,r.right,r.top-r.height*.2,r.right,r.center.dy);p.cubicTo(r.right,r.bottom,r.left,r.bottom+r.height*.2,r.left,r.center.dy);p.close();break;
      case 'Triangle':p.moveTo(r.center.dx,r.top);p.lineTo(r.right,r.bottom);p.lineTo(r.left,r.bottom);p.close();break;
      case 'Star':
      case 'Polygon':
      case 'Hexagon':
      case 'Diamond':
        final n=l.shape=='Star'?l.number('points',5,3,24).round()*2:l.shape=='Polygon'?l.number('polygonSides',6,3,24).round():l.shape=='Hexagon'?6:4;
        for(var i=0;i<n;i++){final a=i*2*math.pi/n-math.pi/2+rad(l.number('shapePointAngle',0,0,360));final k=l.shape=='Star'&&i.isOdd ? l.number('innerRadius',.45,.05,.95) : 1.0;
          final x=r.center.dx+math.cos(a)*r.width/2*k,y=r.center.dy+math.sin(a)*r.height/2*k;
          if(i==0){p.moveTo(x,y);}else{p.lineTo(x,y);}}
        p.close();break;
      case 'Heart':
        p.moveTo(r.center.dx,r.bottom);
        p.cubicTo(r.left-r.width*.2,r.center.dy,r.left,r.top-r.height*.25,r.center.dx,r.top+r.height*.25);
        p.cubicTo(r.right,r.top-r.height*.25,r.right+r.width*.2,r.center.dy,r.center.dx,r.bottom);p.close();break;
      case 'Line':final thick=math.min(r.height,l.number('lineThickness',16,1,500));p.addRRect(RRect.fromRectAndRadius(Rect.fromCenter(center:r.center,width:r.width,height:thick),Radius.circular(l.flag('squareLineEnds')?0:thick/2)));break;
      case 'Bubble':
        p.addRRect(RRect.fromRectAndRadius(Rect.fromLTRB(r.left,r.top,r.right,r.bottom-r.height*.2),Radius.circular(r.height*.15)));
        p.moveTo(r.left+r.width*.2,r.bottom-r.height*.25);p.lineTo(r.left+r.width*.15,r.bottom);p.lineTo(r.left+r.width*.45,r.bottom-r.height*.25);p.close();break;
      default:
        Radius corner(String k)=>Radius.circular(math.min(l.number(k,l.radius,0,2048),math.min(r.width,r.height)/2));
        p.addRRect(RRect.fromRectAndCorners(r,topLeft:corner('tl'),topRight:corner('tr'),bottomLeft:corner('bl'),bottomRight:corner('br')));
    }return p;
  }
  Paint fill(Layer l,Rect b,{double alpha=1}){
    final p=Paint()..color=Color(l.fill).withOpacity(Color(l.fill).opacity*alpha);
    if(l.gradient){
      final a=rad(l.gradientAngle),spread=l.number('gradientSpread',1,.1,3),v=Offset(math.cos(a)*b.width/2,math.sin(a)*b.height/2)*spread;
      final center=Offset(b.left+b.width*l.number('gradientX',.5,0,1),b.top+b.height*l.number('gradientY',.5,0,1));
      final tile=switch(l.option('gradientRepeat','Clamp')){'Repeat'=>TileMode.repeated,'Mirror'=>TileMode.mirror,_=>TileMode.clamp};
      final values=l.extra['gradientColors'];
      final colors=(values is List&&values.whereType<int>().length>=2?values.whereType<int>().take(24).toList():[l.fill,l.fill2]).map((v)=>Color(v).withOpacity(Color(v).opacity*alpha)).toList();
      final raw=l.extra['gradientStops'];
      List<double>? stops;
      if(raw is List&&raw.length==colors.length&&raw.every((e)=>e is num)){stops=raw.map((e)=>(e as num).toDouble().clamp(0,1).toDouble()).toList()..sort();}
      if(l.option('gradientType','Linear')=='Radial'){p.shader=ui.Gradient.radial(center,math.max(1.0,math.max(b.width,b.height)/2*spread),colors,stops,tile);}
      else if(l.option('gradientType','Linear')=='Sweep'){p.shader=ui.Gradient.sweep(center,colors,stops,tile,a,a+2*math.pi);}
      else{p.shader=ui.Gradient.linear(center-v,center+v,colors,stops,tile);}
    }return p;
  }
  bool mesh(Layer l)=>l.gradient&&['Mesh','Freeform'].contains(l.option('gradientType','Linear'));
  List<Color> meshColors(Layer l)=>[Color(l.color('meshTL',l.fill)),Color(l.color('meshTR',l.fill2)),Color(l.color('meshBL',0xfffa74bb)),Color(l.color('meshBR',0xff3a66f6))];
  void drawLayerMesh(Canvas c,Layer l,Rect b){
    if(l.option('gradientType','Linear')=='Freeform'){drawFreeform(c,b,readGradientPoints(l.extra['freeformPoints'],fallback:[l.fill,l.fill2,0xfffa74bb,0xff3a66f6]),l.number('freeformPower',2,1,5),preview:preview);}else{drawMesh(c,b,meshColors(l),preview:preview);}
  }
  Paint outlinePaint(Layer l,Rect b){
    final p=Paint()..color=Color(l.strokeColor)..style=PaintingStyle.stroke..strokeWidth=l.stroke..strokeJoin=StrokeJoin.round..strokeCap=strokeCapFor(l.option('lineCap','Round'));
    if(l.flag('strokeGradient')){
      final angle=rad(l.number('strokeGradientAngle',0,0,360)),axis=Offset(math.cos(angle),math.sin(angle));
      final extent=math.max(1.0,(axis.dx.abs()*b.width+axis.dy.abs()*b.height)/2);
      p.color=Colors.white;
      p.shader=ui.Gradient.linear(b.center-axis*extent,b.center+axis*extent,[Color(l.strokeColor),Color(l.color('strokeGradientEnd',0xffb9f56a))]);
    }
    return p;
  }
  void longShadow(Canvas c,Layer l,void Function(Paint,Offset) draw){
    final length=l.number('longShadowLength',0,0,160),color=Color(l.color('longShadowColor',0xff000000)),alpha=color.opacity*l.number('longShadowOpacity',.8,0,1);
    if(length<=0||alpha<=0)return;
    final angle=rad(l.number('longShadowAngle',135,0,360)),axis=Offset(math.cos(angle),math.sin(angle));
    final count=math.max(1,math.min(preview?32:96,length.ceil()));
    c.saveLayer(null,Paint()..color=Colors.white.withOpacity(alpha));
    final p=Paint()..color=color.withOpacity(1);
    for(var i=count;i>=1;i--)draw(p,axis*(length*i/count));
    c.restore();
  }
  void drawText(Canvas c,Layer l,Rect b){
    final sticker = _sticker(l);
    final box = Rect.fromCenter(center: Offset.zero, width: l.size, height: l.size);
    final silhouette = sticker == null ? null : stickerPath(sticker, box);
    final useFrame=usesTextFrame(l),usePath=!wantsTextFrame(l)&&usesCustomTextPath(l),useWarp=!wantsTextFrame(l)&&usesTextWarp(l);
    final frame=useFrame?frameLayout(l):null;
    final warp=useWarp?warpLayout(l):null;
    final pathGlyphs=usePath?l.text.characters.toList():<String>[];
    final widths=<double>[];
    for(final glyph in pathGlyphs){final t=textPainter(l,glyph,pathGlyph:true);widths.add(t.width);t.dispose();}
    final pathPlacements=usePath?layoutTextPath(customTextPath(l),widths,alignment:l.option('textPathAlign','Center'),offset:l.number('textPathOffset',0,-1,1),normal:l.number('textPathNormal',0,-200,200),reverse:l.flag('textPathReverse'),fit:l.extra['textPathFit']!=false,rotate:l.extra['textPathRotate']!=false):<TextPathPlacement>[];
    Paint? cachedPathPaint;
    Color? cachedPathColor;
    bool? cachedInlineColors;
    final cachedGlyphs=<String,TextPainter>{};
    void clearPathGlyphs(){for(final t in cachedGlyphs.values){t.dispose();}cachedGlyphs.clear();}
    void draw(Paint p,Offset shift,{bool inlineColors=false}){
      if (silhouette != null) {
        c.drawPath(shift == Offset.zero ? silhouette : silhouette.shift(shift), p);
        return;
      }
      if(useFrame&&frame!=null){
        if(!identical(cachedPathPaint,p)||cachedPathColor!=p.color||cachedInlineColors!=inlineColors){clearPathGlyphs();cachedPathPaint=p;cachedPathColor=p.color;cachedInlineColors=inlineColors;}
        for(final part in frame.parts){
          final key='${part.width}:${part.fontSize}:${part.text}';
          final t=cachedGlyphs.putIfAbsent(key,()=>textPainter(l,part.text,foreground:p,inlineColors:inlineColors,layoutWidth:part.width,fontSize:part.fontSize));
          c.save();c.translate(part.origin.dx+shift.dx,part.origin.dy+shift.dy);
          if(part.rotation!=0)c.rotate(part.rotation);
          if(part.clip!=null)c.clipRect(part.clip!);
          t.paint(c,Offset.zero);c.restore();
        }
        return;
      }
      if(useWarp&&warp!=null){
        if(!identical(cachedPathPaint,p)||cachedPathColor!=p.color){clearPathGlyphs();cachedPathPaint=p;cachedPathColor=p.color;}
        for(final item in warp.placements){
          final t=cachedGlyphs.putIfAbsent(item.glyph,()=>textPainter(l,item.glyph,foreground:p,pathGlyph:true));
          c.save();c.translate(item.position.dx+shift.dx,item.position.dy+shift.dy);c.rotate(item.angle);c.scale(item.scaleX,item.scaleY);
          t.paint(c,Offset(-t.width/2,-t.height/2));c.restore();
        }
        return;
      }
      if(usePath){
        if(!identical(cachedPathPaint,p)||cachedPathColor!=p.color){clearPathGlyphs();cachedPathPaint=p;cachedPathColor=p.color;}
        for(final placement in pathPlacements){
          final glyph=pathGlyphs[placement.index];
          final t=cachedGlyphs.putIfAbsent(glyph,()=>textPainter(l,glyph,foreground:p,pathGlyph:true));
          c.save();c.translate(placement.position.dx+shift.dx,placement.position.dy+shift.dy);c.rotate(placement.angle);c.scale(placement.scale);
          t.paint(c,Offset(-t.width/2,-t.height/2));c.restore();
        }
        return;
      }
      if(wantsTextFrame(l)||wantsTextWarp(l)||l.flag('textPathEnabled')||(l.curve.abs()<1&&l.option('curveMode','Arc')!='Circle')||l.text.contains('\n')){
        final t=textPainter(l,l.text,foreground:p,inlineColors:inlineColors);t.paint(c,Offset(-t.width/2,-t.height/2)+shift);t.dispose();return;
      }
      final glyphs=l.text.characters.map((s)=>textPainter(l,s,foreground:p)).toList();
      final total=glyphs.fold<double>(0,(v,t)=>v+t.width);
      final circle=l.option('curveMode','Arc')=='Circle';final sweep=circle?2*math.pi:rad(l.curve),radius=math.max(l.size*.6,total/sweep.abs());
      double pos=-total/2;
      for(final t in glyphs){
        final a=(pos+t.width/2)/radius*(sweep<0?-1:1);
        c.save();
        if(circle){final angle=(pos+t.width/2)/radius+rad(l.number('circleStart',0,-180,180));c.translate(math.sin(angle)*radius+shift.dx,-math.cos(angle)*radius+shift.dy);c.rotate(angle);}
        else if(l.option('curveMode','Arc')=='Arch'){final x=pos+t.width/2;final q=x/math.max(1.0,total/2);c.translate(x+shift.dx,q*q*l.curve/2+shift.dy);c.rotate(math.atan(q*l.curve/math.max(1.0,total/2)));}
        else if(l.option('curveMode','Arc')=='Wave'){final x=pos+t.width/2;final z=x/math.max(1.0,total)*2*math.pi;c.translate(x+shift.dx,math.sin(z)*l.curve/2+shift.dy);c.rotate(math.atan(math.cos(z)*l.curve*math.pi/math.max(1.0,total)));}
        else{c.translate(math.sin(a)*radius*(sweep<0?-1:1)+shift.dx,(1-math.cos(a))*radius*(sweep<0?-1:1)+shift.dy);c.rotate(a);}
        t.paint(c,Offset(-t.width/2,-t.height/2));c.restore();pos+=t.width;t.dispose();
      }
    }
    if(l.shadow>0||l.shadowX!=0||l.shadowY!=0){
      if(l.shadow>0){draw(Paint()..color=Color(l.shadowColor)..maskFilter=MaskFilter.blur(BlurStyle.normal,l.shadow/2),Offset(l.shadowX,l.shadowY));}
    }
    for(final s in l.effects('shadows')){
      final blur=(s['blur'] is num?(s['blur'] as num).toDouble():12.0).clamp(0,100).toDouble();
      final p=Paint()..color=Color(s['color'] is int?s['color'] as int:0x88000000);
      if(blur>0)p.maskFilter=MaskFilter.blur(BlurStyle.normal,blur/2);
      draw(p,Offset(s['x'] is num?(s['x'] as num).toDouble():8,s['y'] is num?(s['y'] as num).toDouble():8));
    }
    longShadow(c,l,(paint,offset)=>draw(paint,offset));
    final glow=l.number('glow',0,0,100);
    if(glow>0)draw(Paint()..color=Color(l.color('glowColor',0xffb9f56a)).withOpacity(l.number('glowOpacity',.8,0,1))..maskFilter=MaskFilter.blur(BlurStyle.normal,glow/2),Offset.zero);
    final step=preview?math.max(1,(1/(previewZoom*l.scale).clamp(.05,1)).floor()):1;
    drawPixelExtrusion(c,l,step,(paint,offset)=>draw(paint,offset));
    if (silhouette != null && l.stroke <= 0 && l.effects('outlines').isEmpty) drawStickerBorder(c, silhouette, l.size);
    for(final s in l.effects('outlines').reversed){
      draw(Paint()..color=Color(s['color'] is int?s['color'] as int:0xff000000)..style=PaintingStyle.stroke..strokeWidth=(s['width'] is num?(s['width'] as num).toDouble():4.0).clamp(0,100).toDouble()..strokeJoin=StrokeJoin.values[l.number('join',0,0,2).round()],Offset.zero);
    }
    // A layer-space gradient is masked by the complete warped silhouette,
    // rather than restarting in each transformed glyph's coordinate system.
    void drawFace(Paint paint,{bool inlineColors=false}){
      if((useWarp||useFrame||usePath)&&paint.shader!=null){
        final buffer=b.inflate(math.max(l.size,l.stroke*2));
        c.saveLayer(buffer,Paint());
        draw(Paint()..color=Colors.white..style=paint.style..strokeWidth=paint.strokeWidth..strokeJoin=paint.strokeJoin..strokeCap=paint.strokeCap,Offset.zero);
        c.saveLayer(buffer,Paint()..blendMode=BlendMode.srcIn);
        c.drawRect(buffer,Paint()..color=paint.color..shader=paint.shader);c.restore();c.restore();
      }else{draw(paint,Offset.zero,inlineColors:inlineColors);}
    }
    if(l.stroke>0)drawFace(outlinePaint(l,b));
    final fillOpacity=l.number('fillOpacity',1,0,1);
    if(fillOpacity<1)c.saveLayer(null,Paint()..color=Colors.white.withOpacity(fillOpacity));
    final texture=images[l.option('texture','')];
    if(hasMaterial(l)){drawMaterial(c,l,b.inflate(1),b.inflate(l.size),(paint,shift)=>draw(paint,shift));}
    else if(texture!=null){c.saveLayer(b.inflate(l.size),Paint());draw(Paint()..color=Colors.white,Offset.zero);textureFill(c,l,b,texture);c.restore();}else if(mesh(l)){c.saveLayer(b.inflate(l.size),Paint());draw(Paint()..color=Colors.white,Offset.zero);c.saveLayer(b.inflate(l.size),Paint()..blendMode=BlendMode.srcIn);drawLayerMesh(c,l,b.inflate(1));c.restore();c.restore();}else{drawFace(fill(l,b),inlineColors:!l.gradient);}
    if(hasFillPattern(l)){
      c.saveLayer(b.inflate(l.size),Paint());
      draw(Paint()..color=Colors.white,Offset.zero);
      c.saveLayer(b.inflate(l.size),Paint()..blendMode=BlendMode.srcIn);
      drawFillPattern(c,b.inflate(l.size),l,preview:preview);
      c.restore();c.restore();
    }
    if(fillOpacity<1)c.restore();
    if(!usePath&&!useWarp&&!useFrame)innerLighting(c,b.inflate(l.size),l,(canvas,shift,paint){canvas.save();canvas.translate(shift.dx,shift.dy);if(silhouette!=null){canvas.drawPath(silhouette,paint);}else if(wantsTextFrame(l)||wantsTextWarp(l)||l.flag('textPathEnabled')||(l.curve.abs()<1&&l.option('curveMode','Arc')!='Circle')||l.text.contains('\n')){final t=textPainter(l,l.text,foreground:paint);t.paint(canvas,Offset(-t.width/2,-t.height/2));t.dispose();}canvas.restore();});
    if(!usePath&&!useWarp&&!useFrame&&usesPixelOrnaments(l)){
      final text=textPainter(l,l.text);
      drawPixelOrnaments(c,l,text);
      text.dispose();
    }
    if (sticker != null) drawStickerDetails(c, sticker, box);
    clearPathGlyphs();
  }
  void textureFill(Canvas c,Layer l,Rect b,ui.Image image){
    c.saveLayer(b.inflate(l.size),Paint()..blendMode=BlendMode.srcIn);
    c.save();c.translate(b.center.dx+l.number('textureX',0,-1,1)*b.width,b.center.dy+l.number('textureY',0,-1,1)*b.height);
    c.rotate(rad(l.number('textureRotate',0,-180,180)));final scale=l.number('textureScale',1,.1,5);c.scale(scale);c.translate(-b.center.dx,-b.center.dy);
    paintImage(canvas:c,rect:b,image:image,fit:BoxFit.cover,filterQuality:preview?FilterQuality.medium:FilterQuality.high);
    c.restore();c.restore();
  }
  List<double> multiply(List<double>a,List<double>b){
    final out=List<double>.filled(20,0);
    for(var row=0;row<4;row++){for(var col=0;col<5;col++){
      double sum=col==4?a[row*5+4]:0;for(var k=0;k<4;k++){sum+=a[row*5+k]*b[k*5+col];}out[row*5+col]=sum;
    }}return out;
  }
  ColorFilter? filter(Layer l){
    final preset=photoMatrix(l.option('photoPreset','Original'),l.number('photoIntensity',1,0,1));
    final tone=layerDuotoneMatrix(l);
    ColorFilter? result(List<double>? base){
      if(tone!=null)return ColorFilter.matrix(base==null?tone:multiply(tone,base));
      return base==null?null:ColorFilter.matrix(base);
    }
    if(l.brightness==100&&l.contrast==100&&l.saturation==100&&l.hue==0&&l.number('exposure',0)==0&&l.number('warmth',0)==0&&l.number('tint',0)==0&&l.number('vibrance',0)==0)return result(preset);
    final b=l.brightness/100*math.pow(2,l.number('exposure',0,-2,2)).toDouble(),k=l.contrast/100,s=(l.saturation/100+l.number('vibrance',0,-100,100)/200).clamp(0,3).toDouble(),t=128*(1-k);
    final q=(1-s);final a=rad(l.hue),co=math.cos(a),si=math.sin(a);
    final hue=[.213+.787*co-.213*si,.715-.715*co-.715*si,.072-.072*co+.928*si,0.0,0.0,
      .213-.213*co+.143*si,.715+.285*co+.140*si,.072-.072*co-.283*si,0.0,0.0,
      .213-.213*co-.787*si,.715-.715*co+.715*si,.072+.928*co+.072*si,0.0,0.0,0.0,0.0,0.0,1.0,0.0];
    final sat=[.213*q+s,.715*q,.072*q,0.0,0.0,.213*q,.715*q+s,.072*q,0.0,0.0,.213*q,.715*q,.072*q+s,0.0,0.0,0.0,0.0,0.0,1.0,0.0];
    final warmth=l.number('warmth',0,-100,100)*.7,tint=l.number('tint',0,-100,100)*.5;
    final bc=[b*k,0.0,0.0,0.0,t+warmth,0.0,b*k,0.0,0.0,t-tint,0.0,0.0,b*k,0.0,t-warmth,0.0,0.0,0.0,1.0,0.0];
    final adjusted=multiply(bc,multiply(sat,hue));return result(preset==null?adjusted:multiply(adjusted,preset));
  }
  void layer(Canvas c,Layer l){
    if(!l.visible||l.opacity<=0)return;
    final b=bounds(l);
    c.save();c.transform(matrix(l).storage);
    final p=Paint()..color=Colors.white.withOpacity(l.opacity)..blendMode=blends[l.blend];
    if(l.blur>0)p.imageFilter=ui.ImageFilter.blur(sigmaX:l.blur/2,sigmaY:l.blur/2,tileMode:TileMode.decal);
    p.colorFilter=filter(l);
    final composite=l.opacity<1||l.blend!=0||l.blur>0||p.colorFilter!=null||hasLayerRelight(l);
    if(composite)c.saveLayer(null,p);
    if(l.type=='text'||l.type=='sticker'){
      if(l.flag('badge')){final rr=RRect.fromRectAndRadius(b,Radius.circular(l.number('badgeRadius',16,0,500)));c.drawRRect(rr,Paint()..color=Color(l.color('badgeColor',0x99000000)));final sw=l.number('badgeStroke',0,0,40);if(sw>0)c.drawRRect(rr,Paint()..color=Color(l.color('badgeStrokeColor',0xffffffff))..style=PaintingStyle.stroke..strokeWidth=sw);}
      drawText(c,l,b);
      if(l.flag('reflection')) drawPixelReflection(c,l,b,()=>drawText(c,l,b));
    }else if(l.type=='brush'){
      final p=Paint()..color=Color(l.fill)..style=PaintingStyle.stroke..strokeWidth=l.stroke.clamp(1,100).toDouble()..strokeCap=strokeCapFor(l.option('lineCap','Round'))..strokeJoin=StrokeJoin.round;
      final raw=l.extra['paths'];if(raw is List){for(final points in raw.whereType<List>().take(100)){final valid=points.whereType<List>().take(4000).where((pt)=>pt.length==2&&pt.every((e)=>e is num&&e.isFinite)).toList();if(valid.isEmpty)continue;
        Offset pos(List pt)=>Offset((pt[0] as num).toDouble()*l.w,(pt[1] as num).toDouble()*l.h);
        final first=pos(valid.first),path=Path()..moveTo(first.dx,first.dy);for(final pt in valid.skip(1)){final v=pos(pt);path.lineTo(v.dx,v.dy);}c.drawPath(patternPath(path,l),p);if(valid.length==1)c.drawCircle(first,p.strokeWidth/2,Paint()..color=p.color);}}
    }else if(l.type=='qr'){
      try{
        final q=studioQrImage(l.text,l.option('qrRecovery','Medium'));
        paintStudioQr(c,b,q,l.number('qrMargin',4,4,12).round(),Color(l.fill),Color(l.fill2));
      }catch(_){}
    }
    else{
      final path=shape(l,b);
      final openPath=(l.shape=='Custom path'&&l.extra['pathClosed']==false)||l.flag('svgNoFill');
      if(l.type=='shape'&&!openPath)longShadow(c,l,(paint,offset)=>c.drawPath(path.shift(offset),paint));
      final depth=l.number('objectDepth',0,0,50).round(),angle=rad(l.number('objectLight',135,0,360));
      final step=preview?math.max(1,(1/(previewZoom*l.scale).clamp(.05,1)).floor()):1;
      for(var i=openPath?0:depth;i>0;i-=step){c.drawPath(path.shift(Offset(math.cos(angle)*i,math.sin(angle)*i)),Paint()..color=Color.lerp(Color(l.color('objectSide',0xff353b40)),Colors.black,i/math.max(1,depth)*.3)!);}
      if(l.shadow>0&&!openPath)c.drawPath(path.shift(Offset(l.shadowX,l.shadowY)),Paint()..color=Color(l.shadowColor)..maskFilter=MaskFilter.blur(BlurStyle.normal,l.shadow/2));
      final fillOpacity=l.number('fillOpacity',1,0,1);
      if(fillOpacity<1)c.saveLayer(null,Paint()..color=Colors.white.withOpacity(fillOpacity));
      final glass=hasBackdropGlass(l);
      final tintWithFill=glass&&glassUsesShapeFill(l);
      if(tintWithFill)c.saveLayer(b,Paint()..color=Colors.white.withOpacity(glassTintOpacity(l)));
      if(glass&&!tintWithFill){paintGlassTint(c,path,l);}
      else if(l.type=='image'&&images[l.asset]!=null){
        c.save();c.clipPath(path);
        final tint=l.number('overlayTint',0,0,1),fade=l.number('edgeFade',0,0,1),mask=readMaskStrokes(l.extra['maskStrokes']);
        final area=StudioAreaSelection.tryParse(l.extra['areaSelection']);
        final directional=l.flag('directionalFade')&&l.number('fadeStrength',1,0,1)>0;
        final maskInvert=l.flag('maskInvert'),maskStrength=l.number('maskStrength',1,0,1),masked=maskStrength>0&&(mask.isNotEmpty||maskInvert);
        if(tint>0||fade>0||directional||masked||area!=null)c.saveLayer(b,Paint());
        c.save();c.translate(b.center.dx+l.number('cropX',0,-1,1)*b.width/2,b.center.dy+l.number('cropY',0,-1,1)*b.height/2);c.scale(l.number('cropScale',1,1,5));c.translate(-b.center.dx,-b.center.dy);paintImage(canvas:c,rect:b,image:images[l.asset]!,fit:l.contain?BoxFit.contain:BoxFit.cover,filterQuality:preview?FilterQuality.medium:FilterQuality.high);c.restore();
        if(tint>0)c.drawRect(b,Paint()..blendMode=BlendMode.srcATop..color=Color(l.color('overlayColor',0xffb9f56a)).withOpacity(tint));
        if(fade>0)c.drawRect(b,Paint()..blendMode=BlendMode.dstIn..shader=ui.Gradient.radial(b.center,math.max(b.width,b.height)*.72,[Colors.white,Colors.white,Colors.white.withOpacity(1-fade)],[0,.45,1]));
        if(directional){
          final angle=rad(l.number('fadeAngle',90,0,360)),axis=Offset(math.cos(angle),math.sin(angle));
          final extent=(axis.dx.abs()*b.width+axis.dy.abs()*b.height)/2;
          final direction=l.flag('fadeReverse')?-axis:axis;
          c.drawRect(b,Paint()..blendMode=BlendMode.dstIn..shader=ui.Gradient.linear(b.center-direction*extent,b.center+direction*extent,[Colors.white,Colors.white,Colors.white.withOpacity(1-l.number('fadeStrength',1,0,1))],[0,l.number('fadeStart',.35,0,.95),1]));
        }
        if(masked)applyImageMask(c,b,mask,inverted:maskInvert,strength:maskStrength);
        if(area!=null){
          c.saveLayer(b,Paint()..blendMode=BlendMode.dstIn);
          paintStudioAreaSelectionMask(c,b,area);c.restore();
        }
        if(tint>0||fade>0||directional||masked||area!=null)c.restore();c.restore();
      }else if(!openPath&&l.type=='shape'&&hasMaterial(l)){drawMaterial(c,l,b,b.inflate(28),(paint,shift)=>c.drawPath(path.shift(shift),paint));}
      else if(!openPath&&images[l.option('texture','')]!=null){c.saveLayer(b,Paint());c.drawPath(path,Paint()..color=Colors.white);textureFill(c,l,b,images[l.option('texture','')]!);c.restore();}else if(!openPath&&mesh(l)){c.save();c.clipPath(path);drawLayerMesh(c,l,b);c.restore();}else if(!openPath){c.drawPath(path,fill(l,b));}
      if(tintWithFill)c.restore();
      if(!openPath&&l.type=='shape'&&hasFillPattern(l)){c.save();c.clipPath(path);drawFillPattern(c,b,l,preview:preview);c.restore();}
      if(fillOpacity<1)c.restore();
      if(!openPath&&l.type=='shape')innerLighting(c,b.inflate(60),l,(canvas,shift,paint)=>canvas.drawPath(path.shift(shift),paint));
      for(final s in l.effects('outlines').reversed){c.drawPath(path,Paint()..color=Color(s['color'] is int?s['color'] as int:0xff000000)..strokeWidth=(s['width'] is num?(s['width'] as num).toDouble():4.0).clamp(0,100).toDouble()..style=PaintingStyle.stroke..strokeJoin=StrokeJoin.values[l.number('join',0,0,2).round()]);}
      final edge=l.number('edgeLight',0,0,1);if(edge>0)c.drawPath(path,Paint()..style=PaintingStyle.stroke..strokeWidth=math.max(1.0,math.min(b.width,b.height)*.012)..shader=ui.Gradient.linear(b.topLeft,b.bottomRight,[Colors.white.withOpacity(edge),Colors.transparent,Colors.black.withOpacity(edge*.4)]));
      if(glass)paintGlassEdge(c,path,b,l);
      if(l.stroke>0){
        final placement=l.type=='shape'&&!openPath?l.option('shapeStrokeAlign','Center'):'Center';
        final paint=outlinePaint(l,b);
        c.save();
        if(placement=='Inside'||placement=='Outside'){
          final mask=placement=='Inside'?path:Path.combine(PathOperation.difference,
            Path()..addRect(path.getBounds().inflate(l.stroke*4+4)),path);
          c.clipPath(mask);
          paint.strokeWidth*=2;
        }
        c.drawPath(patternPath(path,l),paint);
        c.restore();
      }
    }
    paintLayerRelight(c,b,l);
    if(composite)c.restore();c.restore();
  }
  Path patternPath(Path path,Layer l)=>l.flag('dashed')?dashPath(path,l.number('dashLength',24,2,200),l.number('dashGap',12,2,200),l.number('dashOffset',0,0,400)):path;
  void background(Canvas c,Rect r){
    if(project.flag('bgFreeform')){drawFreeform(c,r,readGradientPoints(project.extra['bgFreeformPoints'],fallback:[project.bg,0xff5876a7,0xffca6299,0xff222b53]),project.number('bgFreeformPower',2,1,5),preview:preview);backgroundPattern(c,r,project,preview:preview);drawBackgroundTexture(c,r,project);return;}
    if(project.flag('bgMesh')){drawMesh(c,r,[Color(project.color('bgMeshTL',project.bg)),Color(project.color('bgMeshTR',0xff5876a7)),Color(project.color('bgMeshBL',0xffca6299)),Color(project.color('bgMeshBR',0xff222b53))],preview:preview);backgroundPattern(c,r,project,preview:preview);drawBackgroundTexture(c,r,project);return;}
    final p=Paint()..color=Color(project.bg);
    if(project.flag('bgGradient')){final a=rad(project.number('bgAngle',90,0,360)),v=Offset(math.cos(a)*r.width/2,math.sin(a)*r.height/2);p.shader=ui.Gradient.linear(r.center-v,r.center+v,[Color(project.bg),Color(project.color('bg2',0xff536735))]);}
    c.drawRect(r,p);backgroundPattern(c,r,project,preview:preview);drawBackgroundTexture(c,r,project);
  }
  void _maskWithBelow(Canvas c, Rect bounds, Layer below) {
    c.saveLayer(bounds, Paint()..blendMode=BlendMode.dstIn);
    if(below.visible&&below.opacity>0){
      final mask=Layer.fromJson(below.toJson())..blend=0;
      layer(c,mask);
    }
    c.restore();
  }
  void _paintArtworkLayer(Canvas c, Rect bounds, int index) {
    final l=project.layers[index];
    if(!l.visible||l.opacity<=0)return;
    if(l.flag('clipBelow')&&index>0){
      c.saveLayer(bounds,Paint());
      layer(c,l);
      _maskWithBelow(c,bounds,project.layers[index-1]);
      c.restore();
    }else{layer(c,l);}
  }
  void _paintGlassBackdrop(Canvas c,Rect r,bool transparent,int index) {
    final l=project.layers[index];
    final mix=glassMix(l)*l.opacity;
    final filter=glassColorFilter(l);
    final x=l.glass/2,y=glassBlurY(l)/2;
    if(mix<=0||(x==0&&y==0&&filter==null)||(transparent&&index==0))return;
    final path=shape(l,bounds(l)).transform(matrix(l).storage);
    final output=path.getBounds().inflate(2).intersect(r);
    if(output.isEmpty||!output.isFinite)return;
    final input=output.inflate(glassSamplePadding(l)).intersect(r);
    final clipBelow=l.flag('clipBelow')&&index>0?project.layers[index-1]:null;
    if(clipBelow!=null&&(!clipBelow.visible||clipBelow.opacity<=0))return;
    c.save();
    c.clipRect(input,doAntiAlias:false);
    if(transparent){
      // Replace the original premultiplied sample rather than painting it twice.
      c.saveLayer(input,Paint()
        ..color=Colors.white.withOpacity(mix)..blendMode=BlendMode.dstOut);
      c.drawPath(path,Paint()..color=Colors.white);
      if(clipBelow!=null)_maskWithBelow(c,input,clipBelow);
      c.restore();
    }
    c.saveLayer(input,Paint()..color=Colors.white.withOpacity(mix)
      ..blendMode=transparent?BlendMode.plus:BlendMode.srcOver);
    c.saveLayer(input,Paint()..colorFilter=filter
      ..imageFilter=(x>0||y>0)?ui.ImageFilter.blur(sigmaX:x,sigmaY:y,tileMode:transparent?TileMode.decal:TileMode.clamp):null);
    if(!transparent)background(c,r);
    // Replay lower artwork and pane finishes, not their backdrop passes.
    // This keeps overlapping panes from repeatedly re-blurring each other.
    for(var j=0;j<index;j++){_paintArtworkLayer(c,r,j);}
    c.restore();
    // Clip *after* blur so a pane samples outside its silhouette, not just inside.
    c.saveLayer(input,Paint()..blendMode=BlendMode.dstIn);
    c.drawPath(path,Paint()..color=Colors.white);
    c.restore();
    if(clipBelow!=null)_maskWithBelow(c,input,clipBelow);
    c.restore();
    c.restore();
  }
  int rasterTileHalo(double scale,{required bool transparent}){
    // A pane samples already-filtered lower layers; bloom then samples the
    // artwork composite. Add nested radii instead of cropping them at seams.
    var lowerBlur=0.0,glassBlur=0.0;
    for(final l in project.layers){
      if(!l.visible||l.opacity<=0)continue;
      glassBlur=math.max(glassBlur,lowerBlur+glassSamplePadding(l));
      final stretch=math.max(l.number('stretchX',1,.25,3),l.number('stretchY',1,.25,3));
      final skew=l.number('skewX',0,-45,45).abs()*math.pi/180;
      var inner=l.shadow;
      if(l.type=='text'||l.type=='sticker'){
        inner=math.max(inner,l.number('glow',0,0,100));
        for(final shadow in l.effects('shadows')){
          final blur=shadow['blur'];
          inner=math.max(inner,blur is num?blur.clamp(0,100).toDouble():12.0);
        }
        if(l.flag('reflection')){
          inner=math.max(inner,l.number('pxReflectionBlur',0,0,30)*math.max(1.0,l.number('pxReflectionScale',1,.15,2)));
        }
      }
      lowerBlur=math.max(lowerBlur,(inner+l.blur)*l.scale*stretch*(1+math.tan(skew))*1.5);
    }
    final bloom=project.number('bloomAmount',0,0,1)>0?project.number('bloomRadius',20,1,80)*1.5:0.0;
    final rgb=!transparent&&project.number('rgbStrength',1,0,1)>0?project.number('rgbDistance',0,0,60):0.0;
    return math.max(32,((math.max(lowerBlur,glassBlur)+math.max(bloom,rgb))*scale).ceil()+8);
  }
  void _paintArtwork(Canvas c,Rect r,bool transparent){
    if(!transparent)background(c,r);
    for(var i=0;i<project.layers.length;i++){
      final l=project.layers[i];
      if(l.visible&&l.opacity>0&&hasBackdropGlass(l)){
        _paintGlassBackdrop(c,r,transparent,i);
      }
      _paintArtworkLayer(c,r,i);
    }
  }
  void paint(Canvas c,{bool? transparent,Set<String> selected=const {},bool grid=false,bool checker=false,String visionMode='Normal'}){
    _bounds.clear();_warpLayouts.clear();_frameLayouts.clear();
    final size=Size(project.width.toDouble(),project.height.toDouble()),r=Offset.zero&size;
    c.save();c.clipRect(r);
    if((transparent??project.transparent)&&checker){
      final step=preview?math.max(32.0,8/previewZoom):32.0;for(double y=0;y<size.height;y+=step){for(double x=0;x<size.width;x+=step){
        c.drawRect(Rect.fromLTWH(x,y,step,step),Paint()..color=((x~/step+y~/step).isEven?const Color(0xff343941):const Color(0xff292e35)));
      }}
    }
    final simulation=visionMatrix(visionMode);
    if(simulation!=null)c.saveLayer(r,Paint()..colorFilter=ColorFilter.matrix(simulation));
    final grading=Layer('global','shape','Global',0,0)..brightness=project.number('brightness',100,0,200)..contrast=project.number('contrast',100,0,200)..saturation=project.number('saturation',100,0,200)..hue=project.number('hue',0,-180,180);
    grading.extra['warmth']=project.number('warmth',0,-100,100);
    final baseFilter=filter(grading);
    final tone=duotoneMatrix(project);
    final globalFilter=tone==null?baseFilter:ColorFilter.matrix(tone);
    // Preserve the existing grading when duotone is active by nesting filters.
    final nestedGrade=tone!=null?baseFilter:null;
    // Isolate artwork from the checkerboard, and apply post effects before the guides.
    final isolate=globalFilter!=null||((transparent??project.transparent)&&(checker||project.number('vignette',0)>0||project.number('grain',0)>0||project.number('scanlines',0)>0||project.number('halftone',0)>0||project.number('lightLeak',0)>0||project.number('colorWash',0)>0||project.number('bloomAmount',0)>0));
    if(isolate)c.saveLayer(r,Paint()..colorFilter=globalFilter);
    if(nestedGrade!=null)c.saveLayer(r,Paint()..colorFilter=nestedGrade);
    final alphaBackground=transparent??project.transparent;
    final bloom=project.number('bloomAmount',0,0,1);
    final rgb=alphaBackground?0.0:project.number('rgbDistance',0,0,60)*project.number('rgbStrength',1,0,1);
    if(bloom>0||rgb>0){
      final recorder=ui.PictureRecorder(),recording=Canvas(recorder,r);
      _paintArtwork(recording,r,alphaBackground);
      final picture=recorder.endRecording();
      try{
        drawOpticalArtwork(c,r,picture,project,transparent:alphaBackground);
      }finally{picture.dispose();}
    }else{_paintArtwork(c,r,alphaBackground);}
    final vig=project.number('vignette',0,0,1);
    if(vig>0)c.drawRect(r,Paint()..blendMode=BlendMode.srcATop..shader=ui.Gradient.radial(r.center,math.sqrt(r.width*r.width+r.height*r.height)/2,[Colors.transparent,Colors.transparent,Color(project.color('vignetteColor',0xff000000)).withOpacity(vig)],[0,project.number('vignetteMid',.55,0,.95),1]));
    paintStudioFilmGrain(c,r,amount:project.number('grain',0,0,1),
      size:project.number('grainSize',2,1,20),colored:project.flag('colorGrain'),
      previewZoom:preview?previewZoom:null);
    final scan=project.number('scanlines',0,0,1);
    if(scan>0){final p=Paint()..color=Colors.black.withOpacity(scan)..blendMode=BlendMode.srcATop;for(double y=0;y<r.height;y+=project.number('scanSpacing',10,2,100))c.drawRect(Rect.fromLTWH(0,y,r.width,1),p);}
    final halftone=project.number('halftone',0,0,1);
    if(halftone>0){
      final spacing=math.max(project.number('dotSpacing',24,6,100),math.sqrt(r.width*r.height/(preview?3000:30000)));
      final dot=Paint()..color=Color(project.color('dotColor',0xff000000)).withOpacity(halftone);
      c.saveLayer(r,Paint()..blendMode=BlendMode.srcATop);
      final radius=spacing*project.number('dotSize',.35,.05,.95)/2;
      for(double y=spacing/2;y<r.height;y+=spacing){for(double x=spacing/2;x<r.width;x+=spacing){c.drawCircle(Offset(x,y),radius,dot);}}
      c.restore();
    }
    final leak=project.number('lightLeak',0,0,1);
    if(leak>0){c.drawRect(r,Paint()..blendMode=BlendMode.srcATop..shader=ui.Gradient.radial(Offset(r.width*project.number('leakX',.8,0,1),r.height*project.number('leakY',.2,0,1)),math.max(r.width,r.height)*project.number('leakRadius',.7,.1,2),[Color(project.color('leakColor',0xffff8b45)).withOpacity(leak),Colors.transparent]));}
    final wash=project.number('colorWash',0,0,1);if(wash>0)c.drawRect(r,Paint()..blendMode=BlendMode.srcATop..color=Color(project.color('washColor',0xff7a5cff)).withOpacity(wash));
    if(nestedGrade!=null)c.restore();
    if(isolate)c.restore();
    if(simulation!=null)c.restore();
    if(grid){final p=Paint()..color=accent.withOpacity(.25)..strokeWidth=1.5;
      for(double x=0;x<size.width;x+=size.width/project.number('gridCols',8,1,50)){c.drawLine(Offset(x,0),Offset(x,size.height),p);}
      for(double y=0;y<size.height;y+=size.height/project.number('gridRows',8,1,50)){c.drawLine(Offset(0,y),Offset(size.width,y),p);}
    }
    final margin=project.number('safeMargin',0,0,.45);
    if(grid&&margin>0)c.drawRect(Rect.fromLTRB(r.width*margin,r.height*margin,r.width*(1-margin),r.height*(1-margin)),Paint()..color=Colors.orange..style=PaintingStyle.stroke..strokeWidth=3);
    for(final l in project.layers.where((e)=>selected.contains(e.id)&&e.visible)){
      c.save();c.transform(matrix(l).storage);final b=bounds(l);
      c.drawRect(b,Paint()..color=accent..style=PaintingStyle.stroke..strokeWidth=3/l.scale);
      for(final point in [b.topLeft,b.topRight,b.bottomLeft,b.bottomRight]){c.drawCircle(point,6/l.scale,Paint()..color=accent);}
      c.restore();
    }
    c.restore();
  }
  Future<ui.Image> renderImage(int width,int height,bool transparent)async{
    final recorder=ui.PictureRecorder(),c=Canvas(recorder);
    c.scale(width/project.width,height/project.height);paint(c,transparent:transparent);
    final picture=recorder.endRecording();
    try{return await picture.toImage(width,height);}finally{picture.dispose();}
  }
}

class ArtPainter extends CustomPainter{
  ArtPainter(this.renderer,this.selected,this.grid,this.zoom,{this.revision,this.visionMode='Normal'}) : super(repaint:revision);
  final StudioRenderer renderer;final Set<String> selected;final bool grid;final double zoom;
  final ValueNotifier<int>? revision;final String visionMode;
  @override void paint(Canvas canvas,Size size){canvas.scale(zoom);StudioRenderer(renderer.project,renderer.images,preview:renderer.project.extra['previewQuality']!='High',previewZoom:renderer.project.extra['previewQuality']=='Fast'?zoom*.55:zoom).paint(canvas,selected:selected,grid:grid,checker:true,visionMode:visionMode);}
  @override bool shouldRepaint(covariant ArtPainter oldDelegate)=>!identical(renderer.project,oldDelegate.renderer.project)||!identical(renderer.images,oldDelegate.renderer.images)||zoom!=oldDelegate.zoom||grid!=oldDelegate.grid||visionMode!=oldDelegate.visionMode||!setEquals(selected,oldDelegate.selected)||!identical(revision,oldDelegate.revision);
}
