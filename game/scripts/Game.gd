extends Node2D

@export_file("*.tscn") var shop_scene_path: String = "res://shop/Shop.tscn"

@onready var queen: Node2D = $Queen
@onready var wave_manager: WaveManager = get_node_or_null("WaveManager") as WaveManager
@onready var enemy_spawner: EnemyWaveSpawner = get_node_or_null("EnemyWaveSpawner") as EnemyWaveSpawner
@onready var game_camera: Camera2D = get_node_or_null("Camera2D") as Camera2D
@onready var game_hud: GameHUD = get_node_or_null("UI") as GameHUD

const ENEMIES_GROUP: StringName = &"enemies"
const ALLIES_GROUP: StringName = &"allies"
# Allow death animations to play before the final cleanup safety-net runs.
const CLEANUP_ANIMATION_GRACE: float = 1.0

@onready var _first_spawn := queen.global_position
var forage := preload("res://game/quests/Forage.gd").new()
var _packed_shop: PackedScene
var hatching := false
var bite := preload("res://game/cinematics/GrubletBite.tscn").instantiate()
var _cleanup_in_progress: bool = false
var _shop_transition_in_progress: bool = false
var _shop_instance: Control
var _queen_state_snapshot: Dictionary = {}


func _ready() -> void:
	# Keep all dependencies alive between visits, including the mutation catalogue.
	if ResourceLoader.exists(shop_scene_path):
		_packed_shop = load(shop_scene_path) as PackedScene
	if not _packed_shop or not _packed_shop.can_instantiate():
		shop_scene_path = "res://shop/Shop.tscn"
		_packed_shop = preload("res://shop/Shop.tscn")
	ElementInventory.get_catalog()
	add_child(bite)
	game_hud._responsive_root.add_child(forage)
	forage.setup(self,queen,wave_manager)
	forage.completed.connect(_forage_done)
	Score.start_battle()
	add_child(preload("res://scripts/ScanlineOverlay.gd").new())

	if not RunSession.run_initialized:
		RunSession.start_new_run()

	_get_queen_stats().died.connect(_on_queen_died)
	_restore_queen_state()

	if wave_manager != null and not wave_manager.wave_started.is_connected(_on_wave_started):
		wave_manager.wave_started.connect(_on_wave_started)

	if RunSession.run_completed or RunSession.shop_pending:
		return

	if RunSession.current_wave == 1 and wave_manager and not wave_manager.is_wave_running:
		_royal_hatch()
	else:
		_begin_combat()


func _begin_combat() -> void:
	_start_queen_logic()
	if wave_manager != null:
		if wave_manager.is_wave_running:
			_on_wave_started(
				wave_manager.get_current_wave_number(),
				wave_manager.get_wave_time_left()
			)
		else:
			wave_manager.start_wave.call_deferred()


func _royal_hatch() -> void:
	hatching = true
	var intro := preload("res://game/cinematics/RoyalHatch.tscn").instantiate()
	var previous := queen.process_mode
	queen.process_mode = PROCESS_MODE_DISABLED
	queen.hide()
	game_hud.hide()
	add_child(intro)
	intro.hatched.connect(_show_queen.bind(previous),CONNECT_ONE_SHOT)
	intro.play(queen,game_camera)


func _show_queen(previous: ProcessMode) -> void:
	queen.get_node("Visual").play(&"default")
	queen.show()
	queen.process_mode = previous
	game_hud.show()
	hatching = false
	_begin_combat()


func start_new_run() -> void:
	if hatching: return
	RunSession.start_new_run(RunSession.difficulty)
	$Queen/SwarmSpawner.suspended = false
	_cleanup_in_progress = false
	_shop_transition_in_progress = false
	_restore_queen_runtime_state()

	var stats: QueenRuntimeStats = _get_queen_stats()
	if stats != null:
		stats.load_starting_stats()
	_royal_hatch()


