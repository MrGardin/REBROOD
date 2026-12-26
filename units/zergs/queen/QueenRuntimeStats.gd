class_name QueenRuntimeStats
extends Node

signal health_changed(current_health: float, max_health: float)
signal stats_changed
signal died
signal healed(amount: float)

const STARTER_STATS: QueenStatsData = preload("res://data/queens/StarterQueen.tres")
const REGEN_TICK_SECONDS := 1.0
# Healing is measured over ten ticks. Carry incomplete HP between ticks.
var regen_credit := 0
signal experience_changed(level: int, points: int, needed: int)
signal level_up(level: int)

func experience_required_for_level(n: int) -> int:
	return 4 + 2 * n


@export var stats_data: QueenStatsData = STARTER_STATS

var max_health: float = 10.0
var health: float = 10.0
var health_regen: float = 0.0
var armor: float = 0.0
var move_speed: float = 180.0
var spawn_after_time: float = 5.0
var pickup_range: float = 80.0
var luck: float = 0.0
var level: int = 1
var experience: int = 0
var rot: int = 0

var _regen_timer: Timer = null
var _dead: bool = false
var fatal_hit := {}


func _ready() -> void:
	if stats_data == null:
		stats_data = STARTER_STATS

	load_starting_stats()
	_setup_regen_timer()


func load_starting_stats() -> void:
	if stats_data == null:
		return

	max_health = maxf(stats_data.max_health, 0.0)
	health = max_health
	health_regen = maxf(stats_data.health_regen, 0.0)
	armor = maxf(stats_data.armor, 0.0)
	move_speed = maxf(stats_data.move_speed, 0.0)
	spawn_after_time = maxf(stats_data.spawn_after_time, 0.0)
	pickup_range = maxf(stats_data.pickup_range, 0.0)
	luck = stats_data.luck
	level = maxi(stats_data.level, 1)
	experience = maxi(stats_data.starting_experience, 0)
	rot = maxi(stats_data.starting_rot, 0)

	_dead = false
	fatal_hit = {}

	_update_regen_timer()
	health_changed.emit(health, max_health)
	stats_changed.emit()


func apply_starting_data(data: QueenStatsData, refill_health: bool = true) -> void:
	if data == null:
		return

	stats_data = data
	max_health = maxf(data.max_health, 0.0)
	health_regen = maxf(data.health_regen, 0.0)
	armor = maxf(data.armor, 0.0)
	move_speed = maxf(data.move_speed, 0.0)
	spawn_after_time = maxf(data.spawn_after_time, 0.0)
	pickup_range = maxf(data.pickup_range, 0.0)
	luck = data.luck
	level = maxi(data.level, 1)
	experience = maxi(data.starting_experience, 0)
	rot = maxi(data.starting_rot, 0)

	if refill_health:
		health = max_health
	else:
		health = clampf(health, 0.0, max_health)

	_dead = false
	fatal_hit = {}
	_update_regen_timer()
	health_changed.emit(health, max_health)
	stats_changed.emit()


func get_run_snapshot() -> Dictionary:
	return {
		"max_health": max_health,
		"health": health,
		"health_regen": health_regen,
		"armor": armor,
		"move_speed": move_speed,
		"spawn_after_time": spawn_after_time,
		"pickup_range": pickup_range,
		"luck": luck,
		"level": level,
		"experience": experience,
		"rot": rot
	}


func apply_run_snapshot(snapshot: Dictionary) -> void:
	if snapshot.is_empty():
		return

	max_health = maxf(float(snapshot.get("max_health", max_health)), 0.0)
	health = clampf(float(snapshot.get("health", max_health)), 0.0, max_health)
	health_regen = maxf(float(snapshot.get("health_regen", health_regen)), 0.0)
	armor = maxf(float(snapshot.get("armor", armor)), 0.0)
	move_speed = maxf(float(snapshot.get("move_speed", move_speed)), 0.0)
	spawn_after_time = maxf(float(snapshot.get("spawn_after_time", spawn_after_time)), 0.0)
	pickup_range = maxf(float(snapshot.get("pickup_range", pickup_range)), 0.0)
	luck = float(snapshot.get("luck", luck))
	level = maxi(int(snapshot.get("level", level)), 1)
	experience = maxi(int(snapshot.get("experience", experience)), 0)
	rot = maxi(int(snapshot.get("rot", rot)), 0)

	_dead = health <= 0.0 and max_health > 0.0
	_update_regen_timer()
	health_changed.emit(health, max_health)
	stats_changed.emit()
	fatal_hit = {}
	if _dead:
		died.emit()


