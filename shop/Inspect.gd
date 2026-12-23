extends Control
## Compact, read-only preview. Only RunSession.settle_shop commits per-wave growth.
const MS = preload("res://shop/modifiers/MutationSockets.gd")
const UI = preload("res://scripts/BroodUI.gd")
const WIDTH := 354
const GAINS := ["Урон", "Кладка", "Здоровье", "Лечение"]
const HELP := ["К урону бойцов за каждую волну", "К скорости кладки за каждую волну", "К запасу здоровья королевы за волну", "К лечению королевы за волну"]
var rows: Array[String] = []
var title := ""
var grade := ""
var accent := UI.RIM
var symbol: Texture2D
var last_key := ""
var value := ""
var tint := UI.UP
var traits := false
var target_icon: Texture2D
var reveal := 1.0
var entry: Tween

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	z_index = 90
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	hide()

func show_info(point: Vector2, factor: float, data: ElementData, record: Dictionary, face: int, stock: bool) -> void:
	var id := data.element_id if data else &""
	var sockets := RunSession.mutation_sockets
	var ring := {} if stock else sockets.faces(id)
	var key := str(id,face,stock,record,ring,sockets.equipped,RunSession.swarm_profile.get("damage"),RunSession.queen_snapshot.get("spawn_after_time"))
	if key != last_key or not visible:
		last_key = key
		rows.clear()
		target_icon = null
		value = ""
		grade = ""
		traits = false
		accent = UI.RIM
		if record.is_empty():
			title = data.display_name
			symbol = data.icon
			describe(data)
		else:
			_modifier(record,face,ring,&"twins" in sockets.equipped)
		size = Vector2(WIDTH,80+rows.size()*25+(33 if traits else 0)+(30 if grade else 0)+(34 if value else 0))
		if entry: entry.kill()
		entry = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		entry.tween_method(_appear,0.0,1.0,0.145)
		_appear(0.0)
		Foley.cue("hover")
		queue_redraw()
	show()
	var screen := get_viewport_rect().size
	var k := minf(factor,minf((screen.x-26)/size.x,(screen.y-26)/size.y))
	scale = Vector2.ONE*k
	var extent := size*k
	var gap := (112.0 if face>=0 else 56.0)*k
	var x := point.x + gap
	if x + extent.x > screen.x-12: x = point.x - extent.x - gap
	position = Vector2(clampf(x,12,screen.x-extent.x-12),clampf(point.y-extent.y*0.4+8*(1-reveal)*k,10,screen.y-extent.y-14)).round()

func _appear(t: float) -> void:
	reveal = t
	modulate.a = t

func describe(data: ElementData) -> void:
	var d := float(MS.current().damage)
	var p := data.parameters
	match data.element_id:
		&"curse":
			rows.assign(["При каждом ударе есть шанс 20%,", "что обычный робот будет 3 с бить", "своих, а затем исчезнет."])
		&"spark":
			rows.assign(["Молния задевает ещё до 3 врагов.", "Первый получает 50% урона удара,", "каждый следующий — на 35% меньше."])
		&"nectar":
			rows.assign(["Удар ставит метку на 4 с. Если враг", "погибнет с меткой, до конца забега", "вырастет случайный параметр."])
			traits = true
		&"web":
			rows.assign(["Обездвиживает обычного робота.", "Через 5,5 с он превращается в яйцо.", "Из него выходит боец на 1,5 с."])
		&"fire":
			rows.assign(["Удар поджигает врага на %s с." % UI.num(p.duration), "Огонь наносит %s урона" % UI.num(d*p.damage_fraction,2), "каждые %s с." % UI.num(p.tick_interval)])
		&"slime":
			rows.assign(["На месте удара остаётся лужа", "на %s с. В ней враги движутся" % UI.num(p.duration), "на %s%% медленнее." % UI.num(p.slow_fraction*100)])
		&"dragonfly_egg":
			rows.assign(["Боец бросается вперёд и наносит", "%s урона каждому врагу на пути." % UI.num(d*1.35,2)])
		&"twins":
			rows.assign(["Королева откладывает по 2 яйца", "вместо одного."])
		&"spit":
			rows.assign(["Боец плюёт в ближайшего врага.", "Первый враг на пути снаряда", "получает %s урона." % UI.num(d*0.8,2)])
		&"mines":
			rows.assign(["Боец оставляет мины на 3,2 с.", "При приближении врага мина", "взрывается и наносит %s урона" % UI.num(d*0.52,2), "всем врагам рядом."])
		&"artillery":
			rows.assign(["Боец выпускает снаряд по дуге.", "Взрыв наносит %s урона всем" % UI.num(d*1.1,2), "врагам в месте падения."])
		&"shockwave":
			rows.assign(["Волна наносит до %s урона всем" % UI.num(d*1.3,2), "врагам вокруг бойца. Чем ближе", "враг, тем сильнее удар."])
		&"vortex":
			rows.assign(["Стягивает врагов в одну точку", "без урона. Сочетайте с минами", "или артиллерией."])

