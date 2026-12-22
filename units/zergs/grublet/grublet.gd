extends CharacterBody2D

const DAMAGE_FONT = preload("res://luckiestguyrus_bel_ukr_msdf.otf")
const JUMP_SOUND = preload("res://audio/units/zerg/jump.wav")
const JUMP_SOUND_VOLUME_DB := -15.0
const MAX_SIMULTANEOUS_JUMP_SOUNDS := 3
const JUMP_SOUND_ACTIVE_META := &"_grublet_jump_sounds_active"


@export var target_group: StringName = &"enemies"
@export_range(0.05, 2.0, 0.05) var target_search_interval: float = 0.2
@export var damage_number_offset := Vector2(0, -60)
@export var damage_number_duration: float = 0.8
@export var damage_number_font_size: int = 28
@export var damage_number_outline_size: int = 21
@export_range(16.0, 160.0, 1.0) var launch_range: float = 60.0
@export_range(0.12, 0.6, 0.01) var flight_time: float = 0.32
@export_range(0.0, 60.0, 1.0) var jump_height: float = 23.0
@export_range(0.0, 80.0, 1.0) var overshoot: float = 32.0

@onready var stats := $SwarmRuntimeStats as SwarmRuntimeStats
@onready var visual := get_node_or_null("Visual") as Sprite2D
@onready var shadow := get_node_or_null("Shadow") as Sprite2D

var _robot: RobotChaser
var _body_shape: CollisionShape2D
var _bite := CircleShape2D.new()
var _search_left := 0.0
var _cooldown := 0.0
var _visual_base := Vector2.ZERO
var _scale_base := Vector2.ONE
var _tilt_base := 0.0
var _element_effects: Array[ElementEffect] = []
var _jump_audio: AudioStreamPlayer2D
var _jump_sound_slot_taken := false

var _base_material: Material
var _used_parent_material := false
var _element_skin_active := false

const DEFAULT_ATTACK := preload("JumpAttack.gd")
const Styles = preload("res://mutations/Styles.gd")
const Brood = preload("res://mutations/Brood.gd")
var brood
var _behavior: SwarmBehavior
var _normal_texture: Texture2D
var _pulse_enabled := false

func emits_trail() -> bool:
	return brood != null and brood.dash_time > 0

func emit_trail(start: Vector2, end: Vector2, first: bool, last: bool) -> void:
	for effect in _element_effects:
		effect.on_dash_segment(self, start, end, first, last)

func _set_form(form: ElementData) -> void:
	if _behavior != null and _behavior.data == form:
		return
	if _behavior != null:
		_behavior.leave(self)
	_behavior = form.behavior_script.new() as SwarmBehavior if form != null else DEFAULT_ATTACK.new()
	_behavior.data = form
	_search_left = 0.0
	velocity = Vector2.ZERO
	if visual != null:
		visual.texture = form.creature_texture if form != null and form.creature_texture != null else _normal_texture
		visual.set_process(_behavior.allow_pulse and _pulse_enabled)
	_pose(_behavior.idle_height, 0.0, 0.0)
	_behavior.enter(self)


func _ready() -> void:
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	add_to_group(&"grublets")

	_jump_audio = AudioStreamPlayer2D.new()
	_jump_audio.name = "JumpAudio"
	_jump_audio.stream = JUMP_SOUND
	_jump_audio.volume_db = JUMP_SOUND_VOLUME_DB
	_jump_audio.max_polyphony = 1
	add_child(_jump_audio)
	_jump_audio.finished.connect(_release_jump_sound_slot)

	if visual != null:
		_normal_texture = visual.texture
		_pulse_enabled = visual.is_processing()
		_visual_base = visual.position
		_scale_base = visual.scale
		_tilt_base = visual.rotation

	stats.expired.connect(_on_expired)
	_set_shadow_height(0.0)
	refresh_elements()
	if brood and brood.bits & Styles.TWIN: call_deferred("_twin_bloom")

func _twin_bloom() -> void:
	if brood and is_instance_valid(brood.field): brood.field.fx.flash(global_position,46,"twin")

func _exit_tree() -> void:
	for effect in _element_effects:
		effect.on_detach(self)
	if _behavior != null:
		_behavior.leave(self)
	_release_jump_sound_slot()


func refresh_elements() -> void:
	var equipped := ElementInventory.get_equipped_elements()
	for effect in _element_effects:
		effect.on_detach(self)
	_set_form(null)
	var bits := Styles.mask(equipped)
	if brood == null or brood.bits != bits:
		brood = Brood.new(self,bits) if bits else null
		_pose(0,0,0)
	if visual: visual.texture = Styles.form(bits,_normal_texture)
	_set_element_skin(ElementInventory.active_skin(equipped))
	_element_effects.clear()

	for element in equipped:
		if element.effect_script == null or not element.effect_script.can_instantiate():
			continue
		var instance: Variant = element.effect_script.new()

		if instance is ElementEffect:
			instance.bind_data(element)
			_element_effects.append(instance)
			instance.on_attach(self)
		else:
			push_warning(
				"Grublet: effect_script у '%s' должен наследовать ElementEffect."
				% element.display_name
			)


func _set_element_skin(wanted: Material) -> void:
	if visual == null:
		return

	if wanted == null:
		if _element_skin_active:
			visual.material = _base_material
			visual.use_parent_material = _used_parent_material
			_element_skin_active = false
		return

	if not _element_skin_active:
		_base_material = visual.material
		_used_parent_material = visual.use_parent_material
		_element_skin_active = true

	visual.use_parent_material = false
	visual.material = wanted


