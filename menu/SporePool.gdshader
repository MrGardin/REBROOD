shader_type canvas_item;
render_mode unshaded;
uniform vec2 drift;
void fragment(){
	float pool_time = TIME / 1.5;
	vec2 p = (UV - vec2(.50,.432))*vec2(3.45,2.7) - drift;
	float r = length(p);
	float a = .24*pool_time + 3.2*sin(r*3.6-.25*pool_time);
	vec2 q = mat2(vec2(cos(a),sin(a)), vec2(-sin(a),cos(a)))*p;
	float w = sin(9.*q.x+1.8*sin(8.*q.y+.42*pool_time)) + .6*cos(13.*q.y+pool_time*.3) + .22*sin(q.x*24.-q.y*12.);
	float band = w+.42*cos(23.*r+pool_time*.6);
	vec3 c = mix(vec3(.15,.16,.15),vec3(.23,.32,.23),smoothstep(-1.2,-1.12,band));
	c = mix(c,vec3(.34,.42,.22),smoothstep(-.2,-.13,band));
	c = mix(c,vec3(.52,.51,.25),smoothstep(.75,.84,band));
	c = mix(c,vec3(.69,.62,.33),smoothstep(1.52,1.59,band));
	c = mix(c,vec3(.88,.77,.39),.60*(1.-smoothstep(.0,.77,r)));
	c = mix(c,vec3(.125,.07,.145),smoothstep(.45,1.15,r)*.88);
	COLOR = vec4(c,1.);
}
