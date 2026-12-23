extends Control
## Compact, read-only preview. Only RunSession.settle_shop commits per-wave growth.
const MS = preload("res://shop/modifiers/MutationSockets.gd")
const UI = preload("res://scripts/BroodUI.gd")
const WIDTH := 354
const GAINS := ["Урон", "Кладка", "Здоровье", "Лечение"]
const HELP := ["К урону бойцов за волну", "К скорости кладки за волну", "К макс. здоровью за волну", "К лечению королевы за волну"]
const ART := {
	"bot":preload("res://art/units/enemies/drone_swarm.png"),
	"unit":preload("res://art/units/zergs/grublet.png"),
	"queen":preload("res://art/units/zergs/queen1.png"),
	"egg":preload("res://art/shop/summon_rate.tres"),
	"power":preload("res://art/shop/damage.tres"),
	"fire":preload("res://art/shop/elements/fire.png"),
	"slime":preload("res://art/shop/elements/slime.png"),
	"tag":preload("res://art/shop/elements/nectar.svg"),
	"bolt":preload("res://art/shop/elements/spark.svg"),
	"feed":preload("res://art/shop/stat-feed.svg"),
	"double":preload("res://art/shop/stat-double.svg")
}
const GOLD := Color("ffda80")
const CORAL := Color("ff9d87")
const MINT := Color("8bf0c9")
const ICE := Color("90e3ff")
const PINK := Color("ffb7da")
const LILAC := Color("e6b4ff")
# The text remains readable by itself. Each sentence gets at most one full-colour icon.
var marks := {}
var emblems := {}
var font_px := 18
var layout := []
func _highlight(words: String, tint_color: Color, key := "") -> void:
	for word in words.split(" "): marks[word] = tint_color
	if key: emblems[words.get_slice(" ",0)] = ART[key]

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
		emblems.clear()
		marks.clear()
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
		_typeset()
		size = Vector2(WIDTH,86+rows.size()*26+(36 if traits else 0)+(31 if grade else 0)+(34 if value else 0))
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
			rows.assign(["При ударе есть шанс 20%,", "что обычный робот будет", "3 с бить своих, а затем исчезнет."])
			_highlight("робот",ICE,"bot")
			_highlight("бить своих",MINT)
		&"spark":
			rows.assign(["Молния задевает ещё до 3 врагов.", "Первый получает 50% урона удара,", "дальше урон падает на 35%", "с каждым скачком."])
			_highlight("Молния",ICE,"bolt")
			_highlight("урона",CORAL,"power")
		&"nectar":
			rows.assign(["Удар ставит метку на 4 с.", "Если враг погибнет с меткой,", "случайный параметр вырастет", "до конца забега."])
			_highlight("метку",LILAC,"tag")
			_highlight("вырастет",MINT)
		&"web":
			rows.assign(["Обычный робот замирает.", "Через 5,5 с он станет яйцом.", "Из него выйдет боец на 1,5 с."])
			_highlight("робот",ICE,"bot")
			_highlight("яйцом",GOLD,"egg")
			_highlight("боец",PINK,"unit")
		&"fire":
			rows.assign(["Удар поджигает врага на %s с." % UI.num(p.duration), "Огонь наносит %s урона" % UI.num(d*p.damage_fraction,2), "каждые %s с." % UI.num(p.tick_interval)])
			_highlight("поджигает",CORAL,"fire")
			_highlight("урона",CORAL,"power")
		&"slime":
			rows.assign(["Удар оставляет лужу на %s с." % UI.num(p.duration), "В ней враги движутся", "на %s%% медленнее." % UI.num(p.slow_fraction*100)])
			_highlight("лужу",MINT,"slime")
			_highlight("медленнее",MINT)
		&"dragonfly_egg":
			rows.assign(["Боец делает рывок и наносит", "%s урона каждому врагу" % UI.num(d*1.35,2), "на своём пути."])
			_highlight("Боец",PINK,"unit")
			_highlight("урона",CORAL,"power")
		&"twins":
			rows.assign(["Королева откладывает", "сразу 2 яйца вместо одного."])
			_highlight("Королева",PINK,"queen")
			_highlight("яйца",MINT,"egg")
		&"spit":
			rows.assign(["Боец плюёт в ближайшего врага.", "Первый враг на пути плевка", "получает %s урона." % UI.num(d*0.8,2)])
			_highlight("Боец",PINK,"unit")
			_highlight("урона",CORAL,"power")
		&"mines":
			rows.assign(["Боец ставит мину на 3,2 с.", "Когда враг подойдёт, она", "взорвётся и нанесёт %s урона" % UI.num(d*0.52,2), "всем врагам рядом."])
			_highlight("Боец",PINK,"unit")
			_highlight("мину",GOLD)
			_highlight("урона",CORAL,"power")
		&"artillery":
			rows.assign(["Боец стреляет по дуге.", "Взрыв наносит %s урона" % UI.num(d*1.1,2), "всем врагам в месте падения."])
			_highlight("Боец",PINK,"unit")
			_highlight("урона",CORAL,"power")
		&"shockwave":
			rows.assign(["Волна наносит до %s урона" % UI.num(d*1.3,2), "всем врагам вокруг бойца.", "Чем ближе враг, тем сильнее удар."])
			_highlight("урона",CORAL,"power")
			_highlight("бойца",PINK,"unit")
			_highlight("ближе",GOLD)
		&"vortex":
			rows.assign(["Стягивает врагов в одну точку", "без урона. Сочетайте с минами", "или артиллерией."])
			_highlight("врагов",ICE,"bot")
			_highlight("минами артиллерией",GOLD)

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
			if i == 0: _highlight("бойцов",PINK,"unit")
			elif i == 1: _highlight("кладки",GOLD,"egg")
			elif i == 2:
				rows.assign(["К запасу здоровья королевы", "за каждую волну."])
				_highlight("королевы",PINK,"queen")
			else: _highlight("королевы",PINK,"queen")
			if is_zero_approx(amount) and i==1:
				value = "Предел"
				rows.assign(["Королева уже откладывает", "максимум яиц в секунду."])
		"feed":
			title = "Рост"
			value = ("+20%" if links.values().has(face) else "+10%") + " за волну"
			tint = UI.UP
			rows.assign(["В этом кольце каждый бонус", "к характеристике растёт на эту", "долю от исходного значения."])
			_highlight("растёт",MINT,"feed")
			_highlight("исходного",GOLD)
		"double":
			title = "Удвоение"
			rows.assign(["Удваивает следующий бонус", "по часовой стрелке. Пропускает", "стрелки и уже удвоенные бонусы."])
			_highlight("часовой стрелке",ICE)
			_highlight("стрелки",ICE,"double")
			if face>=0:
				if links.has(face):
					var target: Dictionary = ring[links[face]]
					target_icon = ModifierTile.glyph(target)
					value = "Рост  +20%" if target.kind=="feed" else GAINS[MS.PARAMETERS.find(target.parameter)]+"  ·  "+UI.signed_amount(_preview(ring,links[face],twins))
					tint = accent
				else:
					value = "Нет цели"
					tint = UI.DOWN

