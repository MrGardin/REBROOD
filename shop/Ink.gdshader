shader_type canvas_item;
render_mode unshaded;
uniform float density : hint_range(0.0,1.0) = 1.0;
void fragment(){
    vec2 q = (UV - vec2(0.283,0.431))*vec2(1.77,1.0);
    vec2 p = floor(q*310.0)/310.0;
    float t = TIME*0.19;
    float r = length(p);
    float a = atan(p.y,p.x+0.0001)+r*5.2-t;
    float w = sin(a*3.0+sin(11.0*r+t)) + 0.44*cos(a*6.0-r*14.0+t);
    float band = sin(24.0*r+3.0*w-2.0*t);
    vec3 ink = mix(vec3(0.105,0.082,0.18),vec3(0.28,0.12,0.24),smoothstep(-0.8,0.6,w));
    ink = mix(ink,vec3(0.08,0.34,0.35),smoothstep(0.25,1.0,band)*smoothstep(-1.0,0.3,-w));
    ink += vec3(0.23,0.115,0.045)*smoothstep(0.94,1.0,band);
    float ring = abs(r-0.281);
    ink += vec3(0.6,0.4,0.15)*(1.0-smoothstep(0.001,0.004,ring))*step(0.52,fract(atan(q.y,q.x+0.0001)*15.279));
    COLOR = vec4(ink, COLOR.a*density*(0.58+0.21*smoothstep(0.23,0.69,r)));
}