func _physics_process(delta: float) -> void:
	_cooldown = maxf(0.0, _cooldown - delta)

	for effect in _element_effects:
		effect.on_tick(self, delta)
	if brood: brood.tick(self,delta)
	else: _behavior.tick(self, delta)


func _play_jump_sound() -> void:
	if not is_instance_valid(_jump_audio):
		return

	var tree := get_tree()
	var active_count := int(tree.get_meta(JUMP_SOUND_ACTIVE_META, 0))

	if active_count >= MAX_SIMULTANEOUS_JUMP_SOUNDS:
		return

	tree.set_meta(JUMP_SOUND_ACTIVE_META, active_count + 1)
	_jump_sound_slot_taken = true
	_jump_audio.play()


func _release_jump_sound_slot() -> void:
	if not _jump_sound_slot_taken:
		return

	_jump_sound_slot_taken = false
	var tree := get_tree()

	if not tree.has_meta(JUMP_SOUND_ACTIVE_META):
		return

	var active_count := int(tree.get_meta(JUMP_SOUND_ACTIVE_META, 0))
	tree.set_meta(JUMP_SOUND_ACTIVE_META, maxi(0, active_count - 1))


func _pose(height: float, squash: float, tilt: float) -> void:
	_set_shadow_height(height)

	if visual == null:
		return

	visual.position = _visual_base + Vector2.UP * height
	visual.scale = _scale_base * Vector2(1.0 + squash, 1.0 - squash)
	visual.rotation = _tilt_base + tilt * (1.0 if visual.flip_h else -1.0)


func _set_shadow_height(height: float) -> void:
	if not is_instance_valid(shadow):
		return

	var airborne := (
		clampf(height / jump_height, 0.0, 1.0)
		if jump_height > 0.0
		else 0.0
	)

	if shadow.has_method("set_airborne_amount"):
		shadow.call("set_airborne_amount", airborne)


func _face(direction: Vector2) -> void:
	if visual != null and absf(direction.x) > 0.01:
		visual.flip_h = direction.x > 0.0


func _has_target() -> bool:
	return (
		is_instance_valid(_robot)
		and not _robot.is_queued_for_deletion()
		and is_instance_valid(_robot.runtime_stats)
		and _robot.runtime_stats.health > 0.0
		and is_instance_valid(_body_shape)
		and not _body_shape.disabled
		and _body_shape.shape != null
	)


func _find_robot() -> void:
	_robot = null
	_body_shape = null
	var best := INF

	for node in get_tree().get_nodes_in_group(target_group):
		var robot := node as RobotChaser

		if robot == null or robot.is_queued_for_deletion():
			continue
		if not is_instance_valid(robot.runtime_stats) or robot.runtime_stats.health <= 0.0:
			continue

		var shape := robot.get_node_or_null("CollisionShape2D") as CollisionShape2D

		if shape == null or shape.disabled or shape.shape == null:
			continue

		var distance := global_position.distance_squared_to(shape.global_position)

		if distance < best:
			best = distance
			_robot = robot
			_body_shape = shape


func _hit() -> void:
	if not _has_target():
		return

	var root := get_tree().current_scene
	if root:
		var arena = root.get_node_or_null("BroodArena")
		if not arena:
			arena = preload("res://mutations/Arena.gd").new()
			arena.name = "BroodArena"
			root.add_child(arena)
		arena.fx.flash(_body_shape.global_position,42,"bite")
	_damage_robot(_robot, _body_shape.global_position)


func _damage_robot(robot: RobotChaser, hit_position: Vector2, multiplier: float = 1.0) -> void:
	var victim := robot.runtime_stats
	var health_before := victim.health
	var damage := stats.damage * multiplier
	for effect in _element_effects:
		damage = maxf(0.0, effect.modify_damage(self, victim, damage, false))
	victim.take_damage(damage, false)

	if not is_instance_valid(victim):
		return

	var actual_damage := maxf(0.0, health_before - victim.health)

	if actual_damage <= 0.0 and not victim.webbed: return
	if actual_damage>0.0: _show_number(hit_position, actual_damage)

	for effect in _element_effects:
		if is_instance_valid(effect):
			effect.on_hit(
				self,
				victim,
				hit_position,
				actual_damage,
				false
			)


func show_element_damage_number(
	pos: Vector2,
	amount: float,
	_is_critical: bool = false
) -> void:
	if amount > 0.0:
		_show_number(pos, amount)


func _format_damage(amount: float) -> String:
	if not is_zero_approx(amount - roundf(amount)):
		return String.num(amount,3)

	return str(roundi(amount))


func _show_number(pos: Vector2, amount: float) -> void:
	var label := Label.new()
	label.text = _format_damage(amount)
	label.size = Vector2(120.0, 56.0)
	label.z_index = 3800
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_override("font", DAMAGE_FONT)
	label.add_theme_font_size_override(
		"font_size",
		damage_number_font_size
	)
	label.add_theme_color_override("font_color", Color.WHITE)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override(
		"outline_size",
		damage_number_outline_size
	)

	get_parent().add_child(label)
	label.global_position = pos + damage_number_offset - label.size * 0.5

	var life := maxf(0.01, damage_number_duration)
	var tween := label.create_tween().set_parallel(true)
	tween.tween_property(label, "position:y", label.position.y - 36.0, life)
	tween.tween_property(label, "modulate:a", 0.0, life)
	tween.finished.connect(label.queue_free)


func _on_expired() -> void:
	set_physics_process(false)
	velocity = Vector2.ZERO
	_pose(0.0, 0.0, 0.0)
