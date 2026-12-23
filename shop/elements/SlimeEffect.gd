extends ElementEffect
class_name SlimeEffect

const PUDDLE_SCRIPT := preload("res://effects/SlimePuddle.gd")

func on_hit(attacker: Node2D, _victim: Node, hit_position: Vector2, _damage: float, _critical: bool) -> void:
	if not is_instance_valid(attacker) or not attacker.is_inside_tree() or data == null:
		return
	if attacker.has_method("emits_trail") and attacker.call("emits_trail"):
		return # The dash paints the entire path, including misses.
	var existing := _find_puddle(attacker, hit_position)
	if existing != null:
		existing.z_index = int(data.parameters.get("z_index", -3999))
		existing.refresh_lifetime()
		return

	_spawn(attacker, hit_position)

func _spawn(attacker: Node2D, hit_position: Vector2) -> void:
	var tree := attacker.get_tree()
	# Keep the puddle in the world, not attached to a moving attacker.
	var root := tree.current_scene
	if root == null:
		root = attacker.get_parent()
	if root == null or root.is_queued_for_deletion():
		return
	Foley.cue("slime")
	var puddle := PUDDLE_SCRIPT.new()
	root.add_child(puddle)
	var slime_color: Color = data.parameters.get("color", Color("76d64b"))
	puddle.configure(
		hit_position,
		float(data.parameters.get("radius", 48.0)),
		float(data.parameters.get("duration", 3.0)),
		float(data.parameters.get("slow_fraction", 0.8)),
		slime_color,
		int(data.parameters.get("z_index", -3999))
	)

func _find_puddle(attacker: Node2D, hit_position: Vector2) -> SlimePuddle:
	var nearest_under_attacker: SlimePuddle = null
	var nearest_at_hit: SlimePuddle = null
	var best_attacker_sq := INF
	var best_hit_sq := INF
	var attacker_pos := attacker.global_position
	var world := attacker.get_world_2d()
	for node in attacker.get_tree().get_nodes_in_group(PUDDLE_SCRIPT.ACTIVE_GROUP):
		var puddle := node as SlimePuddle
		if puddle == null or puddle.is_queued_for_deletion() or puddle.get_world_2d() != world:
			continue
		var radius_sq := puddle.radius * puddle.radius
		var attacker_sq := puddle.global_position.distance_squared_to(attacker_pos)
		if attacker_sq <= radius_sq and attacker_sq < best_attacker_sq:
			nearest_under_attacker = puddle
			best_attacker_sq = attacker_sq
		var hit_sq := puddle.global_position.distance_squared_to(hit_position)
		if hit_sq <= radius_sq and hit_sq < best_hit_sq:
			nearest_at_hit = puddle
			best_hit_sq = hit_sq
	return nearest_under_attacker if nearest_under_attacker != null else nearest_at_hit

# Arc-length sampling, independent of frame rate and attacker overlap.
var _until_next := 0.0
func on_dash_segment(attacker: Node2D, start: Vector2, end: Vector2, first: bool, last: bool) -> void:
	var radius := maxf(4.0,float(data.parameters.get("radius",48.0)))
	var spacing := radius*0.65
	if first: _until_next = 0.0
	var length_px := start.distance_to(end)
	var dir := start.direction_to(end)
	while _until_next <= length_px:
		_stamp(attacker, start + dir*_until_next, spacing*0.20)
		_until_next += spacing
	_until_next -= length_px
	if last: _stamp(attacker,end,spacing*0.20)

func _stamp(attacker: Node2D, point: Vector2, merge_distance: float) -> void:
	for node in attacker.get_tree().get_nodes_in_group(PUDDLE_SCRIPT.ACTIVE_GROUP):
		var puddle := node as SlimePuddle
		if puddle == null or puddle.is_queued_for_deletion() or puddle.get_world_2d()!=attacker.get_world_2d(): continue
		if puddle.global_position.distance_squared_to(point) <= merge_distance*merge_distance:
			puddle.refresh_lifetime()
			return
	_spawn(attacker,point)
