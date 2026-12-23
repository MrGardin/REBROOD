class_name HUDStatRow
extends HBoxContainer
## Строка статы: [иконка] [подпись / значение].
## Используется для COINS и UNITS. Сам анимирует поп-иконку.

var _holder: Control
var _icon: TextureRect
var _value_label: Label


func setup(
	caption: String,
	value_text: String,
	value_color: Color,
	value_font_size: int,
	icon_paths: Array[String],
	fallback_kind: StringName   # &"gem" | &"bug"
) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", 10)
	alignment = BoxContainer.ALIGNMENT_BEGIN

	# Держатель иконки.
	_holder = Control.new()
	_holder.custom_minimum_size = Vector2(HUDTheme.ICON_SIZE, HUDTheme.ICON_SIZE)
	_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_holder.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_holder.pivot_offset = Vector2(HUDTheme.ICON_SIZE * 0.5, HUDTheme.ICON_SIZE * 0.5)
	add_child(_holder)

	_icon = TextureRect.new()
	_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_icon.set_anchors_preset(Control.PRESET_FULL_RECT, true)
	_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_holder.add_child(_icon)

	var tex := HUDFactory.load_icon(icon_paths)
	if tex == null:
		tex = HUDFactory.make_fallback_gem(64) if fallback_kind == &"gem" \
			else HUDFactory.make_fallback_bug(64)
	_icon.texture = tex
	ShopRelief.mount(_icon)

	# Подпись + значение.
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override("separation", -3)
	col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	add_child(col)

	var cap := HUDFactory.make_label(caption, HUDTheme.FS_CAP, HUDTheme.COL_GOLD, 3)
	cap.name = "RowTitle"
	col.add_child(cap)

	_value_label = HUDFactory.make_label(value_text, value_font_size, value_color)
	_value_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	col.add_child(_value_label)


func set_value_text(text: String) -> void:
	if _value_label != null:
		_value_label.text = text


func set_value_color(color: Color) -> void:
	if _value_label != null:
		_value_label.add_theme_color_override("font_color", color)


func get_value_label() -> Label:
	return _value_label


## Поп иконки (эластичный).
func pop_icon(scale_up: float = 1.28) -> void:
	if _holder == null or not is_instance_valid(_holder):
		return
	_holder.pivot_offset = _holder.size * 0.5
	var tw := create_tween()
	tw.tween_property(_holder, "scale", Vector2(scale_up, scale_up), 0.11) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_holder, "scale", Vector2.ONE, 0.24) \
		.set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


## Лёгкий поп значения.
func pop_value(scale_up: float = 1.15) -> void:
	if _value_label == null:
		return
	_value_label.pivot_offset = _value_label.size * 0.5
	var tw := create_tween()
	tw.tween_property(_value_label, "scale", Vector2(scale_up, scale_up), 0.10).set_trans(Tween.TRANS_SINE)
	tw.tween_property(_value_label, "scale", Vector2.ONE, 0.20).set_trans(Tween.TRANS_SINE)

func set_title_text(value: String) -> void:
	var title := find_child("RowTitle",true,false) as Label
	if title: title.text = value
