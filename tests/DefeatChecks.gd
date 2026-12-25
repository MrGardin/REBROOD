extends Node
## Run with godot --headless --fixed-fps 60 res://tests/DefeatChecks.tscn
const BOT := preload("res://units/robots/tierA/TierA.tscn")
var failures := 0
var assertions := 0

func check(ok: bool, label: String) -> void:
	assertions += 1
	if not ok:
		failures += 1
		push_error(label)

func click(button: Control) -> void:
	var event := InputEventMouseButton.new()
	event.position = button.get_global_rect().get_center()
	event.button_index = MOUSE_BUTTON_LEFT
	for down in [true, false]:
		event.pressed = down
		get_viewport().push_input(event, true)

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	await get_tree().process_frame
	seed(521)
	RunSession.start_new_run()
	var game = preload("res://game/scenes/Game.tscn").instantiate()
	game.forage.forced=0 # Exercise the original coverage path deterministically.
	get_tree().root.add_child(game)
	get_tree().current_scene = game
	await get_tree().process_frame
	while game.hatching or not game.wave_manager.is_wave_running: await get_tree().process_frame
	game.forage.dismiss()
	var hud = game.game_hud._left_panel
	check(hud.exp_bar.get_node("Badge").texture == preload("res://art/game/experience.png"), "experience star")
	check(hud.hp_bar.get_node("Badge").get_rect().get_center().y < HUDTheme.HP_BAR_H / 2, "heart raised")
	game.wave_manager._finish_wave()
	while not game._shop_instance or game._shop_instance._busy: await get_tree().process_frame
	RunSession.coins=40
	var shop = game._shop_instance
	await shop._purchase_element(0)
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = true
	await shop._modifier_input(event, 0)
	await shop._modifier_input(event, 0)
	check(ElementInventory.get_owned_ids().size() == 1 and RunSession.purchased_orbs.size() == 1, "only successful purchases")
	var prizes: Array[Dictionary] = []
	for i in 6: prizes.append(MutationSockets.roll(1))
	shop._slots_controller.receive_prizes(prizes)
	await shop._modifier_input(event, 1)
	check(RunSession.purchased_orbs.size() == 2, "reserve purchase, no prizes")
	await shop._on_continue_pressed()
	while game._shop_transition_in_progress: await get_tree().process_frame
	var q = game.forage
	q.dismiss()
	q.elapsed = q.duration * 0.75
	preload("res://tests/NectarRoute.gd").complete(q)
	check(RunSession.quests_completed == 1 and RunSession.current_wave == 2, "completed and skipped quests")
	var bot = BOT.instantiate()
	bot.add_to_group("wave_spawned_enemies")
	game.add_child(bot)
	bot.runtime_stats.take_damage(5000)
	check(RunSession.robots_destroyed == 1, "kill counted")
	RunSession.coins=99
	for data in ElementInventory.get_catalog(): ElementInventory.purchase(data)
	var stats: QueenRuntimeStats = game._get_queen_stats()
	stats.add_experience(6)
	stats.set_health(12)
	var killer = BOT.instantiate()
	killer.position = game.queen.position
	killer.rank = 1
	game.add_child(killer)
	for i in 12:
		await get_tree().process_frame
		if game.has_node("UI/Results/Defeat"): break
	check(stats.is_dead() and get_tree().paused and RunSession.defeated, "lethal physics contact")
	if not stats.is_dead():
		Score.shutdown(1)
		return
	var screen = game.get_node("UI/Results/Defeat")
	check(screen.hit.rank == 1 and screen.hit.damage == 90 and screen.hit.portrait == killer.visual.texture, "fatal attacker and armor")
	check(screen.level == stats.level and screen.level == 2, "queen level")
	check(screen.pages == 2 and screen.items.size() >= 14, "purchase pages")
	check(not game.wave_manager.is_wave_running and not RunSession.finish_wave(2, {}), "no shop after death")
	check(not game.game_hud._responsive_root.visible and screen.can_process(), "results active while frozen")
	stats.take_damage(999)
	var esc := InputEventKey.new()
	esc.keycode = KEY_ESCAPE
	esc.pressed = true
	get_viewport().push_input(esc)
	await get_tree().process_frame
	check(not LocaleManager._menu.visible and game.get_node("UI/Results").get_child_count() == 1, "exclusive results")
	click(screen.get_node("Next"))
	check(screen.page == 1, "next purchase page")
	click(screen.get_node("Prev"))
	check(screen.page == 0, "previous purchase page")
	click(screen.get_node("Retry"))
	await get_tree().scene_changed
	game = get_tree().current_scene
	await get_tree().process_frame
	while game.hatching or not game.wave_manager.is_wave_running: await get_tree().process_frame
	check(not get_tree().paused and not RunSession.defeated and game.wave_manager.is_wave_running, "retry")
	check(RunSession.quests_completed == 0 and RunSession.robots_destroyed == 0 and RunSession.current_wave == 1, "new counters")
	check(ElementInventory.get_owned_ids().is_empty() and RunSession.purchased_orbs.is_empty(), "new purchases")
	game.forage.dismiss()
	game._get_queen_stats().set_health(0)
	await get_tree().process_frame
	screen = game.get_node("UI/Results/Defeat")
	check(screen.items.is_empty() and screen.hit.is_empty() and not screen.has_node("Next"), "first wave and unknown source")
	click(screen.get_node("Home"))
	await get_tree().scene_changed
	check(not get_tree().paused and get_tree().current_scene.is_in_group("title_screen"), "home")
	print("DEFEAT CHECKS ", assertions, " failures=", failures)
	Score.shutdown(1 if failures else 0)
