extends Area2D
class_name QueenContactDamageArea


## Перетащи сюда ноду QueenRuntimeStats королевы.
@export var queen_health: Node

## Период повторного урона, пока враг остаётся внутри Area2D.
@export_range(0.1, 10.0, 0.1) var damage_interval: float = 1.0

@export_group("Damage Number")
## Смещение чисел относительно этой Area2D.
@export var damage_number_offset: Vector2 = Vector2(0.0, -250.0)
@export_range(0.1, 3.0, 0.1) var damage_number_duration: float = 0.8
@export_range(8, 100, 1) var damage_number_font_size: int = 80

var _enemies_in_contact: Array[Node2D] = []
var _damage_timer: Timer
var _fades := {}


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	_connect_healing_signal()

	_damage_timer = Timer.new()
	_damage_timer.name = "ContactDamageTimer"
	_damage_timer.one_shot = false
	_damage_timer.wait_time = maxf(damage_interval, 0.1)
	_damage_timer.timeout.connect(_damage_all_overlapping_enemies)
	add_child(_damage_timer)


func _connect_healing_signal() -> void:
	if not is_instance_valid(queen_health):
		push_warning("QueenContactDamageArea: назначь queen_health в Inspector.")
		return

	if not queen_health.has_signal("healed"):
		push_warning(
			"QueenContactDamageArea: у queen_health нет сигнала healed(amount)."
		)
		return

	var callback := Callable(self, "_on_queen_healed")
	if not queen_health.is_connected("healed", callback):
		queen_health.connect("healed", callback)


func _on_queen_healed(amount: float) -> void:
	if amount > 0.0:
		_show_amount_number(amount, true)


func _on_body_entered(body: Node2D) -> void:
	if not body.is_in_group("enemies"):
		return

	if not _enemies_in_contact.has(body):
		_enemies_in_contact.append(body)

	# Первый урон наносится сразу при касании.
	_damage_enemy(body)

	if _damage_timer.is_stopped():
		_damage_timer.start()


func _on_body_exited(body: Node2D) -> void:
	_enemies_in_contact.erase(body)

	if _enemies_in_contact.is_empty():
		_damage_timer.stop()


func _damage_all_overlapping_enemies() -> void:
	for i in range(_enemies_in_contact.size() - 1, -1, -1):
		var enemy := _enemies_in_contact[i]

		if not is_instance_valid(enemy):
			_enemies_in_contact.remove_at(i)
			continue

		_damage_enemy(enemy)

	if _enemies_in_contact.is_empty():
		_damage_timer.stop()


func _damage_enemy(enemy: Node2D) -> void:
	if not is_instance_valid(enemy):
		return

	var stats := enemy.get_node_or_null("RobotRuntimeStats") as RobotRuntimeStats
	if stats == null or stats.health <= 0.0:
		return

	if not is_instance_valid(queen_health):
		push_warning("QueenContactDamageArea: назначь queen_health в Inspector.")
		return

	if not queen_health.has_method("take_damage"):
		push_warning("QueenContactDamageArea: у queen_health нет метода take_damage(amount).")
		return

	if not RobotChaser.targetable(enemy): return
	if enemy is RobotChaser and enemy.kind>=0:
		if enemy.quest_stun>0. or not enemy.director._wave_active or enemy.brain.airborne(): return
		enemy.director.stage.hit(enemy,stats.damage,true)
		return
	receive_attack(enemy,stats.damage)

func receive_attack(enemy: Node2D, damage_amount: float) -> void:
	var actual_damage: float = damage_amount

	# QueenRuntimeStats.take_damage() возвращает урон после брони.
	var result: Variant
	if queen_health is QueenRuntimeStats:
		result = queen_health.take_damage(damage_amount, enemy)
	else:
		result = queen_health.call("take_damage", damage_amount)
	if result is float or result is int:
		actual_damage = float(result)

	if actual_damage <= 0.0:
		return

	_shake_camera()
	_show_amount_number(actual_damage, false)


func _shake_camera() -> void:
	var camera := get_viewport().get_camera_2d()

	if camera != null and camera.has_method("shake"):
		camera.call("shake")


func _show_amount_number(amount: float, is_healing: bool) -> void:
	if amount <= 0.0:
		return

	# One lane per sign. Combine near-simultaneous hits and healing ticks.
	var key: StringName = &"HealingNumber" if is_healing else &"DamageNumber"
	var label := get_node_or_null(NodePath(key)) as Label
	if label and label.is_queued_for_deletion():
		label.name = &"FadedNumber"
		label = null
	if not label:
		label = Label.new()
		label.name = key
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		label.z_as_relative = false
		label.z_index = 3800
		add_child(label)
		BroodUI.style(label,damage_number_font_size,BroodUI.UP if is_healing else BroodUI.DOWN)
	elif _fades.has(is_healing):
		var previous: Tween = _fades[is_healing]
		if previous.get_total_elapsed_time() < damage_number_duration*.40:
			amount += float(label.get_meta("value",0.0))
		previous.kill()
	label.set_meta("value",amount)
	label.text = ("+" if is_healing else "-")+_format_amount(amount)
	label.modulate.a=1.
	label.size=label.get_combined_minimum_size()
	var side:=1. if is_healing else -1.
	label.position=damage_number_offset-label.size*.5+Vector2(side*(label.size.x*.5+12.),-24.)
	Foley.cue("heal" if is_healing else "hurt")
	var tween:=label.create_tween().set_parallel(true)
	_fades[is_healing]=tween
	tween.tween_property(label,"position:y",label.position.y-68.,damage_number_duration)
	tween.tween_property(label,"modulate:a",0.,damage_number_duration*.64).set_delay(damage_number_duration*.36)
	tween.finished.connect(label.queue_free)


func _format_amount(amount: float) -> String:
	return str(roundi(amount))
