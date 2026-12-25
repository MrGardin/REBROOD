shader_type canvas_item;
render_mode unshaded;
uniform float clock;
uniform float splash;
varying vec2 plane;

void vertex() {
	plane = VERTEX / vec2(108.,64.);
}

float height_at(vec2 p, float t) {
	vec2 v=p*vec2(1.,1.6);
	float x=sin(5.6*v.x+2.1*v.y+t)+.46*cos(8.*v.y-t*1.26);
	float y=cos(v.y*7.3-v.x*3.6-t*.8)+.31*sin(v.x*11.+t*1.38);
	float ripple=sin(39.*length(p)-8.*t)*splash;
	return .33*x+.27*y+.2*sin(14.*v.y+2.8*x+t)+.13*cos(18.*v.x+4.*y-t)+.32*ripple;
}

void fragment(){
	vec2 p=plane;
	float d=length(p);
	float h=height_at(p,clock);
	vec3 n=normalize(vec3(-dFdx(h)*2.4,-dFdy(h)*1.7,1.));
	float sun=pow(max(0.,dot(n,normalize(vec3(-.22,-.27,1.)))),55.);
	float veins=abs(sin(p.x*9.+p.y*12.+h*6.+clock*.7)+.74*cos(14.*p.y-3.*h-clock));
	float focus=(1.-smoothstep(.0,.24,veins))*.19;
	vec3 deep=vec3(.022,.27,.36), shallow=vec3(.12,.78,.70);
	vec3 water=mix(deep,shallow,clamp(.55+d*.4+.28*h+.16*p.y,0.,1.));
	water+=vec3(.51,.98,.91)*(focus+.72*sun+.12*smoothstep(.48,.86,h));
	water*=1.-smoothstep(.58,1.,d)*.54;
	COLOR=vec4(water,(1.-smoothstep(.98,1.,d))*COLOR.a);
}
