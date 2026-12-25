shader_type canvas_item;
render_mode unshaded;

uniform vec3 eye;
uniform vec4 motion; // gait, blink, wind-up, vertical gaze
uniform vec3 state; // shell, shutdown, firing
uniform float glance;
uniform float boost;
varying vec4 tint;

void vertex(){
	tint = COLOR;
}

void fragment(){
	vec2 cell = vec2(3.0, 2.0);
	vec2 p = fract(UV * cell) * 512.0;
	vec4 c = texture(TEXTURE,UV);
	float porcelain = smoothstep(.27,.83,min(c.r,c.g));
	float specular = 1.-smoothstep(.002,.054,abs(p.x/512.+p.y/920.-state.x*1.55));
	c.rgb=mix(c.rgb,vec3(.58,.88,1.),state.x*.33*porcelain);
	c.rgb+=state.x*porcelain*specular*.24;
	vec3 lens = eye;
	if (eye.z < 0.0) {
		lens = p.x < 225.0 ? vec3(99.,309.,49.) : vec3(321.,329.,44.);
	}
	vec2 q = (p-lens.xy)/max(lens.z,1.);
	float r = length(q);
	if (r < 1.18 && lens.z>0.0) {
		// Move the red core behind its glass, leaving the glint pinned.
		float ink = smoothstep(.045,.25,c.r-c.g);
		vec2 look = vec2(glance,motion.w);
		float pupil = 1.0 - smoothstep(.29,.46,length(q-look));
		c.rgb = mix(c.rgb,vec3(1.,.40,.34),pupil*ink*.54);
		c.rgb += ink * (motion.z+state.z*1.65) * vec3(.27,.23,.10);
		float arc = q.y + .24 * (q.x*q.x-.45);
		float opening = (1.35 - .71*motion.z)*(1.-motion.y);
		float lid = abs(arc)-opening;
		vec3 shell = mix(vec3(.62,.70,.75),vec3(.90,.94,.96),.5-.46*q.y);
		shell = mix(vec3(.065,.042,.082),shell,smoothstep(.05,.14,lid));
		float gleam = smoothstep(.965,.996,min(c.r,c.g));
		float edge = max(ink,gleam*(1.-smoothstep(.80,.94,r)));
		c.rgb = mix(c.rgb,shell,edge*smoothstep(-.065,.01,lid));
		float cross_mark = (1.-smoothstep(.07,.17,abs(abs(q.x)-abs(q.y))))*(1.-smoothstep(.48,.72,r));
		vec3 off = mix(vec3(.13,.105,.18),vec3(1.,.83,.58),cross_mark);
		c.rgb = mix(c.rgb,off,state.y*edge);
		c.rgb = mix(c.rgb,vec3(.42,.93,1.),ink*state.x*.72);
	}
	c.rgb = mix(c.rgb,c.rgb*vec3(.72,1.06,1.12),boost);
	COLOR = c*tint;
}
