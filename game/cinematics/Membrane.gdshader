shader_type canvas_item;
render_mode unshaded;
// One continuous painted egg, with the soft seams defined in texture space.
// 0 = left valve, 1 = right valve, 2 = foreground cup.
uniform int petal=0;
uniform float beat=0.;
uniform float vision=0.;
uniform float opening=0.;
uniform float split=0.;
uniform sampler2D queen : source_color, filter_linear, repeat_disable;
varying vec4 tint;
void vertex() {
	tint=COLOR;
}
void fragment() {
	vec2 uv=UV;
	vec2 p=uv*400.;
	// A fork starting just above the heart. The central fold sinks as she rises.
	float stalk=p.x-199.-13.*sin(.025*p.y+.6)-6.*sin(.049*p.y);
	float lip=p.y-218.-21.*cos((p.x-204.)*.032)-7.*sin(p.x*.083);
	float edge=petal==2 ? lip : min(-lip,petal==0 ? -stalk : stalk);
	if (edge<0.) { discard; }
	vec4 skin=texture(TEXTURE,uv);
	float wash=1.-smoothstep(.50,.89,length((uv-vec2(.51,.49))*vec2(2.67,2.47)));
	vec2 q=(uv-vec2(.51,.52))*1.29+.5;
	float silhouette=texture(queen,q).a;
	// Once the royal silhouette has formed, the embryo cannot reappear
	// on either opening side of the shell.
	float clear=smoothstep(.0,.18,opening);
	float pulse=vision*(1.-clear);
	float belly=1.-smoothstep(.85,1.19,length((uv-vec2(.527,.507))*vec2(5.78,5.35)));
	vec3 satin=mix(vec3(.92,.59,.68),vec3(.742,.388,.576),smoothstep(.31,.79,uv.y));
	skin.rgb=mix(skin.rgb,satin,belly*smoothstep(.0,.65,vision));
	vec3 amber=mix(vec3(1.,.61,.59),vec3(1.,.892,.685),.43+.46*beat);
	vec3 inside=mix(amber,vec3(.492,.161,.35),silhouette*.71);
	skin.rgb=mix(skin.rgb,inside,wash*pulse*.96);
	skin.rgb+=vec3(.12,.068,.029)*beat*wash;
	float growth=smoothstep(0.,1.,split);
	float branch=length((p-vec2(196.,233.))*vec2(.93,.79));
	float heat=1.-smoothstep(175.*growth,175.*growth+34.,branch);
	float line=1.-smoothstep(1.6,4.1,edge);
	float gold=(1.-smoothstep(1.,17.,edge))*.54;
	skin.rgb=mix(skin.rgb,vec3(1.,.809,.492),heat*gold*split);
	skin.rgb=mix(skin.rgb,vec3(1.,.984,.831),line*heat*smoothstep(0.,.29,split));
	skin.rgb=mix(skin.rgb,vec3(.29,.084,.224),line*smoothstep(.09,.68,opening));
	skin.rgb+=vec3(.14,.083,.048)*(1.-smoothstep(2.,9.,abs(edge-6.)))*opening;
	COLOR=skin*tint;
}
