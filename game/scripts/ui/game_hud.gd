class_name GameHUD
extends CanvasLayer


func _get_configuration_warnings() -> PackedStringArray:
	return []


const DESIGN_VIEWPORT: Vector2 = Vector2(1920.0, 1080.0)

var _root: Control
var _responsive_root: Control
var _wave_timer: HUDWaveTimer
var _left_panel: HUDLeftPanel
var _levelup_particles: GPUParticles2D

var _hp_last_value: float = -1.0
var _hp_sync_accum: float = 0.0
var _hp_signal_has_authoritative_values: bool = false

var _coins_shown: int = 0
var _coins_target: int = 0
var _coins_tween: Tween

var _wave_manager: Node = null
var _queen_stats: Node = null
var _run_state: Node = null
var _combat_hud_visible: bool = true

# Resting positions are captured after layout and used by the reversible
# shop transition. Store the timer widget itself (not its container-managed panel).
var _shop_home_positions: Dictionary = {}
var _shop_transition_tween: Tween
var _shop_transition_running: bool = false


func _ready() -> void:
	layer = 10
	add_to_group(&"main_hud")

	_root = Control.new()
	_root.name = "Root"
	_root.set_anchors_preset(Control.PRESET_FULL_RECT, true)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)

	_responsive_root = Control.new()
	_responsive_root.name = "ResponsiveHUD"
	_responsive_root.set_anchors_preset(Control.PRESET_TOP_LEFT, true)
	_responsive_root.position = Vector2.ZERO
	_responsive_root.size = DESIGN_VIEWPORT
	_responsive_root.pivot_offset = Vector2.ZERO
	_responsive_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_responsive_root)

	_wave_timer = HUDWaveTimer.new()
	_responsive_root.add_child(_wave_timer)

	_left_panel = HUDLeftPanel.new()
	_responsive_root.add_child(_left_panel)
	RunSession.coins_changed.connect(set_coins)
	set_coins(RunSession.coins)

	var viewport: Viewport = get_viewport()
	if viewport != null and not viewport.size_changed.is_connected(_update_responsive_layout):
		viewport.size_changed.connect(_update_responsive_layout)
	_update_responsive_layout()

	# Capture layout positions before the intro animation moves the panels.
	_shop_home_positions[_left_panel] = _left_panel.position
	_shop_home_positions[_wave_timer] = _wave_timer.position

	set_process(true)
	_connect_to_game.call_deferred()
	_intro_animate.call_deferred()


func _update_responsive_layout() -> void:
	if not is_instance_valid(_responsive_root):
		return
	var viewport: Viewport = get_viewport()
	if viewport == null:
		return
	var viewport_size: Vector2 = viewport.get_visible_rect().size
	if viewport_size.x <= 0.0 or viewport_size.y <= 0.0:
		return

	_responsive_root.size = DESIGN_VIEWPORT
	var fit_scale: float = minf(
		viewport_size.x / DESIGN_VIEWPORT.x,
		viewport_size.y / DESIGN_VIEWPORT.y
	)
	_responsive_root.scale = Vector2.ONE * fit_scale
	_responsive_root.position = (viewport_size - DESIGN_VIEWPORT * fit_scale) * 0.5


func _exit_tree() -> void:
	var viewport: Viewport = get_viewport()
	if viewport != null and viewport.size_changed.is_connected(_update_responsive_layout):
		viewport.size_changed.disconnect(_update_responsive_layout)


func _process(delta: float) -> void:
	if _wave_manager == null or not is_instance_valid(_wave_manager):
		_connect_wave_manager()
	if _queen_stats == null or not is_instance_valid(_queen_stats):
		_connect_queen_stats()
	if _run_state == null or not is_instance_valid(_run_state):
		_connect_run_state()

	_hp_sync_accum += delta
	if _hp_sync_accum >= 0.2:
		_hp_sync_accum = 0.0
		if not _hp_signal_has_authoritative_values:
			_sync_queen_health_from_stats(true)


