shader_type canvas_item;
render_mode unshaded;
uniform vec2 origin = vec2(0.283,0.431);
uniform float ratio = 1.77;
uniform float orbit = 0.263;
uniform float density : hint_range(0.0,1.0) = 1.0;
void fragment() {
    // Leave the clearing visible beneath the wheel, with only a warm vignette.
    vec2 q = (UV-origin)*vec2(ratio,1.0);
    float radius = length(q);
    float shadow = 0.33 + 0.24*smoothstep(0.13,0.64,radius);
    float ring = 1.0-smoothstep(0.0013,0.0039,abs(radius-orbit));
    float dash = ring*step(0.52,fract(atan(q.y,q.x+0.0001)*15.279));
    COLOR = vec4(mix(vec3(0.106,0.046,0.094),vec3(1.0,0.81,0.47),dash),
                 COLOR.a*density*mix(shadow,0.78,dash));
}
