shader_type canvas_item;
render_mode unshaded;
uniform vec2 extent;
uniform float clock;

void fragment() {
	vec2 p = UV * extent;
	vec2 v = min(p, extent - p) - 64.0;
	float margin = min(v.x,v.y);
	float t = clock * 0.35;
	// Broad patches of light break up the transition from moss to the old meadow.
	vec2 q = p * vec2(0.022,0.034);
	float leaf = sin(q.x + sin(q.y + t)) * cos(q.y + sin(q.x * 0.6 - t));
	float pool = sin(q.x * 0.37 + q.y * 0.65 + leaf * 0.48 + t * 0.4);
	float d = margin + 12.0 * leaf + 8.0 * pool;
	float edge = 1.0 - smoothstep(-46.0, 164.0, d);
	vec3 lawn = COLOR.rgb * vec3(0.88,1.02,0.94) + vec3(0.013,0.014,0.022);
	lawn *= 0.96 + 0.04 * smoothstep(-0.55,0.4,pool + 0.48 * leaf);
	vec3 moss = vec3(0.19,0.32,0.20) + vec3(0.08,0.09,0.024)*leaf;
	lawn = mix(lawn, moss, edge * 0.78);
	// Split shafts through openings in the canopy, softening towards the interior.
	float axis = p.x + 0.56*p.y + 12.0*sin(t + p.y*0.002);
	float slot = abs(fract(axis/587.0)-0.5)*587.0;
	float shaft = 1.0-smoothstep(11.0,29.0,slot);
	shaft += 0.58*(1.0-smoothstep(2.0,10.0,abs(slot-42.0)));
	float lit = smoothstep(-0.3,0.6,cos(axis*0.005+t*0.34+p.y*0.008));
	lawn += vec3(0.088,0.076,0.043)*shaft*lit*smoothstep(0.0,60.0,margin)*(1.0-smoothstep(85.0,470.0,margin));
	COLOR = vec4(lawn, COLOR.a * smoothstep(-62.0,-6.0,d));
}
