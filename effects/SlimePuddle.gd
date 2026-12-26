extends Node2D
class_name SlimePuddle

const SPEED_PROPERTIES: Array[StringName] = [&"move_speed", &"movement_speed", &"speed"]
const SLOW_META := &"_slime_slow_state"
const ACTIVE_GROUP := &"active_grublet_slime_puddles"
const COAT := preload("res://effects/SlimeCoat.gd")
var _coats: Dictionary = {} # Enemy id -> weak overlay; independent of the stats node.
const GEL := """
shader_type canvas_item;
render_mode unshaded;
uniform vec4 dye : source_color = vec4(0.46, 0.84, 0.29, 1.0);
uniform float phase = 0.0;
uniform float age = 0.0;
uniform float last_refresh = 0.0;
uniform float lifetime = 3.0;
uniform float size_world = 48.0;
uniform float ink_width = 1.35;
varying vec2 local_p;
void vertex() { local_p = VERTEX; }

float field(vec2 p, float t) {
    float a = atan(p.y, p.x + 0.00001);
    float rim = 0.89 + 0.090*sin(3.0*a + phase) + 0.070*cos(5.0*a - phase)
              + 0.042*sin(8.0*a + phase + 0.18*sin(t));
    return length(p) - rim;
}
float disc(vec2 p, vec2 c, vec2 radii) {
    float d = length((p-c)/radii) - 1.0;
    float w = max(fwidth(d)*0.55, 0.001);
    return 1.0-smoothstep(-w,w,d);
}
void fragment() {
    float t = age*1.8 + phase;
    float spread = 1.0-0.46*exp(-age*10.0)*cos(18.0*age)+0.045*exp(-12.0*(age-last_refresh));
    vec2 p = local_p / (vec2(1.0, 0.63)*size_world*spread);
    float d = field(p, t);
    float aa = max(fwidth(d)*0.55, 0.001);
    float mask = 1.0 - smoothstep(-aa, aa, d);
    // Local-space gradient keeps the ink equally thick on the flattened tips.
    float grad = length(vec2(field(p+vec2(0.01,0),t)-d,
                             (field(p+vec2(0,0.01),t)-d)/0.63))*100.0;
    float stroke = min(0.14, ink_width*grad/(size_world*spread));
    float fill = 1.0 - smoothstep(-stroke-aa, -stroke+aa, d);
    float shade_d = field(p-vec2(0.045,0.105),t);
    float shadow = 0.31*(1.0-smoothstep(-aa,aa,shade_d));
    // Broad marbled streaks, not white noise: legible at gameplay zoom.
    float vein = sin(11.0*p.y + 2.5*sin(3.6*p.x + phase) + 1.3*p.x + 0.28*sin(t));
    vec3 gel = dye.rgb*(0.83 + 0.10*smoothstep(0.25,0.73,vein));
    float shelf = smoothstep(-0.23,-0.13,d + 0.08*p.y);
    gel = mix(gel, dye.rgb*vec3(0.57,0.65,0.52), shelf*0.85);
    float lip = (1.0-smoothstep(0.009,0.036,abs(d+0.16))) * smoothstep(0.0,0.6,-p.y-0.22*p.x);
    gel = mix(gel,vec3(0.97,1.0,0.88),0.78*lip);
    for (int i=0; i<3; i++) {
        float k = float(i);
        float a = k*2.4 + phase;
        vec2 c = vec2(cos(a),sin(a))*(0.26+0.075*k);
        float cycle = fract(age*0.88+k*0.381+phase);
        c.y += 0.055*sin(t+k)-0.095*cycle;
        vec2 r = vec2(0.095,0.102)*(0.54+0.68*cycle)*(1.0-smoothstep(0.82,1.0,cycle))+vec2(0.002);
        gel = mix(gel,dye.rgb*0.50,disc(p,c,r)*0.72);
        gel = mix(gel,mix(dye.rgb,vec3(1.0),0.26),disc(p,c-r*0.10,r*0.74));
        gel = mix(gel,vec3(1.0),disc(p,c-r*0.33,r*0.28)*0.89);
    }
    vec2 gloss = p; gloss.y += 0.32*gloss.x;
    gel = mix(gel,vec3(1.0,0.99,0.93),0.93*disc(gloss,vec2(-0.32,-0.53),vec2(0.148,0.043)));
    gel = mix(gel,vec3(1.0),0.86*disc(gloss,vec2(-0.09,-0.54),vec2(0.045,0.029)));
    vec3 paint = mix(vec3(0.038,0.024,0.047),gel,fill);
    float alpha = mask + shadow*(1.0-mask);
    vec3 rgb = (paint*mask + vec3(0.085,0.054,0.061)*shadow*(1.0-mask))/max(alpha,0.0001);
    float fade = 1.0-smoothstep(0.72,1.0,(age-last_refresh)/lifetime);
    COLOR *= vec4(rgb,alpha*dye.a*fade*0.78);
}
"""

static var _shader: Shader
var radius := 48.0
var duration := 3.0
var slow_fraction := 0.8
var puddle_color := Color("76d64b")
@export_range(0.3, 4.0, 0.05) var outline_width := 1.35
var _age := 0.0
var _last_refresh := 0.0
var _surface: Polygon2D
var _mat: ShaderMaterial
var _tracked: Dictionary = {} # Target id -> WeakRef, never a potentially freed Node.

func configure(world_position: Vector2, radius_arg: float, duration_arg: float, slow_arg: float, color_arg: Color, z_arg: int = 0) -> void:
	global_position = world_position
	radius = maxf(radius_arg*(1.4 if RunSession.family.evo(11) else 1.), 4.0)
	duration = maxf(duration_arg, 0.1)
	slow_fraction = clampf(slow_arg, 0.0, 0.95)
	puddle_color = color_arg
	z_as_relative = false
	z_index = z_arg
	if _mat != null:
		_sync_surface()

