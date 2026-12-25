extends Node
func shot(name: String) -> void:
	await get_tree().create_timer(.42).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("user://"+name+".png")
func _ready() -> void:
	process_mode=Node.PROCESS_MODE_ALWAYS
	await get_tree().process_frame
	var t = load("res://menu/Title.tscn").instantiate()
	get_tree().root.add_child(t)
	get_tree().current_scene=t
	await shot("title")
	LocaleManager.settings()
	await shot("opts")
	LocaleManager._select_locale("zh_CN")
	await shot("zh")
	LocaleManager.back()
	await shot("zhTitle")
	t._start()
	await get_tree().scene_changed
	await get_tree().process_frame
	get_tree().current_scene.cards[0].pressed.emit()
	await get_tree().scene_changed
	while get_tree().current_scene.hatching: await get_tree().process_frame
	await shot("zhGame")
	LocaleManager.pause_game()
	await shot("pause")
	LocaleManager.resume()
	var g = get_tree().current_scene
	g.wave_manager._finish_wave()
	while not g._shop_instance or g._shop_instance._busy: await get_tree().process_frame
	await shot("shopChina")
	LocaleManager._select_locale("en")
	await shot("shopEn")
	LocaleManager._select_locale("ru")
	await shot("shopRu")
	Score.shutdown()