func _intro_animate() -> void:
	_slide_in(_left_panel, Vector2(-40.0, 0.0))
	if _wave_timer != null:
		_slide_in(_wave_timer, Vector2(0.0, -34.0))


func _slide_in(node: Control, from_offset: Vector2) -> void:
	if node == null or not is_instance_valid(node):
		return
	var target_position: Vector2 = node.position
	node.position = target_position + from_offset
	node.modulate.a = 0.0
	var tween: Tween = create_tween().set_parallel(true)
	tween.tween_property(node, "position", target_position, 0.45).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(node, "modulate:a", 1.0, 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


## Slides the combat HUD away before the shop appears and reverses it when
## returning to combat. Move the HUDWaveTimer Control itself, not its panel,
## because the CenterContainer owns the panel's layout.
func animate_for_shop(show_hud: bool) -> void:
	# Ignore duplicate calls instead of killing an awaited Tween (a killed Tween
	# does not reliably emit `finished`, which could strand the caller).
	if _shop_transition_running:
		return

	var panels: Array[Control] = []
	if _left_panel != null and is_instance_valid(_left_panel):
		panels.append(_left_panel)
	if _wave_timer != null and is_instance_valid(_wave_timer):
		panels.append(_wave_timer)
	if panels.is_empty():
		return

	Foley.cue("open" if show_hud else "close")
	_shop_transition_running = true
	var tween := create_tween().set_parallel(true)
	_shop_transition_tween = tween
	for panel in panels:
		if not _shop_home_positions.has(panel):
			_shop_home_positions[panel] = panel.position
		var home: Vector2 = _shop_home_positions[panel]
		var travel := Vector2(-220.0, 0.0) if panel == _left_panel else Vector2(0.0, -130.0)
		panel.set_meta(&"shop_transition_visible", show_hud)

		if show_hud:
			panel.visible = true
			panel.position = home + travel
			panel.modulate.a = 0.0
			tween.tween_property(panel, "position", home, 0.42).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tween.tween_property(panel, "modulate:a", 1.0, 0.32).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		else:
			# Start from the stable home position, not a transient intro/fade offset.
			panel.visible = true
			tween.tween_property(panel, "position", home + travel, 0.36).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
			tween.tween_property(panel, "modulate:a", 0.0, 0.30).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)

	await tween.finished
	_shop_transition_running = false
	_shop_transition_tween = null
	for panel in panels:
		if not is_instance_valid(panel):
			continue
		panel.visible = show_hud
		if show_hud:
			panel.position = _shop_home_positions[panel]
	_combat_hud_visible = show_hud


func set_wave(wave: int) -> void:
	if _wave_timer != null:
		Foley.cue("wave")
		_wave_timer.set_wave(wave)


func set_timer_seconds(seconds: float) -> void:
	if _wave_timer != null:
		_wave_timer.set_timer_seconds(seconds)


func set_queen_hp(current: float, maximum: float) -> void:
	if _left_panel == null:
		return
	maximum = maxf(maximum, 1.0)
	current = clampf(current, 0.0, maximum)
	var ratio: float = current / maximum
	_left_panel.hp_bar.set_ratio(ratio)
	_left_panel.hp_bar.set_text("%s / %s" % [BroodUI.num(current,2),BroodUI.num(maximum,2)])
	if _hp_last_value >= 0.0 and current < _hp_last_value:
		_play_damage_flash()
	elif _hp_last_value >= 0.0 and current > _hp_last_value:
		_left_panel.hp_bar.flash(0.35)
	_hp_last_value = current


func _sync_queen_health_from_stats(silent: bool = true) -> void:
	if _left_panel == null or _hp_signal_has_authoritative_values:
		return
	var pair: Dictionary = _find_initial_health_pair()
	if pair.is_empty():
		return
	var current_health: float = float(pair["current"])
	var maximum_health: float = maxf(float(pair["maximum"]), 1.0)
	current_health = clampf(current_health, 0.0, maximum_health)
	if silent:
		_hp_last_value = current_health
		_left_panel.hp_bar.set_text("%s / %s" % [BroodUI.num(current_health,2),BroodUI.num(maximum_health,2)])
		_left_panel.hp_bar.snap_ratio(current_health / maximum_health)
	else:
		set_queen_hp(current_health, maximum_health)


