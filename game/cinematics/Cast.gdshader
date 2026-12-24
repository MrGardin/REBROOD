shader_type canvas_item;
render_mode unshaded;
varying vec4 tint;
void vertex() {
	tint = COLOR;
}
void fragment() {
	vec2 d = vec2(.003,.014);
	vec4 top = texture(TEXTURE, UV);
	float shadow = texture(TEXTURE, UV-d).a * .65;
	float a = top.a + (1.0-top.a)*shadow;
	vec3 rgb = (top.rgb*top.a+vec3(.085,.022,.095)*shadow*(1.-top.a))/max(.001,a);
	COLOR = vec4(rgb,a) * tint;
}
