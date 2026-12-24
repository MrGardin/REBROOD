shader_type spatial;
render_mode cull_front, unshaded;
void vertex() {
	VERTEX += NORMAL * .032;
}
void fragment() {
	ALBEDO = OUTPUT_IS_SRGB ? vec3(.07,.031,.083) : vec3(.0029,.0005,.0042);
}
