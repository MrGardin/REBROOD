extends Node2D
class_name GrubletBirthEffect


@export_group("Resources")
@export var egg_texture: Texture2D = preload("res://art/units/zergs/egg.png")
@export var shadow_texture: Texture2D = preload("res://art/game/contact.tres")
@export var hatch_sound: AudioStream = preload("res://audio/unbox.mp3")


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


@export_group("Cracking")
@export var crack_color: Color = Color(1.0, 0.91, 0.77, 1.0)
@export_range(0.1, 1.0, 0.05) var crack_duration: float = 0.38
@export_range(0.1, 2.0, 0.1) var crack_line_screen_width: float = 0.55


@export_group("Shell Pieces")
@export_range(0, 12, 1) var shell_piece_count: int = 8
@export_range(10.0, 160.0, 1.0) var shell_fly_distance: float = 48.0
@export_range(0.2, 1.0, 0.05) var shell_fly_duration: float = 0.58


@export_group("Hatch Particles")
@export_range(0, 100, 1) var hatch_particle_amount: int = 28
@export_range(0.1, 2.0, 0.05) var hatch_particle_lifetime: float = 0.7
@export_range(10.0, 700.0, 10.0) var hatch_particle_speed_min: float = 90.0
@export_range(10.0, 900.0, 10.0) var hatch_particle_speed_max: float = 260.0
@export var hatch_particle_color: Color = Color(1.0, 0.68, 0.82, 1.0)


@export_group("Grublet")
@export var grublet_offset: Vector2 = Vector2.ZERO


@export_group("Audio")
@export_range(-40.0, 12.0, 0.5) var volume_db: float = -18.0
@export_range(0.5, 2.0, 0.01) var pitch_min: float = 0.94
@export_range(0.5, 2.0, 0.01) var pitch_max: float = 1.06
@export var audio_bus: StringName = &"SFX"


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
	_landing_position = egg_offset + _get_random_spawn_offset()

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
	_update_egg_y_sort(_get_projected_ground_position(egg_start_offset))

	return true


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

	_crack_and_hatch()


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
	Foley.cue("mine")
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


