extends Node

@export var input_enabled: bool = true

var queen: CharacterBody2D
var runtime_stats: QueenRuntimeStats


func _ready() -> void:
	queen = get_parent() as CharacterBody2D
	if queen == null:
		return

	runtime_stats = queen.get_node_or_null(^"QueenRuntimeStats") as QueenRuntimeStats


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

	if input_enabled and runtime_stats: move_speed*=RunSession.family.tick(queen,runtime_stats,_delta,direction!=Vector2.ZERO)
	queen.velocity = direction * move_speed
	queen.move_and_slide()
