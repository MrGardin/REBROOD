class_name QueenVisual
extends AnimatedSprite2D

@export var walk_animation: StringName = &"walk"

var _facing_right: bool = false


func set_moving(direction: Vector2) -> void:
	if direction.x < 0.0:
		_facing_right = false
	elif direction.x > 0.0:
		_facing_right = true

	flip_h = _facing_right
	if direction.length_squared() > 0.0:
		if sprite_frames != null and sprite_frames.has_animation(walk_animation):
			if animation != walk_animation or not is_playing():
				play(walk_animation)
	else:
		stop()
		frame = 0
