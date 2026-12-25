class_name EnemyWaveSpawner
extends Node2D

signal wrecked(at: Vector2)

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

const R = preload("res://units/robots/parade/Roster.gd")
@export_range(0, 200, 1) var wall_clearance := 46.0
@export var borders_path := ^"../Borders"
var _spawn_rect := Rect2()
var _queen: Node2D
var _scene: PackedScene
var number := 0
var slots: Array = []
var leader: RobotChaser
var leader_spawned := false
var leader_down := false
var stored := {}
var bar: Control
var stage
var next_spawn := 0.0
var _elapsed: float = 0.0
var heading:=Vector2.ZERO
var last_queen:=Vector2.ZERO
var _distance_check_left: float = 0.0
var _wave_active: bool = false


func _ready() -> void:
	_spawn_rect = _read_bounds()
	_queen = get_node_or_null(queen_path) as Node2D
	set_process(false)


func start_wave(wave_number: int, resume := false) -> void:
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
	if config == null or config.enemy_entries.is_empty() or not config.enemy_entries[0] or not config.enemy_entries[0].enemy_scene:
		push_error("EnemyWaveSpawner: конфигурация волны %d не назначена." % wave_number)
		return

	number = wave_number
	last_queen=_queen.global_position
	heading=Vector2.ZERO
	if not resume: stored.clear()
	_scene = config.enemy_entries[0].enemy_scene
	slots = R.WAVES[number-1]
	leader_spawned = stored.get("down",false)
	leader_down = leader_spawned
	stage = preload("res://units/robots/parade/Ripples.gd").new()
	add_child(stage)
	stage.queen = _queen
	if resume: stage.gate=.95
	next_spawn = 0.
	_elapsed = stored.get("time",0.)
	_distance_check_left = 0.0
	_wave_active = true
	set_process(true)
	_update_population_targets()

func suspend_combat(save: bool) -> void:
	if save:
		stored = {"time":_elapsed,"down":leader_down}
		if RobotChaser.targetable(leader):
			stored.hp = leader.runtime_stats.health
			stored.position = leader.global_position
			stored.sequence = leader.brain.sequence
			stored.reserve = leader.runtime_stats.reserve
	_wave_active = false
	set_process(false)
	if is_instance_valid(stage):
		stage.set_physics_process(false)
		stage.queue_free()
	if is_instance_valid(bar): bar.queue_free()

func stop_wave() -> void:
	suspend_combat(false)
	_remove_managed_enemies()
	leader = null

func _process(delta: float) -> void:
	if not _wave_active: return
	_elapsed += delta
	var motion:=(_queen.global_position-last_queen)/maxf(.001,delta)
	last_queen=_queen.global_position
	heading=heading.lerp(motion.limit_length(225.),1.-exp(-5.*delta))
	_distance_check_left -= delta
	next_spawn -= delta
	if _distance_check_left <= 0.0:
		_distance_check_left = distance_check_interval
		_remove_distant_enemies()
	_update_population_targets()

func _update_population_targets() -> void:
	if not _wave_active: return
	if R.LEADERS.has(number) and not leader_spawned and _elapsed>=2.5:
		leader_spawned = true
		leader = deploy(R.LEADERS[number],-2,stored.get("position",_get_spawn_position(false)))
		if stored.has("hp"):
			leader.runtime_stats.set_health(stored.hp)
			leader.brain.sequence = stored.sequence
			leader.runtime_stats.reserve = stored.reserve
		leader.runtime_stats.died.connect(_defeated)
		var hud = get_parent().get_node_or_null("UI")
		if hud:
			bar=preload("res://units/robots/parade/LeaderBar.gd").new()
			hud._responsive_root.add_child(bar)
			bar.attach(leader)
		Foley.cue("bot_hoot")
	if next_spawn>0.: return
	next_spawn=.27
	var batch:=2+floori((number-1)/7.)
	var count := mini(slots.size(),batch+floori(slots.size()*_elapsed/ramp_duration))
	var taken := {}
	for mob in get_tree().get_nodes_in_group(MANAGED_ENEMIES_GROUP):
		if not mob.is_queued_for_deletion(): taken[mob.get_meta(WAVE_INDEX_META,-1)] = true
	for i in count:
		if not taken.has(i):
			deploy(slots[i],i,_get_spawn_position(false))
			batch-=1
			if batch<=0: break

func deploy(kind: int, slot: int, point: Vector2) -> RobotChaser:
	var bot := _scene.instantiate() as RobotChaser
	bot.kind = kind
	bot.mini = slot == -1
	bot.director = self
	var inset := 103. if kind==R.TIDE else (44. if kind>=R.STAG else 0.)
	var bounds := _spawn_rect.grow(-inset)
	bot.position = get_parent().to_local(point.clamp(bounds.position,bounds.end))
	bot.add_to_group(MANAGED_ENEMIES_GROUP)
	bot.set_meta(WAVE_INDEX_META,slot)
	get_parent().add_child(bot)
	return bot

func helpers(where: Vector2, type: int, count: int) -> void:
	if not _wave_active: return
	var room := 6
	for mob in get_tree().get_nodes_in_group(MANAGED_ENEMIES_GROUP):
		if mob is RobotChaser and mob.mini: room-=1
	for i in mini(room,count):
		var point:=where+Vector2.from_angle(TAU*i/count)*48.
		if point.distance_to(_queen.global_position)<122.:
			point=_queen.global_position+_queen.global_position.direction_to(_spawn_rect.get_center()+Vector2(200,100))*170.
		deploy(type,-1,point)

func _defeated() -> void:
	leader_down=true
	Foley.cue("bot_purr")
	if number==RunSession.TOTAL_WAVES and _wave_active:
		get_parent().final_victory()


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
	if not recovery:
		radius+=minf(130.,(number-1)*9.)
		if heading.length_squared()>10000. and randf()<.23:
			direction=heading.normalized().rotated(randf_range(-.86,.86))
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
		if enemy is RobotChaser and (enemy.rank>0 or enemy.runtime_stats.webbed): continue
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

# Manual single-unit placement used by the editor and boundary checks.
func _spawn_enemy(entry: EnemySpawnEntry, index: int, recovery: bool) -> bool:
	if not _wave_active or entry==null or entry.enemy_scene!=_scene or index<0 or index>=slots.size(): return false
	return deploy(slots[index],index,_get_spawn_position(recovery))!=null
