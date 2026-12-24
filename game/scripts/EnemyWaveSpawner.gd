class_name EnemyWaveSpawner
extends Node2D

const ENEMIES_GROUP: StringName = &"enemies"
const MANAGED_ENEMIES_GROUP: StringName = &"wave_spawned_enemies"
const WAVE_INDEX_META: StringName = &"wave_spawn_entry_index"

@export var queen_path: NodePath = ^"../Queen"
@export var wave_configs: Array[WaveSpawnConfig] = []
@export_range(0.1, 60.0, 0.1) var ramp_duration: float = 15.0
@export_range(10.0, 5000.0, 10.0) var spawn_radius_min: float = 400.0
@export_range(20.0, 6000.0, 10.0) var spawn_radius_max: float = 650.0
@export_range(100.0, 10000.0, 50.0) var queen_leash_distance: float = 1400.0
@export_range(20.0, 2000.0, 10.0) var recovery_spawn_distance: float = 300.0
@export_range(0.05, 5.0, 0.05) var distance_check_interval: float = 0.5

# The drone sprite is 500 px wide, scaled by .222 × .74, plus its pulse.
@export_range(0, 200, 1) var wall_clearance := 46.0
@export var borders_path := ^"../Borders"
var _spawn_rect := Rect2()
var _queen: Node2D
var _active_entries: Array[EnemySpawnEntry] = []
var _elapsed: float = 0.0
var _distance_check_left: float = 0.0
var _wave_active: bool = false


func _ready() -> void:
	_spawn_rect = _read_bounds()
	_queen = get_node_or_null(queen_path) as Node2D
	set_process(false)


func start_wave(wave_number: int) -> void:
	stop_wave()
	_spawn_rect = _read_bounds()
	if not _spawn_rect.has_area():
		push_error("EnemyWaveSpawner: missing or invalid arena walls")
		return
	if not is_instance_valid(_queen):
		_queen = get_node_or_null(queen_path) as Node2D
	if not is_instance_valid(_queen):
		push_error("EnemyWaveSpawner: queen_path не указывает на Node2D королевы.")
		return

	var config_index: int = wave_number - 1
	if config_index < 0 or config_index >= wave_configs.size():
		push_error("EnemyWaveSpawner: настройка волны %d отсутствует в wave_configs." % wave_number)
		return

	var config: WaveSpawnConfig = wave_configs[config_index]
	if config == null:
		push_error("EnemyWaveSpawner: конфигурация волны %d не назначена." % wave_number)
		return

	_active_entries.clear()
	for entry in config.enemy_entries:
		if entry == null or entry.enemy_scene == null or entry.count <= 0:
			continue
		_active_entries.append(entry)

	_elapsed = 0.0
	_distance_check_left = 0.0
	_wave_active = true
	set_process(true)
	_update_population_targets()


func stop_wave() -> void:
	_wave_active = false
	set_process(false)
	_active_entries.clear()
	_remove_managed_enemies()


func _process(delta: float) -> void:
	if not _wave_active:
		return

	_elapsed += delta
	_distance_check_left -= delta
	if _distance_check_left <= 0.0:
		_distance_check_left = distance_check_interval
		_remove_distant_enemies()

	_update_population_targets()


func _update_population_targets() -> void:
	if not _wave_active:
		return

	var ramp_progress: float = clampf(_elapsed / maxf(ramp_duration, 0.01), 0.0, 1.0)
	for entry_index in range(_active_entries.size()):
		var entry: EnemySpawnEntry = _active_entries[entry_index]
		var target_count: int = entry.count
		if ramp_progress < 1.0:
			target_count = int(floor(float(entry.count) * ramp_progress))

		var alive_count: int = _count_alive_for_entry(entry_index)
		while alive_count < target_count:
			if not _spawn_enemy(entry, entry_index, false):
				break
			alive_count += 1


func _count_alive_for_entry(entry_index: int) -> int:
	var count: int = 0
	for enemy in get_tree().get_nodes_in_group(MANAGED_ENEMIES_GROUP):
		if not is_instance_valid(enemy) or enemy.is_queued_for_deletion():
			continue
		if int(enemy.get_meta(WAVE_INDEX_META, -1)) == entry_index:
			count += 1
	return count


