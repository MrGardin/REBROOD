extends Control

@export_range(0.50, 1.0, 0.01) var icon_size_ratio := 0.36
@export var icon_tint := Color.WHITE
@export var lock_icon: Texture2D = preload("res://art/shop/icon_lock.png")

@export_group("Lock icon vibration")
@export_range(0.5, 8.0, 0.1) var vibration_interval := 3.0
@export_range(0.1, 1.0, 0.05) var vibration_duration := 0.48
@export_range(0.5, 8.0, 0.1) var vibration_angle_degrees := 2.2
@export_range(0.0, 5.0, 0.1) var vibration_offset_pixels := 1.4
@export_range(12.0, 50.0, 1.0) var vibration_frequency := 29.0

@export_group("Lock icon shadow")
@export var icon_shadow_color := Color(0.035, 0.022, 0.012, 0.62)
@export var icon_shadow_offset := Vector2(3.0, 2.0)

var _animation_time := 0.0
var _animation_phase_offset := 0.0
var _was_vibrating := false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	clip_contents = true

	# Случайная начальная фаза разносит анимации разных ячеек.
	_animation_phase_offset = randf_range(0.0, maxf(vibration_interval, 0.1))

	queue_redraw()


func _process(delta: float) -> void:
	_animation_time += delta
	var phase := fposmod(
		_animation_time + _animation_phase_offset,
		maxf(vibration_interval, 0.1)
	)
	var vibrating := phase < vibration_duration

	if vibrating or _was_vibrating:
		queue_redraw()

	_was_vibrating = vibrating


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		queue_redraw()

func _draw() -> void:
	_draw_icon()


func _draw_icon() -> void:
	if lock_icon == null:
		return

	var texture_size := lock_icon.get_size()
	if texture_size.x <= 0.0 or texture_size.y <= 0.0:
		return

	var target_size := minf(size.x, size.y) * icon_size_ratio
	var scale_factor := target_size / maxf(texture_size.x, texture_size.y)
	var draw_size := texture_size * scale_factor
	var draw_position := -draw_size * 0.5
	var center := size * 0.5

	# Случайная фаза не даёт всем замкам вибрировать одновременно.
	var phase := fposmod(
		_animation_time + _animation_phase_offset,
		maxf(vibration_interval, 0.1)
	)
	var angle := 0.0
	var horizontal_offset := 0.0

	if phase < vibration_duration:
		var envelope := exp(-phase * 7.0)
		var oscillation := sin(phase * vibration_frequency) * envelope
		angle = deg_to_rad(vibration_angle_degrees) * oscillation
		horizontal_offset = vibration_offset_pixels * oscillation

	var icon_origin := center + Vector2(horizontal_offset, 0.0)
	var icon_rect := Rect2(draw_position, draw_size)

	# Тень повторяет прозрачный силуэт PNG и смещена вправо-вниз.
	draw_set_transform(icon_origin + icon_shadow_offset, angle)
	draw_texture_rect(
		lock_icon,
		icon_rect,
		false,
		icon_shadow_color
	)

	# Исходный значок рисуется поверх тени.
	draw_set_transform(icon_origin, angle)
	draw_texture_rect(
		lock_icon,
		icon_rect,
		false,
		icon_tint
	)

	draw_set_transform(Vector2.ZERO, 0.0)
