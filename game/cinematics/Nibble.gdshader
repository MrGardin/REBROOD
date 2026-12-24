shader_type canvas_item;
render_mode unshaded;
// Local coordinates in the original 500 x 500 podium painting.
// At rest every sample, including the tongue and the eyes, is untouched.
uniform float bite = 0.;
uniform float wink = 0.;
uniform float chew = 0.;
varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	vec2 p = UV * 500.;
	vec2 s = p;
	vec2 eye = p.x < 154. ? vec2(106.,193.) : vec2(225.,201.);
	vec2 q = p-eye;
	if (wink > 0. && abs(q.x)<27. && abs(q.y)<27.) {
		float dy = q.y + wink*(3.-.014*q.x*q.x);
		float yy = clamp(dy/(1.-.89*wink), -23.8,23.8);
		s.y = mix(eye.y+yy,p.y,smoothstep(21.,27.,abs(q.y)));
	}
	vec2 d=p-vec2(154.,226.);
	float blush=exp(-dot(d/vec2(76.,50.),d/vec2(76.,50.)));
	s.x -= d.x*chew*blush*.34;
	s.y -= chew*blush*4.;
	vec4 ink = texture(TEXTURE,s/500.);
	// The upper lip stays at the same spot. Only the small area surrounding
	// the painted smile opens, then the original tongue comes back.
	if (bite>0. && abs(d.x)<56. && d.y > -13. && d.y < 70.) {
		float w=26.+18.*bite;
		float u=d.x/w;
		float a=abs(u);
		float top=-3.+4.*sin(a*4.1)+1.7*u;
		float bottom=top+(23.+35.*bite)*sqrt(max(0.,1.-u*u));
		float sd=max((a-1.)*w,max(top-d.y,d.y-bottom));
		float fill=smoothstep(0.,.32,bite);
		vec3 skin = texture(TEXTURE,vec2(155.+sign(d.x+.1)*45.,p.y)/500.).rgb;
		float tidy=(1.-smoothstep(27.,32.,abs(d.x)))*smoothstep(-12.,-7.,d.y)*(1.-smoothstep(32.,39.,d.y));
		ink.rgb=mix(ink.rgb,skin,tidy*fill);
		vec3 throat=mix(vec3(.126,.039,.102),vec3(.45,.156,.241),smoothstep(0.,49.,d.y));
		vec2 tip=(d-vec2(-5.,22.+28.*bite))/vec2(16.+10.*bite,16.);
		float tongue=1.-smoothstep(.93,1.03,length(tip));
		vec3 pink=mix(vec3(.97,.436,.446),vec3(1.,.74,.686),smoothstep(-.8,.8,tip.y));
		pink=mix(pink,vec3(.58,.208,.254),(1.-smoothstep(.02,.09,abs(tip.x+.2*tip.y)))*(1.-smoothstep(-.39,-.09,tip.y)));
		throat=mix(throat,pink,tongue);
		vec3 smile=mix(vec3(.031,.008,.033),throat,1.-smoothstep(-3.2,-1.7,sd));
		ink.rgb=mix(ink.rgb,smile,fill*(1.-smoothstep(1.6,3.,sd)));
	}
	COLOR=ink*tint;
}
