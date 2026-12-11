import 'dart:math' as math;
import 'dart:typed_data';

const maxCubeTextLength=2*1024*1024;
class CubeLut{
  CubeLut(this.size,this.min,this.max,this.values);
  final int size;
  final List<double> min,max;
  final Float32List values;
  (double,double,double) sample(double r,double g,double b){
    double coordinate(double v,int axis)=>((v-min[axis])/(max[axis]-min[axis])).clamp(0,1).toDouble()*(size-1);
    final x=coordinate(r,0),y=coordinate(g,1),z=coordinate(b,2);
    final x0=x.floor(),y0=y.floor(),z0=z.floor(),x1=math.min(size-1,x0+1),y1=math.min(size-1,y0+1),z1=math.min(size-1,z0+1);
    final dx=x-x0,dy=y-y0,dz=z-z0;
    final a=(x0+size*(y0+size*z0))*3,b0=(x1+size*(y0+size*z0))*3,c=(x0+size*(y1+size*z0))*3,d=(x1+size*(y1+size*z0))*3,e=(x0+size*(y0+size*z1))*3,f=(x1+size*(y0+size*z1))*3,g0=(x0+size*(y1+size*z1))*3,h=(x1+size*(y1+size*z1))*3;
    double lerp(double u,double v,double t)=>u+(v-u)*t;
    double channel(int i)=>lerp(lerp(lerp(values[a+i],values[b0+i],dx),lerp(values[c+i],values[d+i],dx),dy),lerp(lerp(values[e+i],values[f+i],dx),lerp(values[g0+i],values[h+i],dx),dy),dz).clamp(0,1).toDouble();
    return (channel(0),channel(1),channel(2));
  }
}
CubeLut parseCube(String text){
  if(text.length>maxCubeTextLength)throw const FormatException('LUT exceeds 2 MB');
  int? size;Float32List? table;int count=0;
  var min=[0.0,0.0,0.0],max=[1.0,1.0,1.0];
  final lines=text.replaceFirst(RegExp(r'^\uFEFF'),'').split(RegExp(r'\r?\n'));
  List<double> triple(List<String> parts){
    if(parts.length!=3)throw const FormatException('Expected three LUT values');
    final v=parts.map(double.tryParse).toList();
    if(v.any((x)=>x==null||!x.isFinite||x.abs()>10000))throw const FormatException('Invalid LUT number');
    return v.cast<double>();
  }
  for(final raw in lines){
    final line=raw.split('#').first.trim();if(line.isEmpty)continue;
    final parts=line.split(RegExp(r'\s+')),key=parts.first;
    if(key=='TITLE'){continue;}
    if(key=='LUT_3D_SIZE'){
      if(size!=null||parts.length!=2)throw const FormatException('Invalid duplicate LUT size');
      final n=int.tryParse(parts[1]);if(n==null||n<2||n>33)throw const FormatException('Supported 3D LUT size is 2–33');
      size=n;table=Float32List(n*n*n*3);continue;
    }
    if(key=='DOMAIN_MIN'||key=='DOMAIN_MAX'){
      if(count!=0)throw const FormatException('Domain must precede LUT data');
      final domain=triple(parts.skip(1).toList());if(key=='DOMAIN_MIN'){min=domain;}else{max=domain;}continue;
    }
    if(key=='LUT_1D_SIZE')throw const FormatException('1D and combined LUTs are not supported');
    if(table==null)throw const FormatException('Missing LUT_3D_SIZE or unsupported directive');
    final values=triple(parts);
    if(count+3>table.length)throw const FormatException('Too many LUT entries');
    table.setRange(count,count+3,values);count+=3;
  }
  if(size==null||table==null||count!=table.length)throw const FormatException('Incorrect LUT sample count');
  for(var i=0;i<3;i++){if(max[i]<=min[i])throw const FormatException('Invalid LUT domain');}
  return CubeLut(size,min,max,table);
}
int validateCube(String text)=>parseCube(text).size;