func _typeset() -> void:
	# Measure the exact runs (including spaces and icon gutters) once per hover.
	font_px = 18
	while true:
		layout.clear()
		var widest := 0.0
		var gap := UI.FONT.get_string_size(" ",0,-1,font_px).x
		for line in rows:
			var parts := []
			var width := 0.0
			for word in line.split(" ",false):
				var clean := word.trim_suffix(".").trim_suffix(",")
				var ink: Color = marks.get(clean,UI.PAPER)
				if word.left(1).is_valid_int() or (clean=="с" and not parts.is_empty() and parts[-1][3]==GOLD): ink=GOLD
				var icon: Texture2D = emblems.get(clean)
				if icon:
					parts.append([icon,width,0,ink])
					width+=font_px+7
				var advance := UI.FONT.get_string_size(word,0,-1,font_px).x
				parts.append([word,width,advance,ink])
				width+=advance+gap
			width-=gap
			layout.append([parts,width])
			widest=maxf(widest,width)
		if widest <= WIDTH-48 or font_px<=13: break
		font_px-=1

func body_size() -> int:
	return font_px

func _draw() -> void:
	if not symbol: return
	var rim := accent if grade else Color("f6ce89")
	var paint := Color("3c2935") if not grade else Color("272334").lerp(rim,.095)
	draw_style_box(UI.box(paint,rim,15,3,6),Rect2(12,24,WIDTH-24,size.y-24))
	var y := 60
	if grade:
		var label := Rect2((WIDTH-146)/2.0,y,146,25)
		draw_style_box(UI.box(accent.darkened(.65),accent,7,1,2),label)
		UI.text(self,label,grade,16,accent)
		y+=31
	if value:
		if target_icon:
			UI.stamp(self,target_icon,Rect2(32,y+2,30,30))
			UI.text(self,Rect2(65,y,WIDTH-93,34),value,21,tint)
		else: UI.text(self,Rect2(18,y,WIDTH-36,34),value,24,tint)
		y+=34
	draw_style_box(UI.box(Color("231a29"),Color("1a121d"),10,1),Rect2(20,y,WIDTH-40,size.y-y-9))
	y+=8
	for lane in layout:
		var x := (WIDTH-float(lane[1]))*.5
		for part in lane[0]:
			var left := roundf(x+part[1])
			if part[0] is Texture2D:
				var w := font_px+4
				UI.stamp(self,part[0],Rect2(left,y+(26-w)*.5,w,w),1.5)
			else:
				UI.text(self,Rect2(left-1,y,ceilf(part[2])+2,26),part[0],font_px,part[3])
		y+=26
	if traits:
		for j in 4:
			UI.stamp(self,ModifierTile.ICONS[MS.PARAMETERS[j]],Rect2(WIDTH*.5-75+j*40,y+3,30,30))
	# A wider, overlapping title tab with inset lip and its own cast shadow.
	var cap := Rect2(0,1,WIDTH,51)
	var cover := Color("8d4845") if not grade else Color("343044").lerp(rim,.27)
	draw_style_box(UI.box(cover.darkened(.28),rim,10,3,4),cap)
	draw_style_box(UI.box(cover,Color.TRANSPARENT,7,0),cap.grow(-4))
	UI.stamp(self,symbol,Rect2(11,6,40,40))
	UI.text(self,Rect2(54,1,WIDTH-71,51),title,24)

func _amount(r: Dictionary, raw: float, twins: bool) -> float:
	if r.parameter!=&"summon_rate": return raw
	return minf(raw,10.0-MS.current().summon_rate)*(2 if twins else 1)

func _preview(ring: Dictionary, face: int, twins: bool) -> float:
	var preview := MS.new()
	preview.equipped.append(&"preview")
	preview.attachments[&"preview"] = ring.duplicate(true)
	return _amount(ring[face],preview.resolve().amounts[face],twins)
