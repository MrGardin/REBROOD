class_name HUDFillBar
extends Control
## Универсальный бар с шейдерной заливкой, треком, рамкой, лейблом и частицами.
## Используется и для HP, и для EXP. Сам себя анимирует в _process.

var _fill: ColorRect
var _fill_mat: ShaderMaterial
var _label: Label
var level_number := 1
var _particles: GPUParticles2D

var _bar_w: float
var _bar_h: float

var _current_ratio: float = 1.0
var _target_ratio: float = 1.0
var _flash: float = 0.0

# --- Блик (бегущий по бару) ---
var _shine_enabled: bool = false
var _shine_time: float = 0.0

# --- Смена цвета при "низком" состоянии (только HP) ---
var _low_enabled: bool = false
var _low_threshold: float = 0.30
var _is_low: bool = false
var _col_a: Color
var _col_b: Color
var _col_low_a: Color
var _col_low_b: Color


func setup(
	bar_w: float,
	bar_h: float,
	_border: int,
	col_a: Color,
	col_b: Color,
	_track_col: Color,
	label_font_size: int,
	label_outline: int,
	start_fill: float,
	with_particles: bool,
	shine_enabled: bool
) -> void:
	_bar_w = bar_w
	_bar_h = bar_h
	_col_a = col_a
	_col_b = col_b
	_shine_enabled = shine_enabled
	_current_ratio = start_fill
	_target_ratio = start_fill

	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(bar_w, bar_h)

	# Leave room for the crowned heart / experience star on the leading edge.
	var inset := 21.0
	var frame := Panel.new()
	frame.mouse_filter = MOUSE_FILTER_IGNORE
	frame.position = Vector2(inset,0)
	frame.size = Vector2(bar_w-inset,bar_h)
	frame.add_theme_stylebox_override("panel",BroodUI.box(Color("f4c182") if shine_enabled else Color("9cddc8"),BroodUI.INK,ceili(bar_h/2),3,4))
	add_child(frame)
	_fill = ColorRect.new()
	_fill.mouse_filter = MOUSE_FILTER_IGNORE
	_fill.position = Vector2.ONE*5
	_fill.size = frame.size-Vector2.ONE*10
	_fill_mat = HUDFactory.make_fill_mat(col_a,col_b,_fill.size.x/_fill.size.y)
	_fill_mat.set_shader_parameter("fill",start_fill)
	_fill.material = _fill_mat
	frame.add_child(_fill)
	var badge := TextureRect.new()
	badge.texture = preload("res://art/shop/max_health.tres") if shine_enabled else preload("res://art/game/experience.png")
	badge.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	badge.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	badge.mouse_filter = MOUSE_FILTER_IGNORE
	badge.name = "Badge"
	badge.texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	badge.size = Vector2.ONE*(bar_h+11)
	# Align the heart itself with the bar. Its crown extends above the centre.
	var center_y := bar_h * 0.5 - (5.0 if shine_enabled else 0.0)
	badge.position = (Vector2(23, center_y) - badge.size * 0.5).round()
	add_child(badge)

	# Частицы (только HP).
	if with_particles:
		_particles = HUDFactory.make_spark_particles(col_a, 16)
		_particles.position = Vector2(bar_w * 0.5, bar_h * 0.5)
		add_child(_particles)

	# Лейбл.
	_label = HUDFactory.make_label("", label_font_size, HUDTheme.COL_VALUE, label_outline)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.set_anchors_preset(Control.PRESET_FULL_RECT, true)
	add_child(_label)
	_label.offset_left = 42
	_label.add_theme_constant_override("outline_size",label_outline)


func enable_low_color(threshold: float, low_a: Color, low_b: Color) -> void:
	_low_enabled = true
	_low_threshold = threshold
	_col_low_a = low_a
	_col_low_b = low_b


