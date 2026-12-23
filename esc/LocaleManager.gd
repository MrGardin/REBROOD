extends CanvasLayer
## Global language menu. Add as an Autoload named LocaleManager.

const LOCALE_FILES := {
	"ru": "res://esc/locales/ru.json",
	"zh_CN": "res://esc/locales/zh_CN.json",
}
const SETTINGS_PATH := "user://settings.cfg"

var locale: String = "ru"
var _dictionary: Dictionary = {}
var _shade: ColorRect
var _menu: Control
var _buttons: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 150
	_load_saved_locale()
	_load_dictionary()
	_build_menu()
	_apply_button_labels()
	_menu.hide()


func text(key: String) -> String:
	return str(_dictionary.get(key, key))


func _input(event: InputEvent) -> void:
	if event is InputEventKey:
		var key_event := event as InputEventKey
		if key_event.pressed and not key_event.echo and key_event.keycode == KEY_ESCAPE:
			Foley.cue("deal")
			_menu.visible = not _menu.visible
			get_viewport().set_input_as_handled()
			return
	if event is InputEventMouseButton and _menu.visible:
		var mouse_event := event as InputEventMouseButton
		if mouse_event.pressed and mouse_event.button_index == MOUSE_BUTTON_RIGHT:
			_menu.hide()
			get_viewport().set_input_as_handled()


func _load_saved_locale() -> void:
	var config := ConfigFile.new()
	if config.load(SETTINGS_PATH) == OK:
		var saved := str(config.get_value("language", "locale", "ru"))
		if LOCALE_FILES.has(saved):
			locale = saved


func _load_dictionary() -> void:
	_dictionary.clear()
	var path: String = LOCALE_FILES.get(locale, LOCALE_FILES["ru"])
	if not FileAccess.file_exists(path):
		push_error("LocaleManager: translation file missing: %s" % path)
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if parsed is Dictionary:
		_dictionary = parsed
	else:
		push_error("LocaleManager: invalid JSON translation file: %s" % path)


func _build_menu() -> void:
	_shade = ColorRect.new()
	_shade.name = "LanguageMenuShade"
	_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_shade.color = Color(0.015, 0.012, 0.025, 0.78)
	_shade.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_shade)
	_menu = _shade
	var center := CenterContainer.new()
	center.name = "LanguageMenuCenter"
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shade.add_child(center)
	var buttons_box := VBoxContainer.new()
	buttons_box.name = "LanguageButtons"
	buttons_box.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons_box.add_theme_constant_override("separation", 18)
	buttons_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(buttons_box)
	_add_language_button(buttons_box, "ru", "LANGUAGE_RUSSIAN")
	_add_language_button(buttons_box, "zh_CN", "LANGUAGE_CHINESE")


func _add_language_button(parent: VBoxContainer, code: String, label_key: String) -> void:
	var button := Button.new()
	button.name = "Language_%s" % code
	button.custom_minimum_size = Vector2(340.0, 76.0)
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	button.focus_mode = Control.FOCUS_NONE
	BroodUI.style(button,28)
	button.add_theme_stylebox_override("normal",BroodUI.box(Color("412f2c"),BroodUI.RIM,12,2,5))
	button.add_theme_stylebox_override("hover",BroodUI.box(Color("295055"),Color("95dfce"),12,2,5))
	button.add_theme_stylebox_override("pressed",BroodUI.box(BroodUI.INK,BroodUI.RIM,12))
	button.mouse_entered.connect(Foley.cue.bind("hover"))
	button.pressed.connect(_select_locale.bind(code))
	parent.add_child(button)
	_buttons[code] = {"button": button, "key": label_key}


func _apply_button_labels() -> void:
	for code in _buttons:
		var entry: Dictionary = _buttons[code]
		var button := entry["button"] as Button
		button.text = text(str(entry["key"]))


func _select_locale(code: String) -> void:
	if not LOCALE_FILES.has(code):
		return
	Foley.cue("drop")
	locale = code
	_load_dictionary()
	var config := ConfigFile.new()
	config.set_value("language", "locale", locale)
	if config.save(SETTINGS_PATH) != OK:
		push_warning("LocaleManager: could not save language setting.")
	_apply_button_labels()
	_refresh_scene_tree(get_tree().root)
	_menu.hide()


func _refresh_scene_tree(node: Node) -> void:
	if node == null or not is_instance_valid(node):
		return
	if node.has_method("_retranslate_interface"):
		node.call("_retranslate_interface")
	for child in node.get_children():
		_refresh_scene_tree(child)