func _find_initial_health_pair() -> Dictionary:
	var candidates: Array[Node] = []
	if _queen_stats != null and is_instance_valid(_queen_stats):
		candidates.append(_queen_stats)
		var queen_root: Node = _queen_stats.get_parent()
		if queen_root != null:
			_collect_nodes_recursive(queen_root, candidates)
	var best_pair: Dictionary = {}
	var best_score: int = 2147483647
	for candidate in candidates:
		if not is_instance_valid(candidate):
			continue
		var pair: Dictionary = _read_health_pair(candidate)
		if pair.is_empty():
			continue
		var score: int = 10
		if candidate == _queen_stats:
			score = 20
		if is_equal_approx(float(pair["maximum"]), 100.0):
			score += 5
		var node_name: String = str(candidate.name).to_lower()
		if node_name.contains("health") or node_name.contains("queen"):
			score -= 2
		if score < best_score:
			best_score = score
			best_pair = pair
	return best_pair


func _collect_nodes_recursive(node: Node, result: Array[Node]) -> void:
	if node == null:
		return
	if not result.has(node):
		result.append(node)
	for child in node.get_children():
		_collect_nodes_recursive(child, result)


func _read_health_pair(node: Node) -> Dictionary:
	var current_names: Array[StringName] = [&"current_health", &"health", &"current_hp", &"hp"]
	var maximum_names: Array[StringName] = [&"max_health", &"maximum_health", &"max_hp", &"health_max"]
	var property_names: Dictionary = {}
	for property_info in node.get_property_list():
		property_names[StringName(property_info["name"])] = true
	var current_value: Variant = null
	var maximum_value: Variant = null
	for property_name in current_names:
		if property_names.has(property_name):
			current_value = node.get(property_name)
			break
	for property_name in maximum_names:
		if property_names.has(property_name):
			maximum_value = node.get(property_name)
			break
	if current_value == null:
		for method_name in ["get_current_health", "get_health", "get_current_hp"]:
			if node.has_method(method_name):
				current_value = node.call(method_name)
				break
	if maximum_value == null:
		for method_name in ["get_max_health", "get_maximum_health", "get_max_hp"]:
			if node.has_method(method_name):
				maximum_value = node.call(method_name)
				break
	if current_value == null or maximum_value == null:
		return {}
	var current_health: float = float(current_value)
	var maximum_health: float = float(maximum_value)
	if maximum_health <= 0.0 or current_health < 0.0 or current_health > maximum_health:
		return {}
	return {"current": current_health, "maximum": maximum_health}


func _play_damage_flash() -> void:
	_left_panel.hp_bar.flash(0.6)
	_left_panel.hp_bar.burst_particles_at_front()
	_left_panel.hp_bar.pop_label(1.14)
	_left_panel.shake()


func set_experience(current: float, needed: float, level: int) -> void:
	if _left_panel == null:
		return
	needed = maxf(needed, 1.0)
	current = clampf(current, 0.0, needed)
	_left_panel.exp_bar.set_ratio(current / needed)
	_left_panel.exp_bar.level_number = maxi(level,1)
	_left_panel.exp_bar.set_text(LocaleManager.text("HUD_LEVEL_VALUE") % maxi(level, 1))


func flash_level_up(_new_level: int) -> void:
	if _left_panel == null:
		return
	Foley.cue("gain")
	_left_panel.exp_bar.flash(0.65)
	_left_panel.exp_bar.tween_colors(HUDTheme.COL_EXP_A, HUDTheme.COL_EXP_B, HUDTheme.COL_GOLD_HOT, HUDTheme.COL_GOLD, 0.55)
	_left_panel.exp_bar.pop_label_elastic(1.4)
	_spawn_levelup_burst()
	_left_panel.pulse_glow()


