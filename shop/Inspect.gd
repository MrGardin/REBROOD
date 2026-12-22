extends Control
const MS = preload("res://shop/modifiers/MutationSockets.gd")
const FONT = preload("res://AminahsSchoolbookSansSerif-Bold.ttf")
var rows := []
var title := ""
var accent := Color("ffdf90")
var symbol: Texture2D
var last_key := ""
var refresh_at := 0

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	z_index = 90
	hide()

func show_info(point: Vector2, factor: float, data: ElementData, record: Dictionary, face: int, stock: bool) -> void:
	var id := data.element_id if data else &""
	var key := str(id,face,stock,record,RunSession.mutation_sockets.reserve.size())
	if key != last_key or Time.get_ticks_msec() >= refresh_at:
		last_key = key
		refresh_at = Time.get_ticks_msec()+150
		var sockets := RunSession.mutation_sockets
		var ring := {} if stock else sockets.faces(id)
		var preview := MS.new()
		preview.equipped.append(id)
		preview.attachments[id] = ring.duplicate(true)
		var plan := preview.resolve()
		rows.clear()
		if not record.is_empty():
			symbol = ModifierTile.glyph(record)
			accent = MS.TINT[record.tier]
			title = MS.GRADES[record.tier] + "  /  " + kind(record)
			if record.kind == "gain":
				line("База +%s   •   Накоплено +%s" % [num(record.value),num(record.growth)])
				var m := 2.0 if record.parameter == &"summon_rate" and &"twins" in sockets.equipped else 1.0
				line("Сейчас: %s   •   За волну: +%s" % [num(m*MS.current()[record.parameter]),num(m*plan.amounts.get(face,record.value+record.growth))])
				if m > 1.0: line("С учётом двойного призыва")
			elif record.kind == "feed":
				line("В конце волны каждый источник здесь")
				line("навсегда получает +10% своей базы.")
			else:
				line("Удваивает первый свободный эффект")
				line("по часовой стрелке, кроме удвоителей.")
			if face >= 0:
				line("%s   •   Ячейка %d / 5" % [data.display_name,face+1])
				for e in plan.events:
					if e[0] == 0 and e[2] == face: line("Цель: ячейка %d" % (e[3]+1))
					if e[0] == 0 and e[3] == face: line("Удвоено ячейкой %d" % (e[2]+1))
			else:
				line("Прикрепите к активной мутации")
				if not stock and not sockets.reserve.is_empty(): line("ПКМ: обменять на следующий из запаса")
		else:
			title = data.display_name
			symbol = data.icon
			accent = Color("ffdf90")
			describe(data)
			line("Бонусы после волны    %d / 5" % ring.size())
			for i in MS.COUNT:
				if not ring.has(i): continue
				var r: Dictionary = ring[i]
				var amount := MS.caption(r)
				if plan.amounts.has(i):
					var mult := 2.0 if r.parameter == &"summon_rate" and &"twins" in sockets.equipped else 1.0
					amount = "+"+num(plan.amounts[i]*mult)
				if r.kind == "double": amount = "нет цели"
				for event in plan.events:
					if event[0] != 0: continue
					if event[2] == i: amount = "×2 для ячейки %d" % (event[3]+1)
					if event[3] == i and r.kind == "feed": amount = "+20%"
				line("%d   %s   %s" % [i+1,kind(r),amount],r)
			if ring.is_empty(): line("Вставьте кружок в свободную ячейку")
		if data and id not in sockets.equipped: line("Бонусы работают только на подиуме")
		size = Vector2(392,76+rows.size()*36)
		queue_redraw()
	show()
	var screen := get_viewport_rect().size
	scale = Vector2.ONE*minf(factor,minf((screen.x-20)/size.x,(screen.y-20)/size.y))
	var extent := size*scale
	var x := point.x + 23*factor
	if x + extent.x > screen.x: x = point.x - extent.x - 23*factor
	position = Vector2(clampf(x,9,screen.x-extent.x-10),clampf(point.y-40*factor,8,screen.y-extent.y-12))

func num(v: float) -> String: return String.num(v,4)
func kind(r: Dictionary) -> String:
	if r.kind == "feed": return "Рост"
	if r.kind == "double": return "Удвоение"
	return MS.NAMES[MS.PARAMETERS.find(r.parameter)]
func line(text: String, r := {}) -> void: rows.append([text,r])

