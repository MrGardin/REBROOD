extends Resource
class_name SwarmStatsData




@export_group("Combat")
@export var damage: float = 1.0
@export_range(0.0, 1000.0, 1.0) var attack_range: float = 24.0
## Количество атак в секунду.
@export_range(0.1, 20.0, 0.1) var attack_speed: float = 1.0

@export_group("Movement")
@export var move_speed: float = 180.0


func get_attack_interval() -> float:
	return 1.0 / attack_speed
