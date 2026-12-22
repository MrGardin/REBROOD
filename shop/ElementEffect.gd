class_name ElementEffect extends RefCounted
var data: ElementData
func bind_data(element_data: ElementData) -> void:
	data = element_data
func on_hit(_attacker: Node2D, _victim: Node, _hit_position: Vector2, _damage: float, _critical: bool) -> void:
	pass
func on_dash_segment(_attacker: Node2D, _start: Vector2, _end: Vector2, _first: bool, _last: bool) -> void:
	pass

func on_attach(_unit: Node2D) -> void:
	pass

func on_detach(_unit: Node2D) -> void:
	pass

func on_tick(_unit: Node2D, _delta: float) -> void:
	pass

func modify_damage(_unit: Node2D, _victim: Node, amount: float, _critical: bool) -> float:
	return amount
