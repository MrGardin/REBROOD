extends Node

signal language_changed(locale: String)

const DEFAULT_LOCALE: String = "en"
const SAVE_PATH: String = "user://localization.cfg"
const SAVE_SECTION: String = "localization"
const SAVE_KEY: String = "locale"
const SUPPORTED_LOCALES: Array[String] = [
	"en",
	"ru",
	"zh_CN",
	"zh_TW",
]

var _current_locale: String = DEFAULT_LOCALE
var _config: ConfigFile = ConfigFile.new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_apply_startup_locale()


func _apply_startup_locale() -> void:
	var saved_locale: String = _get_saved_locale()
	if saved_locale != "":
		_set_initial_locale(saved_locale)
		return

	_set_initial_locale(_detect_system_locale())


func _get_saved_locale() -> String:
	var error: Error = _config.load(SAVE_PATH)
	if error != OK:
		return ""

	if not _config.has_section_key(SAVE_SECTION, SAVE_KEY):
		return ""

	var saved_value: Variant = _config.get_value(SAVE_SECTION, SAVE_KEY, "")
	if not saved_value is String:
		return ""

	var saved_locale: String = _normalize_locale(String(saved_value))
	if not is_locale_supported(saved_locale):
		return ""

	return saved_locale


func _detect_system_locale() -> String:
	var detected: String = _normalize_locale(OS.get_locale())
	if is_locale_supported(detected):
		return detected
	return DEFAULT_LOCALE


func get_locale() -> String:
	return _current_locale


func set_locale(locale: String) -> void:
	var normalized_locale: String = _normalize_locale(locale)
	if not is_locale_supported(normalized_locale):
		normalized_locale = DEFAULT_LOCALE

	var changed: bool = normalized_locale != _current_locale
	_current_locale = normalized_locale
	TranslationServer.set_locale(_current_locale)
	_save_locale()

	if changed:
		language_changed.emit(_current_locale)


func _set_initial_locale(locale: String) -> void:
	var normalized: String = _normalize_locale(locale)
	if not is_locale_supported(normalized):
		normalized = DEFAULT_LOCALE

	_current_locale = normalized
	TranslationServer.set_locale(_current_locale)


func _normalize_locale(locale: String) -> String:
	var normalized: String = locale.strip_edges().to_lower()
	normalized = normalized.replace("-", "_")
	if normalized.is_empty():
		return ""

	var parts: PackedStringArray = normalized.split("_", false)
	if parts.is_empty():
		return ""

	var language: String = parts[0]
	if language == "zh":
		for index: int in range(1, parts.size()):
			var part: String = parts[index]
			if part in ["tw", "hk", "mo", "hant"]:
				return "zh_TW"

		for index: int in range(1, parts.size()):
			var part: String = parts[index]
			if part in ["cn", "sg", "hans"]:
				return "zh_CN"

		return "zh_CN"

	return language


func is_locale_supported(locale: String) -> bool:
	return SUPPORTED_LOCALES.has(_normalize_locale(locale))


func get_supported_locales() -> Array[String]:
	return SUPPORTED_LOCALES.duplicate()


func _save_locale() -> void:
	_config.set_value(SAVE_SECTION, SAVE_KEY, _current_locale)
	var error: Error = _config.save(SAVE_PATH)
	if error != OK:
		push_warning("[Localization] Could not save locale. Error: " + str(error))


func get_locale_name(locale: String) -> String:
	match _normalize_locale(locale):
		"en":
			return "English"
		"ru":
			return "Русский"
		"zh_CN":
			return "简体中文"
		"zh_TW":
			return "繁體中文"
		_:
			return locale


func get_locale_flag(locale: String) -> String:
	match _normalize_locale(locale):
		"en":
			return "EN"
		"ru":
			return "RU"
		"zh_CN":
			return "CN"
		"zh_TW":
			return "TW"
		_:
			return "??"


func get_locale_flag_path(locale: String) -> String:
	var normalized: String = _normalize_locale(locale)
	var flag_code: String = normalized.to_lower()
	return "res://art/ui/flags/flag_" + flag_code + ".png"


func get_locale_flag_texture(locale: String) -> Texture2D:
	var path: String = get_locale_flag_path(locale)
	if not ResourceLoader.exists(path):
		return null
	return load(path) as Texture2D


func translate(key: StringName) -> String:
	return TranslationServer.translate(String(key))
