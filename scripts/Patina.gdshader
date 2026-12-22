shader_type canvas_item;
render_mode unshaded;
void fragment(){
    vec2 p = 2.0*UV-1.0;
    float rim = smoothstep(0.44,2.0,dot(p,p));
    float stripe = 1.0-step(1.0,mod(FRAGCOORD.y,4.0));
    float grain = fract(52.982*fract(dot(floor(FRAGCOORD.xy),vec2(0.06711,0.00584))));
    COLOR = vec4(0.068,0.028,0.13,rim*0.19+stripe*0.042+grain*0.022);
}
