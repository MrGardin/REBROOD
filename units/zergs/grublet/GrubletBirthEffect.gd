extends Node2D
class_name GrubletBirthEffect


@export_group("Resources")
@export var egg_texture: Texture2D = preload("res://art/units/zergs/egg.png")
@export var shadow_texture: Texture2D = preload("res://art/game/contact.tres")



@export_group("Timing")
@export_range(0.0, 2.0, 0.05) var incubation_time: float = 1.5
@export_range(0.1, 1.5, 0.05) var egg_flight_duration: float = 0.62
@export_range(0.0, 240.0, 1.0) var egg_flight_arc: float = 112.0
@export_range(0.1, 2.0, 0.05) var cleanup_delay: float = 0.8


@export_group("Egg")
@export var egg_display_size_px: Vector2 = Vector2(90.0, 120.0)
@export var egg_offset: Vector2 = Vector2(0.0, -12.0)
@export var egg_start_offset: Vector2 = Vector2(0.0, 22.0)
@export_range(0.0, 300.0, 1.0) var egg_spawn_radius_min_px: float = 58.0
@export_range(0.0, 500.0, 1.0) var egg_spawn_radius_max_px: float = 96.0


@export_group("Landing")
@export_range(1.0, 1.8, 0.01) var landing_squash_x: float = 1.32
@export_range(0.4, 1.0, 0.01) var landing_squash_y: float = 0.66
@export_range(0.5, 1.4, 0.01) var landing_rebound_x: float = 0.88
@export_range(0.8, 1.6, 0.01) var landing_rebound_y: float = 1.14
@export_range(0.03, 0.3, 0.01) var landing_impact_time: float = 0.075
@export_range(0.05, 0.5, 0.01) var landing_rebound_time: float = 0.14


@export_group("Shadow")
@export var shadow_color: Color = Color(0.0, 0.0, 0.0, 1.00)
@export var shadow_display_size_px: Vector2 = Vector2(80.0, 32.0)
@export_range(0.0, 1.0, 0.05) var shadow_max_alpha: float = 0.48
@export_range(0.0, 1.0, 0.05) var shadow_air_alpha: float = 0.22
@export_range(0.1, 1.0, 0.05) var shadow_air_scale: float = 0.72
@export var shadow_ground_offset: Vector2 = Vector2(0.0, 0.0)


@export_group("Y Sorting")
@export var y_sort_multiplier: float = 1.0
@export var egg_z_offset: int = 0
@export var shadow_z_offset: int = -1
@export_range(0.0, 20.0, 0.5) var y_sort_threshold: float = 1.0


@export_group("Incubation Movement")
@export_range(0.0, 10.0, 0.1) var idle_rotation_degrees: float = 1.2
@export_range(0.0, 8.0, 0.1) var idle_position_shake: float = 1.5
@export_range(0.1, 2.0, 0.05) var idle_jerk_interval_min: float = 0.25
@export_range(0.1, 3.0, 0.05) var idle_jerk_interval_max: float = 0.75


@export_group("Membrane")
@export_range(0.2,1.0,0.01) var swell_duration := .44
var ripple := -1.0
var foot := Vector2.ZERO

@export_group("Grublet")
@export var grublet_offset: Vector2 = Vector2.ZERO


var guardian:=false
var short_lived := false
var _grublet_scene: PackedScene
var _egg_sprite: Sprite2D
var _shadow_sprite: Sprite2D
var _egg_render_scale: Vector2 = Vector2.ONE
var _shadow_base_scale: Vector2 = Vector2.ONE
var _landing_position: Vector2 = Vector2.ZERO
var _idle_active: bool = false
var _idle_tween: Tween
var _last_egg_sort_y: float = -100000.0
var _last_shadow_sort_y: float = -100000.0
var _has_started: bool = false


func setup(grublet_scene: PackedScene) -> void:
	_grublet_scene = grublet_scene


