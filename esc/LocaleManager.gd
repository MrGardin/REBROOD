extends CanvasLayer
## Always-processing modal. The current game and shop remain in the scene tree.
const W = preload("res://menu/Widgets.gd")
const BroodPopup = preload("res://menu/Popup.gd")
const LANGS := ["ru","en","zh_CN"]
const NAMES := ["Русский","English","简体中文"]
var settings_path := "user://settings.cfg"
const SIZES := [Vector2i(960,540),Vector2i(1152,648),Vector2i(1280,720),Vector2i(1366,768),
	Vector2i(1440,810),Vector2i(1600,900),Vector2i(1920,1080),Vector2i(2560,1440),Vector2i(3840,2160)]
var locale := "ru"
var _dictionary := {}
var config := ConfigFile.new()
var _menu := ColorRect.new()
var panel
var page := ""
var desktop := false
var modes := [Vector2i.ZERO]
var resolution := 0
var music := 6
var effects := 9
var previous_focus: WeakRef
var was_paused := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 150
	var chinese := FontVariation.new()
	chinese.base_font = load("res://localization/fonts/NotoSansSC[wght].ttf")
	chinese.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("weight"): 750}
	var fonts: Array[Font] = [chinese]
	BroodUI.FONT.set("fallbacks",fonts)
	# Test and capture scenes must not rewrite the player’s preferences.
	if OS.has_feature("editor") and Array(OS.get_cmdline_args()).any(func(arg): return "tests/" in arg.replace("\\","/")):
		settings_path = "user://preview-settings.cfg"
	else:
		config.load(settings_path)
	var code := str(config.get_value("language","locale","ru"))
	_load_locale(code if code in LANGS else "ru")
	music = clampi(int(config.get_value("mix","music",6)),0,10)
	effects = clampi(int(config.get_value("mix","effects",9)),0,10)
	_mix()
	desktop = DisplayServer.get_name()!="headless"
	var win := get_window()
	var bounds := DisplayServer.screen_get_usable_rect(win.current_screen).size if desktop else Vector2i(1920,1080)
	for s in SIZES:
		if s.x<=bounds.x and s.y<=bounds.y: modes.append(s)
	if config.has_section_key("video","size"):
		resolution = maxi(0,modes.find(config.get_value("video","size")))
		_apply_display()
	else:
		_sync_display()
	_menu.name = "Modal"
	_menu.color = Color(.055,.022,.06,.53)
	_menu.mouse_filter = Control.MOUSE_FILTER_STOP
	_menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_menu.hide()
	add_child(_menu)
	_menu.resized.connect(_layout)

func _sync_display() -> void:
	if get_window().mode == Window.MODE_WINDOWED:
		resolution = maxi(0,modes.find(get_window().size))
		if resolution==0:
			modes.append(get_window().size)
			resolution = modes.size()-1
	else: resolution = 0

func _apply_display() -> void:
	if not desktop: return
	var win := get_window()
	if resolution==0:
		win.mode = Window.MODE_FULLSCREEN
	else:
		var rect := DisplayServer.screen_get_usable_rect(win.current_screen)
		win.mode = Window.MODE_WINDOWED
		win.size = modes[resolution]
		win.position = rect.get_center()-win.size/2

func _mix() -> void:
	for bus in ["Music","SFX"]:
		var amount := music if bus=="Music" else effects
		var index := AudioServer.get_bus_index(bus)
		AudioServer.set_bus_mute(index,amount==0)
		AudioServer.set_bus_volume_db(index,linear_to_db(maxf(.001,amount*.1)))

func _load_locale(code: String) -> void:
	var data = JSON.parse_string(FileAccess.get_file_as_string("res://esc/locales/%s.json"%code))
	if data is Dictionary:
		locale = code
		_dictionary = data
		TranslationServer.set_locale(locale)

func text(key: String) -> String:
	return str(_dictionary.get(key,key))

func _select_locale(code: String) -> void:
	if not code in LANGS: return
	_load_locale(code)
	config.set_value("language","locale",locale)
	_save()
	_refresh_scene_tree(get_tree().root)
	if page=="settings": _refresh()

func _save() -> void:
	if config.save(settings_path)!=OK: push_warning("Settings could not be saved")

func _refresh_scene_tree(node: Node) -> void:
	if node.has_method("_retranslate_interface"): node.call("_retranslate_interface")
	for child in node.get_children(): _refresh_scene_tree(child)

func _title() -> bool:
	return get_tree().get_first_node_in_group("title_screen")!=null

func _input(e: InputEvent) -> void:
	var escape: bool = e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_ESCAPE
	var right: bool = e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_RIGHT
	if escape or (_menu.visible and right):
		get_viewport().set_input_as_handled()
		if _menu.visible: back()
		elif get_tree().get_nodes_in_group("outfit_picker").any(func(p): return p.visible):
			get_tree().call_group("outfit_picker","close")
		elif _title(): get_tree().call_group("title_screen","_close_guide")
		else: pause_game()