func _spawn_levelup_burst() -> void:
	if _levelup_particles == null or not is_instance_valid(_levelup_particles):
		_levelup_particles = HUDFactory.make_burst_particles(HUDTheme.COL_GOLD_HOT, 36)
		_responsive_root.add_child(_levelup_particles)
	if _left_panel != null and is_instance_valid(_left_panel):
		_levelup_particles.global_position = _left_panel.global_position + Vector2(HUDTheme.LEFT_PANEL_W * 0.45, 120.0)
		_levelup_particles.restart()
		_levelup_particles.emitting = true


func set_coins(amount: int) -> void:
	if _left_panel == null:
		return
	_coins_target = maxi(amount, 0)
	if _coins_target == _coins_shown:
		return
	if _coins_tween != null and _coins_tween.is_valid():
		_coins_tween.kill()
	var value_label: Label = _left_panel.coins_row.get_value_label()
	_coins_tween = create_tween()
	_coins_tween.tween_method(
		func(value: float) -> void:
			_coins_shown = int(round(value))
			if value_label != null:
				value_label.text = str(_coins_shown),
		float(_coins_shown),
		float(_coins_target),
		0.42
	).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	Foley.cue("coin")
	_left_panel.coins_row.pop_icon(1.15)
	_left_panel.coins_row.pop_value(1.15)


func set_population(_current: int, _maximum: int = 0) -> void:
	pass


func set_combat_hud_visible(should_show: bool) -> void:
	if should_show == _combat_hud_visible:
		return
	_combat_hud_visible = should_show
	if _wave_timer != null:
		_fade_panel(_wave_timer, should_show)
	_fade_panel(_left_panel, should_show)


func set_hud_visible(should_show: bool) -> void:
	if _wave_timer != null:
		_fade_panel(_wave_timer, should_show)
	_fade_panel(_left_panel, should_show)
	_combat_hud_visible = should_show


func _fade_panel(panel: Control, should_show: bool) -> void:
	if panel == null or not is_instance_valid(panel):
		return
	panel.set_meta(&"fade_target", should_show)
	var target_alpha: float = 1.0 if should_show else 0.0
	var tween: Tween = create_tween()
	tween.tween_property(panel, "modulate:a", target_alpha, 0.24).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	if should_show:
		panel.visible = true
	else:
		tween.tween_callback(func() -> void:
			if is_instance_valid(panel) and not bool(panel.get_meta(&"fade_target", true)):
				panel.visible = false
		)


func _connect_to_game() -> void:
	_connect_wave_manager()
	_connect_queen_stats()
	_connect_run_state()


func _connect_wave_manager() -> void:
	if _wave_manager != null and is_instance_valid(_wave_manager):
		return
	_wave_manager = _find_wave_manager()
	if _wave_manager == null:
		return
	if _wave_manager.has_signal("wave_started") and not _wave_manager.wave_started.is_connected(_on_wave_started):
		_wave_manager.wave_started.connect(_on_wave_started)
	if _wave_manager.has_signal("wave_time_changed") and not _wave_manager.wave_time_changed.is_connected(_on_wave_time_changed):
		_wave_manager.wave_time_changed.connect(_on_wave_time_changed)
	if _wave_manager.has_method("get_current_wave_number"):
		set_wave(int(_wave_manager.call("get_current_wave_number")))
	if _wave_manager.has_method("get_wave_time_left"):
		set_timer_seconds(float(_wave_manager.call("get_wave_time_left")))
	if "is_wave_running" in _wave_manager:
		set_combat_hud_visible(bool(_wave_manager.get("is_wave_running")))