func play() -> void:
	if _has_started:
		return

	_has_started = true

	var g:=RunSession.family
	var d:=g.wardrobe
	if d.get("egg",0):
		egg_texture=preload("res://family/Regalia.gd").shell(d)
	elif g.has("barren"): egg_texture=ModifierTile.ICONS.barren
	elif g.evo(5): egg_texture=preload("res://art/morph/egg_4.png")
	if g.has("clock"): incubation_time*=.7
	# The alternate shells are tightly cropped. Leave room for the queen and her brood.
	if egg_texture is AtlasTexture or egg_texture.resource_path.begins_with("res://art/morph/"):
		egg_display_size_px *= .53
		shadow_display_size_px *= .64
	if g.link(0):
		egg_display_size_px*=1.48
		shadow_display_size_px*=1.32
	if not _create_egg():
		queue_free()
		return

	_fly_egg_to_resting_position()


func _create_egg() -> bool:
	if egg_texture == null:
		push_error("GrubletBirthEffect: не назначена текстура яйца.")
		return false

	var texture_size: Vector2 = egg_texture.get_size()
	if texture_size.x <= 0.0 or texture_size.y <= 0.0:
		push_error("GrubletBirthEffect: у текстуры яйца некорректный размер.")
		return false

	var fit_scale: float = minf(
		egg_display_size_px.x / texture_size.x,
		egg_display_size_px.y / texture_size.y
	)
	_egg_render_scale = Vector2.ONE * fit_scale
	_landing_position = _choose_landing(egg_offset + _get_random_spawn_offset())

	_create_shadow()

	_egg_sprite = Sprite2D.new()
	_egg_sprite.name = "TemporaryEgg"
	_egg_sprite.texture = egg_texture
	_egg_sprite.material = ElementInventory.active_skin(ElementInventory.get_equipped_elements())
	_egg_sprite.centered = true
	_egg_sprite.position = egg_start_offset
	_egg_sprite.scale = _egg_render_scale
	_egg_sprite.modulate = Color.WHITE
	_egg_sprite.z_index = 0
	_egg_sprite.z_as_relative = false
	add_child(_egg_sprite)
	var g:=RunSession.family
	if g.link(6) or g.link(0) or g.wardrobe.get("trail")==1:
		var badge:=RoyalArt.piece(_egg_sprite,32 if g.link(6) else (67 if g.link(0) else 30),Vector2.ZERO,texture_size.x*(.55 if g.link(6) else 1.18))
		badge.modulate.a=.89 if g.link(6) else .42
	_update_egg_y_sort(_get_projected_ground_position(egg_start_offset))

	return true


func _choose_landing(initial: Vector2) -> Vector2:
	var quest:=get_tree().get_first_node_in_group("wave_quest")
	if not quest or not is_instance_valid(quest.play): return initial
	var play=quest.play
	var desired:=to_global(initial)
	var rect: Rect2=play.bounds.grow(87.)
	if rect.has_point(desired) and play.free_landing(desired): return initial
	# A deterministic spiral also handles the queen standing in the pond.
	for i in 96:
		var candidate:=desired+Vector2.from_angle(i*2.399963)*43.*sqrt(i+1.)
		if rect.has_point(candidate) and play.free_landing(candidate):
			return to_local(candidate)
	return to_local(rect.get_center())

func _get_random_spawn_offset() -> Vector2:
	var min_radius: float = minf(
		egg_spawn_radius_min_px,
		egg_spawn_radius_max_px
	)
	var max_radius: float = maxf(
		egg_spawn_radius_min_px,
		egg_spawn_radius_max_px
	)
	# Равномерное распределение по площади кольца вокруг королевы.
	var radius: float = sqrt(lerpf(min_radius * min_radius, max_radius * max_radius, randf()))
	var angle: float = randf_range(0.0, TAU)
	return Vector2(cos(angle), sin(angle)) * radius


