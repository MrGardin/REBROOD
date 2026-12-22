class_name HUDLeftPanel
extends PanelContainer
## Left HUD panel: Queen label, HP/EXP bars and coins stat row.

var hp_bar: HUDFillBar
var exp_bar: HUDFillBar
var coins_row: HUDStatRow


func _ready() -> void:
	name = "LeftPanel"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_stylebox_override("panel", HUDFactory.make_transparent_style())
	set_anchors_preset(Control.PRESET_TOP_LEFT, true)
	offset_left = HUDTheme.LEFT_MARGIN
	offset_top = HUDTheme.LEFT_TOP
	offset_right = HUDTheme.LEFT_MARGIN + HUDTheme.LEFT_PANEL_W

	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 7)
	add_child(box)

	var name_lbl := HUDFactory.make_label(
		LocaleManager.text("HUD_QUEEN"),
		HUDTheme.FS_NAME + 4,
		HUDTheme.COL_GOLD,
		5
	)
	name_lbl.name = "QueenLabel"
	name_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	name_lbl.add_theme_constant_override("shadow_offset_x", 2)
	name_lbl.add_theme_constant_override("shadow_offset_y", 3)
	box.add_child(name_lbl)

	hp_bar = HUDFillBar.new()
	hp_bar.name = "HPBar"
	hp_bar.setup(
		HUDTheme.BAR_W, HUDTheme.HP_BAR_H, HUDTheme.BAR_BORDER,
		HUDTheme.COL_HP_A, HUDTheme.COL_HP_B, HUDTheme.COL_HP_TRACK,
		HUDTheme.FS_HP, 4, 1.0, true, true
	)
	hp_bar.enable_low_color(0.30, HUDTheme.COL_HP_LOW_A, HUDTheme.COL_HP_LOW_B)
	hp_bar.set_text("— / —")
	box.add_child(hp_bar)

	exp_bar = HUDFillBar.new()
	exp_bar.name = "EXPBar"
	exp_bar.setup(
		HUDTheme.BAR_W, HUDTheme.EXP_BAR_H, HUDTheme.BAR_BORDER,
		HUDTheme.COL_EXP_A, HUDTheme.COL_EXP_B, HUDTheme.COL_EXP_TRACK,
		HUDTheme.FS_EXP, 3, 0.0, false, false
	)
	exp_bar.set_text(LocaleManager.text("HUD_LEVEL_VALUE") % 1)
	box.add_child(exp_bar)
	box.add_child(_make_spacer(4.0))

	coins_row = HUDStatRow.new()
	coins_row.name = "CoinsRow"
	coins_row.setup(
		LocaleManager.text("HUD_COINS"), "0", HUDTheme.COL_COINS,
		HUDTheme.FS_COINS, HUDTheme.COINS_ICON_PATHS, &"gem"
	)
	box.add_child(coins_row)


func _retranslate_interface() -> void:
	var queen_label := find_child("QueenLabel", true, false) as Label
	if queen_label != null:
		queen_label.text = LocaleManager.text("HUD_QUEEN")
	if is_instance_valid(exp_bar):
		var current_text := ""
		if exp_bar.has_method("get_text"):
			current_text = str(exp_bar.call("get_text"))
		else:
			for child in exp_bar.get_children():
				if child is Label:
					current_text = (child as Label).text
					break
		var level := _extract_level_number(current_text)
		exp_bar.set_text(LocaleManager.text("HUD_LEVEL_VALUE") % level)
	if is_instance_valid(coins_row):
		var title := LocaleManager.text("HUD_COINS")
		if coins_row.has_method("set_title_text"):
			coins_row.call("set_title_text", title)
		elif coins_row.has_method("set_label_text"):
			coins_row.call("set_label_text", title)
		else:
			_update_stat_row_title(coins_row, title)


func _extract_level_number(value: String) -> int:
	var regex := RegEx.new()
	regex.compile("[0-9]+")
	var result := regex.search(value)
	return maxi(int(result.get_string()), 1) if result != null else 1


func _update_stat_row_title(row: HUDStatRow, value: String) -> void:
	if row == null:
		return
	for child in row.get_children():
		if child is Label and child.name.to_lower().contains("title"):
			(child as Label).text = value
			return


func _make_spacer(height: float) -> Control:
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0.0, height)
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return spacer


## Light shake when the Queen takes damage.
func shake() -> void:
	var base := position
	var tween := create_tween()
	tween.tween_property(self, "position", base + Vector2(-5.0, 0.0), 0.05)
	tween.tween_property(self, "position", base + Vector2(4.0, 0.0), 0.05)
	tween.tween_property(self, "position", base, 0.08).set_trans(Tween.TRANS_SINE)


## Golden glow on level-up.
func pulse_glow() -> void:
	var tween := create_tween()
	tween.tween_property(self, "modulate", Color(1.18, 1.12, 0.95, 1.0), 0.14).set_trans(Tween.TRANS_SINE)
	tween.tween_property(self, "modulate", Color.WHITE, 0.5).set_trans(Tween.TRANS_SINE)
