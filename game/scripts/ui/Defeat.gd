extends "res://menu/Popup.gd"
## The same wooden panel and buttons as Esc. Only the results accept input.
const UI = preload("res://scripts/BroodUI.gd")
const PAPER := Color("ffe5b6")
const PRINT := Color("492535")
const SEAL := Color("91434b")
const PER_PAGE := 8
const RANKS := ["DRONE", "ELITE_DRONE", "BOSS_DRONE"]
var level := 1
var hit := {}
var items: Array[Dictionary] = []
var page := 0
var pages := 1
var leaving := false
var victory := false
var portrait_node:=preload("res://scripts/QueenPortrait.gd").new()
var clock:=0.
func _process(dt:float)->void:
	clock+=dt
	portrait_node.present(clock,Vector2(111,176),99.,0.,Vector2(.2,.2),&"joy" if victory else &"calm")

func setup(queen_level: int, fatal_hit: Dictionary, won:=false) -> void:
	victory=won
	name = "Victory" if victory else "Defeat"
	size = Vector2(900, 592)
	level = queen_level
	hit = {} if victory else fatal_hit
	heading = LocaleManager.text("WON" if victory else "DEFEAT")
	var g:=RunSession.family
	for i in g.evolved:
		items.append({"label":LocaleManager.text("EVOLVE")+" • "+LocaleManager.text("TITLE_"+Genes.IDS[i]),"icon":ElementInventory.find_element(Genes.IDS[i]).icon,"count":1,"tint":UI.UP})
	for i in g.pairs:
		items.append({"label":LocaleManager.text("PAIR"+str(i)),"icon":ModifierTile.ICONS.bond,"count":1,"tint":UI.UP})
	for k in Genes.HEX:
		if g.has(k): items.append({"label":LocaleManager.text("ITEM_"+k),"icon":ModifierTile.glyph(Genes.make(k)),"count":1,"tint":UI.DOWN})
	for id in ElementInventory.get_owned_ids():
		var data := ElementInventory.find_element(id)
		if data:
			items.append({"label": LocaleManager.text("TITLE_" + id), "icon": data.icon,
				"count": 1, "tint": UI.RIM})
	var groups := {}
	for orb in RunSession.purchased_orbs:
		var key: String = orb.kind.to_upper()
		if orb.kind == "gain":
			key += str(MutationSockets.PARAMETERS.find(orb.parameter))
		var group := key + "_" + str(orb.tier)
		if groups.has(group):
			groups[group].count += 1
			continue
		var label := Genes.title(orb)
		if orb.kind == "gain": label += " +" + str(orb.value)
		var item := {"label": label, "icon": ModifierTile.glyph(orb),
			"count": 1, "tint": MutationSockets.TINT[orb.tier]}
		groups[group] = item
		items.append(item)
	pages = maxi(1, ceili(float(items.size()) / PER_PAGE))

func _ready() -> void:
	add_child(portrait_node)
	var retry := W.make(self, Rect2(55, 494, 384, 60), "Retry", W.GREEN, 27, "play", _leave.bind(true))
	retry.caption = LocaleManager.text("RETRY")
	var home := W.make(self, Rect2(461, 494, 384, 60), "Home", W.COPPER, 27, "back", _leave.bind(false))
	home.caption = LocaleManager.text("HOME")
	if pages > 1:
		W.make(self, Rect2(408, 410, 66, 40), "Prev", W.BERRY, 23, "left", _turn.bind(-1))
		W.make(self, Rect2(777, 410, 66, 40), "Next", W.BERRY, 23, "right", _turn.bind(1))
	get_parent().resized.connect(_layout)
	_layout()
	retry.grab_focus()
	Foley.cue("unlock" if victory else "close")
	create_tween().tween_property(self, "modulate:a", 1.0, 0.2).from(0.0)

func _layout() -> void:
	var screen: Vector2 = get_parent().size
	var fit := minf(screen.x / 1140.0, screen.y / 706.0)
	scale = Vector2.ONE * fit
	position = ((screen - size * fit) * 0.5).round()

func _turn(step: int) -> void:
	page = posmod(page + step, pages)
	queue_redraw()

func _input(event: InputEvent) -> void:
	if pages == 1 or not event.is_pressed(): return
	if event is InputEventMouseButton and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		_turn(1 if event.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1)
	elif event is InputEventKey and event.keycode in [KEY_PAGEUP, KEY_PAGEDOWN]:
		_turn(1 if event.keycode == KEY_PAGEDOWN else -1)
	else:
		return
	get_viewport().set_input_as_handled()

