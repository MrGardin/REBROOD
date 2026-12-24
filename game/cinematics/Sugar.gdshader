shader_type spatial;
render_mode unshaded, cull_disabled;
uniform int part = 0;
uniform float jaw = 0.0;
uniform float blink = 0.0;
uniform float sheen = 0.0;
varying vec3 surface;

void vertex(){
	surface = VERTEX;
}

float mask_at(float d) {
	float aa = max(fwidth(d)*.62, .001);
	return 1.0 - smoothstep(-aa,aa,d);
}
float oval(vec2 p,vec2 radius) {
	return mask_at(length(p/radius)-1.0);
}
float capsule(vec2 p,vec2 a,vec2 b,float width) {
	vec2 ab=b-a;
	return mask_at(length(p-a-ab*clamp(dot(p-a,ab)/dot(ab,ab),0.0,1.0))-width);
}
vec3 grin(vec3 skin,vec2 uv,float gape,float squeeze) {
	vec3 ink = vec3(.086,.037,.105);
	vec2 p = vec2(abs(uv.x),uv.y);
	vec2 cheek = (p-vec2(.62,.005))/vec2(.26,.135);
	skin = mix(skin,vec3(.99,.345,.47),.43*max(0.0,1.0-dot(cheek,cheek)));
	for(int i=0;i<3;i++){
		vec2 r=p-vec2(.535+float(i)*.061,.012);
		skin=mix(skin,vec3(1.,.82,.81),.83*capsule(r,vec2(-.012,-.024),vec2(.012,.024),.009));
	}
	vec2 eye = p-vec2(.47,.257+gape*.066);
	vec2 pupil = vec2(.145,.169*(1.-squeeze));
	vec3 shine=mix(ink,vec3(.35,.153,.337),.88*smoothstep(.03,.155,-eye.y));
	shine=mix(shine,vec3(1.,.99,.939),oval(eye-vec2(.037,.059),vec2(.049,.052)));
	shine=mix(shine,vec3(1.,.72,.83),oval(eye+vec2(.051,.044),vec2(.018)));
	skin=mix(skin,shine,oval(eye, max(pupil,vec2(.001)))*(1.-smoothstep(.6,.93,squeeze)));
	float lid = capsule(eye,vec2(-.118,-.015),vec2(.075,.068),.023);
	lid=max(lid,capsule(eye,vec2(-.118,-.015),vec2(.101,-.054),.023));
	skin=mix(skin,ink,lid*smoothstep(.52,.9,squeeze));
	// A curled brow and the little split in the tip of the tongue.
	vec2 brow=p-vec2(.486,.78+gape*.04);
	skin=mix(skin,ink,mask_at(abs(brow.y+3.6*brow.x*brow.x)-.019)*(1.-smoothstep(.101,.133,abs(brow.x))));
	vec2 m=uv-vec2(0.,-.102-.072*gape);
	float lip=length(m/vec2(.152+.294*gape,.046+.332*gape))-1.;
	float smile=capsule(vec2(abs(m.x),m.y),vec2(0.,.012),vec2(.105,-.026),.018);
	smile=max(smile,capsule(vec2(abs(m.x),m.y),vec2(.105,-.026),vec2(.191,.01),.018));
	vec3 dark=mix(vec3(.15,.035,.109),vec3(.445,.104,.236),smoothstep(-.19,.2,-m.y));
	vec2 tip=m+vec2(.015,.095+.216*gape);
	float tongue=length(tip/vec2(.103+.18*gape,.132+.035*gape))-1.;
	vec3 red=mix(vec3(.847,.266,.352),vec3(1.,.585,.56),(1.-smoothstep(-.103,.10,tip.y)));
	red=mix(red,vec3(.57,.12,.229),capsule(tip,vec2(.03,.116),vec2(0.,.026),.011));
	red=mix(red,vec3(1.,.785,.75),oval(tip+vec2(.04,.054),vec2(.027,.014)));
	vec3 closed=mix(skin,ink,mask_at(tongue-.21));
	closed=mix(closed,red,mask_at(tongue));
	closed=mix(closed,ink,smile);
	vec3 open=mix(skin,ink,mask_at(lip-.088));
	open=mix(open,mix(dark,red,mask_at(tongue)),mask_at(lip));
	return mix(closed,open,smoothstep(.04,.23,gape));
}