## Called by WaveManager when a wave timer expires. The Game scene stays alive;
## Shop is added as a temporary screen-space overlay so Field is never replaced.
func run_wave_end_cleanup(wave_number: int) -> void:
	if _cleanup_in_progress or RunSession.run_completed:
		return

	_cleanup_in_progress = true
	var end_stats := _get_queen_stats()
	var saved_hp := float(end_stats.health)/maxf(1.,end_stats.max_health)
	var kills := RunSession.robots_destroyed
	forage.stop(wave_number)
	_stop_queen_logic()
	$Queen/QueenWASD.input_enabled = false
	queen.velocity = Vector2.ZERO
	$Queen/SwarmSpawner.suspended = true
	$Queen/SwarmSpawner._stop_spawning()
	# Prevent the spawner from replenishing units during their short despawn window.
	if enemy_spawner != null:
		enemy_spawner.suspend_combat(RunSession.final_stop)

	# Keep references even if an individual despawn script removes itself from
	# groups while its death effect is playing. Also find swarm units by their
	# SwarmRuntimeStats node so egg reskins are included even if not group-tagged.
	get_tree().call_group("brood_eggs", "queue_free")
	get_tree().call_group("active_grublet_slime_puddles", "queue_free")
	get_tree().call_group("spark_links", "queue_free")
	var brood_field := get_node_or_null("BroodArena")
	if brood_field: brood_field.queue_free()
	var units_to_remove: Array[Node] = _collect_units_for_cleanup()
	for unit in units_to_remove:
		if not is_instance_valid(unit) or unit.is_queued_for_deletion():
			continue

		_suppress_drops_on(unit)

		# Robots keep their own normal death/despawn animation path.
		if unit.has_method("cleanup_despawn"):
			unit.call("cleanup_despawn")
			continue

		if _find_swarm_stats_recursive(unit) == null:
			_cleanup_unit_fast(unit,true)

	await get_tree().create_timer(CLEANUP_ANIMATION_GRACE, false).timeout
	if RunSession.defeated: return
	# A disappearing or disabled combat node may never emit expired. Use a
	# bounded wait measured in unpaused physics frames instead of a signal.
	var grace := SwarmRuntimeStats.LIFETIME-CLEANUP_ANIMATION_GRACE+.1
	while grace>0:
		var live := false
		for unit in units_to_remove:
			if not is_instance_valid(unit) or unit.is_queued_for_deletion(): continue
			var swarm := _find_swarm_stats_recursive(unit)
			if swarm and not swarm._expiration_emitted:
				live = true
				break
		if not live: break
		await get_tree().physics_frame
		if RunSession.defeated: return
		if not get_tree().paused: grace -= get_physics_process_delta_time()

	# Safety net for any unit whose death/despawn effect did not free itself.
	for unit in units_to_remove:
		if is_instance_valid(unit) and not unit.is_queued_for_deletion():
			_cleanup_unit_fast(unit, true)
	if enemy_spawner != null:
		enemy_spawner.stop_wave()
	_cleanup_units_in_group_instant(ENEMIES_GROUP, true)
	_cleanup_units_in_group_instant(ALLIES_GROUP, true)

	if not RunSession.final_stop: _heal_queen_to_full()
	var queen_snapshot: Dictionary = {}
	var stats: QueenRuntimeStats = _get_queen_stats()
	if stats != null:
		queen_snapshot = stats.get_run_snapshot()

	var has_next_wave: bool = RunSession.finish_wave(wave_number, queen_snapshot, saved_hp, kills)
	if has_next_wave:
		await _open_shop_overlay()
	else:
		if RunSession.run_completed: _victory()
		_cleanup_in_progress = false


