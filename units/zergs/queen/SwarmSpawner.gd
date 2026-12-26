extends Node2D

const GRUBLET_SCENE: PackedScene = preload(
	"res://units/zergs/grublet/Grublet.tscn"
)

const GRUBLET_BIRTH_EFFECT_SCRIPT = preload(
	"res://units/zergs/grublet/GrubletBirthEffect.gd"
)

@export var queen_stats_path: NodePath = ^"../QueenRuntimeStats"

var _queen_stats: QueenRuntimeStats
var suspended := false:
	set(value):
		suspended = value
		if value:
			_stop_spawning()
		elif is_node_ready():
			_refresh_spawn_timer()
var _spawn_timer: Timer
var _last_spawn_interval: float = -1.0


func _ready() -> void:
	_queen_stats = get_node_or_null(queen_stats_path) as QueenRuntimeStats

	if _queen_stats == null:
		push_error("SwarmSpawner: не найдена QueenRuntimeStats.")
		return

	_spawn_timer = Timer.new()
	_spawn_timer.name = "SpawnTimer"
	_spawn_timer.one_shot = false
	_spawn_timer.timeout.connect(_spawn_grublet)
	add_child(_spawn_timer)

	_queen_stats.stats_changed.connect(_refresh_spawn_timer)
	_queen_stats.died.connect(_stop_spawning)

	RunSession.mutation_sockets.loadout_changed.connect(_refresh_spawn_timer)
	_refresh_spawn_timer()


func _refresh_spawn_timer() -> void:
	if _spawn_timer == null:
		return

	if suspended or _queen_stats == null or _queen_stats.is_dead():
		return

	var interval := maxf(0.1,_queen_stats.spawn_after_time*RunSession.family.interval())

	# Не сбрасываем отсчёт из-за изменения других характеристик.
	if is_equal_approx(interval, _last_spawn_interval) and not _spawn_timer.is_stopped():
		return

	var remaining := 1.0 if _spawn_timer.is_stopped() else clampf(_spawn_timer.time_left / _spawn_timer.wait_time,0.001,1.0)
	_last_spawn_interval = interval
	_spawn_timer.start(interval * remaining)
	_spawn_timer.wait_time = interval


func _spawn_grublet() -> void:
	if suspended or _queen_stats == null or _queen_stats.is_dead():
		return

	var current_scene: Node = get_tree().current_scene
	if current_scene == null:
		push_error("SwarmSpawner: не найдена текущая сцена.")
		return

	var styles = preload("res://mutations/Styles.gd")
	var count := 2 if styles.mask(ElementInventory.get_equipped_elements()) & styles.TWIN else 1
	count=RunSession.family.clutch(_queen_stats,count)
	for i in count:
		var birth_effect := GRUBLET_BIRTH_EFFECT_SCRIPT.new() as GrubletBirthEffect
		birth_effect.setup(GRUBLET_SCENE)
		current_scene.add_child(birth_effect)
		birth_effect.add_to_group("brood_eggs")
		birth_effect.global_position = global_position + Vector2.RIGHT * (i*42 - (count-1)*21)
		birth_effect.guardian=RunSession.family.link(5) and RunSession.family.lays%4==0 and i==0
		if RunSession.family.link(8) and RunSession.family.running>0:
			birth_effect.egg_flight_arc=17
			birth_effect.egg_start_offset=-get_parent().velocity.normalized()*54.
		birth_effect.play()

	# Следующая попытка спавна идёт по интервалу королевы.
	_spawn_timer.wait_time = maxf(_last_spawn_interval, 0.1)


func _physics_process(_dt:float)->void:
	if RunSession.family.link(8) and not suspended: _refresh_spawn_timer()

func _stop_spawning() -> void:
	if _spawn_timer != null:
		_spawn_timer.stop()
