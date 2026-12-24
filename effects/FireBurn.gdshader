shader_type canvas_item;
render_mode unshaded;
uniform vec2 tiles = vec2(1.0);
uniform vec4 fire_tint : source_color = vec4(1.0,0.34,0.035,0.96);
varying vec4 tint;
void vertex(){tint=COLOR;}
void fragment(){
 vec4 tex=texture(TEXTURE,UV);
 vec2 local_uv=fract(UV*tiles);
 vec2 p=local_uv*vec2(6.,4.5);
 float t=TIME*1.8;
 float wave=sin(p.x*3.3+t)+0.48*sin(7.1*p.x-t*1.5);
 float heat=smoothstep(0.28,0.98,local_uv.y+0.11*wave+0.055*sin(5.*p.y+t*3.));
 vec2 q=vec2(p.x+0.13*sin(p.y*2.5+t),p.y+t+0.25*wave);
 float d=length((fract(q)-0.5)*vec2(1.3,1.));
 float spark=1.-smoothstep(0.08,0.27,d);
 vec3 flame=mix(vec3(0.68,0.08,0.06),fire_tint.rgb,smoothstep(0.23,0.33,heat));
 flame=mix(flame,vec3(1.,0.84,0.31),smoothstep(0.64,0.76,heat+spark*0.32));
 flame=mix(flame,vec3(1.,0.97,0.78),spark*heat);
 float tongue=local_uv.y+.13*wave+.05*cos(t*2.+p.x*8.);
 float fire=smoothstep(.39,.69,tongue);
 float lip=1.-smoothstep(.008,.032,abs(tongue-.57));
 COLOR=vec4(flame+lip*vec3(.3,.21,.06),tex.a*fire_tint.a*(.07+.54*fire+.19*spark))*tint;
}
