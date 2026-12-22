class_name HUDWaveTimer
extends CenterContainer
## Center HUD panel showing localized wave number and timer.

var panel: PanelContainer
var _wave_label: Label
var _timer_label: Label
var _timer_shake: Control
var _current_wave := 1
var _tw_col: Tween
var _tw_sc: Tween
var _tw_sh: Tween
var _danger_active := false


func _ready() -> void:
	name = "WaveCenter"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_TOP_WIDE, true)
	offset_top = HUDTheme.TOP_PANEL_TOP
	offset_bottom = HUDTheme.TOP_PANEL_TOP + 200.0

	panel = PanelContainer.new()
	panel.name = "WaveTimerPanel"
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	add_child(panel)

	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 0)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	panel.add_child(box)

	_wave_label = HUDFactory.make_label(
		LocaleManager.text("HUD_WAVE_VALUE") % _current_wave,
		HUDTheme.FS_WAVE, HUDTheme.COL_GOLD, 12
	)
	_wave_label.name = "WaveLabel"
	_wave_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_wave_label)

	var timer_holder := Control.new()
	timer_holder.name = "TimerHolder"
	timer_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	timer_holder.custom_minimum_size = Vector2(240.0, HUDTheme.FS_TIMER + 20.0)
	box.add_child(timer_holder)

	_timer_shake = Control.new()
	_timer_shake.name = "TimerShake"
	_timer_shake.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_timer_shake.set_anchors_preset(Control.PRESET_FULL_RECT, true)
	timer_holder.add_child(_timer_shake)

	_timer_label = HUDFactory.make_label("00:00", HUDTheme.FS_TIMER, HUDTheme.COL_VALUE, 12)
	_timer_label.name = "TimerLabel"
	_timer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_timer_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_timer_label.set_anchors_preset(Control.PRESET_FULL_RECT, true)
	_timer_shake.add_child(_timer_label)


func _retranslate_interface() -> void:
	if is_instance_valid(_wave_label):
		_wave_label.text = LocaleManager.text("HUD_WAVE_VALUE") % _current_wave
		_wave_label.pivot_offset = _wave_label.size * 0.5


func set_wave(wave: int) -> void:
	_current_wave = maxi(wave, 1)
	if _wave_label == null:
		return
	_wave_label.text = LocaleManager.text("HUD_WAVE_VALUE") % _current_wave
	_wave_label.pivot_offset = _wave_label.size * 0.5
	var tween := create_tween()
	tween.tween_property(_wave_label, "scale", Vector2(1.18, 1.18), 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(_wave_label, "scale", Vector2.ONE, 0.24).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func set_timer_seconds(seconds: float) -> void:
	if _timer_label == null:
		return
	var total_seconds := maxi(int(seconds), 0)
	var minutes := floori(float(total_seconds) / 60.0)
	_timer_label.text = "%02d:%02d" % [minutes, total_seconds % 60]
	if total_seconds <= 10 and total_seconds > 0:
		_play_danger()
	else:
		_stop_danger()


func _play_danger() -> void:
	if _timer_label == null:
		return
	_danger_active = true
	_timer_label.pivot_offset = _timer_label.size * 0.5
	if _tw_col != null and _tw_col.is_valid():
		_tw_col.kill()
	_tw_col = create_tween()
	_tw_col.tween_method(
		func(color: Color) -> void:
			_timer_label.add_theme_color_override("font_color", color),
		HUDTheme.COL_VALUE,
		HUDTheme.COL_DANGER,
		0.12
	).set_trans(Tween.TRANS_SINE)
	_tw_col.tween_method(
		func(color: Color) -> void:
			_timer_label.add_theme_color_override("font_color", color),
		HUDTheme.COL_DANGER,
		HUDTheme.COL_VALUE,
		0.28
	).set_trans(Tween.TRANS_SINE)

	if _tw_sc != null and _tw_sc.is_valid():
		_tw_sc.kill()
	_timer_label.scale = Vector2.ONE
	_tw_sc = create_tween()
	_tw_sc.tween_property(_timer_label, "scale", Vector2(1.22, 1.22), 0.08).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tw_sc.tween_property(_timer_label, "scale", Vector2.ONE, 0.20).set_trans(Tween.TRANS_SINE)

	if is_instance_valid(_timer_shake):
		if _tw_sh != null and _tw_sh.is_valid():
			_tw_sh.kill()
		_timer_shake.position = Vector2.ZERO
		_tw_sh = create_tween()
		for _index in range(6):
			var offset := Vector2(randf_range(-6.0, 6.0), randf_range(-3.0, 3.0))
			_tw_sh.tween_property(_timer_shake, "position", offset, 0.03)
		_tw_sh.tween_property(_timer_shake, "position", Vector2.ZERO, 0.05)


func _stop_danger() -> void:
	if not _danger_active:
		if is_instance_valid(_timer_label):
			_timer_label.add_theme_color_override("font_color", HUDTheme.COL_VALUE)
		return
	_danger_active = false
	if _tw_col != null and _tw_col.is_valid():
		_tw_col.kill()
	if _tw_sc != null and _tw_sc.is_valid():
		_tw_sc.kill()
	if _tw_sh != null and _tw_sh.is_valid():
		_tw_sh.kill()
	if is_instance_valid(_timer_label):
		_timer_label.add_theme_color_override("font_color", HUDTheme.COL_VALUE)
		_timer_label.scale = Vector2.ONE
	if is_instance_valid(_timer_shake):
		_timer_shake.position = Vector2.ZERO
