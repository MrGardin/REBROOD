extends Control
## The book reads the shop catalogue without creating a run or rolling any offers.
const W = preload("res://menu/Widgets.gd")
const MS = preload("res://shop/modifiers/MutationSockets.gd")
const Styles = preload("res://mutations/Styles.gd")
const UI = preload("res://scripts/BroodUI.gd")
const TABS := ["MUT","ELEM","ORBS"]
const LEAF := Color("ffe5b6")
const PRINT := Color("492535")
const SEAL := Color("91434b")
signal closed
var entries: Array[Dictionary] = []
var tab_buttons := []
var tiles := []
var back: Button
var page := 0
var clock := 0.0
var flip := 0.0
const Doll = preload("res://mutations/Hatchling.gd")
var specimen := Doll.new()
var other := Doll.new()

func _ready() -> void:
	size = Vector2(1232,706)
	add_child(specimen)
	add_child(other)
	specimen.preview=true
	other.preview=true
	var preview := preload("res://shop/Inspect.gd").new()
	for category in [ElementData.Category.CREATURE_EGG,ElementData.Category.EFFECT]:
		for item in ElementInventory.get_catalog():
			if item.category!=category: continue
			preview.describe(item,MS.SWARM.damage)
			var picture := item.icon
			if category==ElementData.Category.CREATURE_EGG:
				picture = Styles.Art.portrait(Styles.mask([item]))
			entries.append({"tab":0 if category else 1,"name":preview.title,"lines":preview.rows.duplicate(),
				"icon":item.icon,"picture":picture,"stat":-1,"bits":Styles.mask([item])})
	preview.free()
	for i in 6:
		var glyph:Texture2D=ModifierTile.ICONS[MS.PARAMETERS[i]]
		var parts:=["Сила атак грублетов","Яйца в минуту","Максимум HP","Здоровье за 10 секунд","Шанс избежать удара, %","Бонус к скорости, %"]
		entries.append({"tab":2,"name":Genes.STATS[i],"lines":[parts[i],"Ступени  •  %d / %d / %d"%Genes.THRESH[i]],"icon":glyph,"picture":glyph,"stat":i})
	for k in Genes.special()+Genes.HEX+Genes.QUEST:
		var record:=Genes.make(k)
		var pic:=ModifierTile.glyph(record)
		var lines:=[]
		var last:=""
		for word in Genes.BOOK[k][1].split(" "):
			if (last+word).length()>32:
				lines.append(last.strip_edges())
				last=""
			last+=word+" "
		lines.append(last.strip_edges())
		entries.append({"tab":2,"name":Genes.title(record),"lines":lines,"icon":pic,"picture":pic,"stat":6,"grade":record.tier})
	for i in 3:
		var tab := W.make(self,Rect2(254+i*247,45,230,54),TABS[i],W.BERRY,24,"",_chapter.bind(i))
		tab.caption = LocaleManager.text(TABS[i])
		tab_buttons.append(tab)
	back = W.make(self,Rect2(55,45,173,54),"Back",W.COPPER,20,"back",_close)
	back.caption = LocaleManager.text("BACK")
	W.make(self,Rect2(674,535,78,48),"Prev",W.GREEN,29,"left",turn.bind(-1))
	W.make(self,Rect2(981,535,78,48),"Next",W.GREEN,29,"right",turn.bind(1))
	for i in entries.size():
		var tile := W.make(self,Rect2(0,0,130,90),"Index"+str(i),W.WALNUT,19,"",select.bind(i))
		var icon := TextureRect.new()
		icon.mouse_filter = MOUSE_FILTER_IGNORE
		icon.position = Vector2(31,10)
		icon.size = Vector2(68,68)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.texture = entries[i].icon
		tile.add_child(icon)
		tiles.append(tile)
	select(0)
	tab_buttons[0].grab_focus()

func _close() -> void:
	closed.emit()

func _chapter(n: int) -> void:
	for i in entries.size():
		if entries[i].tab==n:
			select(i)
			return

func turn(step: int) -> void:
	var next := posmod(page+step,entries.size())
	select(next)

func select(n: int) -> void:
	page=n
	var bits: int=entries[n].get("bits",0)
	specimen.visible=bits!=0
	other.visible=bits==32
	other.set_process(other.visible)
	if other.visible:
		other.dress(32)
		other.react(32)
	specimen.set_process(specimen.visible)
	if specimen.visible:
		specimen.dress(bits)
		specimen.react(bits)
	flip=1
	_place_specimen()
	var chapter: int = entries[n].tab
	for i in 3:
		tab_buttons[i].face = W.GREEN if chapter==i else W.BERRY
		tab_buttons[i].queue_redraw()
	var j := 0
	for i in entries.size():
		var tile: Button = tiles[i]
		tile.visible = entries[i].tab==chapter and (chapter!=2 or floori((i-13)/9.)==floori((page-13)/9.))
		if not tile.visible: continue
		tile.position = Vector2(160+(j%3)*146,205+floori(j/3.0)*131)
		tile.face = W.GREEN if i==page else W.WALNUT
		tile.queue_redraw()
		j+=1
	if not get_viewport().gui_get_focus_owner(): tab_buttons[chapter].grab_focus()
	queue_redraw()

