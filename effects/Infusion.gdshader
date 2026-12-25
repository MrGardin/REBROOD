shader_type canvas_item;
render_mode unshaded;
uniform vec2 tiles = vec2(1.0);
uniform int traits = 0;
uniform float cocoon = 0.0;
uniform float feet = 0.;
uniform vec2 tail_motion = vec2(0.);
varying vec4 fade;
void vertex(){fade=COLOR;}
float band(float d,float width){return 1.-smoothstep(width,width+0.012,abs(d));}
void fragment(){
 vec2 uv=UV;
 if( feet != 0. ){
  float legs=smoothstep(.63,.73,uv.y)*(1.-smoothstep(.77,.85,uv.y));
  uv.x+=feet*legs*sin(39.*uv.x)*(1.-smoothstep(.50,.56,uv.x));
 }
 float tip=smoothstep(.48,.96,uv.x);
 uv.y+=tip*(tail_motion.x+tail_motion.y*sin(14.*uv.x));
 uv.x+=tip*tail_motion.y;
 vec4 c=texture(TEXTURE,clamp(uv,vec2(0.),vec2(1.)));
 vec2 p=fract(UV*tiles)-0.5;
 float t=TIME*1.9;
 float l=dot(c.rgb,vec3(.3,.56,.14));
 float rim=smoothstep(.26,.49,length(p));
 float edge=smoothstep(.13,.33,l);
 vec3 a=c.rgb;
 if((traits&4)!=0){
  a=mix(a,mix(vec3(.15,.085,.26),vec3(.69,.45,.91),l),.62);
  a+=vec3(.21,.12,.31)*rim*(.7+.24*cos(t));
 }
 if((traits&1)!=0){
  float f=p.y+.11*sin(24.*p.x+t)+.06*sin(45.*p.x-1.8*t);
  float heat=smoothstep(.02,.27,f);
  a=mix(a,mix(vec3(1.,.26,.07),vec3(1.,.86,.28),smoothstep(.28,.38,f)),edge*heat*.83);
  a+=vec3(.27,.075,.01)*rim;
 }
 if((traits&18)!=0){
  float h=p.y-.27+.032*cos(15.*p.x+t)+.028*sin(29.*p.x-t);
  float split=(traits&2)==0?1.:((traits&16)==0?0.:smoothstep(-.07,.07,p.x+.04*sin(t)));
  vec3 dye=mix(vec3(.53,.94,.24),vec3(.87,.36,1.),split);
  float wet=smoothstep(-.02,.012,h);
  a=mix(a,dye*(.63+.42*l),wet*.83*edge);
  a+=edge*(band(h,.008)*dye*.45+band(h-.035,.005)*vec3(.45));
  vec2 b=fract(vec2(p.x*7.,p.y*6.+.25*t))-.5;
  a+=vec3(.48)*wet*band(length(b)-.12,.025)*edge;
 }
 if((traits&8)!=0){
  float q=abs(p.x+.032*sin(t))-.31+.04*sin(18.*p.y+t)+.018*sin(43.*p.y-t);
  a+=vec3(.12,.48,.62)*(band(q,.009)+.33*rim)*(.65+.24*sin(t*2.+p.y*8.));
 }
 if((traits&32)!=0){
  float w=max(band(abs(fract((p.y+.68*p.x)*3.)-.5)-.12,.017),band(fract((p.y-.68*p.x)*4.)-.5,.035));
  float wrap=smoothstep(.24-cocoon*.82,.31-cocoon*.82,p.y+abs(p.x)*.48);
  a=mix(a,vec3(.76,.045,.14),wrap*.35);
  a=mix(a,vec3(1.,.51,.44),w*wrap*.83);
 }
 COLOR=vec4(a,c.a)*fade;
}
