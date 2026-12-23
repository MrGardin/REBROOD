extends Control
class_name StatGainNotification

const FONT: Font = preload("res://luckiestguyrus_bel_ukr.otf")
@export_group("Timing")
@export var lifetime := 2.7
@export var appear_duration := 0.22
@export var fade_duration := 0.8
@export_group("Position")
@export var move_distance := 30.0
@export var vertical_offset := 42.0
@export_group("Visual")
@export var icon_size := 28.0
@export var value_font_size := 18
@export var outline_size := 4
var _row: HBoxContainer
var _icon: TextureRect
var _value_label: Label
var _start_position := Vector2.ZERO

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 3800
	_build_ui()

func _build_ui() -> void:
	_row = HBoxContainer.new()
	_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_row.add_theme_constant_override("separation", 6)
	add_child(_row)
	_icon = TextureRect.new()
	_icon.custom_minimum_size = Vector2(icon_size, icon_size)
	_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_row.add_child(_icon)
	_value_label = Label.new()
	_value_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_value_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_value_label.add_theme_font_override("font", FONT)
	_value_label.add_theme_font_size_override("font_size", value_font_size)
	_value_label.add_theme_color_override("font_color", Color("ffdf90"))
	_value_label.add_theme_color_override("font_outline_color", Color("342417"))
	_value_label.add_theme_constant_override("outline_size", outline_size)
	_row.add_child(_value_label)

func show_gain(stat_name: String, amount: float, icon_texture: Texture2D, world_position: Vector2) -> void:
	if _row == null: _build_ui()
	_icon.texture = icon_texture
	var value_text := "+%d" % int(round(amount)) if is_equal_approx(amount, round(amount)) else "+%.2f" % amount
	_value_label.text = "%s  %s" % [value_text, stat_name]
	position = world_position + Vector2(0.0, -vertical_offset)
	_start_position = position
	modulate = Color(1,1,1,0)
	scale = Vector2(0.82,0.82)
	visible = true
	var tween := create_tween().set_parallel(true)
	tween.tween_property(self,"modulate",Color.WHITE,appear_duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(self,"scale",Vector2.ONE,appear_duration).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.chain().tween_interval(lifetime)
	tween.set_parallel(true)
	tween.tween_property(self,"position",_start_position-Vector2(0,move_distance),fade_duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(self,"modulate",Color(1,1,1,0),fade_duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.chain().tween_callback(queue_free)