func _spawn_enemy(entry: EnemySpawnEntry, entry_index: int, recovery: bool) -> bool:
	if entry == null or entry.enemy_scene == null or not is_instance_valid(_queen):
		return false

	var parent_node: Node = get_parent()
	if not parent_node is Node2D:
		push_error("EnemyWaveSpawner: родитель спавнера должен быть Node2D.")
		return false

	var enemy: Node = entry.enemy_scene.instantiate()
	if enemy == null:
		return false

	if not enemy is Node2D:
		push_error("EnemyWaveSpawner: сцена врага должна иметь корень Node2D.")
		enemy.free()
		return false

	# Сначала выставляем позицию, только потом добавляем врага в дерево.
	# Так его _ready() уже запускается в правильном месте.
	var parent_2d: Node2D = parent_node as Node2D
	var enemy_2d: Node2D = enemy as Node2D
	enemy_2d.position = parent_2d.to_local(_get_spawn_position(recovery))

	enemy.add_to_group(ENEMIES_GROUP)
	enemy.add_to_group(MANAGED_ENEMIES_GROUP)
	enemy.set_meta(WAVE_INDEX_META, entry_index)

	parent_node.add_child(enemy)
	if enemy is RobotChaser and enemy.runtime_stats != null:
		var depth := maxf(0,RunSession.current_wave-3)
		var hp := float(enemy.runtime_stats.max_health)
		enemy.runtime_stats.set_max_health(roundf(hp*(1.0+0.032*depth*depth)),true)
	return true


func _read_bounds() -> Rect2:
	# Use the inner faces in world space, including the rotated side walls.
	var borders := get_node_or_null(borders_path)
	if not borders: return Rect2()
	var walls: Array[Rect2] = []
	for key in ["WallLeft", "WallTop", "WallRight", "WallBottom"]:
		var wall := borders.get_node_or_null(key) as CollisionShape2D
		if not wall or not wall.shape is RectangleShape2D: return Rect2()
		walls.append(wall.global_transform * wall.shape.get_rect())
	var start := Vector2(walls[0].end.x, walls[1].end.y)
	var end := Vector2(walls[2].position.x, walls[3].position.y)
	return Rect2(start, end - start).grow(-wall_clearance)


func _get_spawn_position(recovery: bool) -> Vector2:
	var origin := _queen.global_position
	var low := minf(spawn_radius_min, spawn_radius_max)
	var high := maxf(spawn_radius_min, spawn_radius_max)
	var radius := recovery_spawn_distance if recovery else randf_range(low, high)
	var direction := Vector2.from_angle(randf() * TAU)
	if recovery and _queen is CharacterBody2D:
		var body := _queen as CharacterBody2D
		if body.velocity.length_squared() > 25.0:
			direction = body.velocity.normalized()
		else:
			var visual := body.get_node_or_null("Visual") as AnimatedSprite2D
			if visual: direction = Vector2.LEFT if visual.flip_h else Vector2.RIGHT

	# Reject invalid angles instead of stacking enemies along the wall.
	for attempt in 24:
		var point := origin + direction * radius
		if _spawn_rect.has_point(point): return point
		direction = Vector2.from_angle(randf() * TAU)

	# Even from the very corner, the diagonal towards the centre is safe.
	var middle := _spawn_rect.get_center()
	return origin.move_toward(middle, radius).clamp(_spawn_rect.position, _spawn_rect.end - Vector2.ONE * .01)


func _remove_distant_enemies() -> void:
	if not is_instance_valid(_queen):
		return

	var leash_squared: float = queen_leash_distance * queen_leash_distance
	for enemy in get_tree().get_nodes_in_group(MANAGED_ENEMIES_GROUP):
		if not is_instance_valid(enemy) or enemy.is_queued_for_deletion():
			continue
		if enemy is RobotChaser and enemy.runtime_stats and enemy.runtime_stats.webbed: continue
		if not enemy is Node2D:
			continue
		var node_2d: Node2D = enemy as Node2D
		if node_2d.global_position.distance_squared_to(_queen.global_position) > leash_squared:
			_despawn_without_drops(enemy)


func _remove_managed_enemies() -> void:
	for enemy in get_tree().get_nodes_in_group(MANAGED_ENEMIES_GROUP):
		if is_instance_valid(enemy) and not enemy.is_queued_for_deletion():
			_despawn_without_drops(enemy)


func _despawn_without_drops(enemy: Node) -> void:
	enemy.remove_from_group(MANAGED_ENEMIES_GROUP)
	enemy.remove_from_group(ENEMIES_GROUP)
	_disable_enemy_tree(enemy)
	enemy.queue_free()


func _disable_enemy_tree(node: Node) -> void:
	node.set_process(false)
	node.set_physics_process(false)
	for child in node.get_children():
		_disable_enemy_tree(child)
