shader_type canvas_item;
render_mode unshaded;
// Atlas-free signed-distance sprites. Vertex tint carries effect, local time and seed.
varying vec3 tag;
void vertex(){ tag=COLOR.rgb; }
float cover(float d,float w){return 1.0-smoothstep(-w,w,d);}
float bead(vec2 p,vec2 c,float r){return length(p-c)-r;}
void fragment(){
 int id=int(tag.x*16.0+0.5);
 float t=tag.y;
 float clock=TIME*4.0+tag.z*6.283;
 vec2 p=UV*2.0-1.0;
 float r=length(p);
 float a=atan(p.y,p.x+0.00001);
 float aa=max(fwidth(r)*0.7,0.005);
 vec3 ink=vec3(0.145,0.072,0.094), cream=vec3(1.,0.965,0.71);
 vec3 base=vec3(0.53,0.87,0.24);
 if(id==1||id==6||id==9||id==11)base=vec3(1.,0.58,0.16);
 if(id==2||id==7)base=vec3(0.99,0.27,0.35);
 if(id==3)base=vec3(0.75,0.44,1.);
 if(id==8||id==10)base=vec3(0.27,0.91,0.74);
 float d=r-0.67;
 float fade=1.;
 float spec=cover(bead(p,vec2(-0.21,-0.28),0.125),aa);
 float cut=0.068;
 float core=0.;
 float soft=0.;
 float light=0.5-p.y*0.6;
 if(id==0||id==1){
  vec2 q=p;
  q.x-=0.13;
  q.y*=1.16+0.31*max(-q.x,0.);
  d=length(q)-0.63+0.036*sin(3.*a+clock);
  d=min(d,bead(q,vec2(-0.56,-0.04),0.26));
  core=cover(length(q+vec2(-0.12,0.04))-0.285,aa);
  spec=cover(bead(q,vec2(-0.14,-0.32),0.12),aa);
  soft=0.25;
 }else if(id==2){
  float beat=0.5+0.5*sin(clock*3.+t*t*23.);
  d=r-0.65-0.15*cos(6.*a+0.36*sin(clock))-0.06*beat;
  light=0.14+0.39*cos(6.*a+0.36*sin(clock));
  core=cover(r-0.32-beat*0.08,aa);
  spec=cover(bead(p,vec2(-0.12,-0.16),0.1),aa);
  soft=0.12+beat*0.24;
  fade=1.-smoothstep(0.9,1.,t);
 }else if(id==3){
  float curl=3.*a+10.*r+t*17.+0.32*sin(9.*a+7.*r+12.*t);
  float arm=0.5+0.5*cos(curl);
  d=max(r-0.85+0.075*sin(3.*a+13.*t),r*0.36-arm*0.5-0.055);
  cut=0.023;
  light=arm*0.92;
  core=cover(abs(r-0.28)-0.055,aa);
  spec=arm*arm*arm*smoothstep(0.3,0.8,r)*0.54;
  fade=smoothstep(0.,0.12,t)*(1.-smoothstep(0.68,1.,t));
  soft=0.28;
 }else if(id==4||id==9){
  float front=id==4?0.87*t:0.84;
  float swell=0.5+0.5*cos(11.*a+3.*sin(3.*a+6.*t));
  d=abs(r-front+0.033*swell)-0.025-0.06*swell;
  light=0.42+swell*0.6;
  cut=0.018;
  spec=cover(d+0.052,aa)*0.65;
  fade=id==4?1.-smoothstep(0.63,1.,t):0.38+t*0.35;
  soft=0.19*cover(r-front,aa);
 }else if(id==8){
  d=min(bead(p,vec2(0.26,0.),0.51),bead(p,vec2(-0.24,0.1),0.34));
  d=min(d,bead(p,vec2(-0.68,-0.15),0.155));
  fade=(1.-t)*(1.-t)*0.78;
 }else if(id==10){
  d=r-0.62;
  fade=1.-t*t;
 }else{
  float lobes=0.5+0.5*cos(7.*a+sin(3.*a+tag.z*6.28)+t*2.);
  d=r-(0.36+0.36*lobes)*sin(PI*pow(t,0.58));
  core=cover(d+0.14,aa);
  cut=0.044;
  spec=cover(d+0.26,aa)*0.89;
  fade=1.-smoothstep(0.36,1.,t);
  soft=0.47;
 }
 vec3 body=mix(base*vec3(0.63,0.46,0.59),base,smoothstep(0.22,0.36,light));
 body=mix(body,cream,0.32*smoothstep(0.72,0.86,light)+core*0.48);
 body=mix(body,cream,spec);
 if(id==3)body=mix(body,ink,cover(r-0.216,aa));
 float mask=cover(d,aa);
 vec3 col=mix(ink,body,cover(d+cut,aa));
 float glow=soft*pow(max(0.,1.-r*r),2.);
 COLOR=vec4(mix(base,col,mask),max(mask,glow)*fade*(id<2?0.95:(id>=10?0.48:0.74)));
}