func _modifier(r: Dictionary, face: int, ring: Dictionary, twins: bool) -> void:
	symbol = ModifierTile.glyph(r)
	grade = MS.GRADES[r.tier]
	accent = MS.TINT[r.tier]
	var links := MS.links(ring)
	match r.kind:
		"gain":
			var i := MS.PARAMETERS.find(r.parameter)
			title = GAINS[i]
			var amount := _preview(ring,face,twins) if face>=0 else _amount(r,r.value+r.growth,twins)
			value = UI.signed_amount(amount)
			tint = UI.change(amount)
			value += [""," яйца/с",""," здоровья/с"][i]
			rows.assign([HELP[i]+"."])
			if is_zero_approx(amount) and i==1:
				value = "Предел"
				rows.assign(["Королева уже откладывает", "максимум яиц в секунду."])
		"feed":
			title = "Рост"
			value = ("+20%" if links.values().has(face) else "+10%") + " за волну"
			tint = UI.UP
			rows.assign(["Бонусы характеристик в кольце", "растут на эту долю от начального", "значения до конца забега."])
		"double":
			title = "Удвоение"
			rows.assign(["Удваивает следующий бонус", "по часовой стрелке. Пропускает", "стрелки и уже удвоенные бонусы."])
			if face>=0:
				if links.has(face):
					var target: Dictionary = ring[links[face]]
					target_icon = ModifierTile.glyph(target)
					value = "Рост  +20%" if target.kind=="feed" else GAINS[MS.PARAMETERS.find(target.parameter)]+"  ·  "+UI.signed_amount(_preview(ring,links[face],twins))
					tint = accent
				else:
					value = "Нет цели"
					tint = UI.DOWN

func _draw() -> void:
	if not symbol: return
	var bounds := Rect2(Vector2.ZERO,size)
	draw_style_box(UI.box(Color("302331"),accent,13,2,6),bounds)
	var cap := Rect2(5,5,WIDTH-10,49)
	draw_style_box(UI.box(Color("673b38").lerp(accent,0.12) if not grade else Color("273543").lerp(accent,0.18),Color(accent,0.56),9,1,2),cap)
	UI.stamp(self,symbol,Rect2(14,8,43,43))
	UI.text(self,Rect2(60,5,WIDTH-76,48),title,24)
	var y := 61
	if grade:
		var label := Rect2((WIDTH-152)/2.0,y,152,25)
		draw_style_box(UI.box(accent.darkened(0.61),accent,7,1,2),label)
		UI.text(self,label,grade,16,accent)
		y += 30
	if value:
		if target_icon:
			UI.stamp(self,target_icon,Rect2(20,y+2,30,30))
			UI.text(self,Rect2(54,y,WIDTH-70,34),value,21,tint)
		else:
			UI.text(self,Rect2(8,y,WIDTH-16,34),value,24,tint)
		y+=34
	var fs := body_size()
	for line in rows:
		var x := (WIDTH-UI.FONT.get_string_size(line,0,-1,fs).x)*0.5
		for word in line.split(" "):
			var width := UI.FONT.get_string_size(word,0,-1,fs).x
			var bright := word.left(1).is_valid_int()
			UI.text(self,Rect2(roundf(x)-1,y,ceilf(width)+2,25),word,fs,Color("ffda87") if bright else UI.PAPER)
			x += UI.FONT.get_string_size(word+" ",0,-1,fs).x
		y+=25
	if traits:
		for j in 4:
			UI.stamp(self,ModifierTile.ICONS[MS.PARAMETERS[j]],Rect2(WIDTH*0.5-75+j*40,y+4,30,30))


func body_size() -> int:
	var fs := 18
	for line in rows:
		while fs>12 and UI.FONT.get_string_size(line,0,-1,fs).x>WIDTH-28: fs-=1
	return fs

func _amount(r: Dictionary, raw: float, twins: bool) -> float:
	if r.parameter!=&"summon_rate": return raw
	return minf(raw,10.0-MS.current().summon_rate)*(2 if twins else 1)

func _preview(ring: Dictionary, face: int, twins: bool) -> float:
	var preview := MS.new()
	preview.equipped.append(&"preview")
	preview.attachments[&"preview"] = ring.duplicate(true)
	return _amount(ring[face],preview.resolve().amounts[face],twins)
