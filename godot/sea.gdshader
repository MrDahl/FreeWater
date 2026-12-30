shader_type spatial;
render_mode unshaded;
uniform vec3 coast[5];
uniform vec3 deep_color = vec3(0.018,0.31,0.58);
varying vec2 p;
float hash(vec2 v){return fract(sin(dot(mod(v,256.0),vec2(12.9898,78.233)))*4375.21);}
float noise(vec2 v){
 vec2 a=floor(v),b=fract(v);b=b*b*(3.0-2.0*b);
 return mix(mix(hash(a),hash(a+vec2(1,0)),b.x),mix(hash(a+vec2(0,1)),hash(a+1.0),b.x),b.y);
}
void vertex(){p=VERTEX.xz;}
void fragment(){
 vec2 uv=p+vec2(TIME*.21,TIME*.11);
 float n=noise(uv*.82)+noise(uv*1.95)*.37;
 float d=100.;
 for(int i=0;i<5;i++){
 vec2 q=p-coast[i].xy;
 if(i==0){q.x*=.8;}
 d=min(d,length(q)-coast[i].z);
 }
 float reef=noise(p*.38)*2.+noise(p*.11)*4.;
 float depth=smoothstep(-1.,15.,d+reef-2.4+n*.85);
 vec3 c=mix(vec3(.68,.72,.63),vec3(.47,.61,.60),smoothstep(-.8,3.8,d+n*.94));
 c=mix(c,deep_color,depth);
 c+=vec3(.04,.064,.055)*(n-.5+floor(reef*2.)*.065);
 float edge=d+.46*sin(TIME*1.5-d*2.)+n*.85;
 c+=.13*(1.-smoothstep(.0,.16,abs(edge-.9)));
 c+=vec3(.18,.21,.20)*smoothstep(.90,.99,noise(uv*vec2(1.7,6.1))*.76+.24*sin(TIME*1.7+p.x+p.y));
 vec2 tile=p*1.2; vec2 cell=floor(tile); float face=step(1.,fract(tile.x)+fract(tile.y));
 ALBEDO=c+.042*(hash(cell+face)-.5);
}