func _open_shop_overlay() -> void:
	if _shop_transition_in_progress:
		return
	if shop_scene_path.is_empty():
		push_error("Game: не задан shop_scene_path.")
		_cleanup_in_progress = false
		return
	if game_camera == null or not is_instance_valid(game_camera):
		push_error("Game: узел Camera2D не найден.")
		_cleanup_in_progress = false
		return

	_shop_transition_in_progress = true
	_hide_and_suspend_queen()
	# Keep the actual GroundFog node visible during the camera zoom-out.
	# Shop's own duplicate Fog is hidden below when the overlay is instantiated.

	if game_hud != null and is_instance_valid(game_hud):
		await game_hud.animate_for_shop(false)

	var packed_shop := _packed_shop
	if packed_shop == null:
		push_error("Game: не удалось загрузить магазин '%s'." % shop_scene_path)
		_restore_queen_runtime_state()
		if game_hud != null and is_instance_valid(game_hud):
			await game_hud.animate_for_shop(true)
		_shop_transition_in_progress = false
		_cleanup_in_progress = false
		return

	_shop_instance = packed_shop.instantiate() as Control
	if _shop_instance == null:
		push_error("Game: корневой узел Shop должен быть Control.")
		_restore_queen_runtime_state()
		if game_hud != null and is_instance_valid(game_hud):
			await game_hud.animate_for_shop(true)
		_shop_transition_in_progress = false
		_cleanup_in_progress = false
		return

	# Configure before add_child(): _ready() runs synchronously on insertion.
	if _shop_instance.has_method("configure_embedded_shop"):
		_shop_instance.call("configure_embedded_shop", self)
	add_child(_shop_instance)
	if _shop_instance.has_method("prepare_for_entry"):
		_shop_instance.call("prepare_for_entry")
	var shop_fog := _shop_instance.get_node_or_null("Fog") as CanvasItem
	if shop_fog != null:
		shop_fog.visible = false

	# Pull back to show the actual, unchanged Field texture under the shop UI.
	# The Game/ GroundFog node remains visible and continues its normal shader motion.
	var duration: float = bite.begin(true,RunSession.current_wave)
	await game_camera.call("animate_to_shop_view", $Field, duration)
	if is_instance_valid(_shop_instance) and _shop_instance.has_method("play_entry"):
		await _shop_instance.call("play_entry")


## Invoked by the Continue button in an embedded Shop.
func close_shop_overlay(shop: Node) -> void:
	if not _shop_transition_in_progress or shop != _shop_instance:
		return

	if is_instance_valid(_shop_instance) and _shop_instance.has_method("play_exit"):
		await _shop_instance.call("play_exit")

	if is_instance_valid(_shop_instance):
		_shop_instance.queue_free()
	_shop_instance = null
	await get_tree().process_frame

	# Reposition before the camera samples its destination, with input still suspended.
	if not RunSession.final_stop: queen.global_position = _first_spawn
	if queen is CharacterBody2D: queen.velocity = Vector2.ZERO
	queen.reset_physics_interpolation()
	if game_camera != null and is_instance_valid(game_camera):
		var duration: float = .72 if RunSession.final_stop else bite.begin(false,RunSession.current_wave)
		await game_camera.call("animate_back_to_queen", duration)

	_restore_queen_state()
	RunSession.continue_from_shop()

	if game_hud != null and is_instance_valid(game_hud):
		await game_hud.animate_for_shop(true)

	_restore_queen_runtime_state()
	RunSession.outfit_changed.emit()
	$Queen/SwarmSpawner.suspended = false
	_shop_transition_in_progress = false
	_cleanup_in_progress = false
	$Queen/QueenWASD.input_enabled = true
	if RunSession.final_stop:
		RunSession.final_stop = false
		wave_manager.resume_final()
		forage.resume_garden()
		enemy_spawner.start_wave(RunSession.current_wave,true)
		if enemy_spawner.leader_down: final_victory()
	elif wave_manager != null:
		wave_manager.start_wave()


