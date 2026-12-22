extends Node

@export var input_enabled: bool = true
@export var walk_animation: StringName = &"walk"
@export var idle_animation: StringName = &"default"
@export var animation_reference_speed: float = 180.0

var queen: CharacterBody2D
var runtime_stats: QueenRuntimeStats
var animated_sprite: AnimatedSprite2D

var _is_moving: bool = false
var _walk_reverse: bool = false


func _ready() -> void:
	queen = get_parent() as CharacterBody2D
	if queen == null:
		return

	runtime_stats = queen.get_node_or_null(^"QueenRuntimeStats") as QueenRuntimeStats
	animated_sprite = _find_animated_sprite(queen)

	if animated_sprite == null:
		push_warning("QueenWASD: AnimatedSprite2D не найден среди потомков королевы.")
		return

	if not animated_sprite.animation_finished.is_connected(_on_animation_finished):
		animated_sprite.animation_finished.connect(_on_animation_finished)

	var frames: SpriteFrames = animated_sprite.sprite_frames
	if frames != null and frames.has_animation(walk_animation):
		frames.set_animation_loop(walk_animation, false)


func _physics_process(_delta: float) -> void:
	if queen == null or not is_instance_valid(queen):
		return

	var direction := Vector2.ZERO

	if input_enabled:
		if Input.is_physical_key_pressed(KEY_A):
			direction.x -= 1.0
		if Input.is_physical_key_pressed(KEY_D):
			direction.x += 1.0
		if Input.is_physical_key_pressed(KEY_W):
			direction.y -= 1.0
		if Input.is_physical_key_pressed(KEY_S):
			direction.y += 1.0

	if direction.length_squared() > 1.0:
		direction = direction.normalized()

	var move_speed: float = 180.0
	if runtime_stats != null and is_instance_valid(runtime_stats):
		move_speed = runtime_stats.move_speed

	queen.velocity = direction * move_speed
	queen.move_and_slide()

	_update_visual(direction, move_speed)


func _find_animated_sprite(node: Node) -> AnimatedSprite2D:
	if node is AnimatedSprite2D:
		return node as AnimatedSprite2D

	for child: Node in node.get_children():
		var found := _find_animated_sprite(child)
		if found != null:
			return found

	return null


func _update_visual(direction: Vector2, move_speed: float) -> void:
	if animated_sprite == null or not is_instance_valid(animated_sprite):
		return

	if direction.x != 0.0:
		animated_sprite.flip_h = direction.x > 0.0

	var frames: SpriteFrames = animated_sprite.sprite_frames
	if frames == null:
		return

	var moving: bool = direction.length_squared() > 0.0 and move_speed > 0.0

	if moving and frames.has_animation(walk_animation):
		var reference_speed: float = maxf(animation_reference_speed, 0.001)
		animated_sprite.speed_scale = move_speed / reference_speed

		if not _is_moving or animated_sprite.animation != walk_animation:
			_is_moving = true
			_walk_reverse = false
			animated_sprite.play(walk_animation)
		return

	_is_moving = false
	_walk_reverse = false
	animated_sprite.speed_scale = 1.0

	if frames.has_animation(idle_animation):
		if animated_sprite.animation != idle_animation:
			animated_sprite.stop()
			animated_sprite.animation = idle_animation
			animated_sprite.frame = 0
			animated_sprite.play()
	else:
		animated_sprite.stop()
		animated_sprite.frame = 0


func _on_animation_finished() -> void:
	if not _is_moving:
		return
	if animated_sprite == null or not is_instance_valid(animated_sprite):
		return
	if animated_sprite.animation != walk_animation:
		return

	_walk_reverse = not _walk_reverse

	if _walk_reverse:
		animated_sprite.play_backwards(walk_animation)
	else:
		animated_sprite.play(walk_animation)