vec3 candy(vec3 pos, vec3 n, vec3 v, int kind,float gape,float squeeze,float shine) {
	vec3 ink=vec3(.095,.051,.115);
	float facing = abs(dot(n,v));
	vec3 key=normalize(vec3(-.53,.82,.42));
	float lit=dot(n,key);
	float gloss=dot(n,normalize(key+v));
	vec3 col;
	if(kind<=2) {
		float up = smoothstep(-1.12,1.24,pos.y+.42*lit);
		col=mix(vec3(.632,.405,.673),vec3(1.,.782,.839),up);
		col=mix(col,vec3(.995,.631,.71),.53*exp(-pos.y*pos.y*2.));
		if(kind==1) col=mix(vec3(.49,.231,.5),vec3(.969,.60,.759),smoothstep(-.38,.85,pos.y+lit*.31));
		col*=.78+.22*smoothstep(-.53,.35,lit);
		if (kind==2) col*=.78+.22*smoothstep(-.66,.15,pos.x);
		col+=vec3(.067,.038,.053)*smoothstep(-.24,-.22,lit);
		col+=vec3(.148,.112,.077)*(1.-smoothstep(.14,.45,facing));
		col=mix(col,vec3(1.,.956,.895),smoothstep(.986,.991,gloss)*.94);
		if(kind==0 && pos.z>.38) {
			col=grin(col,pos.xy,gape,squeeze);
			col=mix(col,vec3(1.,.93,.9),oval(pos.xy-vec2(.736,.614),vec2(.037,.051)));
			col=mix(col,vec3(1.,.95,.93),oval(pos.xy-vec2(.663,.745),vec2(.060,.086)));
		}
		col=mix(ink,col,smoothstep(.221,.26,facing));
	} else if(kind==3 || kind==4) {
		vec2 q=abs(pos.xy)-vec2(.398,.465);
		float d=length(max(q,vec2(0.)))+min(max(q.x,q.y),0.)-.154;
		col = kind==3 ? mix(vec3(.63,.171,.47),vec3(1.,.416,.424),.50+pos.y*.78) : mix(vec3(.075,.346,.411),vec3(.277,.808,.72),.5+pos.y*.78);
		col += .07*smoothstep(.18,.19,pos.y-.1*pos.x);
		col += .18*(1.-smoothstep(.035,.13,abs(pos.x-.46*pos.y-shine)));
		col=mix(col,vec3(.48,.16,.265),smoothstep(-.112,-.091,d));
		col=mix(col,mix(vec3(.94,.556,.244),vec3(1.,.921,.626),.52+.48*lit),smoothstep(-.090,-.081,d));
		if(pos.z<.123) col=kind==3 ? vec3(.513,.147,.26) : vec3(.11,.246,.29);
		col=mix(col,ink,max(smoothstep(-.04,-.029,d)*step(.12,pos.z),1.-smoothstep(-.147,-.12,pos.z)));
		if(pos.z<.12 && pos.z>-.12) col *= .91+.27*lit;
	} else if(kind==5) {
		col=mix(vec3(.98,.60,.33),vec3(1.,.971,.796),smoothstep(.14,.94,n.z));
	} else if(kind==6) {
		col=ink;
	} else {
		col=mix(vec3(1.,.421,.238),vec3(1.,.965,.616),smoothstep(-.4,.6,lit));
	}
	return clamp(col,vec3(0.),vec3(1.));
}

void fragment() {
	vec3 paint=candy(surface,normalize(NORMAL),normalize(VIEW),part,jaw,blink,sheen);
	ALBEDO = OUTPUT_IS_SRGB ? paint : pow(paint,vec3(2.2));
}