func _collect_units_for_cleanup() -> Array[Node]:
	var result: Array[Node] = []
	for group in [ENEMIES_GROUP, ALLIES_GROUP]:
		for unit in get_tree().get_nodes_in_group(group):
			if unit == null or not is_instance_valid(unit) or unit == queen or result.has(unit):
				continue
			result.append(unit)

	# Include swarm units even when their root is not in either cleanup group.
	if get_tree().current_scene != null:
		_collect_swarm_units_recursive(get_tree().current_scene, result)
	return result


func _collect_swarm_units_recursive(node: Node, result: Array[Node]) -> void:
	if node == null or not is_instance_valid(node):
		return

	if node is SwarmRuntimeStats:
		var swarm_unit: Node = node.get_parent()
		if (
			swarm_unit != null
			and is_instance_valid(swarm_unit)
			and swarm_unit != queen
			and not result.has(swarm_unit)
		):
			result.append(swarm_unit)

	for child in node.get_children():
		_collect_swarm_units_recursive(child, result)


func _find_swarm_stats_recursive(node: Node) -> SwarmRuntimeStats:
	if node == null or not is_instance_valid(node):
		return null
	if node is SwarmRuntimeStats:
		return node as SwarmRuntimeStats
	for child in node.get_children():
		var found := _find_swarm_stats_recursive(child)
		if found != null:
			return found
	return null


func _forage_done() -> void:
	if _cleanup_in_progress or not wave_manager.is_wave_running: return
	if RunSession.prize_wave == RunSession.current_wave: return
	RunSession.family.quest=forage.kind
	RunSession.family.celebrate=2.2
	RunSession.quests_completed += 1
	RunSession.prize_wave = RunSession.current_wave
	if RunSession.current_wave == RunSession.TOTAL_WAVES:
		RunSession.final_stop = true
		wave_manager.is_wave_running = false
		wave_manager.set_process(false)
		run_wave_end_cleanup(RunSession.current_wave)

func _on_wave_started(wave_number: int, _duration: float) -> void:
	forage.start(wave_number,_duration)
	if enemy_spawner != null:
		enemy_spawner.start_wave(wave_number)


func _restore_queen_state() -> void:
	var stats: QueenRuntimeStats = _get_queen_stats()
	if stats == null:
		return
	var snapshot: Dictionary = RunSession.get_queen_snapshot()
	if not snapshot.is_empty():
		stats.apply_run_snapshot(snapshot)


func _get_queen_stats() -> QueenRuntimeStats:
	if queen == null or not is_instance_valid(queen):
		return null
	return queen.get_node_or_null(^"QueenRuntimeStats") as QueenRuntimeStats


func _start_queen_logic() -> void:
	if queen == null or not is_instance_valid(queen):
		return
	if queen.has_method("start_combat_logic"):
		queen.call("start_combat_logic")
	elif queen.has_method("resume_combat_logic"):
		queen.call("resume_combat_logic")


func _stop_queen_logic() -> void:
	if queen != null and is_instance_valid(queen) and queen.has_method("stop_combat_logic"):
		queen.call("stop_combat_logic")


func _heal_queen_to_full() -> void:
	var stats: QueenRuntimeStats = _get_queen_stats()
	if stats != null:
		stats.set_health(stats.max_health)


func _hide_and_suspend_queen() -> void:
	if queen == null or not is_instance_valid(queen):
		return
	_queen_state_snapshot.clear()
	_snapshot_and_disable_queen_subtree(queen)
	if queen is CanvasItem:
		(queen as CanvasItem).visible = false
	if queen is CollisionObject2D:
		(queen as CollisionObject2D).set_deferred("collision_layer", 0)
		(queen as CollisionObject2D).set_deferred("collision_mask", 0)