func _create_shadow() -> void:
	_shadow_sprite = Sprite2D.new()
	_shadow_sprite.name = "EggGroundShadow"
	_shadow_sprite.texture = shadow_texture if shadow_texture != null else _make_shadow_texture()
	_shadow_sprite.centered = true
	_shadow_sprite.z_index = -1
	_shadow_sprite.z_as_relative = false
	_shadow_sprite.modulate = shadow_color

	var texture_size: Vector2 = _shadow_sprite.texture.get_size()
	_shadow_base_scale = Vector2(
		shadow_display_size_px.x / maxf(texture_size.x, 1.0),
		shadow_display_size_px.y / maxf(texture_size.y, 1.0)
	)
	_shadow_sprite.scale = _shadow_base_scale
	_shadow_sprite.position = _get_shadow_position(_landing_position)
	add_child(_shadow_sprite)
	_update_shadow_y_sort()


func _make_shadow_texture() -> ImageTexture:
	# Fallback, если shadow.png не назначена: мягкий процедурный эллипс.
	const WIDTH: int = 96
	const HEIGHT: int = 32
	var image := Image.create(WIDTH, HEIGHT, false, Image.FORMAT_RGBA8)
	var center := Vector2((WIDTH - 1.0) * 0.5, (HEIGHT - 1.0) * 0.5)
	var radius_x: float = WIDTH * 0.48
	var radius_y: float = HEIGHT * 0.46

	for y: int in range(HEIGHT):
		for x: int in range(WIDTH):
			var dx: float = (float(x) - center.x) / radius_x
			var dy: float = (float(y) - center.y) / radius_y
			var distance: float = sqrt(dx * dx + dy * dy)
			var alpha: float = pow(clampf(1.0 - distance, 0.0, 1.0), 2.0)
			image.set_pixel(x, y, Color(1.0, 1.0, 1.0, alpha))

	return ImageTexture.create_from_image(image)


func _get_shadow_position(ground_position: Vector2) -> Vector2:
	var texture_size: Vector2 = egg_texture.get_size()
	var egg_height: float = texture_size.y * _egg_render_scale.y
	return ground_position + Vector2(0.0, egg_height * 0.38) + shadow_ground_offset


func _get_projected_ground_position(egg_ground_center: Vector2) -> Vector2:
	# Сортировка и тень используют положение на земле, без вертикальной дуги.
	var texture_size: Vector2 = egg_texture.get_size()
	var foot_offset: float = texture_size.y * _egg_render_scale.y * 0.38
	return egg_ground_center + Vector2(0.0, foot_offset)


# Wave cleanup can remove an egg mid-incubation. Keep every pending
# timeout under that egg so its callbacks die with it.
func _egg_delay(seconds: float) -> Timer:
	var timer := Timer.new()
	timer.one_shot = true
	add_child(timer)
	timer.timeout.connect(timer.queue_free)
	timer.start(seconds)
	return timer


func _run_birth_sequence() -> void:

	if not is_instance_valid(self) or not is_instance_valid(_egg_sprite):
		return

	_idle_active = true
	_run_idle_motion()

	if incubation_time > 0.0:
		await _egg_delay(incubation_time).timeout

	if not is_instance_valid(self) or not is_instance_valid(_egg_sprite):
		return

	_idle_active = false
	_stop_idle_motion()
	_egg_sprite.position = _landing_position
	_egg_sprite.rotation = 0.0
	_update_egg_y_sort(_get_projected_ground_position(_landing_position))

	_release()


