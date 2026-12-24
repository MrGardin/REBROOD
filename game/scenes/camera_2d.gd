extends Camera2D

@export var queen_path: NodePath = ^"../Queen"
@export var queen_group: StringName = &"queen"

@export_group("Combat Camera")
@export var combat_zoom: Vector2 = Vector2(1.495, 1.495)
@export_range(0.05, 2.0, 0.05) var shop_camera_duration: float = 0.85

@export_group("Camera Shake")
@export_range(0.0, 20.0, 0.1) var shake_strength: float = 2.5
@export_range(0.01, 1.0, 0.01) var shake_duration: float = 0.15

var _queen: Node2D
var _base_offset: Vector2
var _shake_time_left: float = 0.0
var _current_shake_strength: float = 0.0
var _transition_tween: Tween
var _transitioning: bool = false
var _combat_zoom: Vector2


func _ready() -> void:
	enabled = true
	position_smoothing_enabled = false
	_base_offset = offset
	_combat_zoom = zoom
	_find_queen()


func _physics_process(_delta: float) -> void:
	if _transitioning:
		return
	if _queen == null or not is_instance_valid(_queen):
		_find_queen()
	if _queen != null and is_instance_valid(_queen):
		global_position = _queen.global_position


func _process(delta: float) -> void:
	if _shake_time_left > 0.0:
		_shake_time_left -= delta
		var fade: float = clampf(_shake_time_left / maxf(shake_duration, 0.001), 0.0, 1.0)
		var strength: float = _current_shake_strength * fade
		offset = _base_offset + Vector2(
			randf_range(-strength, strength),
			randf_range(-strength, strength)
		)
	else:
		offset = _base_offset
		_current_shake_strength = 0.0


func shake() -> void:
	_current_shake_strength = shake_strength
	_shake_time_left = shake_duration


## Zooms out to show the same Field texture, without moving the camera center.
## `field` remains in the signature for compatibility with Game.gd.
func animate_to_shop_view(field: Node2D, duration: float = -1.0) -> void:
	if field == null or not is_instance_valid(field):
		push_error("Camera2D: Field is missing; cannot calculate shop zoom.")
		return
	_find_queen()
	_combat_zoom = zoom
	_transitioning = true
	if _transition_tween != null and _transition_tween.is_valid():
		_transition_tween.kill()

	var field_sprite := field as Sprite2D
	var world_size := Vector2.ZERO
	if field_sprite != null and field_sprite.texture != null:
		var rect_size := field_sprite.region_rect.size if field_sprite.region_enabled else Vector2(field_sprite.texture.get_size())
		world_size = rect_size * field_sprite.global_scale.abs()
	if world_size.x <= 0.0 or world_size.y <= 0.0:
		push_error("Camera2D: Field has no usable texture/region size.")
		_transitioning = false
		return

	# On wide displays and at 4K, the shop should still pull away.
	var viewport_size := get_viewport_rect().size
	var fit_zoom: float = maxf(viewport_size.x / world_size.x, viewport_size.y / world_size.y) * 2.1
	var target_zoom := Vector2.ONE * minf(fit_zoom, _combat_zoom.x * .78)
	var travel_time: float = shop_camera_duration if duration < 0.0 else duration

	_transition_tween = create_tween()
	_transition_tween.set_trans(Tween.TRANS_CUBIC)
	_transition_tween.set_ease(Tween.EASE_IN_OUT)
	# Only animate zoom; do not tween global_position on X/Y.
	_transition_tween.tween_property(self, "zoom", target_zoom, travel_time)
	await _transition_tween.finished
	_transitioning = false


## Pan and zoom together towards the hidden queen; normal follow
## resumes in _physics_process after this transition completes.
func animate_back_to_queen(duration: float = 0.75) -> void:
	_find_queen()
	if _queen == null or not is_instance_valid(_queen):
		push_error("Camera2D: Queen not found; cannot restore combat zoom.")
		return
	_transitioning = true
	if _transition_tween != null and _transition_tween.is_valid():
		_transition_tween.kill()
	_transition_tween = create_tween()
	_transition_tween.set_trans(Tween.TRANS_CUBIC)
	_transition_tween.set_ease(Tween.EASE_IN_OUT)
	_transition_tween.set_parallel(true)
	_transition_tween.tween_property(self,"global_position",_queen.global_position,duration)
	_transition_tween.tween_property(self, "zoom", _combat_zoom, duration)
	await _transition_tween.finished
	_transitioning = false


func _find_queen() -> void:
	_queen = null
	if not queen_path.is_empty():
		_queen = get_node_or_null(queen_path) as Node2D
	if _queen != null:
		return
	for node: Node in get_tree().get_nodes_in_group(queen_group):
		if node is Node2D and is_instance_valid(node):
			_queen = node as Node2D
			return