func set_health(value: float, hit := {}) -> void:
	var was_dead: bool = _dead

	health = clampf(value, 0.0, max_health)
	_dead = health <= 0.0 and max_health > 0.0

	_update_regen_timer()
	health_changed.emit(health, max_health)
	stats_changed.emit()

	if _dead and not was_dead:
		fatal_hit = hit
		died.emit()


func take_damage(incoming_damage: float, attacker: RobotChaser = null) -> float:
	if _dead or incoming_damage <= 0.0:
		return 0.0

	var damage_taken := maxi(roundi(incoming_damage - armor), 0)
	damage_taken=RunSession.family.incoming(self,attacker,damage_taken)
	if damage_taken <= 0.0:
		return 0.0

	# Copy only the lethal hit. The attacker may despawn before the results open.
	if damage_taken >= health and is_instance_valid(attacker):
		var sprite := attacker.visual as Sprite2D
		set_health(0, {"rank": attacker.rank, "damage": damage_taken,
			"portrait": sprite.texture if sprite else null})
	else:
		set_health(health - damage_taken)
	return damage_taken


func heal(amount: float) -> float:
	if amount <= 0.0 or health <= 0.0:
		return 0.0

	amount=RunSession.family.healing(self,amount)
	var previous_health: float = health
	set_health(health + amount)

	var actual_healed: float = health - previous_health
	if actual_healed > 0.0:
		healed.emit(actual_healed)

	return actual_healed


func is_dead() -> bool:
	return _dead


func add_experience(amount: int) -> void:
	if amount <= 0:
		return

	experience += amount
	while experience >= experience_required_for_level(level):
		experience -= experience_required_for_level(level)
		level += 1
		level_up.emit(level)
	experience_changed.emit(level,experience,experience_required_for_level(level))
	stats_changed.emit()


func add_rot(amount: int) -> void:
	if amount <= 0:
		return

	rot += amount
	stats_changed.emit()


func set_max_health(value: float, preserve_missing_health: bool = true) -> void:
	var missing_health: float = max_health - health
	max_health = maxf(value, 0.0)

	if preserve_missing_health:
		health = clampf(max_health - missing_health, 0.0, max_health)
	else:
		health = clampf(health, 0.0, max_health)

	_update_regen_timer()
	health_changed.emit(health, max_health)
	stats_changed.emit()


func set_health_regen(value: float) -> void:
	health_regen = maxf(value, 0.0)
	_update_regen_timer()
	stats_changed.emit()


func set_armor(value: float) -> void:
	armor = maxf(value, 0.0)
	stats_changed.emit()


func set_move_speed(value: float) -> void:
	move_speed = maxf(value, 0.0)
	stats_changed.emit()


func set_spawn_after_time(value: float) -> void:
	spawn_after_time = maxf(value, 0.0)
	stats_changed.emit()


func set_pickup_range(value: float) -> void:
	pickup_range = maxf(value, 0.0)
	stats_changed.emit()


func set_luck(value: float) -> void:
	luck = value
	stats_changed.emit()


func set_level(value: int) -> void:
	level = maxi(value, 1)
	stats_changed.emit()


func set_experience(value: int) -> void:
	experience = maxi(value, 0)
	stats_changed.emit()


func set_rot(value: int) -> void:
	rot = maxi(value, 0)
	stats_changed.emit()


func _setup_regen_timer() -> void:
	_regen_timer = Timer.new()
	_regen_timer.name = "HealthRegenerationTimer"
	_regen_timer.wait_time = REGEN_TICK_SECONDS
	_regen_timer.one_shot = false
	_regen_timer.autostart = false
	_regen_timer.timeout.connect(_on_regen_timer_timeout)
	add_child(_regen_timer)

	_update_regen_timer()


func _update_regen_timer() -> void:
	if _regen_timer == null or not is_instance_valid(_regen_timer):
		return

	_regen_timer.wait_time = REGEN_TICK_SECONDS

	if health_regen > 0.0 and health > 0.0 and health < max_health:
		if _regen_timer.is_stopped():
			_regen_timer.start()
	elif not _regen_timer.is_stopped():
		regen_credit = 0
		_regen_timer.stop()




func _on_regen_timer_timeout() -> void:
	if _dead or health_regen <= 0.0 or health >= max_health:
		_update_regen_timer()
		return

	if RunSession.family.has("hunger"): return
	regen_credit += roundi(health_regen)
	heal(floori(regen_credit / 10.0))
	regen_credit %= 10
	_update_regen_timer()
