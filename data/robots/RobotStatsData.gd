extends Resource
class_name RobotStatsData

@export_group("Health")
@export_range(1.0, 100000.0, 1.0) var max_health: float = 100.0

@export_group("Combat")
@export var damage: float = 10.0
@export var armor: float = 0.0

@export_group("Rewards")
@export var experience_reward: int = 0

@export_group("Movement")
@export var move_speed: float = 100.0
