extends Node
class_name RobotRuntimeStats

signal stats_changed
signal died
signal hit_received(
	applied_damage: float,
	critical: bool,
	health_before: float,
	health_after: float
)

@export var stats_data: RobotStatsData

var max_health: float = 100.0
var health: float = 100.0
var damage: float = 10.0
var armor: float = 0.0
var experience_reward: int = 0
var move_speed: float = 100.0

# Reserve refills continuously. Infrequent attacks deal their full damage.
# Only the excess in a dense burst is reduced. Retain fractional damage.
var shell_rate := 0.0
var reserve := 0.0
var reserve_overflow := 0.0
var remainder := 0.0
var guarding := 0.0
var webbed := false
var allied := false
var _death_emitted: bool = false


func _ready() -> void:
	if stats_data != null:
		apply_starting_data(stats_data)


func apply_starting_data(data: RobotStatsData, reset_health: bool = true) -> void:
	if data == null:
		return

	stats_data = data
	max_health = maxf(data.max_health, 1.0)
	damage = maxf(data.damage, 0.0)
	armor = maxf(data.armor, 0.0)
	experience_reward = maxi(data.experience_reward, 0)
	move_speed = maxf(data.move_speed, 0.0)

	if reset_health:
		health = max_health
	else:
		health = clampf(health, 0.0, max_health)

	_death_emitted = health <= 0.0
	stats_changed.emit()


func set_max_health(value: float, restore_health: bool = false) -> void:
	var old_max_health: float = max_health
	max_health = maxf(value, 1.0)

	if restore_health:
		health = max_health
	elif old_max_health > 0.0:
		health = clampf(health, 0.0, max_health)

	stats_changed.emit()


func set_health(value: float) -> void:
	health = clampf(value, minf(health,1.0) if webbed else 0.0, max_health)
	_check_death()
	stats_changed.emit()


func hostile() -> bool:
	return not webbed and not allied and health > 0.0 and not _death_emitted

func take_damage(amount: float, critical: bool = false) -> void:
	if amount <= 0.0 or not hostile():
		return

	var health_before := health

	# Броня — плоское уменьшение входящего урона.
	var final_damage := maxi(roundi(amount - armor), 0)
	if shell_rate>0. and final_damage>0:
		var normal := minf(reserve,final_damage)
		reserve-=normal
		if normal<final_damage:
			guarding=.23
			# Burst overflow still benefits powerful builds, but cannot erase
			# a leader in a single frame. Carry tiny hits across frames.
			var limited := normal+minf((final_damage-normal)*.006,reserve_overflow)+remainder
			reserve_overflow-=minf((final_damage-normal)*.006,reserve_overflow)
			final_damage=floori(limited)
			remainder=limited-final_damage
			if final_damage==0: return
	health = maxf(health - final_damage, 0.0)

	# Сигнал срабатывает даже при полном поглощении урона бронёй.
	hit_received.emit(final_damage, critical, health_before, health)

	_check_death()
	stats_changed.emit()


func heal(amount: float) -> void:
	if amount <= 0.0 or health <= 0.0 or _death_emitted:
		return

	health = minf(health + amount, max_health)
	stats_changed.emit()


func set_damage(value: float) -> void:
	damage = maxf(value, 0.0)
	stats_changed.emit()


func set_armor(value: float) -> void:
	armor = maxf(value, 0.0)
	stats_changed.emit()


func set_experience_reward(value: int) -> void:
	experience_reward = maxi(value, 0)
	stats_changed.emit()


func set_move_speed(value: float) -> void:
	move_speed = maxf(value, 0.0)
	stats_changed.emit()


func _check_death() -> void:
	if health > 0.0 or _death_emitted:
		return

	_death_emitted = true
	died.emit()
