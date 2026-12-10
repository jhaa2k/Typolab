import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:characters/characters.dart';
import 'package:flutter/material.dart';
import 'model.dart';

class StudioRenderer {
  StudioRenderer(this.project,this.images);
  final Project project;
  final Map<String,ui.Image> images;
  TextPainter textPainter(Layer l,String text,{Paint? foreground,Color? color}){
    return TextPainter(text:TextSpan(text:text,style:TextStyle(
      fontFamily:l.font,fontSize:l.size,fontWeight:FontWeight.values[l.weight],
      fontStyle:l.italic?FontStyle.italic:FontStyle.normal,
      decoration:l.underline?TextDecoration.underline:TextDecoration.none,
      height:l.leading,letterSpacing:l.spacing,
      color:foreground==null?(color??Color(l.fill)):null,foreground:foreground)),
      textDirection:TextDirection.ltr,textAlign:TextAlign.values[l.align==0?0:l.align==1?2:1])
      ..layout(maxWidth:math.max(1.0,l.w));
  }
  Rect bounds(Layer l){
    if(l.type=='text'||l.type=='sticker'){
      final t=textPainter(l,l.text);
      final b=Rect.fromCenter(center:Offset.zero,width:t.width+8,height:t.height+8);t.dispose();
      return l.curve.abs()>1?b.inflate(l.size+l.curve.abs()*1.2):b;
    }
    return Rect.fromCenter(center:Offset.zero,width:l.w,height:l.h);
  }
  Matrix4 matrix(Layer l)=>Matrix4.identity()
    ..setEntry(3,2,.0007)
    ..translate(l.x,l.y)
    ..rotateZ(rad(l.rotation))
    ..rotateX(rad(l.tiltX))
    ..rotateY(rad(l.tiltY))
    ..scale(l.scale*(l.flipX?-1:1),l.scale*(l.flipY?-1:1));
  Layer? hit(Offset point){
    for(final l in project.layers.reversed){
      if(!l.visible||l.locked)continue;
      final inverse=Matrix4.tryInvert(matrix(l));
      if(inverse!=null&&bounds(l).contains(MatrixUtils.transformPoint(inverse,point)))return l;
    }return null;
  }
  Path shape(Layer l,Rect r){
    final p=Path();
    switch(l.shape){
      case 'Circle':p.addOval(r);break;
      case 'Triangle':p.moveTo(r.center.dx,r.top);p.lineTo(r.right,r.bottom);p.lineTo(r.left,r.bottom);p.close();break;
      case 'Star':
      case 'Hexagon':
      case 'Diamond':
        final n=l.shape=='Star'?10:l.shape=='Hexagon'?6:4;
        for(var i=0;i<n;i++){final a=i*2*math.pi/n-math.pi/2;final k=l.shape=='Star'&&i.isOdd ? .45 : 1.0;
          final x=r.center.dx+math.cos(a)*r.width/2*k,y=r.center.dy+math.sin(a)*r.height/2*k;
          if(i==0){p.moveTo(x,y);}else{p.lineTo(x,y);}}
        p.close();break;
      case 'Heart':
        p.moveTo(r.center.dx,r.bottom);
        p.cubicTo(r.left-r.width*.2,r.center.dy,r.left,r.top-r.height*.25,r.center.dx,r.top+r.height*.25);
        p.cubicTo(r.right,r.top-r.height*.25,r.right+r.width*.2,r.center.dy,r.center.dx,r.bottom);p.close();break;
      case 'Line':p.addRRect(RRect.fromRectAndRadius(Rect.fromCenter(center:r.center,width:r.width,height:math.min(16.0,r.height)),const Radius.circular(8)));break;
      case 'Bubble':
        p.addRRect(RRect.fromRectAndRadius(Rect.fromLTRB(r.left,r.top,r.right,r.bottom-r.height*.2),Radius.circular(r.height*.15)));
        p.moveTo(r.left+r.width*.2,r.bottom-r.height*.25);p.lineTo(r.left+r.width*.15,r.bottom);p.lineTo(r.left+r.width*.45,r.bottom-r.height*.25);p.close();break;
      default:p.addRRect(RRect.fromRectAndRadius(r,Radius.circular(math.min(l.radius,math.min(r.width,r.height)/2))));
    }return p;
  }
  Paint fill(Layer l,Rect b,{double alpha=1}){
    final p=Paint()..color=Color(l.fill).withOpacity(Color(l.fill).opacity*alpha);
    if(l.gradient){
      final a=rad(l.gradientAngle),v=Offset(math.cos(a)*b.width/2,math.sin(a)*b.height/2);
      p.shader=ui.Gradient.linear(b.center-v,b.center+v,[Color(l.fill).withOpacity(Color(l.fill).opacity*alpha),Color(l.fill2).withOpacity(Color(l.fill2).opacity*alpha)]);
    }return p;
  }
  void drawText(Canvas c,Layer l,Rect b){
    void draw(Paint p,Offset shift){
      if(l.curve.abs()<1||l.text.contains('\n')){
        final t=textPainter(l,l.text,foreground:p);t.paint(c,Offset(-t.width/2,-t.height/2)+shift);t.dispose();return;
      }
      final glyphs=l.text.characters.map((s)=>textPainter(l,s,foreground:p)).toList();
      final total=glyphs.fold<double>(0,(v,t)=>v+t.width);
      final sweep=rad(l.curve),radius=math.max(1.0,total/sweep.abs());
      double pos=-total/2;
      for(final t in glyphs){
        final a=(pos+t.width/2)/radius*(sweep<0?-1:1);
        c.save();c.translate(math.sin(a)*radius*(sweep<0?-1:1)+shift.dx,(1-math.cos(a))*radius*(sweep<0?-1:1)+shift.dy);c.rotate(a);
        t.paint(c,Offset(-t.width/2,-t.height/2));c.restore();pos+=t.width;t.dispose();
      }
    }
    if(l.shadow>0||l.shadowX!=0||l.shadowY!=0){
      if(l.shadow>0){draw(Paint()..color=Color(l.shadowColor)..maskFilter=MaskFilter.blur(BlurStyle.normal,l.shadow/2),Offset(l.shadowX,l.shadowY));}
    }
    final count=l.depth.round(),angle=rad(l.light);
    for(var i=count;i>0;i--){
      final tone=Color.lerp(Color(l.depthColor),Colors.black,i/math.max(1,count)*.4)!;
      draw(Paint()..color=tone,Offset(math.cos(angle)*i,math.sin(angle)*i));
    }
    if(l.stroke>0)draw(Paint()..color=Color(l.strokeColor)..style=PaintingStyle.stroke..strokeWidth=l.stroke..strokeJoin=StrokeJoin.round,Offset.zero);
    draw(fill(l,b),Offset.zero);
  }
  List<double> multiply(List<double>a,List<double>b){
    final out=List<double>.filled(20,0);
    for(var row=0;row<4;row++){for(var col=0;col<5;col++){
      double sum=col==4?a[row*5+4]:0;for(var k=0;k<4;k++){sum+=a[row*5+k]*b[k*5+col];}out[row*5+col]=sum;
    }}return out;
  }
  ColorFilter? filter(Layer l){
    if(l.brightness==100&&l.contrast==100&&l.saturation==100&&l.hue==0)return null;
    final b=l.brightness/100,k=l.contrast/100,s=l.saturation/100,t=128*(1-k);
    final q=(1-s);final a=rad(l.hue),co=math.cos(a),si=math.sin(a);
    final hue=[.213+.787*co-.213*si,.715-.715*co-.715*si,.072-.072*co+.928*si,0.0,0.0,
      .213-.213*co+.143*si,.715+.285*co+.140*si,.072-.072*co-.283*si,0.0,0.0,
      .213-.213*co-.787*si,.715-.715*co+.715*si,.072+.928*co+.072*si,0.0,0.0,0.0,0.0,0.0,1.0,0.0];
    final sat=[.213*q+s,.715*q,.072*q,0.0,0.0,.213*q,.715*q+s,.072*q,0.0,0.0,.213*q,.715*q,.072*q+s,0.0,0.0,0.0,0.0,0.0,1.0,0.0];
    final bc=[b*k,0.0,0.0,0.0,t,0.0,b*k,0.0,0.0,t,0.0,0.0,b*k,0.0,t,0.0,0.0,0.0,1.0,0.0];
    return ColorFilter.matrix(multiply(bc,multiply(sat,hue)));
  }
  void layer(Canvas c,Layer l,{bool glassPass=false}){
    if(!l.visible)return;
    final b=bounds(l);
    c.save();c.transform(matrix(l).storage);
    final p=Paint()..color=Colors.white.withOpacity(l.opacity)..blendMode=blends[l.blend];
    if(l.blur>0)p.imageFilter=ui.ImageFilter.blur(sigmaX:l.blur/2,sigmaY:l.blur/2);
    p.colorFilter=filter(l);
    c.saveLayer(null,p);
    if(l.type=='text'||l.type=='sticker'){drawText(c,l,b);}
    else{
      final path=shape(l,b);
      if(l.shadow>0)c.drawPath(path.shift(Offset(l.shadowX,l.shadowY)),Paint()..color=Color(l.shadowColor)..maskFilter=MaskFilter.blur(BlurStyle.normal,l.shadow/2));
      if(l.type=='image'&&images[l.asset]!=null){
        c.save();c.clipPath(path);
        paintImage(canvas:c,rect:b,image:images[l.asset]!,fit:l.contain?BoxFit.contain:BoxFit.cover,filterQuality:FilterQuality.high);c.restore();
      }else{c.drawPath(path,fill(l,b,alpha:l.glass>0 ? .27 : 1.0));}
      if(l.stroke>0)c.drawPath(path,Paint()..color=Color(l.strokeColor)..strokeWidth=l.stroke..style=PaintingStyle.stroke..strokeJoin=StrokeJoin.round);
    }
    c.restore();c.restore();
  }
  void paint(Canvas c,{bool? transparent,Set<String> selected=const {},bool grid=false,bool checker=false}){
    final size=Size(project.width.toDouble(),project.height.toDouble()),r=Offset.zero&size;
    c.save();c.clipRect(r);
    if(!(transparent??project.transparent)){c.drawRect(r,Paint()..color=Color(project.bg));}
    else if(checker){
      const step=32.0;for(double y=0;y<size.height;y+=step){for(double x=0;x<size.width;x+=step){
        c.drawRect(Rect.fromLTWH(x,y,step,step),Paint()..color=((x~/step+y~/step).isEven?const Color(0xff343941):const Color(0xff292e35)));
      }}
    }
    for(var i=0;i<project.layers.length;i++){
      final l=project.layers[i];if(!l.visible)continue;
      // Repaint the lower composite into a clipped blur layer for frosted shapes.
      if(l.type=='shape'&&l.glass>0){
        final transform=matrix(l),clip=shape(l,bounds(l)).transform(transform.storage);
        c.save();c.clipPath(clip);
        c.saveLayer(null,Paint()..imageFilter=ui.ImageFilter.blur(sigmaX:l.glass/2,sigmaY:l.glass/2));
        if(!(transparent??project.transparent))c.drawRect(r,Paint()..color=Color(project.bg));
        for(var j=0;j<i;j++){layer(c,project.layers[j]);}
        c.restore();c.restore();
      }
      layer(c,l);
    }
    if(grid){final p=Paint()..color=accent.withOpacity(.25)..strokeWidth=1.5;
      for(double x=0;x<size.width;x+=50){c.drawLine(Offset(x,0),Offset(x,size.height),p);}
      for(double y=0;y<size.height;y+=50){c.drawLine(Offset(0,y),Offset(size.width,y),p);}
    }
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
  ArtPainter(this.renderer,this.selected,this.grid,this.zoom);
  final StudioRenderer renderer;final Set<String> selected;final bool grid;final double zoom;
  @override void paint(Canvas canvas,Size size){canvas.scale(zoom);renderer.paint(canvas,selected:selected,grid:grid,checker:true);}
  @override bool shouldRepaint(covariant ArtPainter oldDelegate)=>true;
}
