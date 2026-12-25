extends Sprite2D
## One overlay per Visual; the robot's original material is never modified.
const TAG := &"_grublet_slime_coat"
const CODE := """
shader_type canvas_item;
render_mode unshaded;
uniform vec4 dye : source_color = vec4(0.46,0.84,0.29,1.0);
uniform vec4 frame_rect = vec4(0.0,0.0,1.0,1.0);
uniform vec2 facing = vec2(1.0);
uniform float phase = 0.0;
varying vec2 p;
varying vec4 tint;
void vertex(){
    p = ((VERTEX-frame_rect.xy)/max(frame_rect.zw,vec2(0.001))-0.5)*facing;
    tint = COLOR;
}
float cover(float d){float w=max(0.55*fwidth(d),0.001);return 1.0-smoothstep(-w,w,d);}
float spot(vec2 q,vec2 r){return length(q/r)-1.0;}
void fragment(){
    // Sample the actual current sprite/atlas frame; never paint its transparent margin.
    float silhouette = texture(TEXTURE, UV).a;
    vec3 ink = dye.rgb * vec3(0.41,0.52,0.43);
    vec3 gel = mix(dye.rgb,vec3(1.0),0.12);
    vec3 paint = gel;
    float mask = 0.0;
    for(int i=0;i<2;i++){
        vec2 c = i==0 ? vec2(-0.18,0.15) : vec2(0.21,-0.12);
        vec2 q = p-c;
        q.y += 0.18*q.x + 0.009*sin(39.0*q.x+phase);
        vec2 r = i==0 ? vec2(0.162,0.057) : vec2(0.094,0.041);
        float d = min(spot(q,r),spot(q-vec2(-0.024,0.034),r*vec2(0.24,1.10)));
        float m = cover(d);
        vec3 patch = mix(ink,gel,cover(d+0.24));
        patch = mix(patch,vec3(0.95,1.0,0.87),0.8*cover(spot(q+r*vec2(0.22,0.36),r*vec2(0.34,0.13))));
        paint = mix(paint,patch,m); mask=max(mask,m);
    }
    for(int i=0;i<5;i++){
        float k=float(i);
        float a=2.40*k+phase;
        vec2 c=vec2(cos(a),sin(a))*(0.10+0.039*k);
        c.y+=0.009*sin(TIME*1.8+k+phase);
        vec2 q=p-c;
        vec2 r=vec2(0.035,0.038)*(1.0+0.20*cos(k));
        float m=cover(spot(q,r));
        vec3 bubble=mix(dye.rgb*0.50,mix(dye.rgb,vec3(1.0),0.26),cover(spot(q+r*0.10,r*0.74)));
        bubble=mix(bubble,vec3(1.0),0.89*cover(spot(q+r*0.33,r*0.28)));
        paint=mix(paint,bubble,m); mask=max(mask,m);
    }
    float h=p.y-0.19+0.043*sin(15.*p.x+TIME*2.)+0.025*cos(31.*p.x-TIME);
    float gelMask=smoothstep(-0.012,0.012,h);
    vec3 pool=mix(ink,gel,smoothstep(0.0,0.085,h));
    pool+=vec3(.42,.52,.29)*(1.-smoothstep(.004,.018,abs(h-.041)));
    COLOR=vec4(mix(pool,paint,mask)*tint.rgb,max(mask,gelMask*.75)*silhouette*dye.a*tint.a);
}
"""
static var _shared_shader: Shader
var sources: Dictionary = {}
var _mat: ShaderMaterial
var _host: Node2D
var _rect := Rect2()
var _facing := Vector2.ZERO

func setup(host: Node2D, source: int, color: Color) -> void:
	_host = host
	if _shared_shader == null:
		_shared_shader = Shader.new()
		_shared_shader.code = CODE
	_mat = ShaderMaterial.new()
	_mat.shader = _shared_shader
	material = _mat
	_mat.set_shader_parameter(&"phase", float(host.get_instance_id() % 6283) * 0.001)
	process_priority = 100
	add_source(source, color)
	host.add_child(self)
	host.set_meta(TAG, weakref(self))
	_sync()

func add_source(source: int, color: Color) -> void:
	sources[source] = color
	_mat.set_shader_parameter(&"dye", color)

func remove_source(source: int) -> void:
	sources.erase(source)
	if not sources.is_empty():
		_mat.set_shader_parameter(&"dye", sources.values().back())
		return
	if is_instance_valid(_host) and _host.has_meta(TAG):
		_host.remove_meta(TAG)
	hide()
	set_process(false)
	queue_free()

func _process(_delta: float) -> void:
	_sync()

func _sync() -> void:
	if is_instance_valid(_host) and _host.has_method("paint_skin"): queue_redraw()
	# Mirror only the drawing properties. Transform/visibility are inherited.
	if _host is Sprite2D:
		var s := _host as Sprite2D
		texture = s.texture
		region_enabled = s.region_enabled
		region_rect = s.region_rect
		region_filter_clip_enabled = s.region_filter_clip_enabled
		hframes = s.hframes
		vframes = s.vframes
		frame = s.frame
		centered = s.centered
		offset = s.offset
		flip_h = s.flip_h
		flip_v = s.flip_v
	elif _host is AnimatedSprite2D:
		var a := _host as AnimatedSprite2D
		var frames := a.sprite_frames
		texture = frames.get_frame_texture(a.animation, a.frame) if frames != null and frames.has_animation(a.animation) and a.frame < frames.get_frame_count(a.animation) else null
		centered = a.centered
		offset = a.offset
		flip_h = a.flip_h
		flip_v = a.flip_v
	self_modulate = _host.self_modulate
	var rect := get_rect()
	if rect != _rect:
		_rect = rect
		_mat.set_shader_parameter(&"frame_rect", Vector4(rect.position.x,rect.position.y,rect.size.x,rect.size.y))
	var direction := Vector2(-1 if flip_h else 1,-1 if flip_v else 1)
	if direction != _facing:
		_facing = direction
		_mat.set_shader_parameter(&"facing", direction)

func _draw() -> void:
	if is_instance_valid(_host) and _host.has_method("paint_skin"):
		_host.paint_skin(self)