func _fly_egg_to_resting_position() -> void:
	if not is_instance_valid(_egg_sprite):
		return

	var flight_time: float = maxf(egg_flight_duration, 0.01)
	var tween := create_tween()
	tween.set_parallel(true)

	# Параболическая траектория: непрерывная дуга от Queen к точке приземления.
	tween.tween_method(
		_set_egg_flight_position.bind(egg_start_offset, _landing_position),
		0.0,
		1.0,
		flight_time
	).set_trans(Tween.TRANS_LINEAR)

	# Яйцо чуть вытягивается по направлению полёта.
	tween.tween_property(
		_egg_sprite,
		"scale",
		_egg_render_scale * Vector2(0.92, 1.10),
		flight_time * 0.72
	).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	tween.tween_property(
		_egg_sprite,
		"rotation",
		deg_to_rad(9.0),
		flight_time * 0.72
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

	# Резкий контакт с землёй: сильное сжатие, затем два затухающих отскока.
	tween.chain().tween_callback(_play_landing_sound_effect)

	tween.chain().tween_property(
		_egg_sprite,
		"scale",
		_egg_render_scale * Vector2(landing_squash_x, landing_squash_y),
		landing_impact_time
	).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)

	tween.parallel().tween_property(
		_egg_sprite,
		"rotation",
		0.0,
		landing_impact_time
	).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	tween.chain().tween_property(
		_egg_sprite,
		"scale",
		_egg_render_scale * Vector2(landing_rebound_x, landing_rebound_y),
		landing_rebound_time
	).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	tween.chain().tween_property(
		_egg_sprite,
		"scale",
		_egg_render_scale * Vector2(1.08, 0.94),
		landing_rebound_time * 0.72
	).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)

	tween.chain().tween_property(
		_egg_sprite,
		"scale",
		_egg_render_scale,
		landing_rebound_time * 0.8
	).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	tween.chain().tween_property(
		_egg_sprite,
		"rotation",
		0.0,
		0.06
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

	tween.finished.connect(_land)

func _land() -> void:
	if is_instance_valid(_egg_sprite):
		_egg_sprite.position = _landing_position
		_egg_sprite.scale = _egg_render_scale
		_egg_sprite.rotation = 0.0
		_update_egg_y_sort(_get_projected_ground_position(_landing_position))

	if is_instance_valid(_shadow_sprite):
		_shadow_sprite.position = _get_shadow_position(_landing_position)
		_shadow_sprite.scale = _shadow_base_scale
		_shadow_sprite.modulate = Color(
			shadow_color.r,
			shadow_color.g,
			shadow_color.b,
			shadow_max_alpha
		)
		_update_shadow_y_sort()
	_run_birth_sequence()


func _set_egg_flight_position(
	progress: float,
	start_position: Vector2,
	target_position: Vector2
) -> void:
	if not is_instance_valid(_egg_sprite):
		return

	var ground_position: Vector2 = start_position.lerp(target_position, progress)
	var arc_height: float = sin(progress * PI) * egg_flight_arc
	_egg_sprite.position = ground_position - Vector2(0.0, arc_height)

	# Тень перемещается только по плоскости земли и никогда не подпрыгивает.
	_update_shadow_for_flight(ground_position, arc_height)
	_update_egg_y_sort(_get_projected_ground_position(ground_position))


func _update_shadow_for_flight(ground_position: Vector2, arc_height: float) -> void:
	if not is_instance_valid(_shadow_sprite):
		return

	_shadow_sprite.position = _get_shadow_position(ground_position)

	var height_ratio: float = 0.0
	if egg_flight_arc > 0.0:
		height_ratio = clampf(arc_height / egg_flight_arc, 0.0, 1.0)

	var alpha: float = lerpf(shadow_max_alpha, shadow_air_alpha, height_ratio)
	_shadow_sprite.modulate = Color(
		shadow_color.r,
		shadow_color.g,
		shadow_color.b,
		alpha
	)
	_shadow_sprite.scale = _shadow_base_scale * lerpf(1.0, shadow_air_scale, height_ratio)
	_update_shadow_y_sort()


func _update_egg_y_sort(projected_ground_position: Vector2) -> void:
	if not is_instance_valid(_egg_sprite):
		return

	var sort_world_position: Vector2 = to_global(projected_ground_position)
	var sort_y: float = sort_world_position.y
	if absf(sort_y - _last_egg_sort_y) < y_sort_threshold:
		return

	_last_egg_sort_y = sort_y
	_egg_sprite.z_index = clampi(
		int(sort_y * y_sort_multiplier) + egg_z_offset,
		-3000,
		3000
	)


func _update_shadow_y_sort() -> void:
	if not is_instance_valid(_shadow_sprite):
		return

	var sort_y: float = _shadow_sprite.global_position.y
	if absf(sort_y - _last_shadow_sort_y) < y_sort_threshold:
		return

	_last_shadow_sort_y = sort_y
	_shadow_sprite.z_index = clampi(
		-3200 + shadow_z_offset,
		-3400,
		-3100
	)


func _play_landing_sound_effect() -> void:
	Foley.cue("land")
	if is_instance_valid(_shadow_sprite):
		_shadow_sprite.modulate.a = shadow_max_alpha


func _run_idle_motion() -> void:
	while _idle_active and is_instance_valid(_egg_sprite):
		var wait_min: float = minf(
			idle_jerk_interval_min,
			idle_jerk_interval_max
		)
		var wait_max: float = maxf(
			idle_jerk_interval_min,
			idle_jerk_interval_max
		)

		await _egg_delay(randf_range(wait_min, wait_max)).timeout
		if not _idle_active or not is_instance_valid(_egg_sprite):
			return

		var rest_position: Vector2 = _landing_position
		var jerk_position: Vector2 = rest_position + Vector2(
			randf_range(-idle_position_shake, idle_position_shake),
			randf_range(-idle_position_shake, idle_position_shake)
		)
		var jerk_rotation: float = deg_to_rad(
			randf_range(-idle_rotation_degrees, idle_rotation_degrees)
		)

		_idle_tween = create_tween()
		_idle_tween.set_parallel(true)
		_idle_tween.tween_property(
			_egg_sprite, "position", jerk_position, 0.045
		).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_idle_tween.tween_property(
			_egg_sprite, "rotation", jerk_rotation, 0.045
		).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

		_idle_tween.chain().tween_property(
			_egg_sprite, "position", rest_position, 0.10
		).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
		_idle_tween.parallel().tween_property(
			_egg_sprite, "rotation", 0.0, 0.10
		).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
		_idle_tween.finished.connect(_run_idle_motion,CONNECT_ONE_SHOT)
		return


func _stop_idle_motion() -> void:
	if _idle_tween != null and _idle_tween.is_valid():
		_idle_tween.kill()
	_idle_tween = null


# Hold the foot of the membrane still while the hatchling pushes upward.
func _release() -> void:
	foot = _get_projected_ground_position(_landing_position)
	z_index = _egg_sprite.z_index+1
	var tw := create_tween()
	tw.tween_method(_swell,0.0,1.0,swell_duration)
	tw.tween_callback(_emerge)
	tw.tween_method(_pool,0.0,1.0,maxf(.52,cleanup_delay))
	tw.tween_callback(queue_free)

func _swell(t: float) -> void:
	var squeeze := sin(PI*smoothstep(0,.55,t))
	var rise := smoothstep(.44,1,t)
	var shape := Vector2(1+.22*squeeze-.15*rise,1-.27*squeeze+.23*rise)
	_egg_sprite.scale = _egg_render_scale*shape
	_egg_sprite.position = foot+(_landing_position-foot)*shape
	_egg_sprite.rotation = .063*sin(TAU*t*2)*sin(t*PI)
	_egg_sprite.self_modulate = Color.WHITE.lerp(Color(1.55,1.22,1.33,.83),rise)
	_shadow_sprite.scale = _shadow_base_scale*Vector2(shape.x,1)
	queue_redraw()

func _emerge() -> void:
	Foley.cue("hatch")
	_spawn_grublet_at(to_global(_landing_position))

func _pool(t: float) -> void:
	ripple = t
	var u := smoothstep(0,.31,t)
	var shape := Vector2(.85+.56*u,1.23-1.15*u)
	_egg_sprite.scale = _egg_render_scale*shape
	_egg_sprite.position = foot+(_landing_position-foot)*shape
	_egg_sprite.self_modulate.a = .83*(1-smoothstep(.02,.39,t))
	_shadow_sprite.modulate.a = shadow_max_alpha*(1-smoothstep(0,.35,t))
	queue_redraw()

func _draw() -> void:
	if ripple<0: return
	var t := ripple
	draw_set_transform(foot,0,Vector2(1,.34))
	var radius := 22+49*(1-pow(1-t,3))
	draw_arc(Vector2.ZERO,radius,0,TAU,48,Color(1,.60,.8,.82*(1-t)),5*(1-t)+.2,true)
	draw_circle(Vector2.ZERO,radius*.76,Color(.97,.4,.72,.26*(1-t)),true,-1,true)
	draw_set_transform(Vector2.ZERO)
	# Soft drops follow ballistic arcs and rejoin the pool.
	for i in 7:
		var u := clampf(t*(1.1+.11*(i%4)),0,1)
		if u>=1: continue
		var x := (i-3)*20.0
		var pos := foot+Vector2(x*(.34+.76*u),-4*u*(1-u)*(42+19*(i%3))-13*(1-u))
		var r := (4+i%3)*sqrt(1-u)
		draw_circle(pos,r+1,Color("923f69"),true,-1,true)
		draw_circle(pos,r,Color("ff9cbd"),true,-1,true)
		draw_circle(pos-Vector2.ONE*r*.3,r*.4,Color("fff2d4"),true,-1,true)


func _spawn_grublet_at(hatch_position: Vector2) -> void:
	if _grublet_scene == null:
		push_error("GrubletBirthEffect: не назначена сцена Grublet.")
		return
	var world: Node = get_tree().current_scene
	if world == null:
		push_error("GrubletBirthEffect: не найдена текущая сцена.")
		return

	var g:=RunSession.family
	var d:=g.wardrobe
	var art:=-99
	if d.get("body")==1: art=29
	elif d.get("head")==1: art=-1
	elif d.get("neck")==2 or d.get("egg")==1: art=102
	elif d.get("trail")==1: art=30
	elif g.link(16): art=51
	if art!=-99: g.spray(art,hatch_position,4,28,54)
	if g.merge_child(world,hatch_position): return
	var instance: Node = _grublet_scene.instantiate()
	var grublet := instance as Node2D
	if grublet == null:
		instance.free()
		push_error("GrubletBirthEffect: корень Grublet.tscn должен наследоваться от Node2D.")
		return

	if short_lived: grublet.get_node("SwarmRuntimeStats").lifetime = 1.5
	world.add_child(grublet)
	grublet.global_position = hatch_position + grublet_offset
	if g.has("only"):
		grublet.get_node("SwarmRuntimeStats").lifetime=999.
		grublet.get_node("Visual").actor.ornaments.grow(int(g.charge))
	if guardian:
		grublet.get_node("Visual").actor.ornaments.protect()
		grublet.get_node("Visual").actor.ornaments.guard.modulate=Color("bfffff")
		grublet.get_node("SwarmRuntimeStats").lifetime+=1.8
	# Animate the sprite offset only. Movement, targeting and life timers start at birth.
	var skin := grublet.get_node_or_null("Visual") as Sprite2D
	if skin:
		var offset := skin.offset
		var bounce := skin.create_tween()
		bounce.tween_method(func(u: float):
			skin.offset = offset+Vector2.UP*(680*u*(1-u)-72*(1-u))
			skin.modulate.a = smoothstep(0,.22,u)
		,0.0,1.0,.34)
		bounce.tween_property(skin,"offset:y",offset.y-23,.072).set_trans(Tween.TRANS_SINE)
		bounce.tween_property(skin,"offset",offset,.092).set_trans(Tween.TRANS_SINE)
