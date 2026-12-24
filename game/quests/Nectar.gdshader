shader_type canvas_item;
render_mode unshaded;
uniform float age;
uniform float won;
uniform vec2 axes;
uniform vec2 extent;

// First-order distance in screen-plane world units. An uncorrected radial
// gradient would make the top of the oval thinner than its sides.
float edge_distance(vec2 p) {
	vec2 v = p / axes;
	float r = length(v);
	return (r - 1.0) * max(r,0.01) / max(length(v / axes), 0.00001);
}

void fragment() {
	vec2 p = (UV * 2.0 - 1.0) * extent;
	vec2 uv = p / axes * 0.5 + 0.5;
	float d = edge_distance(p);
	float aa = max(0.35, fwidth(d) * 0.55);
	float t = age * 0.86;
	float fill = texture(TEXTURE,uv).r;
	float m = (fill - 0.5) * 12.0;
	float feather = max(0.34, fwidth(m) * 0.56);
	float wave = sin(p.x * 0.042 + sin(p.y * 0.08 + t) + t + 1.2*sin(p.x*0.019-p.y*0.012+t*0.5));
	float tide = sin(p.y * 0.083 + wave * 1.35 - t * 1.3 + 0.87*cos(p.x*0.021 + t));
	float flow = 0.5 + 0.26 * wave + 0.24 * tide;

	// Leave the ground visible and use a subdued, translucent plum for the route.
	float lip = smoothstep(-19.0,0.0,d);
	vec4 ground = vec4(0.17,0.15,0.24,0.135 + 0.085 * lip);
	vec3 plum = mix(vec3(0.337,0.255,0.455),vec3(0.462,0.363,0.556),flow);
	float light = clamp(0.40 * dFdx(m) + 0.92 * dFdy(m),0.0,1.0);
	float crest = smoothstep(0.55,1.8,m) * (1.0-smoothstep(2.0,4.8,m));
	plum = mix(vec3(0.235,0.178,0.307),plum,smoothstep(0.0,1.8,m));
	plum += crest * (0.28 + 0.72 * light) * vec3(0.122,0.105,0.138);
	vec4 result = mix(ground,vec4(plum,0.83),smoothstep(-feather,feather,m));
	result.rgb = mix(result.rgb,vec3(0.52,0.71,0.61),won*0.40);

	// A narrow matte contour stays visible against both grass and paint.
	float line = 1.0 - smoothstep(1.32-aa,1.32+aa,abs(d));
	float edge = 1.0 - smoothstep(2.25-aa,2.25+aa,abs(d));
	vec3 ink = vec3(0.19,0.15,0.23);
	vec3 thread = mix(vec3(0.58,0.52,0.64),vec3(0.52,0.73,0.63),won);
	vec4 border = vec4(mix(ink,thread,line),mix(0.56,0.78,line));
	result = mix(result,vec4(ink,0.0),smoothstep(-1.0,1.0,d));
	result = mix(result,border,edge);
	COLOR = vec4(result.rgb,result.a * COLOR.a);
}