func _crack_and_hatch() -> void:
	if not is_instance_valid(_egg_sprite):
		return

	var crack_lines: Array[Line2D] = _create_crack_lines()
	var tween := create_tween()
	tween.set_parallel(true)

	for line: Line2D in crack_lines:
		tween.tween_property(line, "modulate:a", 1.0, crack_duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	tween.tween_property(
		_egg_sprite, "rotation", deg_to_rad(4.0), crack_duration * 0.25
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

	tween.chain().tween_property(
		_egg_sprite, "rotation", deg_to_rad(-5.0), crack_duration * 0.22
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.chain().tween_property(
		_egg_sprite, "rotation", deg_to_rad(2.0), crack_duration * 0.18
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.chain().tween_property(
		_egg_sprite, "rotation", 0.0, crack_duration * 0.18
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

	tween.finished.connect(_finish_cracking)

func _finish_cracking() -> void:
	if not is_instance_valid(self) or not is_instance_valid(_egg_sprite):
		return

	_hatch_now()
	if cleanup_delay > 0.0:
		await _egg_delay(cleanup_delay).timeout
	if is_instance_valid(self):
		queue_free()


func _create_crack_lines() -> Array[Line2D]:
	var result: Array[Line2D] = []
	if not is_instance_valid(_egg_sprite):
		return result

	var texture_size: Vector2 = egg_texture.get_size()
	_add_crack_line(result, texture_size, PackedVector2Array([
		Vector2(0.49, 0.10), Vector2(0.54, 0.20), Vector2(0.48, 0.29),
		Vector2(0.55, 0.39), Vector2(0.47, 0.49), Vector2(0.54, 0.59),
		Vector2(0.46, 0.69), Vector2(0.52, 0.80), Vector2(0.49, 0.90)
	]))
	_add_crack_line(result, texture_size, PackedVector2Array([
		Vector2(0.54, 0.20), Vector2(0.66, 0.17), Vector2(0.72, 0.23), Vector2(0.80, 0.21)
	]))
	_add_crack_line(result, texture_size, PackedVector2Array([
		Vector2(0.48, 0.29), Vector2(0.37, 0.24), Vector2(0.30, 0.29), Vector2(0.20, 0.27)
	]))
	_add_crack_line(result, texture_size, PackedVector2Array([
		Vector2(0.55, 0.39), Vector2(0.67, 0.35), Vector2(0.75, 0.40), Vector2(0.83, 0.38)
	]))
	_add_crack_line(result, texture_size, PackedVector2Array([
		Vector2(0.47, 0.49), Vector2(0.35, 0.45), Vector2(0.27, 0.51), Vector2(0.18, 0.49)
	]))
	_add_crack_line(result, texture_size, PackedVector2Array([
		Vector2(0.54, 0.59), Vector2(0.66, 0.55), Vector2(0.73, 0.61), Vector2(0.82, 0.59)
	]))
	_add_crack_line(result, texture_size, PackedVector2Array([
		Vector2(0.46, 0.69), Vector2(0.35, 0.65), Vector2(0.27, 0.71), Vector2(0.19, 0.69)
	]))
	_add_crack_line(result, texture_size, PackedVector2Array([
		Vector2(0.52, 0.80), Vector2(0.64, 0.76), Vector2(0.72, 0.82), Vector2(0.81, 0.80)
	]))
	_add_crack_line(result, texture_size, PackedVector2Array([
		Vector2(0.37, 0.24), Vector2(0.39, 0.34), Vector2(0.33, 0.42)
	]))
	_add_crack_line(result, texture_size, PackedVector2Array([
		Vector2(0.67, 0.35), Vector2(0.64, 0.45), Vector2(0.70, 0.52)
	]))
	_add_crack_line(result, texture_size, PackedVector2Array([
		Vector2(0.35, 0.65), Vector2(0.39, 0.76), Vector2(0.34, 0.85)
	]))
	_add_crack_line(result, texture_size, PackedVector2Array([
		Vector2(0.64, 0.76), Vector2(0.61, 0.87)
	]))
	return result


func _make_crack_mask_material(texture_size: Vector2) -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = """
shader_type canvas_item;
uniform sampler2D egg_mask;
uniform vec2 egg_texture_size;
varying vec2 egg_local_position;

void vertex() {
    egg_local_position = VERTEX;
}

void fragment() {
    vec2 uv = clamp(egg_local_position / egg_texture_size + vec2(0.5), vec2(0.0), vec2(1.0));
    float egg_alpha = texture(egg_mask, uv).a;
    if (egg_alpha < 0.45) {
        discard;
    }
}
"""
	var material := ShaderMaterial.new()
	material.shader = shader
	material.set_shader_parameter("egg_mask", egg_texture)
	material.set_shader_parameter("egg_texture_size", texture_size)
	return material


func _add_crack_line(
	result: Array[Line2D],
	texture_size: Vector2,
	points: PackedVector2Array
) -> void:
	if not is_instance_valid(_egg_sprite):
		return

	var line := Line2D.new()
	line.name = "EggCrack"
	line.points = points
	line.width = maxf(
		0.1,
		crack_line_screen_width / maxf(_egg_render_scale.x, 0.001)
	)
	line.default_color = crack_color
	line.antialiased = true
	line.begin_cap_mode = Line2D.LINE_CAP_ROUND
	line.end_cap_mode = Line2D.LINE_CAP_ROUND
	line.modulate.a = 0.0
	line.z_index = 1
	line.material = _make_crack_mask_material(texture_size)
	_egg_sprite.add_child(line)
	result.append(line)


func _hatch_now() -> void:
	if not is_instance_valid(_egg_sprite):
		return

	var hatch_position: Vector2 = _egg_sprite.global_position
	_play_hatch_sound(hatch_position)
	_spawn_hatch_particles(hatch_position)
	_spawn_hatch_flash()
	_spawn_shell_pieces()
	_egg_sprite.visible = false
	if is_instance_valid(_shadow_sprite):
		_shadow_sprite.visible = false
	_spawn_grublet_at(hatch_position)


func _spawn_grublet_at(hatch_position: Vector2) -> void:
	if _grublet_scene == null:
		push_error("GrubletBirthEffect: не назначена сцена Grublet.")
		return
	var world: Node = get_tree().current_scene
	if world == null:
		push_error("GrubletBirthEffect: не найдена текущая сцена.")
		return

	var instance: Node = _grublet_scene.instantiate()
	var grublet := instance as Node2D
	if grublet == null:
		instance.free()
		push_error("GrubletBirthEffect: корень Grublet.tscn должен наследоваться от Node2D.")
		return

	if short_lived: grublet.get_node("SwarmRuntimeStats").lifetime = 1.5
	world.add_child(grublet)
	# Сцена сохраняет собственный scale/visible; назначается только позиция.
	grublet.global_position = hatch_position + grublet_offset


func _spawn_shell_pieces() -> void:
	if shell_piece_count <= 0 or egg_texture == null:
		return

	var texture_size: Vector2 = egg_texture.get_size()
	if texture_size.x < 2.0 or texture_size.y < 2.0:
		return

	# 8 крупных фрагментов, 4 колонки × 2 ряда.
	var columns: int = 4
	var rows: int = 2
	var piece_count: int = mini(shell_piece_count, columns * rows)
	var cell_width: float = texture_size.x / float(columns)
	var cell_height: float = texture_size.y / float(rows)

	for i: int in range(piece_count):
		var column: int = i % columns
		var row: int = i / columns
		var region_position := Vector2(float(column) * cell_width, float(row) * cell_height)
		var region_size := Vector2(
			cell_width if column < columns - 1 else texture_size.x - region_position.x,
			cell_height if row < rows - 1 else texture_size.y - region_position.y
		)

		var shard := Sprite2D.new()
		shard.name = "EggShellPiece"
		shard.texture = egg_texture
		shard.region_enabled = true
		shard.region_filter_clip_enabled = true
		shard.region_rect = Rect2(region_position, region_size)
		shard.centered = true
		shard.scale = _egg_render_scale
		shard.z_index = 3310
		var piece_center: Vector2 = region_position + region_size * 0.5
		var piece_offset: Vector2 = piece_center - texture_size * 0.5
		var start_position: Vector2 = _landing_position + piece_offset * _egg_render_scale
		shard.position = start_position
		add_child(shard)

		var direction := Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 0.3)).normalized()
		if direction.length_squared() < 0.01:
			direction = Vector2.UP
		var target_position: Vector2 = start_position + direction * shell_fly_distance
		var duration: float = randf_range(shell_fly_duration * 0.8, shell_fly_duration * 1.15)
		var arc_height: float = randf_range(10.0, 24.0)

		var shard_tween := create_tween()
		shard_tween.set_parallel(true)
		shard_tween.tween_method(
			_animate_shell_piece.bind(shard, start_position, target_position, arc_height),
			0.0, 1.0, duration
		).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		shard_tween.tween_property(shard, "rotation", randf_range(-2.8, 2.8), duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		shard_tween.tween_property(shard, "modulate:a", 0.0, duration * 0.42).set_delay(duration * 0.58)
		shard_tween.chain().tween_callback(shard.queue_free)


func _animate_shell_piece(
	progress: float,
	shard: Sprite2D,
	start_position: Vector2,
	target_position: Vector2,
	arc_height: float
) -> void:
	if not is_instance_valid(shard):
		return
	var position: Vector2 = start_position.lerp(target_position, progress)
	position.y -= sin(progress * PI) * arc_height
	shard.position = position


func _spawn_hatch_particles(world_position: Vector2) -> void:
	if hatch_particle_amount <= 0:
		return
	_spawn_particle_burst(
		world_position,
		hatch_particle_color,
		hatch_particle_amount,
		Vector3(0.0, -1.0, 0.0),
		180.0,
		hatch_particle_speed_min,
		hatch_particle_speed_max,
		hatch_particle_lifetime,
		Vector2(0.25, 0.75),
		Vector3(0.0, 360.0, 0.0)
	)


func _spawn_particle_burst(
	world_position: Vector2,
	particle_tint: Color,
	amount: int,
	direction: Vector3,
	spread_degrees: float,
	speed_min: float,
	speed_max: float,
	lifetime: float,
	particle_scale: Vector2,
	gravity: Vector3
) -> void:
	var world: Node = get_tree().current_scene
	if world == null:
		return

	var particles := GPUParticles2D.new()
	particles.name = "GrubletHatchParticles"
	particles.one_shot = true
	particles.explosiveness = 1.0
	particles.amount = amount
	particles.lifetime = lifetime
	particles.local_coords = false
	particles.emitting = false
	particles.texture = _make_soft_particle_texture()

	var process_material := ParticleProcessMaterial.new()
	process_material.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_POINT
	process_material.direction = direction.normalized()
	process_material.spread = spread_degrees
	process_material.initial_velocity_min = speed_min
	process_material.initial_velocity_max = speed_max
	process_material.gravity = gravity
	process_material.scale_min = particle_scale.x
	process_material.scale_max = particle_scale.y
	process_material.color = particle_tint

	var gradient := Gradient.new()
	gradient.set_color(0, particle_tint)
	gradient.set_color(1, Color(particle_tint.r, particle_tint.g, particle_tint.b, 0.0))
	var color_ramp := GradientTexture1D.new()
	color_ramp.gradient = gradient
	process_material.color_ramp = color_ramp

	particles.process_material = process_material
	particles.z_index = 3312
	world.add_child(particles)
	particles.global_position = world_position
	particles.finished.connect(particles.queue_free)
	particles.restart()


func _make_soft_particle_texture() -> ImageTexture:
	const TEXTURE_SIZE: int = 16
	var image := Image.create(TEXTURE_SIZE, TEXTURE_SIZE, false, Image.FORMAT_RGBA8)
	var center := Vector2((TEXTURE_SIZE - 1.0) * 0.5, (TEXTURE_SIZE - 1.0) * 0.5)
	var radius: float = float(TEXTURE_SIZE) * 0.5
	for y: int in range(TEXTURE_SIZE):
		for x: int in range(TEXTURE_SIZE):
			var distance: float = Vector2(x, y).distance_to(center)
			var edge: float = clampf(1.0 - distance / radius, 0.0, 1.0)
			image.set_pixel(x, y, Color(1.0, 1.0, 1.0, edge * edge))
	return ImageTexture.create_from_image(image)


func _spawn_hatch_flash() -> void:
	var flash := Sprite2D.new()
	flash.name = "HatchFlash"
	flash.texture = _make_soft_particle_texture()
	flash.centered = true
	flash.position = _landing_position
	flash.scale = Vector2.ONE * 0.1
	flash.modulate = Color(1.0, 0.9, 0.95, 0.8)
	flash.z_index = 3311
	add_child(flash)

	var flash_size: float = maxf(egg_display_size_px.x, egg_display_size_px.y)
	var target_scale := Vector2.ONE * (flash_size / 16.0)
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(flash, "scale", target_scale, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(flash, "modulate:a", 0.0, 0.26).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.chain().tween_callback(flash.queue_free)


func _play_hatch_sound(world_position: Vector2) -> void:
	if hatch_sound == null:
		return
	var world: Node = get_tree().current_scene
	if world == null:
		return

	var player := AudioStreamPlayer2D.new()
	player.name = "GrubletHatchSound"
	player.stream = hatch_sound
	player.volume_db = volume_db
	player.pitch_scale = randf_range(minf(pitch_min, pitch_max), maxf(pitch_min, pitch_max))
	player.max_distance = 2000.0
	if AudioServer.get_bus_index(audio_bus) >= 0:
		player.bus = audio_bus
	else:
		player.bus = &"Master"
	world.add_child(player)
	player.global_position = world_position
	player.finished.connect(player.queue_free)
	player.play()
