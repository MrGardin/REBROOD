extends ElementEffect
class_name FireEffect

const BURN_SCRIPT: Script = preload("res://effects/FireBurn.gd")


func on_hit(
	attacker: Node2D, victim: Node, _hit_position: Vector2, _damage: float, _critical: bool
) -> void:
	if (
		not is_instance_valid(attacker)
		or not attacker.is_inside_tree()
		or not is_instance_valid(victim)
		or data == null
	):
		return
	if not RobotChaser.targetable(victim.get_parent()) or not victim.has_method("take_damage") or float(victim.get("health")) <= 0.0:
		return

	# Both Grublet and Dragonfly expose the same SwarmRuntimeStats as `stats`.
	var attack_damage := 0.0
	if "stats" in attacker:
		var attacker_stats: Variant = attacker.get("stats")
		if attacker_stats is Object and "damage" in attacker_stats:
			attack_damage = maxf(float(attacker_stats.get("damage")), 0.0)
	if attack_damage <= 0.0:
		return

	var fraction := float(data.parameters.get("damage_fraction", 0.25))
	var duration := float(data.parameters.get("duration", 3.0))
	var interval := float(data.parameters.get("tick_interval", 0.5))
	var tint: Color = data.parameters.get("burn_color", Color(1.0, 0.31, 0.025, 0.92))
	Foley.cue("fire")
	BURN_SCRIPT.apply_to(victim, attacker, attack_damage * fraction, duration, interval, tint)
