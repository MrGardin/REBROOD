shader_type canvas_item;
render_mode unshaded;
void fragment() {
    float phase = fract(TIME*0.16+UV.x*0.24+UV.y*0.16+SCREEN_UV.x*0.24);
    float shine = 1.0-smoothstep(0.0,0.061,abs(phase-0.5));
    vec3 pearl = mix(vec3(0.34,0.78,0.8),vec3(1.,0.65,0.3),UV.y);
    COLOR.rgb += pearl*shine*0.28;
}
