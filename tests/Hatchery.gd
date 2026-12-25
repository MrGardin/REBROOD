extends Node2D
## F6. This preview never equips items, spawns a combat unit or starts a run.
const S = preload("res://mutations/Styles.gd")
const Doll = preload("res://mutations/Hatchling.gd")
const UI = preload("res://scripts/BroodUI.gd")
const LABELS := ["Рывок","Плевок","Артиллерия","Волна","Мины","Близнецы","Воронка"]
const DESIGN := Vector2(1400,840)
var first := Doll.new()
var second := Doll.new()
var mask := 0
var movement := true
var time := 0.
var buttons: Array[Rect2] = []

func _ready() -> void:
	for pet in [first,second]: add_child(pet)
	for i in 7: buttons.append(Rect2(50+i*188,596,170,168))
	get_viewport().size_changed.connect(_layout)
	_layout()
	_show(0)

func _layout() -> void:
	var space := get_viewport_rect().size
	scale=Vector2.ONE*minf(space.x/DESIGN.x,space.y/DESIGN.y)
	position=(space-scale*DESIGN)*.5

func _show(id: int) -> void:
	mask=posmod(id,128)
	first.dress(mask)
	second.visible=bool(mask&S.TWIN)
	second.set_process(second.visible)
	first.scale=Vector2(-.86,.86) if second.visible else Vector2.ONE
	second.scale=Vector2.ONE*.86
	if second.visible: second.dress(mask)
	_process(0.)
	queue_redraw()

func _attack() -> void:
	for pet in [first,second]:
		if not pet.visible: continue
		if mask==0: pet.react(0)
		for i in 7:
			if mask&(1<<i): pet.react(1<<i)

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT:
		for i in 7:
			if buttons[i].has_point(get_local_mouse_position()):
				_show(mask^(1<<i))
				return
		_attack()
	if not e is InputEventKey or not e.pressed: return
	if e.keycode>=KEY_1 and e.keycode<=KEY_7:
		_show(mask^(1<<(e.keycode-KEY_1)))
	match e.keycode:
		KEY_RIGHT: _show(mask+1)
		KEY_LEFT: _show(mask-1)
		KEY_SPACE: _attack()
		KEY_ENTER: movement=not movement
		KEY_0: _show(0)

func _process(dt: float) -> void:
	time+=dt
	var offset := sin(time*2.4)*36. if movement else 0.
	first.running=1. if movement else 0.
	second.running=first.running
	first.position=Vector2((515. if second.visible else 700.)+offset,323)
	second.position=Vector2(885+offset,323)

func _draw() -> void:
	draw_rect(Rect2(-5000,-5000,10000,10000),Color("28192d"))
	UI.text(self,Rect2(50,12,1300,62),"Мутации роя    •    %03d / 127"%mask,40,UI.PAPER)
	for i in 7:
		var r:=buttons[i]
		var on:=bool(mask&(1<<i))
		draw_style_box(UI.box(Color("73416b") if on else Color("422740"),UI.RIM if on else Color("684366"),22,4,5),r)
		var egg:=ElementInventory.find_element(S.IDS[i]).icon
		UI.stamp(self,egg,Rect2(r.position+Vector2(29,5),Vector2.ONE*112),4)
		UI.text(self,Rect2(r.position+Vector2(2,118),Vector2(166,41)),str(i+1)+"  "+LABELS[i],20,UI.PAPER)
	UI.text(self,Rect2(0,778,1400,46),"Стрелки — набор     •     1–7 — мутации     •     Пробел — атака     •     Enter — бег     •     0 — сброс",22,UI.RIM)
