shader_type canvas_item;
render_mode unshaded;
uniform sampler2D scene : hint_screen_texture, repeat_disable, filter_linear;
void fragment() {
	vec2 uv=SCREEN_UV;
	vec2 p=2.0*uv-1.0;
	vec2 dx=vec2(SCREEN_PIXEL_SIZE.x,0.);
	vec2 dy=vec2(0.,SCREEN_PIXEL_SIZE.y);
	vec3 src=texture(scene,uv).rgb;
	vec3 soft=(texture(scene,uv-dx).rgb+texture(scene,uv+dx).rgb+texture(scene,uv-dy).rgb+texture(scene,uv+dy).rgb)*0.25;
	vec3 col=mix(src,soft,0.235);
	float rim=smoothstep(0.45,2.1,dot(p,p));
	float line=0.5+0.5*cos(FRAGCOORD.y*1.5707963);
	float tooth=fract(52.982*fract(dot(floor(FRAGCOORD.xy),vec2(0.06711,0.00584))));
	col=col*vec3(1.03,0.996,0.969)+vec3(0.012,0.006,0.022)*(1.0-col);
	col*=1.0-0.069*line-0.155*rim;
	col+=(tooth-0.5)*0.019;
	COLOR=vec4(col,1.);
}
