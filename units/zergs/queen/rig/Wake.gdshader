shader_type canvas_item;
render_mode unshaded;
uniform vec4 samples[19];
uniform int count;
uniform vec4 pigment : source_color = vec4(1.);
varying vec2 plane;
void vertex(){
	plane = VERTEX / vec2(1., .66);
}
void fragment(){
	// Evaluate the swept, shrinking contour, including inside hairpin turns.
	float field=1000.;
	float age=1.;
	float along=0.;
	vec2 outward=vec2(0.);
	for(int i=1; i<19; ++i){
		if(i>=count) break;
		vec4 a=samples[i-1], b=samples[i];
		vec2 v=b.xy-a.xy;
		float f=clamp(dot(plane-a.xy,v)/max(.001,dot(v,v)),0.,1.);
		vec4 k=mix(a,b,f);
		vec2 r=plane-k.xy;
		float d=length(r);
		float w=18.8-12.*k.z-6.*smoothstep(.68,1.,k.z);
		float lobe=sin(k.w*.19+1.9*k.z)+.49*sin(.32*k.w);
		float gap=smoothstep(.57,1.,k.z);
		float edge=d-w-(1.65+3.25*gap)*lobe+3.*gap;
		if(edge<field){
			outward=r/max(9.,d);
			field=edge;
			age=k.z;
			along=k.w;
		}
	}
	float aa=clamp(fwidth(field)*.65,.58,1.6);
	float alpha=(1.-smoothstep(-aa,aa,field))*(1.-smoothstep(.52,1.,age));
	float rim=smoothstep(-5.,-.6,field);
	float sheen=dot(outward,vec2(-.34,-.94));
	vec3 wine=vec3(.36,.14,.44);
	vec3 candy=mix(vec3(.70,.39,.78),vec3(1.,.54,.76),.52+.42*sheen);
	candy+=vec3(.068,.02,.04)*(1.-smoothstep(-13.,-4.,field));
	vec3 color=mix(candy,wine,rim*.87);
	float sparkle=smoothstep(.05,.66,sin(along*.151+age*3.));
	float gloss=smoothstep(.38,.91,sheen)*smoothstep(-8.,-5.,field)*(1.-smoothstep(-4.,-2.,field));
	color=mix(color,vec3(1.,.94,.79),gloss*(.49+.51*sparkle));
	COLOR=vec4(color*mix(vec3(1.),pigment.rgb,.72),.76*alpha);
}
