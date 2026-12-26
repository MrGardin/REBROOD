shader_type canvas_item;
render_mode unshaded;
uniform int recipe = 0;
uniform float seconds = 0.;
uniform float impulse = 0.;
uniform float frost = 0.;
void fragment() {
	// The mesh is the mask. Preserve the plum ink and the animated face.
	vec4 base = COLOR;
	float shell = smoothstep(.11,.56,base.r) * smoothstep(.17,.45,base.a);
	float band = UV.x + UV.y * .39 + .035*sin(UV.y*13. + seconds*3.);
	float shine = smoothstep(.90,1.,cos(6.28318*band - seconds*2.7));
	vec3 tint = vec3(1.,.74,.5);
	if(recipe == 1) tint = vec3(.21,.93,1.);
	if(recipe == 2) tint = vec3(.95,.43,1.);
	if(recipe == 3) tint = vec3(.4,1.,.75);
	if(recipe == 4) tint = vec3(1.,.73,.29);
	if(recipe == 5) tint = vec3(.81,.98,1.);
	float strength = (recipe == 0 ? 0. : .22)*shine + impulse*(.12+.31*shine);
	vec3 glaze = mix(base.rgb,tint,clamp(strength*shell,0.,.68));
	if(frost > .0) {
		vec2 p = UV*vec2(7.,5.);
		vec2 d = abs(fract(p+vec2(.41*sin(p.y*2.6),.22*sin(3.*p.x)))-.5);
		float seam = 1.-smoothstep(.006,.027,min(d.x,d.y));
		glaze = mix(glaze,vec3(.86,.94,1.),seam*shell*frost*.47);
	}
	vec2 uv=UV*vec2(9.,7.);
	float spot=length(fract(uv)-.5);
	float stripe=sin(uv.y*4.+sin(uv.x*1.8));
	float pigment=smoothstep(.33,.72,base.r)*shell;
	if(recipe==1) glaze=mix(glaze,vec3(.28,.92,1.),pigment*(1.-smoothstep(.01,.13,abs(stripe)))*.86);
	if(recipe==2) glaze=mix(glaze,vec3(1.,.88,.43),pigment*(1.-smoothstep(.12,.23,spot))*.9);
	if(recipe==3) glaze=mix(glaze,vec3(.26,.95,.84),pigment*(.38+.38*smoothstep(.1,.25,stripe)));
	if(recipe==4) glaze=mix(glaze,vec3(.94,.23,.32),pigment*(1.-smoothstep(.18,.22,spot))*.74);
	COLOR=vec4(glaze,base.a);
}
