class_name Queen
extends CharacterBody2D

@onready var runtime_stats: QueenRuntimeStats = $QueenRuntimeStats


func take_damage(amount: float) -> float:
	if runtime_stats == null or not is_instance_valid(runtime_stats):
		return 0.0
	return runtime_stats.take_damage(amount)


func heal(amount: float) -> float:
	if runtime_stats == null or not is_instance_valid(runtime_stats):
		return 0.0
	return runtime_stats.heal(amount)
