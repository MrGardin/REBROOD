shader_type canvas_item;
render_mode unshaded;
uniform vec2 origin = vec2(0.283,0.431);
uniform float ratio = 1.77;
uniform float orbit = 0.263;
uniform float density : hint_range(0.0,1.0) = 1.0;
void fragment() {
    // Slow currents of tinted nectar, with a quiet clearing for the sockets.
    vec2 q = (UV-origin)*vec2(ratio,1.0);
    float r = length(q);
    float a = atan(q.y,q.x+0.00001);
    float t = TIME * 0.16;
    float flow = a*5.0 + r*14.0 - t + sin(3.0*a-5.0*r+t)*0.57;
    float stripe = cos(flow) + 0.30*sin(2.0*flow+r*8.0+t);
    float wash = sin(21.0*r + 0.8*stripe - t);
    float pool = stripe*0.71 + wash*0.42;
    vec3 base = mix(vec3(0.16,0.33,0.32),vec3(0.25,0.47,0.38),smoothstep(-0.82,-0.76,pool));
    base = mix(base,vec3(0.39,0.55,0.36),smoothstep(0.02,0.07,pool));
    base = mix(base,vec3(0.62,0.66,0.36),smoothstep(0.77,0.83,pool));
    float light = 1.0-smoothstep(0.04,0.63,r);
    vec3 dye = mix(base,vec3(1.0,0.81,0.42),0.77*light);
    dye = mix(dye,vec3(0.15,0.12,0.21),0.44*smoothstep(0.41,1.22,r));
    float dist = abs(r-orbit);
    dye = mix(dye,vec3(0.31,0.20,0.18),0.35*(1.0-smoothstep(0.0,0.035,dist)));
    float ring = 1.0-smoothstep(0.0013,0.0039,dist);
    float dash = ring*step(0.52,fract(a*15.27887));
    COLOR = vec4(mix(dye,vec3(1.0,0.90,0.63),dash), COLOR.a*density);
}