func refresh_lifetime() -> void:
	# Reset the lifetime, not the animation clock or the slow applied to enemies.
	_last_refresh = _age
	_mat.set_shader_parameter(&"last_refresh", _last_refresh)

func _ready() -> void:
	add_to_group(ACTIVE_GROUP)
	if _shader == null:
		_shader = Shader.new()
		_shader.code = GEL
	_mat = ShaderMaterial.new()
	_mat.shader = _shader
	# Separate local generator: cosmetic variation must not affect combat RNG.
	var rng := RandomNumberGenerator.new()
	rng.seed = get_instance_id()
	_mat.set_shader_parameter(&"phase", rng.randf_range(0.0, TAU))
	_surface = Polygon2D.new()
	_surface.material = _mat
	add_child(_surface)
	_sync_surface()

func _sync_surface() -> void:
	var e := Vector2(1.26, 0.82) * radius
	_surface.polygon = PackedVector2Array([Vector2(-e.x,-e.y), Vector2(e.x,-e.y), e, Vector2(-e.x,e.y)])
	_mat.set_shader_parameter(&"size_world", radius)
	_mat.set_shader_parameter(&"dye", puddle_color)
	_mat.set_shader_parameter(&"lifetime", duration)
	_mat.set_shader_parameter(&"ink_width", outline_width)

func _physics_process(delta: float) -> void:
	_age += delta
	if _age - _last_refresh >= duration:
		queue_free()
		return
	_mat.set_shader_parameter(&"age", _age)
	var seen := {}
	var covered := {}
	for enemy in get_tree().get_nodes_in_group(&"enemies"):
		if not RobotChaser.targetable(enemy):
			continue
		var center := enemy.get_node_or_null("CollisionShape2D") as Node2D
		if center == null:
			center = enemy as Node2D
		if center == null or center.get_world_2d() != get_world_2d() or global_position.distance_squared_to(center.global_position) > radius * radius:
			continue
		var enemy_id := enemy.get_instance_id()
		covered[enemy_id] = true
		_track_coat(enemy, enemy_id)
		var target := _find_target(enemy)
		if target == null:
			continue
		var id := target.get_instance_id()
		seen[id] = true
		_apply(target, id)
	for id in _tracked.keys():
		if not seen.has(id):
			_release(id)

	for id in _coats.keys():
		if not covered.has(id):
			_release_coat(id)

func _track_coat(enemy: Node, id: int) -> void:
	var known := _coats.get(id) as WeakRef
	if known != null and known.get_ref() != null:
		return
	var host := enemy.get_node_or_null("Visual") as Node2D
	if not (host is Sprite2D or host is AnimatedSprite2D):
		return
	var coat: COAT
	if host.has_meta(COAT.TAG):
		var ref := host.get_meta(COAT.TAG) as WeakRef
		if ref != null:
			coat = ref.get_ref() as COAT
	if coat == null or coat.is_queued_for_deletion():
		coat = COAT.new()
		coat.setup(host, get_instance_id(), puddle_color)
	else:
		coat.add_source(get_instance_id(), puddle_color)
	_coats[id] = weakref(coat)

func _release_coat(id: int) -> void:
	var ref := _coats.get(id) as WeakRef
	_coats.erase(id)
	if ref != null:
		var coat := ref.get_ref() as COAT
		if coat != null and not coat.is_queued_for_deletion():
			coat.remove_source(get_instance_id())

func _speed_property(node: Node) -> StringName:
	for key in SPEED_PROPERTIES:
		if key in node:
			return key
	return &""

func _find_target(node: Node) -> Node:
	if node.is_queued_for_deletion():
		return null
	if _speed_property(node) != &"":
		return node
	for child in node.get_children():
		var found := _find_target(child)
		if found != null:
			return found
	return null

func _apply(target: Node, id: int) -> void:
	var state: Dictionary = target.get_meta(SLOW_META, {})
	if state.is_empty():
		var key := _speed_property(target)
		state = {"property": key, "base": float(target.get(key)), "factors": {}}
	var factors: Dictionary = state["factors"]
	var source := get_instance_id()
	var factor := 1.0 - slow_fraction
	if _tracked.has(id) and factors.get(source, -1.0) == factor:
		return
	_tracked[id] = weakref(target)
	factors[source] = factor
	target.set_meta(SLOW_META, state)
	_write_speed(target, state)

func _release(id: int) -> void:
	var ref := _tracked.get(id) as WeakRef
	_tracked.erase(id)
	if ref == null:
		return
	var target := ref.get_ref() as Node
	if target == null or target.is_queued_for_deletion() or not target.has_meta(SLOW_META):
		return
	var state: Dictionary = target.get_meta(SLOW_META)
	var factors: Dictionary = state["factors"]
	factors.erase(get_instance_id())
	if factors.is_empty():
		target.remove_meta(SLOW_META)
	_write_speed(target, state)

func _write_speed(target: Node, state: Dictionary) -> void:
	var factor := 1.0
	for value in state["factors"].values():
		factor = minf(factor, float(value))
	var key: StringName = state["property"]
	var speed := float(state["base"]) * factor
	if is_equal_approx(float(target.get(key)), speed):
		return
	target.set(key, speed)
	if is_instance_valid(target) and target.has_signal(&"stats_changed"):
		target.emit_signal(&"stats_changed")

func _exit_tree() -> void:
	for id in _coats.keys():
		_release_coat(id)
	for id in _tracked.keys():
		_release(id)
