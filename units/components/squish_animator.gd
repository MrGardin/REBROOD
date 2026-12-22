extends Node

@export var body: CharacterBody2D
@export var target: Node2D

@export var move_pulse_speed: float = 8.0
@export var move_pulse_strength_x: float = 0.06
@export var move_pulse_strength_y: float = 0.06

@export var idle_pulse_speed: float = 2.5
@export var idle_breath_strength: float = 0.015

@export var movement_threshold: float = 5.0

@export var use_position_delta_when_velocity_zero: bool = true

const BIRTH_META_NAME: StringName = &"is_being_born"
const REWARD_BIRTH_META_NAME: StringName = &"is_reward_birth_grublet"
const SPAWN_LOCKED_META_NAME: StringName = &"spawn_logic_locked"

var time_passed: float = 0.0
var base_scale: Vector2 = Vector2.ONE

var external_scale_multiplier: float = 1.0
var _ext_tween: Tween

var _was_birth_locked: bool = false

var _last_body_position: Vector2 = Vector2.ZERO
var _has_last_body_position: bool = false

func _ready() -> void:
	if body == null:
		body = get_parent() as CharacterBody2D

	if target == null:
		target = get_parent() as Node2D

	if target != null:
		base_scale = target.scale

	if body != null:
		_last_body_position = body.global_position
		_has_last_body_position = true

func _process(delta: float) -> void:
	if body == null or target == null:
		return

	if delta <= 0.0:
		return

	if _is_birth_locked():
		_was_birth_locked = true
		_remember_position()
		return

	if _was_birth_locked:
		_was_birth_locked = false
		base_scale = target.scale
		time_passed = 0.0
		_remember_position()

	var current_sign_x: float = 1.0
	if target.scale.x < 0.0:
		current_sign_x = -1.0

	var detected_speed: float = _get_detected_speed(delta)
	var is_moving: bool = detected_speed > movement_threshold

	var m: float = external_scale_multiplier

	if is_moving:
		time_passed += delta * move_pulse_speed
		var pulse: float = sin(time_passed)

		target.scale = Vector2(
			current_sign_x * absf(base_scale.x) * (1.0 + pulse * move_pulse_strength_x) * m,
			base_scale.y * (1.0 - pulse * move_pulse_strength_y) * m
		)
	else:
		time_passed += delta * idle_pulse_speed
		var pulse: float = sin(time_passed)
		var breath: float = 1.0 + pulse * idle_breath_strength

		target.scale = Vector2(
			current_sign_x * absf(base_scale.x) * breath * m,
			base_scale.y * breath * m
		)

	_remember_position()

func _get_detected_speed(delta: float) -> float:
	var velocity_speed: float = body.velocity.length()

	if velocity_speed > movement_threshold:
		return velocity_speed

	if not use_position_delta_when_velocity_zero:
		return velocity_speed

	if not _has_last_body_position:
		return velocity_speed

	var position_delta: Vector2 = body.global_position - _last_body_position
	var position_speed: float = position_delta.length() / delta

	return maxf(velocity_speed, position_speed)

func _remember_position() -> void:
	if body == null or not is_instance_valid(body):
		return

	_last_body_position = body.global_position
	_has_last_body_position = true

func _is_birth_locked() -> bool:
	if body != null and is_instance_valid(body):
		if body.has_meta(BIRTH_META_NAME) and bool(body.get_meta(BIRTH_META_NAME)):
			return true

		if body.has_meta(REWARD_BIRTH_META_NAME) and bool(body.get_meta(REWARD_BIRTH_META_NAME)):
			return true

		if body.has_meta(SPAWN_LOCKED_META_NAME) and bool(body.get_meta(SPAWN_LOCKED_META_NAME)):
			return true

	if has_meta(BIRTH_META_NAME) and bool(get_meta(BIRTH_META_NAME)):
		return true

	if has_meta(REWARD_BIRTH_META_NAME) and bool(get_meta(REWARD_BIRTH_META_NAME)):
		return true

	if has_meta(SPAWN_LOCKED_META_NAME) and bool(get_meta(SPAWN_LOCKED_META_NAME)):
		return true

	return false

func set_external_scale(value: float, duration: float = 0.0) -> void:
	if _ext_tween != null and _ext_tween.is_valid():
		_ext_tween.kill()

	if duration <= 0.0:
		external_scale_multiplier = value
		return

	_ext_tween = create_tween()
	_ext_tween.set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_QUAD)
	_ext_tween.tween_property(self, "external_scale_multiplier", value, duration)