func _input(e: InputEvent) -> void:
	if not is_visible_in_tree(): return
	var step := 0
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode in [KEY_LEFT,KEY_PAGEUP]: step=-1
		if e.keycode in [KEY_RIGHT,KEY_PAGEDOWN]: step=1
	if e is InputEventMouseButton and e.pressed:
		if e.button_index==MOUSE_BUTTON_WHEEL_UP: step=-1
		if e.button_index==MOUSE_BUTTON_WHEEL_DOWN: step=1
		if e.button_index==MOUSE_BUTTON_RIGHT:
			get_viewport().set_input_as_handled()
			_close()
	if step:
		get_viewport().set_input_as_handled()
		Foley.cue("deal")
		turn(step)

func _process(dt: float) -> void:
	clock+=dt
	flip=maxf(0,flip-dt*4.5)
	_place_specimen()
	queue_redraw()

func _place_specimen() -> void:
	specimen.position=Vector2(856,264+4*sin(clock*2.6))
	specimen.scale=Vector2(1.-.19*flip*flip,1.)*.248
	if other.visible:
		specimen.scale*=.58
		other.scale=specimen.scale
		specimen.scale.x*=-1.
		specimen.position.x-=28.
		other.position=specimen.position+Vector2(56,2)

func _type(r: Rect2, words: String, fs: int, dye := PRINT) -> void:
	while fs>11 and UI.FONT.get_string_size(words,0,-1,fs).x>r.size.x: fs-=1
	var y := r.get_center().y+(UI.FONT.get_ascent(fs)-UI.FONT.get_descent(fs))*.5+fs*.06
	draw_string(UI.FONT,Vector2(r.position.x,y).round(),words,HORIZONTAL_ALIGNMENT_CENTER,r.size.x,fs,dye)

func _draw() -> void:
	var item := entries[page]
	W.relief(self,Rect2(99,113,1034,525),W.BERRY,UI.RIM,29,10)
	for side in [-1,1]:
		var x := 128 if side==-1 else 616
		for j in [3,2,1,0]:
			draw_style_box(UI.box(LEAF if j==0 else Color("daaa75"),Color("975e44"),17,2),Rect2(x,126+5*j,488,478))
		for j in 13:
			draw_rect(Rect2(616+side*2*j,141,2,449),Color(.35,.11,.12,.23*(1-j/13.0)))
		draw_line(Vector2(x+32,186),Vector2(x+456,186),Color("ca8a5c"),2,true)
	for y in [173,310,447,569]:
		draw_line(Vector2(607,y),Vector2(626,y),PRINT,7,true)
		draw_line(Vector2(607,y-1),Vector2(626,y-1),UI.RIM,4,true)
	_type(Rect2(157,133,426,51),(LocaleManager.text("BOOK") if item.tab!=2 else "Кружочки   %d / 46"%(page-12)),30,SEAL)
	for i in tiles.size():
		if tiles[i].visible:
			_type(Rect2(tiles[i].position+Vector2(-5,96),Vector2(140,29)),entries[i].name,17,SEAL if page==i else PRINT)
	var squeeze := 1.0-.19*flip*flip
	draw_set_transform(Vector2(856,0),0,Vector2(squeeze,1))
	_type(Rect2(-209,131,418,53),item.name,31,SEAL)
	var at := Vector2(0,264+4*sin(clock*2.6))
	draw_circle(at,68,Color("c78b5b"),true,-1,true)
	draw_circle(at,65,Color("613b3b"),true,-1,true)
	draw_circle(at,60,Color("3f2933"),true,-1,true)
	var length_px := 124 if item.tab==0 else 94
	if not specimen.visible: UI.stamp(self,item.picture,Rect2(at-Vector2.ONE*length_px*.5,Vector2.ONE*length_px),4)
	var rows = item.lines
	for j in rows.size():
		_type(Rect2(-210,342+j*30,420,30),rows[j].strip_edges(),22)
	if item.tab<2:
		_type(Rect2(-211,476,422,36),LocaleManager.text("BASE")%int(MS.SWARM.damage),19,SEAL)
	elif item.stat<6:
		var unit := LocaleManager.text("EGG_UNIT") if item.stat==1 else (LocaleManager.text("HP_UNIT") if item.stat==3 else "")
		for j in 4:
			var x := -207+(j%2)*211
			var y := 411+floori(j/2.0)*53
			draw_style_box(UI.box(PRINT,MS.TINT[j],10,2),Rect2(x,y,207,50))
			UI.text(self,Rect2(x+4,y+1,199,22),LocaleManager.text("GRADE"+str(j)),17,MS.TINT[j])
			UI.text(self,Rect2(x+4,y+23,199,23),"+%d"%int(MS.STEP[item.stat]*(j+1))+unit,18)
	elif item.stat==6:
		_type(Rect2(-211,475,422,36),Genes.GRADES[item.grade],22,SEAL)
	else:
		var amount := "+10%"+LocaleManager.text("PER_WAVE") if item.stat==4 else "×2"
		_type(Rect2(-211,475,422,36),LocaleManager.text("GRADE1")+"   ·   "+amount,22,SEAL)
	draw_set_transform(Vector2.ZERO)
	_type(Rect2(760,536,210,45),"%02d   /   %02d"%[page+1,entries.size()],23)