func _leave(retry: bool) -> void:
	if leaving: return
	leaving = true
	var tree := get_tree()
	var path := "res://game/scenes/Game.tscn" if retry else "res://menu/Title.tscn"
	var result := tree.change_scene_to_file(path)
	if result != OK:
		leaving = false
		push_error(error_string(result))
		return
	if retry: RunSession.start_new_run(RunSession.difficulty)
	tree.paused = false

func _draw() -> void:
	super._draw()
	_draw_summary()
	_draw_purchases()

func _draw_summary() -> void:
	var center := Vector2(105, 165)
	draw_circle(center, 57, UI.RIM, true, -1, true)
	draw_circle(center, 54, Color("5c303b"), true, -1, true)
	if hit.get("portrait"): UI.stamp(self,hit.portrait,Rect2(326,111,37,37),2)
	UI.text(self,Rect2(46,216,320,26),RunSession.family.build(),19,UI.RIM)
	if victory:
		var snapshot:=RunSession.queen_snapshot
		UI.text(self,Rect2(165,122,198,39),LocaleManager.text("GAIN2"),21,UI.RIM)
		UI.text(self,Rect2(165,166,198,47),"%d / %d"%[snapshot.health,snapshot.max_health],26,UI.UP)
	elif hit.is_empty():
		UI.text(self, Rect2(170, 115, 192, 98), LocaleManager.text("QUEEN_FELL"), 24, UI.DOWN)
	else:
		var rank := clampi(hit.rank, 0, RANKS.size() - 1)
		UI.text(self, Rect2(168, 110, 196, 35), LocaleManager.text("LAST_HIT"), 19, UI.RIM)
		UI.text(self, Rect2(168, 145, 196, 36), LocaleManager.text(hit.get("name",RANKS[rank])), 25)
		UI.text(self, Rect2(168, 181, 196, 35), LocaleManager.text("HIT_DAMAGE") % hit.damage, 21, UI.DOWN)
	draw_line(Vector2(49, 240), Vector2(354, 240), Color("956342"), 2, true)
	var keys := ["RUN_WAVE", "RUN_LEVEL", "RUN_KILLS", "RUN_QUESTS"]
	var numbers := ["%d / %d" % [RunSession.current_wave, RunSession.TOTAL_WAVES],
		str(level), str(RunSession.robots_destroyed), str(RunSession.quests_completed)]
	for i in keys.size():
		var y := 259 + i * 54
		var slot := Rect2(254, y, 102, 42)
		draw_style_box(UI.box(Color("1e1420"), Color("895940"), 11), slot)
		UI.text(self, Rect2(38, y, 210, 42), LocaleManager.text(keys[i]), 21)
		UI.text(self, slot.grow(-5), numbers[i], 24, UI.UP if i == 3 else UI.RIM)

func _draw_purchases() -> void:
	var leaf := Rect2(383, 106, 484, 363)
	draw_style_box(UI.box(Color("c3875d"), PRINT, 19), Rect2(leaf.position + Vector2.DOWN * 5, leaf.size))
	draw_style_box(UI.box(PAPER, Color("ce9463"), 19, 3), leaf)
	UI.text(self, Rect2(402, 115, 446, 43), "Сборка и покупки", 26, SEAL)
	draw_line(Vector2(411, 164), Vector2(839, 164), Color("cc9669"), 2, true)
	if items.is_empty():
		UI.stamp(self, preload("res://art/units/zergs/grublet.png"), Rect2(557, 201, 136, 136), 4)
		UI.text(self, Rect2(406, 353, 438, 48), LocaleManager.text("NO_PURCHASES"), 23, PRINT)
		return
	var stride := 56 if pages > 1 else 68
	for i in mini(PER_PAGE, items.size() - page * PER_PAGE):
		var item := items[page * PER_PAGE + i]
		var x := 399 + (i % 2) * 230
		var y := 178 + floori(i / 2.0) * stride
		var tile := Rect2(x, y, 222, stride - 6)
		draw_style_box(UI.box(Color("583744"), Color("ce9567"), 11), tile)
		var c := Vector2(x + 28, tile.get_center().y)
		draw_circle(c, 21, item.tint, true, -1, true)
		draw_circle(c, 19, UI.INK, true, -1, true)
		UI.stamp(self, item.icon, Rect2(c - Vector2.ONE * 16, Vector2.ONE * 32), 2)
		var label: String = item.label
		if item.count > 1: label += "  ×%d" % item.count
		UI.text(self, Rect2(x + 52, y, 161, tile.size.y), label, 18)
	if pages > 1:
		UI.text(self, Rect2(495, 409, 260, 42), "%d  /  %d" % [page + 1, pages], 22, SEAL)
