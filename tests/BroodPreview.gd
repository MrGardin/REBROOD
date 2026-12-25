extends Node2D
## F6. Press 1 or 2 to toggle the two organs on the last specimen.
const S = preload("res://mutations/Styles.gd")
const UI = preload("res://scripts/BroodUI.gd")
const LABELS := ["Рывок","Плевок","Артиллерия","Ударная волна","Мины","Двойная кладка","Воронка","Рывок + Плевок"]
const DESIGN := Vector2(1600,956)
const LOGO = preload("res://art/menu/logo.svg")
var hybrid := 3
var pulse := 0.

func _ready() -> void:
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	get_viewport().size_changed.connect(_layout)
	_layout()

func _layout() -> void:
	var screen := get_viewport_rect().size
	scale = Vector2.ONE*minf(screen.x/DESIGN.x,screen.y/DESIGN.y)
	position = (screen-scale*DESIGN)*.5
	queue_redraw()

func _unhandled_key_input(e: InputEvent) -> void:
	if not e.is_pressed() or e.is_echo(): return
	match e.keycode:
		KEY_1: hybrid ^= S.DASH
		KEY_2: hybrid ^= S.SPIT
		KEY_ENTER: hybrid = S.DASH|S.SPIT
		_: return
	pulse = 1.
	queue_redraw()

func _process(dt: float) -> void:
	if pulse<=0.: return
	pulse = maxf(0.,pulse-4.*dt)
	queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(-4000,-4000,8000,8000),Color("28192d"))
	UI.stamp(self,LOGO,Rect2(44,9,237,118),4)
	UI.text(self,Rect2(305,21,990,78),"Мутации роя",56,UI.PAPER)
	for i in 7:
		var item := ElementInventory.find_element(S.IDS[i])
		var icon_box := Rect2(1290.+32*i,34+cos(i)*4,64,64)
		UI.stamp(self,item.icon,icon_box,3.)
	for i in 8:
		var last := i==7
		var corner := Vector2(43+383*(i%4),135+400*floori(i/4.))
		var r := Rect2(corner,Vector2(365,381))
		var edge := Color("ffcb79") if last else Color("70405d")
		draw_style_box(UI.box(Color("633459") if last else Color("43263e"),edge,34,4,7),r)
		var flag := hybrid if last else int(S.Art.PILOT[i])
		var tex := S.form(flag,S.Art.LARVA) if last else S.Art.portrait(flag)
		var side := 327. if flag in [2,16,32] else 310.
		if last: side *= 1.+.083*sin(PI*pulse)
		var center := corner+Vector2(182.5,172. if flag in [1,3] else 164.)
		UI.stamp(self,tex,Rect2(center-Vector2.ONE*side*.5,Vector2.ONE*side),8)
		var label: String = LABELS[i]
		if last: label = ["Без мутаций","Рывок","Плевок","Рывок + Плевок"][flag]
		UI.text(self,Rect2(corner+Vector2(12,305),Vector2(341,58)),label,34,Color("ffdb92") if last else UI.PAPER)