func describe(data: ElementData) -> void:
	var d := float(MS.current().damage)
	var t := clampf(1.0/maxf(0.1,RunSession.swarm_profile.get("attack_speed",MS.SWARM.attack_speed)),0.35,4.0)
	var p := data.parameters
	match data.element_id:
		&"curse":
			line("20%: обычный робот атакует своих")
			line("Через 3 с исчезает, если нет кокона")
		&"spark":
			line("Цепь до 3 соседей   •   Радиус 160")
			line("Урон по цепи: 50%, 32%, 21%")
		&"nectar":
			line("Метка на 4 с   •   При гибели цели")
			line("Растёт один из 4 параметров роя")
		&"web":
			line("Обычный робот замирает на 5,5 с")
			line("Бессмертен и опасен при касании")
			line("Затем яйцо и грублет на 1,5 с")
		&"fire":
			line("Поджигает цель на %s с" % num(p.duration))
			line("%s урона каждые %s с, без сложения" % [num(d*p.damage_fraction),num(p.tick_interval)])
		&"slime":
			line("Лужа при ударе   •   Радиус %s" % num(p.radius))
			line("Замедление %s%%   •   %s с" % [num(100*p.slow_fraction),num(p.duration)])
		&"dragonfly_egg":
			line("Рывок сквозь врагов в пределах 245")
			line("Урон %s   •   Откат %s с" % [num(d*1.35),num(t*1.55)])
		&"twins":
			line("За один призыв выходят два бойца")
			line("До %s бойцов/с при свободных местах" % num(2*MS.current().summon_rate))
		&"spit":
			line("Плевок каждые %s с   •   Урон %s" % [num(t*0.92),num(d*0.8)])
			line("С артиллерией выпускает два снаряда")
		&"mines":
			line("Мина каждые 82 пикселя пути на 3,2 с")
			line("Взрыв: урон %s   •   Радиус 66" % num(d*0.52))
		&"artillery":
			line("Навесной выстрел каждые %s с" % num(t*1.9))
			line("Взрыв: урон %s   •   Радиус 90" % num(d*1.1))
		&"shockwave":
			line("Волна каждые %s с   •   Радиус 150" % num(t*1.5))
			line("Урон от центра к краю: %s — %s" % [num(d*1.3),num(d*0.31)])
		&"vortex":
			line("Стягивает врагов в радиусе 132")
			line("Длительность 1,05 с   •   Откат %s с" % num(t*2.6))

func plate(rect: Rect2, bg: String, edge: Color, raised := false) -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = Color(bg)
	box.border_color = edge
	box.set_border_width_all(2 if raised else 1)
	box.set_corner_radius_all(13 if raised else 8)
	box.shadow_color = Color("140f17a0")
	box.shadow_size = 6 if raised else 1
	box.shadow_offset = Vector2(1,5 if raised else 2)
	draw_style_box(box,rect)

func _draw() -> void:
	plate(Rect2(Vector2.ZERO,size),"302118",Color("b48b55"),true)
	plate(Rect2(8,8,size.x-16,50),"59402a",Color("906941"))
	plate(Rect2(12,10,46,46),"352419",accent)
	draw_texture_rect(symbol,Rect2(15,12,40,42),false)
	write(title,70,41,23,accent)
	for i in rows.size():
		var y := 64+i*36
		var r: Dictionary = rows[i][1]
		var text: String = rows[i][0]
		var bonus := text.begins_with("Бонусы после")
		var col: Color = MS.TINT[r.tier] if not r.is_empty() else (Color("ffe09a") if bonus else Color("fff0d2"))
		plate(Rect2(9,y,374,32),"58412c" if bonus else "402e20",Color("785335"))
		var icon: Texture2D
		if not r.is_empty(): icon = ModifierTile.glyph(r)
		elif "урон" in text.to_lower() or "взрыв" in text.to_lower(): icon = ModifierTile.ICONS.damage
		elif "призыв" in text.to_lower() or "яйцо" in text.to_lower(): icon = ModifierTile.ICONS.summon_rate
		elif bonus: icon = ModifierTile.ICONS.feed
		if icon: draw_texture_rect(icon,Rect2(16,y+3,26,26),false)
		write(text,50 if icon else 19,y+22,18,col)

func write(text: String,x: int,y: int,fs: int,col: Color) -> void:
	while fs>9 and FONT.get_string_size(text,0,-1,fs).x>size.x-x-16: fs -= 1
	var pos := Vector2(x,y)
	draw_string(FONT,pos+Vector2.DOWN*1.5,text,0,-1,fs,Color("210f0b"))
	for word in text.split(" "):
		var tint := Color("ffcf66") if word.to_float()!=0.0 or word.begins_with("+") else col
		draw_string(FONT,pos,word,0,-1,fs,tint)
		pos.x += FONT.get_string_size(word+" ",0,-1,fs).x
