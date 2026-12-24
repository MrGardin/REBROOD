shader_type canvas_item;
render_mode unshaded;

uniform vec3 eye;
uniform vec4 motion; // gait, blink, wind-up, vertical gaze
uniform vec2 flex;
uniform float glance;
uniform float boost;
varying vec4 tint;

void vertex(){
	tint = COLOR;
}

void fragment(){
	vec2 cell = vec2(3.0, 2.0);
	vec2 p = fract(UV * cell) * 512.0;
	// Flex the tips independently. Leave the chassis and lens still.
	float tip = smoothstep(295., 462., p.x);
	float feet = smoothstep(320., 449., p.y);
	vec2 d = vec2(feet * flex.x, tip * flex.y);
	d.y += feet * flex.x * sin(p.x * 0.025);
	vec2 uv = UV + d * TEXTURE_PIXEL_SIZE;
	vec4 c = texture(TEXTURE,uv);
	vec3 lens = eye;
	if (eye.z < 0.0) {
		lens = p.x < 225.0 ? vec3(99.,309.,49.) : vec3(321.,329.,44.);
	}
	vec2 q = (p+d-lens.xy)/max(lens.z,1.);
	float r = length(q);
	if (r < 1.18 && lens.z>0.0) {
		// Move the red core behind its glass, leaving the glint pinned.
		float ink = smoothstep(.045,.25,c.r-c.g);
		vec2 look = vec2(glance,motion.w);
		float pupil = 1.0 - smoothstep(.29,.46,length(q-look));
		c.rgb = mix(c.rgb,vec3(1.,.40,.34),pupil*ink*.54);
		c.rgb += ink * motion.z * vec3(.27,.23,.10);
		float arc = q.y + .24 * (q.x*q.x-.45);
		float opening = (1.35 - .71*motion.z)*(1.-motion.y);
		float lid = abs(arc)-opening;
		vec3 shell = mix(vec3(.62,.70,.75),vec3(.90,.94,.96),.5-.46*q.y);
		shell = mix(vec3(.065,.042,.082),shell,smoothstep(.05,.14,lid));
		float gleam = smoothstep(.965,.996,min(c.r,c.g));
		float edge = max(ink,gleam*(1.-smoothstep(.80,.94,r)));
		c.rgb = mix(c.rgb,shell,edge*smoothstep(-.065,.01,lid));
	}
	c.rgb = mix(c.rgb,c.rgb*vec3(.72,1.06,1.12),boost);
	COLOR = c*tint;
}
