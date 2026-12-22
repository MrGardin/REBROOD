extends Resource
class_name QueenStatsData

@export_group("Vitals")
@export var max_health: float = 10.0
@export var health_regen: float = 0.0
@export_range(0.0, 1000.0, 1.0) var armor: float = 0.0

@export_group("Movement")
@export var move_speed: float = 180.0

@export_group("Spawning")
@export var spawn_after_time: float = 5.0

@export_group("Utility")
@export var pickup_range: float = 80.0
@export var luck: float = 0.0

@export_group("Progression")
@export_range(1, 999, 1) var level: int = 1
@export var starting_experience: int = 0

@export_group("Economy")
@export var starting_rot: int = 0