func _connect_queen_stats() -> void:
	if _queen_stats != null and is_instance_valid(_queen_stats):
		return
	_queen_stats = _find_queen_stats()
	if _queen_stats == null:
		return
	if _queen_stats.has_signal("health_changed") and not _queen_stats.health_changed.is_connected(_on_queen_health_changed):
		_queen_stats.health_changed.connect(_on_queen_health_changed)
	_hp_last_value = -1.0
	_hp_signal_has_authoritative_values = false
	_sync_queen_health_from_stats(true)


func _connect_run_state() -> void:
	if _run_state != null and is_instance_valid(_run_state):
		return
	_run_state = get_node_or_null("/root/RunState")
	if _run_state == null:
		return
	if _run_state.has_signal("experience_changed") and not _run_state.experience_changed.is_connected(_on_experience_changed):
		_run_state.experience_changed.connect(_on_experience_changed)
	if _run_state.has_signal("level_up") and not _run_state.level_up.is_connected(_on_level_up):
		_run_state.level_up.connect(_on_level_up)
	if _run_state.has_signal("wave_ended") and not _run_state.wave_ended.is_connected(_on_wave_ended):
		_run_state.wave_ended.connect(_on_wave_ended)
	_pull_experience_from_run_state()
	if _left_panel != null:
		_left_panel.exp_bar.snap_ratio(_current_exp_ratio_snapshot())


func _pull_experience_from_run_state() -> void:
	if _run_state == null or not is_instance_valid(_run_state):
		return
	if not ("current_level" in _run_state and "current_experience" in _run_state):
		return
	var level: int = int(_run_state.get("current_level"))
	var current_experience: int = int(_run_state.get("current_experience"))
	var required_experience: int = 1
	if _run_state.has_method("experience_required_for_level"):
		required_experience = int(_run_state.call("experience_required_for_level", level))
	set_experience(float(current_experience), float(required_experience), level)


func _current_exp_ratio_snapshot() -> float:
	if _run_state == null or not is_instance_valid(_run_state):
		return 0.0
	if not ("current_level" in _run_state and "current_experience" in _run_state):
		return 0.0
	var level: int = int(_run_state.get("current_level"))
	var current_experience: float = float(_run_state.get("current_experience"))
	var required_experience: float = 1.0
	if _run_state.has_method("experience_required_for_level"):
		required_experience = maxf(float(_run_state.call("experience_required_for_level", level)), 1.0)
	return clampf(current_experience / required_experience, 0.0, 1.0)


func _on_wave_started(wave_number: int, duration: float) -> void:
	set_wave(wave_number)
	if wave_number == 0:
		set_timer_seconds(-1.0)
		set_combat_hud_visible(false)
		return
	set_timer_seconds(duration)
	set_combat_hud_visible(true)


func _on_wave_time_changed(time_left: float) -> void:
	if time_left >= 0.0:
		set_timer_seconds(time_left)


func _on_wave_ended(_wave_number: int) -> void:
	set_combat_hud_visible(false)


func _on_queen_health_changed(current: float, maximum: float) -> void:
	_hp_signal_has_authoritative_values = true
	set_queen_hp(current, maximum)


func _on_experience_changed(level: int, current_xp: int, xp_for_next: int) -> void:
	set_experience(float(current_xp), float(xp_for_next), level)


func _on_level_up(new_level: int) -> void:
	flash_level_up(new_level)



func _find_wave_manager() -> Node:
	var group_nodes: Array[Node] = get_tree().get_nodes_in_group(&"wave_manager")
	if group_nodes.size() > 0:
		return group_nodes[0]
	var scene: Node = get_tree().current_scene
	if scene != null:
		return scene.find_child("WaveManager", true, false)
	return null


func _find_queen_stats() -> Node:
	var group_nodes: Array[Node] = get_tree().get_nodes_in_group(&"queen")
	if group_nodes.size() > 0:
		var queen: Node = group_nodes[0]
		var stats: Node = queen.get_node_or_null("QueenRuntimeStats")
		if stats != null:
			return stats
	var scene: Node = get_tree().current_scene
	if scene != null:
		return scene.find_child("QueenRuntimeStats", true, false)
	return null
