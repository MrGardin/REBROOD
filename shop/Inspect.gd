extends Control
## Compact, read-only preview. Only RunSession.settle_shop commits per-wave growth.
const MS = preload("res://shop/modifiers/MutationSockets.gd")
const UI = preload("res://scripts/BroodUI.gd")
const WIDTH := 354
const ART := {
	"bot":preload("res://art/hatchlings/scout.tres"),
	"unit":preload("res://art/units/zergs/grublet.png"),
	"queen":preload("res://art/queen/portrait.png"),
	"egg":preload("res://art/morph/summon_rate.png"),
	"power":preload("res://art/morph/damage.png"),
	"fire":preload("res://art/shop/elements/fire.png"),
	"slime":preload("res://art/shop/elements/slime.png"),
	"tag":preload("res://art/shop/elements/nectar.png"),
	"bolt":preload("res://art/shop/elements/spark.png"),
	"feed":preload("res://art/morph/shop/feed.png"),
	"double":preload("res://art/morph/shop/double.png")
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
	add_to_group("shop_hover")
	z_index = 90
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	hide()

func show_info(point: Vector2, factor: float, data: ElementData, record: Dictionary, face: int, stock: bool) -> void:
	var id := data.element_id if data else &""
	var sockets := RunSession.mutation_sockets
	var ring := {} if stock else sockets.faces(id)
	var key := str(LocaleManager.locale,id,face,stock,record,ring,sockets.equipped,RunSession.swarm_profile.get("damage"),RunSession.queen_snapshot.get("spawn_after_time"))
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
			symbol = data.icon
			describe(data)
			var evo:=Genes.IDS.find(String(id))
			if evo>=0 and not stock and RunSession.family.evo(evo):
				rows.append(LocaleManager.text("EVOLVE"))
				rows.append(LocaleManager.text("POWER"+str(evo)))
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

func describe(data: ElementData, base_damage := -1.0) -> void:
	var d := base_damage if base_damage>=0 else float(MS.current().damage)
	var p := data.parameters
	var values := {
		"burn": str(roundi(d*float(p.get("damage_fraction",0)))),
		"duration": UI.num(p.get("duration",0)),
		"interval": UI.num(p.get("tick_interval",0)),
		"slow": UI.num(float(p.get("slow_fraction",0))*100)+"%",
		"dash": str(roundi(d*1.35)), "spit": str(roundi(d*.8)), "mine": str(roundi(d*.52)),
		"shell": str(roundi(d*1.1)), "shock": str(roundi(d*1.3))
	}
	title = LocaleManager.text("TITLE_"+data.element_id)
	_copy(data.element_id,values)

func _copy(id: String, values := {}) -> void:
	var lines := LocaleManager.text("DESC_"+id).format(values)
	rows.assign(lines.split("\n"))
	var colors := {"ICE":ICE,"MINT":MINT,"GOLD":GOLD,"CORAL":CORAL,"PINK":PINK,"LILAC":LILAC}
	for tag in LocaleManager.text("MARK_"+id).split("|",false):
		var fields := tag.split(":")
		_highlight(fields[0],colors[fields[1]],fields[2] if fields.size()>2 else "")

func _modifier(r: Dictionary, face: int, ring: Dictionary, twins: bool) -> void:
	symbol = ModifierTile.glyph(r)
	grade=Genes.grade(r.tier)
	accent=MS.TINT[r.tier]
	var links:=MS.links(ring)
	if r.kind not in ["gain","feed","double"]:
		title=Genes.title(r)
		var words:=Genes.description(r.kind)
		if r.kind=="bond" and face>=0:
			var test:=MS.new()
			test.equipped.append(&"preview")
			test.attachments[&"preview"]=ring.duplicate()
			for j in ring:
				if ring[j].kind=="bond" and j!=face: test.attachments[&"preview"].erase(j)
			var preview:=Genes.new()
			preview.scan(test,MS.current())
			if preview.pairs.size():
				var id:int=preview.pairs.keys()[0]
				value=LocaleManager.text("PAIR"+str(id))
				words=LocaleManager.text("COMBO"+str(id))
			else: value=LocaleManager.text("NEED_PAIR")
		if r.kind in Genes.QUEST: words+=" "+LocaleManager.text("USE_BAG")
		rows=Genes.lines(words,27)
		var target:Texture2D=ART.unit
		if r.kind in ["honey","phoenix","rose","maw","heavy","hunger","glutton"]: target=ART.queen
		elif r.kind in ["hive","clock","hour","barren","factory","mother"]: target=ART.egg
		elif r.kind in ["purse","treasure","candy"]: target=preload("res://art/shop/coin.png")
		elif r.kind in ["luck","dragon","rage"]: target=ART.power
		elif r.kind in ["butterfly","glass"]: target=ModifierTile.ICONS.dodge
		elif r.kind in ["bond","tune","mirror","galaxy","tiara","dice","overload","dna"]: target=ModifierTile.ICONS.bond
		elif r.kind in Genes.QUEST: target=preload("res://art/morph/quest/11.png")
		emblems[&"__lead"]= target
		return
	match r.kind:
		"gain":
			var i := MS.PARAMETERS.find(r.parameter)
			emblems[&"__lead"]= ART.unit if i==0 else (ART.egg if i==1 else ART.queen)
			title = LocaleManager.text("GAIN"+str(i)) if i<4 else Genes.stat(i)
			var amount := _preview(ring,face,twins) if face>=0 else _amount(r,int(r.value)+floori(r.growth/10.0),twins)
			value = UI.signed_amount(amount)
			tint = UI.change(amount)
			if i>3:
				value+="%"
				rows.assign(Genes.lines(LocaleManager.text("ABOUT"+str(i))))
				return
			if i==1: value += LocaleManager.text("EGG_UNIT")
			if i==3: value += LocaleManager.text("HP_UNIT")
			if is_zero_approx(amount):
				value = LocaleManager.text("LIMIT")
				_copy("limit")
			else: _copy("gain"+str(i))
		"feed":
			title = Genes.title(r)
			value = ("+20%" if links.values().has(face) else "+10%") + LocaleManager.text("PER_WAVE")
			tint = UI.UP
			rows=Genes.lines(Genes.description("feed"),27)
			emblems[&"__lead"]= ModifierTile.ICONS.feed
		"double":
			title = Genes.title(r)
			rows=Genes.lines(Genes.description("double"),27)
			emblems[&"__lead"]= ModifierTile.ICONS.double
			if face>=0:
				if links.has(face):
					var target: Dictionary = ring[links[face]]
					target_icon = ModifierTile.glyph(target)
					value = LocaleManager.text("FEED")+"  +20%" if target.kind=="feed" else Genes.title(target)+"  ·  "+UI.signed_amount(_preview(ring,links[face],twins))
					tint = accent
				else:
					value = LocaleManager.text("NO_TARGET")
					tint = UI.DOWN

func _typeset() -> void:
	# Measure the exact runs (including spaces and icon gutters) once per hover.
	font_px = 18
	while true:
		layout.clear()
		var widest := 0.0
		var gap := 0.0 if LocaleManager.locale=="zh_CN" else UI.FONT.get_string_size(" ",0,-1,font_px).x
		for line in rows:
			var parts := []
			var width := 0.0
			if emblems.has(&"__lead") and layout.is_empty():
				parts.append([emblems[&"__lead"],width,0,UI.PAPER])
				width+=font_px+7
			for word in line.split(" ",false):
				var clean := word.trim_suffix(".").trim_suffix(",").trim_suffix("。").trim_suffix("，")
				var ink: Color = marks.get(clean,UI.PAPER)
				if word.left(1).is_valid_int() or (clean in ["с","s","秒"] and not parts.is_empty() and parts[-1][3]==GOLD): ink=GOLD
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
	var gain := MS.room(r.parameter,MS.current()[r.parameter],roundi(raw))
	return gain*(3 if RunSession.family.evo(5) else 2) if twins and r.parameter==&"summon_rate" else gain

func _preview(ring: Dictionary, face: int, twins: bool) -> float:
	var preview := MS.new()
	preview.equipped.append(&"preview")
	preview.attachments[&"preview"] = ring.duplicate(true)
	return _amount(ring[face],preview.resolve().amounts[face],twins)
