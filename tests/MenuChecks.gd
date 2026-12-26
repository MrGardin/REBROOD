extends Node
## Run in a fresh user data directory. Exercises real button and Esc input.
var errors := 0
var n := 0

func check(ok: bool, message: String) -> void:
	n+=1
	if not ok:
		errors+=1
		push_error(message)

func esc() -> void:
	var e := InputEventKey.new()
	e.keycode = KEY_ESCAPE
	e.pressed = true
	get_viewport().push_input(e)
	e.pressed = false
	get_viewport().push_input(e)

func click(button: Control) -> void:
	var e := InputEventMouseButton.new()
	e.position = button.get_global_rect().get_center()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = true
	get_viewport().push_input(e,true)
	e.pressed = false
	get_viewport().push_input(e,true)

func wait(s: float) -> void:
	await get_tree().create_timer(s).timeout

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	await get_tree().process_frame
	var m = LocaleManager
	var title = preload("res://menu/Title.tscn").instantiate()
	get_tree().root.add_child(title)
	get_tree().current_scene = title
	await wait(.23)
	check(Score.current=="title","title audio")
	var art=title.art
	var target: Vector2=art.get_global_transform()*art.actors[0].p
	var before: int=art.actors[0].stage
	var tap:=InputEventMouseButton.new()
	tap.position=target
	tap.button_index=MOUSE_BUTTON_LEFT
	tap.pressed=true
	get_viewport().push_input(tap,true)
	tap.pressed=false
	get_viewport().push_input(tap,true)
	check(art.actors[0].stage!=before,"click a floating egg")
	click(title.buttons.SETTINGS)
	await wait(.18)
	check(m.page=="settings" and get_tree().paused,"title options")
	var initial: String = m.locale
	click(m.panel.get_node("right0"))
	check(initial!=m.locale and title.buttons.START.caption==m.text("START"),"title language")
	m._select_locale("ru")
	m.adjust(2,-1)
	m.adjust(3,-1)
	var file := ConfigFile.new()
	file.load(m.settings_path)
	check(file.get_value("mix","music")==m.music and file.get_value("mix","effects")==m.effects,"mix save")
	m.adjust(2,1)
	m.adjust(3,1)
	esc()
	check(not get_tree().paused and not m._menu.visible,"title back")
	click(title.buttons.START)
	await get_tree().scene_changed
	await get_tree().process_frame
	get_tree().current_scene.cards[0].pressed.emit()
	await get_tree().scene_changed
	var game = get_tree().current_scene
	var wave = game.wave_manager
	await get_tree().process_frame
	while game.hatching or not game.wave_manager.is_wave_running: await get_tree().process_frame
	game.forage.dismiss()
	await wait(1.17)
	esc()
	var at: float = wave.get_wave_time_left()
	var pos: Vector2 = game.queen.position
	check(m.page=="pause" and get_tree().paused,"game freeze")
	check(Score.current=="field" and Score.players.title.stream_paused,"crossfade")
	click(m.panel.get_node("SETTINGS"))
	await wait(.2)
	check(m.page=="settings","pause options")
	m._select_locale("en")
	check(game.find_child("QueenLabel",true,false).text=="QUEEN","hud queen")
	check(game.find_child("RowTitle",true,false).text=="COINS","hud wallet")
	var start_size = get_window().size
	if m.desktop:
		m.resolution = 0
		m.adjust(1,1)
		await wait(.3)
		print("Window ",start_size," to ",get_window().size)
		check(get_window().size==Vector2i(960,540),"window preset")
		m.adjust(1,1)
		await wait(.35)
		check(get_window().size==Vector2i(1152,648),"second preset")
	await wait(.4)
	check(wave.get_wave_time_left()==at and game.queen.position==pos,"simulation paused")
	esc()
	check(m.page=="pause" and get_tree().paused,"return to pause")
	click(m.panel.get_node("RESUME"))
	await wait(.24)
	check(wave.get_wave_time_left()<at and wave.get_wave_time_left()>at-.6,"resume exact moment")
	wave._finish_wave()
	await wait(.18)
	esc()
	await wait(1.15)
	check(not RunSession.shop_pending and not game._shop_instance,"cleanup paused")
	esc()
	while not game._shop_instance or game._shop_instance._busy: await get_tree().process_frame
	var shop = game._shop_instance
	await wait(1.0)
	var playhead: float = Score.players.field.get_playback_position()
	check(Score.current=="market" and Score.players.field.stream_paused,"market crossfade")
	await shop._purchase_element(0)
	var inventory = shop._slots_controller._inventory_items[0]
	click(shop._pause_icon)
	await wait(.2)
	check(m.page=="pause","market pause icon")
	m.settings()
	for code in m.LANGS:
		m._select_locale(code)
		check(shop._shop_title_label.text==m.text("SHOP_TITLE") and shop._slots_controller._upgrade_button_label.text==m.text("SHOP_UPGRADE"),"live shop")
		check(shop._totals.titles[0].text==m.text("STAT0"),"stats")
		for data in ElementInventory.get_catalog():
			shop._inspect.show_info(Vector2(80,80),.85,data,{},-1,true)
			check_card(shop._inspect)
		for j in 6:
			var r := MutationSockets.roll(1)
			if j<4: r.parameter=MutationSockets.PARAMETERS[j]
			else:
				r.kind="feed" if j==4 else "double"
				r.tier=1
			shop._inspect.show_info(Vector2(80,80),.85,null,r,-1,true)
			check_card(shop._inspect)
		for kind in Genes.BOOK:
			shop._inspect.show_info(Vector2(80,80),.85,null,Genes.make(kind),-1,true)
			check_card(shop._inspect)
			check(not Genes.title(Genes.make(kind)).begins_with("ITEM_") and not Genes.description(kind).begins_with("EFFECT_"),"localized "+kind)
		for n in 6:
			shop._inspect.show_info(Vector2(80,80),.85,null,Genes.number(n,2),-1,true)
			check_card(shop._inspect)
		for j in 11:
			for stage in ["STEP_A","STEP_B","STEP_C"]:
				check(not m.text(stage+str(j)).begins_with("STEP"),code+" lesson")
		shop._inspect.hide()
	m._select_locale("ru")
	esc()
	esc()
	check(inventory and inventory==shop._slots_controller._inventory_items[0] and RunSession.shop_pending,"preserve purchases")
	await shop._on_continue_pressed()
	while game._shop_transition_in_progress: await get_tree().process_frame
	await wait(1.1)
	check(Score.current=="field" and Score.players.market.stream_paused and Score.players.field.get_playback_position()>=playhead,"field music resumes")
	check(wave.is_wave_running and RunSession.current_wave==2,"game resumes")
	esc()
	click(m.panel.get_node("LEAVE"))
	check(m.page=="confirm","confirm abandoning")
	click(m.panel.get_node("LEAVE"))
	await get_tree().scene_changed
	check(get_tree().current_scene.name=="Title" and not get_tree().paused,"main menu")
	click(get_tree().current_scene.buttons.START)
	await get_tree().scene_changed
	await get_tree().process_frame
	get_tree().current_scene.cards[0].pressed.emit()
	await get_tree().scene_changed
	await wait(.25)
	check(RunSession.current_wave==1 and ElementInventory.get_equipped_elements().is_empty(),"new run reset")
	print("MENU CHECKS ",n," failures=",errors)
	Score.shutdown(1 if errors else 0)

func check_card(panel) -> void:
	var copy: String = " ".join(panel.rows)
	check(not "{" in copy and not "DESC_" in copy and not "TITLE_" in panel.title and not panel.emblems.is_empty(),panel.title+" translation and icon")
	for line in panel.layout: check(line[1]<=307,panel.title+" width")
