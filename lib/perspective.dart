import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'model.dart';

const identityQuad=<Offset>[Offset(0,0),Offset(1,0),Offset(1,1),Offset(0,1)];
List<List<double>> encodeQuad(List<Offset> q)=>q.map((p)=>[p.dx,p.dy]).toList();
bool isIdentityQuad(List<Offset> q)=>q.length==4&&List.generate(4,(i)=>(q[i]-identityQuad[i]).distance<1e-6).every((v)=>v);
bool hasPerspective(Layer l)=>!isIdentityQuad(readQuad(l.extra['perspectiveQuad']));
double cross(Offset a,Offset b)=>a.dx*b.dy-a.dy*b.dx;
/// Normalized homography with stable positive denominator over an expanded frame.
Matrix4? _unitWarp(List<Offset> q){
  if(q.length!=4||q.any((p)=>!p.dx.isFinite||!p.dy.isFinite||p.dx<-.25||p.dx>1.25||p.dy<-.25||p.dy>1.25))return null;
  for(var i=0;i<4;i++){
    if(cross(q[(i+1)%4]-q[i],q[(i+2)%4]-q[(i+1)%4])<.035)return null;
  }
  final a=q[0],b=q[1],c=q[2],d=q[3];
  final u=b-c,v=d-c,w=a-b+c-d,det=cross(u,v);
  if(det.abs()<1e-8)return null;
  final g=cross(w,v)/det,h=cross(u,w)/det;
  // Effects may extend beyond the frame; prevent nearby projective poles.
  for(final x in [-.75,1.75]){for(final y in [-.75,1.75]){if(1+g*x+h*y<.25)return null;}}
  final m=Matrix4.identity()
    ..setEntry(0,0,b.dx-a.dx+g*b.dx)..setEntry(0,1,d.dx-a.dx+h*d.dx)..setEntry(0,3,a.dx)
    ..setEntry(1,0,b.dy-a.dy+g*b.dy)..setEntry(1,1,d.dy-a.dy+h*d.dy)..setEntry(1,3,a.dy)
    ..setEntry(3,0,g)..setEntry(3,1,h);
  return m;
}
List<Offset> readQuad(dynamic raw){
  if(raw is! List||raw.length!=4)return List.of(identityQuad);
  final points=<Offset>[];
  for(final v in raw){
    if(v is! List||v.length!=2||v.any((n)=>n is! num||!n.isFinite))return List.of(identityQuad);
    points.add(Offset((v[0] as num).toDouble(),(v[1] as num).toDouble()));
  }
  return _unitWarp(points)==null?List.of(identityQuad):points;
}
Matrix4? perspectiveMatrix(Rect bounds,List<Offset> q){
  if(isIdentityQuad(q)||bounds.width<=0||bounds.height<=0)return null;
  final h=_unitWarp(q);if(h==null)return null;
  return Matrix4.identity()..translate(bounds.left,bounds.top)..scale(bounds.width,bounds.height)..multiply(h)..scale(1/bounds.width,1/bounds.height)..translate(-bounds.left,-bounds.top);
}
/// A 2D projective inverse must use the projected plane, not a full 3D inverse.
Matrix4 planarMatrix(Matrix4 matrix){
  final m=Matrix4.identity();
  for(final row in [0,1,3]){for(final col in [0,1,3]){m.setEntry(row,col,matrix.entry(row,col));}}
  return m;
}
class PerspectiveDialog extends StatefulWidget{
  const PerspectiveDialog({super.key,required this.initial,required this.aspect,required this.drawArtwork});
  final List<Offset> initial;
  final double aspect;
  final void Function(Canvas,Rect,List<Offset>) drawArtwork;
  @override State<PerspectiveDialog> createState()=>_PerspectiveDialogState();
}
class _PerspectiveDialogState extends State<PerspectiveDialog>{
  late List<Offset> quad=List.of(widget.initial);
  int? handle;bool rejected=false;
  Rect frame(Size size){
    final aspect=widget.aspect.clamp(.08,12).toDouble(),w=math.min(size.width*.66,size.height*.66*aspect),h=w/aspect;
    return Rect.fromCenter(center:Offset(size.width/2,size.height/2),width:w,height:h);
  }
  Offset screen(Offset p,Rect r)=>Offset(r.left+p.dx*r.width,r.top+p.dy*r.height);
  void start(Offset p,Rect r){
    double best=32;int? index;
    for(var i=0;i<4;i++){final d=(screen(quad[i],r)-p).distance;if(d<best){best=d;index=i;}}
    handle=index;
  }
  void move(Offset p,Rect r){
    if(handle==null)return;
    final next=List<Offset>.of(quad);next[handle!]=Offset(((p.dx-r.left)/r.width).clamp(-.25,1.25).toDouble(),((p.dy-r.top)/r.height).clamp(-.25,1.25).toDouble());
    if(_unitWarp(next)==null){if(!rejected)setState(()=>rejected=true);return;}
    setState((){quad=next;rejected=false;});
  }
  void preset(List<Offset> value){setState((){quad=List.of(value);rejected=false;});}
  @override Widget build(BuildContext context)=>AlertDialog(scrollable:true,title:const Text('Perspective warp'),content:SizedBox(width:360,child:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
    const Text('Drag the four corner handles. Changes are non-destructive.'),
    const SizedBox(height:8),
    AspectRatio(aspectRatio:1.2,child:LayoutBuilder(builder:(ctx,c){
      final size=Size(c.maxWidth,c.maxHeight),r=frame(size);
      return GestureDetector(behavior:HitTestBehavior.opaque,onPanStart:(d)=>start(d.localPosition,r),onPanUpdate:(d)=>move(d.localPosition,r),onPanEnd:(_)=>handle=null,onPanCancel:()=>handle=null,
        child:CustomPaint(painter:_PerspectivePreview(quad,r,widget.drawArtwork)));
    })),
    const SizedBox(height:8),
    Text(rejected?'Invalid or extreme perspective. Move the corner inward.':'Four-corner projective transform',style:TextStyle(color:rejected?Colors.orangeAccent:Colors.white54,fontSize:12)),
    SingleChildScrollView(scrollDirection:Axis.horizontal,child:Row(children:[
      TextButton.icon(onPressed:()=>preset(identityQuad),icon:const Icon(Icons.restart_alt),label:const Text('Reset')),
      OutlinedButton(onPressed:()=>preset(const [Offset(.12,.02),Offset(.88,.02),Offset(1,1),Offset(0,1)]),child:const Text('Top narrow')),
      const SizedBox(width:6),
      OutlinedButton(onPressed:()=>preset(const [Offset(0,0),Offset(1,0),Offset(.88,.98),Offset(.12,.98)]),child:const Text('Bottom narrow')),
      const SizedBox(width:6),
      OutlinedButton(onPressed:()=>preset(const [Offset(.04,.08),Offset(.96,0),Offset(.96,1),Offset(.04,.92)]),child:const Text('Side angle')),
    ])),
  ])),actions:[TextButton(onPressed:()=>Navigator.pop(context),child:const Text('Cancel')),FilledButton(onPressed:()=>Navigator.pop(context,encodeQuad(quad)),child:const Text('Apply'))]);
}
class _PerspectivePreview extends CustomPainter{
  _PerspectivePreview(this.quad,this.frame,this.drawArtwork);
  final List<Offset> quad;final Rect frame;final void Function(Canvas,Rect,List<Offset>) drawArtwork;
  @override void paint(Canvas c,Size size){
    final area=Offset.zero&size;c.save();c.clipRect(area);c.drawRect(area,Paint()..color=const Color(0xff11161c));
    c.drawRect(frame,Paint()..color=Colors.white24..style=PaintingStyle.stroke..strokeWidth=1);
    drawArtwork(c,frame,quad);
    final m=perspectiveMatrix(frame,quad)??Matrix4.identity(),pen=Paint()..color=const Color(0xaab9f56a)..strokeWidth=1;
    Offset at(double x,double y)=>MatrixUtils.transformPoint(m,Offset(frame.left+frame.width*x,frame.top+frame.height*y));
    for(var i=0;i<=4;i++){final t=i/4;c.drawLine(at(t,0),at(t,1),pen);c.drawLine(at(0,t),at(1,t),pen);}
    for(var i=0;i<4;i++){final p=at(identityQuad[i].dx,identityQuad[i].dy);c.drawCircle(p,9,Paint()..color=const Color(0xff101419));c.drawCircle(p,7,Paint()..color=const Color(0xffb9f56a));}
    c.restore();
  }
  @override bool shouldRepaint(covariant _PerspectivePreview old)=>true;
}