func _open(mode: String, dimensions: Vector2) -> void:
	if not _menu.visible:
		var focused := get_viewport().gui_get_focus_owner()
		previous_focus = weakref(focused) if focused else null
		was_paused = get_tree().paused
		get_tree().call_group("mutation_drag","cancel_drag")
		get_tree().call_group("shop_hover","hide")
		get_tree().paused = true
		_menu.show()
		get_tree().call_group("wave_quest","set_overlay",true)
	if is_instance_valid(panel):
		panel.hide()
		panel.queue_free()
	page = mode
	panel = BroodPopup.new()
	panel.size = dimensions
	_menu.add_child(panel)
	_layout()
	Foley.cue("deal")
	var fade = panel.create_tween()
	fade.tween_property(panel,"modulate:a",1.0,.13).from(.3)

func _layout() -> void:
	if not is_instance_valid(panel): return
	var screen := get_viewport().get_visible_rect().size
	var k := minf(screen.x/1390.0,screen.y/850.0)
	panel.scale = Vector2.ONE*k
	var extent: Vector2 = panel.size
	if panel.has_node("QuestCard"): extent.x += 664
	panel.position = ((screen-extent*k)*.5).round()

func _button(area: Rect2,key: String,color: Color,icon: String,action: Callable,fs:=25) -> Button:
	var b = W.make(panel,area,key,color,fs,icon,action)
	b.caption = text(key)
	return b

func pause_game() -> void:
	if _title() or RunSession.run_completed: return
	_open("pause",Vector2(432,384))
	panel.heading = text("SHOP_PAUSE")
	var q := get_tree().get_first_node_in_group("wave_quest")
	if q and (q.visible or (q.finished and q.manager.is_wave_running)) and not RunSession.shop_pending:
		var card := preload("res://game/quests/QuestCard.gd").new()
		panel.add_child(card)
		card.setup(q,false)
		card.position = Vector2(466,0)
		_layout()
	_button(Rect2(40,111,352,68),"RESUME",W.GREEN,"play",resume).grab_focus()
	_button(Rect2(40,196,352,62),"SETTINGS",W.COPPER,"settings",settings)
	_button(Rect2(40,275,352,62),"LEAVE",W.BERRY,"quit",_confirm,23)

func _confirm() -> void:
	_open("confirm",Vector2(530,366))
	panel.heading = text("CONFIRM")
	panel.prompt = text("LOSS")
	_button(Rect2(65,171,400,62),"BACK",W.GREEN,"back",pause_game).grab_focus()
	_button(Rect2(65,253,400,62),"LEAVE",W.BERRY,"quit",_leave)

func _leave() -> void:
	resume()
	get_tree().change_scene_to_file("res://menu/Title.tscn")

func resume() -> void:
	_menu.hide()
	get_tree().call_group("wave_quest","set_overlay",false)
	page = ""
	get_tree().paused = was_paused
	if previous_focus and is_instance_valid(previous_focus.get_ref()):
		previous_focus.get_ref().grab_focus()
	Foley.cue("return")

func back() -> void:
	if page=="pause" or _title(): resume()
	else: pause_game()

func settings() -> void:
	_open("settings",Vector2(710,565))
	if desktop: _sync_display()
	for i in 4:
		for step in [-1,1]:
			var arrow := "left" if step<0 else "right"
			var b := W.make(panel,Rect2(277 if step<0 else 616,117+i*88,61,57),arrow+str(i),W.COPPER,27,arrow,adjust.bind(i,step))
			if step==1 and i==0: b.grab_focus()
	_button(Rect2(182,461,346,63),"BACK",W.GREEN,"back",back)
	_refresh()

func _refresh() -> void:
	panel.heading = text("SETTINGS")
	panel.fields = [text("LANG"),text("DISPLAY"),text("MUSIC"),text("SFX")]
	var s: Vector2i = modes[resolution]
	panel.values = [NAMES[LANGS.find(locale)],text("FULL") if resolution==0 else "%d x %d"%[s.x,s.y],str(music*10)+"%",str(effects*10)+"%"]
	panel.meters = [music,effects]
	var button = panel.get_node("BACK")
	button.caption = text("BACK")
	button.queue_redraw()
	panel.queue_redraw()

func adjust(row: int, step: int) -> void:
	match row:
		0:
			_select_locale(LANGS[posmod(LANGS.find(locale)+step,LANGS.size())])
			return
		1:
			resolution = posmod(resolution+step,modes.size())
			_apply_display()
			config.set_value("video","size",modes[resolution])
		2,3:
			if row==2: music = clampi(music+step,0,10)
			else: effects = clampi(effects+step,0,10)
			_mix()
			config.set_value("mix","music",music)
			config.set_value("mix","effects",effects)
	_save()
	_refresh()