func _process(delta: float) -> void:
	if _fill_mat == null:
		return

	# Плавное подтягивание заливки.
	_current_ratio = lerp(_current_ratio, _target_ratio, 1.0 - pow(0.0015, delta))
	if absf(_current_ratio - _target_ratio) < 0.001:
		_current_ratio = _target_ratio
	_fill_mat.set_shader_parameter("fill", _current_ratio)

	# Бегущий блик.
	if _shine_enabled:
		_shine_time += delta
		var period := 3.2
		var t := fmod(_shine_time, period) / period
		var sp := 1.6
		if t < 0.5:
			sp = lerp(-0.4, 1.4, t / 0.5)
		_fill_mat.set_shader_parameter("shine_pos", sp)

	# Затухание вспышки.
	if _flash > 0.0:
		_flash = maxf(_flash - delta * 3.0, 0.0)
		_fill_mat.set_shader_parameter("flash", _flash)


# ------------------------------------------------------------
#  API
# ------------------------------------------------------------

func set_ratio(ratio: float) -> void:
	_target_ratio = clampf(ratio, 0.0, 1.0)
	if _low_enabled:
		_update_low_state()


## Мгновенно выставить заливку без анимации (для стартовой инициализации).
func snap_ratio(ratio: float) -> void:
	_target_ratio = clampf(ratio, 0.0, 1.0)
	_current_ratio = _target_ratio
	if _fill_mat != null:
		_fill_mat.set_shader_parameter("fill", _current_ratio)
	if _low_enabled:
		_update_low_state()


func set_text(text: String) -> void:
	if _label != null:
		_label.text = text


func flash(amount: float) -> void:
	_flash = amount
	if _fill_mat != null:
		_fill_mat.set_shader_parameter("flash", _flash)


## Плавно перекрасить бар (используется для level-up переливания EXP).
func tween_colors(to_a: Color, to_b: Color, from_a: Color, from_b: Color, dur: float) -> void:
	if _fill_mat == null:
		return
	var tw := create_tween().set_parallel(true)
	tw.tween_method(func(c: Color) -> void:
		_fill_mat.set_shader_parameter("col_a", c),
		from_a, to_a, dur).set_trans(Tween.TRANS_SINE)
	tw.tween_method(func(c: Color) -> void:
		_fill_mat.set_shader_parameter("col_b", c),
		from_b, to_b, dur).set_trans(Tween.TRANS_SINE)


## Всплеск частиц на текущей позиции фронта заливки.
func burst_particles_at_front() -> void:
	if _particles == null:
		return
	var x := clampf(_current_ratio, 0.02, 0.98) * _bar_w
	_particles.position = Vector2(x, _bar_h * 0.5)
	_particles.restart()
	_particles.emitting = true


## Пульс масштаба лейбла.
func pop_label(scale_up: float = 1.14) -> void:
	if _label == null:
		return
	_label.pivot_offset = _label.size * 0.5
	var tw := create_tween()
	tw.tween_property(_label, "scale", Vector2(scale_up, scale_up), 0.08) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_label, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_SINE)


## Эластичный пульс лейбла (level-up).
func pop_label_elastic(scale_up: float = 1.4) -> void:
	if _label == null:
		return
	_label.pivot_offset = _label.size * 0.5
	var tw := create_tween()
	tw.tween_property(_label, "scale", Vector2(scale_up, scale_up), 0.14) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_label, "scale", Vector2.ONE, 0.28) \
		.set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


# ------------------------------------------------------------
#  Внутреннее: смена цвета в "низком" состоянии
# ------------------------------------------------------------

func _update_low_state() -> void:
	var low := _target_ratio <= _low_threshold
	if low == _is_low:
		return
	_is_low = low
	var a := _col_low_a if low else _col_a
	var b := _col_low_b if low else _col_b
	var cur_a := Color(_fill_mat.get_shader_parameter("col_a"))
	var cur_b := Color(_fill_mat.get_shader_parameter("col_b"))
	var tw := create_tween().set_parallel(true)
	tw.tween_method(func(c: Color) -> void:
		_fill_mat.set_shader_parameter("col_a", c), cur_a, a, 0.3)
	tw.tween_method(func(c: Color) -> void:
		_fill_mat.set_shader_parameter("col_b", c), cur_b, b, 0.3)
