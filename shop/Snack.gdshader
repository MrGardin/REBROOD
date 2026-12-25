shader_type canvas_item;
uniform int bites = 0;

// Two overlapping scalloped cuts, edged with the same ink as the sprites.
float cut(vec2 p, vec2 center) {
	vec2 q = p-center;
	return length(q)-.302+.023*cos(11.*atan(q.y,q.x));
}
void fragment() {
	if (bites>0) {
		float rim = cut(UV,vec2(.32,.12));
		if (bites>1) rim=min(rim,cut(UV,vec2(.76,.28)));
		COLOR.rgb=mix(vec3(.15,.045,.11),COLOR.rgb,smoothstep(.02,.04,rim));
		COLOR.a*=smoothstep(-.015,.015,rim);
	}
}