func _snapshot_and_disable_queen_subtree(node: Node) -> void:
	var state: Dictionary = {"process_mode": node.process_mode}
	if node is CanvasItem:
		state["visible"] = (node as CanvasItem).visible
	if node is CollisionObject2D:
		var collision := node as CollisionObject2D
		state["collision_layer"] = collision.collision_layer
		state["collision_mask"] = collision.collision_mask
	if node is Area2D:
		var area := node as Area2D
		state["monitoring"] = area.monitoring
		state["monitorable"] = area.monitorable
	if node is CollisionShape2D:
		state["shape_disabled"] = (node as CollisionShape2D).disabled
	if node is CollisionPolygon2D:
		state["polygon_disabled"] = (node as CollisionPolygon2D).disabled
	_queen_state_snapshot[node] = state
	node.process_mode = Node.PROCESS_MODE_DISABLED
	if node is CollisionObject2D:
		var collision := node as CollisionObject2D
		collision.set_deferred("collision_layer", 0)
		collision.set_deferred("collision_mask", 0)
	if node is Area2D:
		var area := node as Area2D
		area.set_deferred("monitoring", false)
		area.set_deferred("monitorable", false)
	if node is CollisionShape2D:
		(node as CollisionShape2D).set_deferred("disabled", true)
	if node is CollisionPolygon2D:
		(node as CollisionPolygon2D).set_deferred("disabled", true)
	for child in node.get_children():
		_snapshot_and_disable_queen_subtree(child)


func _restore_queen_runtime_state() -> void:
	if queen == null or not is_instance_valid(queen):
		return
	for node_variant in _queen_state_snapshot.keys():
		if not is_instance_valid(node_variant): continue
		var node := node_variant as Node
		if node == null or not is_instance_valid(node):
			continue
		var state: Dictionary = _queen_state_snapshot[node]
		node.process_mode = int(state.get("process_mode", Node.PROCESS_MODE_INHERIT))
		if node is CanvasItem and state.has("visible"):
			(node as CanvasItem).visible = bool(state["visible"])
		if node is CollisionObject2D:
			var collision := node as CollisionObject2D
			collision.collision_layer = int(state.get("collision_layer", collision.collision_layer))
			collision.collision_mask = int(state.get("collision_mask", collision.collision_mask))
		if node is Area2D:
			var area := node as Area2D
			area.monitoring = bool(state.get("monitoring", area.monitoring))
			area.monitorable = bool(state.get("monitorable", area.monitorable))
		if node is CollisionShape2D and state.has("shape_disabled"):
			(node as CollisionShape2D).disabled = bool(state["shape_disabled"])
		if node is CollisionPolygon2D and state.has("polygon_disabled"):
			(node as CollisionPolygon2D).disabled = bool(state["polygon_disabled"])
	_queen_state_snapshot.clear()
	_start_queen_logic()


func _cleanup_units_in_group_instant(group: StringName, suppress_drops: bool) -> void:
	for unit in get_tree().get_nodes_in_group(group):
		if unit == null or not is_instance_valid(unit):
			continue
		if unit == queen or unit.is_queued_for_deletion():
			continue
		_cleanup_unit_fast(unit, suppress_drops)


func _cleanup_unit_fast(unit: Node, suppress_drops: bool) -> void:
	if unit == null or not is_instance_valid(unit) or unit.is_queued_for_deletion():
		return
	if suppress_drops:
		_suppress_drops_on(unit)
	_notify_cleanup_components_recursive(unit)
	unit.remove_from_group(ENEMIES_GROUP)
	unit.remove_from_group(ALLIES_GROUP)
	_disable_node_tree_for_cleanup(unit)
	if unit is CanvasItem:
		(unit as CanvasItem).visible = false
	unit.queue_free()


func _notify_cleanup_components_recursive(node: Node) -> void:
	if node == null or not is_instance_valid(node):
		return
	if node.has_method("cleanup_for_wave_cleanup"):
		node.call("cleanup_for_wave_cleanup")
	for child in node.get_children():
		_notify_cleanup_components_recursive(child)


func _disable_node_tree_for_cleanup(node: Node) -> void:
	if node == null or not is_instance_valid(node):
		return
	_disable_single_node_for_cleanup(node)
	for child in node.get_children():
		_disable_node_tree_for_cleanup(child)


