extends RefCounted
class_name SwarmBehavior

# Instanced per unit. Keep transient state here, never on the shared resource.
var data: ElementData
var emits_trail := false
var idle_height := 0.0
var allow_pulse := true

func enter(_unit) -> void:
	pass

func tick(_unit, _delta: float) -> void:
	pass

func leave(_unit) -> void:
	pass