func _disable_single_node_for_cleanup(node: Node) -> void:
	node.set_process(false)
	node.set_physics_process(false)
	node.set_process_input(false)
	node.set_process_unhandled_input(false)
	node.set_process_unhandled_key_input(false)
	if node is Timer:
		(node as Timer).stop()
	elif node is AnimationPlayer:
		(node as AnimationPlayer).stop()
	elif node is AnimatedSprite2D:
		(node as AnimatedSprite2D).stop()
	elif node is GPUParticles2D:
		(node as GPUParticles2D).emitting = false
	elif node is CPUParticles2D:
		(node as CPUParticles2D).emitting = false
	elif node is AudioStreamPlayer:
		(node as AudioStreamPlayer).stop()
	elif node is AudioStreamPlayer2D:
		(node as AudioStreamPlayer2D).stop()
	elif node is CharacterBody2D:
		(node as CharacterBody2D).velocity = Vector2.ZERO
	elif node is RigidBody2D:
		var rb := node as RigidBody2D
		rb.linear_velocity = Vector2.ZERO
		rb.angular_velocity = 0.0
		rb.freeze = true
	elif node is Area2D:
		var area := node as Area2D
		area.monitoring = false
		area.monitorable = false
	elif node is CollisionObject2D:
		var collision := node as CollisionObject2D
		collision.set_deferred("collision_layer", 0)
		collision.set_deferred("collision_mask", 0)
	elif node is CollisionShape2D:
		(node as CollisionShape2D).set_deferred("disabled", true)
	elif node is CollisionPolygon2D:
		(node as CollisionPolygon2D).set_deferred("disabled", true)


func _suppress_drops_on(unit: Node) -> void:
	var drop_node: Node = unit.get_node_or_null(^"DropOnDeath")
	if drop_node != null and drop_node.has_method("suppress_drop"):
		drop_node.call("suppress_drop")
		return
	_suppress_drops_recursive(unit)


func _suppress_drops_recursive(node: Node) -> bool:
	if node == null or not is_instance_valid(node):
		return false
	if node.has_method("suppress_drop"):
		node.call("suppress_drop")
		return true
	for child in node.get_children():
		if _suppress_drops_recursive(child):
			return true
	return false

func _on_queen_died() -> void:
	if RunSession.run_completed or RunSession.shop_pending: return
	wave_manager.is_wave_running = false
	wave_manager.set_process(false)
	enemy_spawner.set_process(false)
	$Queen/QueenWASD.input_enabled = false
	RunSession.finish_defeat()
	get_tree().paused = true
	# Contact damage can arrive during a physics query.
	_show_results.call_deferred(false)


func _show_results(won: bool) -> void:
	if not RunSession.run_completed or game_hud.has_node("Results"): return
	if won: forage.stop(RunSession.current_wave)
	game_hud._responsive_root.hide()
	var shade := ColorRect.new()
	shade.name = "Results"
	shade.process_mode = Node.PROCESS_MODE_WHEN_PAUSED
	shade.color = Color("180c20ac")
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	game_hud.add_child(shade)
	var stats := _get_queen_stats()
	var screen := preload("res://game/scripts/ui/Defeat.gd").new()
	screen.setup(stats.level, stats.fatal_hit, won)
	shade.add_child(screen)


func final_victory() -> void:
	if RunSession.run_completed or RunSession.current_wave!=RunSession.TOTAL_WAVES: return
	if not wave_manager.is_wave_running or not enemy_spawner.leader_down: return
	wave_manager.is_wave_running=false
	wave_manager.set_process(false)
	enemy_spawner._wave_active=false
	enemy_spawner.set_process(false)
	RunSession.final_stop=false
	RunSession.finish_wave(RunSession.current_wave,_get_queen_stats().get_run_snapshot())
	_victory()

func _victory() -> void:
	get_tree().paused=true
	_show_results.call_deferred(true)
