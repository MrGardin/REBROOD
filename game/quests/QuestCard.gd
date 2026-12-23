extends Control
## Shared, read-only progress snapshot for both the briefing and pause.
const W = preload("res://menu/Widgets.gd")
const UI = preload("res://scripts/BroodUI.gd")
const Cap = preload("res://game/quests/Cap.gd")
var total := 0
var found := 0
var last_wave := false
var begin: Button
var clock := 0.0

func setup(q: Control, intro: bool) -> void:
	name = "QuestCard"
	total = q.need
	found = q.count
	last_wave = q.manager.get_current_wave_number()==RunSession.TOTAL_WAVES
	size = Vector2(630,384)
	if intro:
		begin = W.make(self,Rect2(154,400,322,65),"Begin",W.GREEN,29,"play",q.dismiss)
		begin.grab_focus()
	_retranslate_interface()

func _retranslate_interface() -> void:
	if begin:
		begin.caption=LocaleManager.text("BEGIN")
		begin.queue_redraw()
	queue_redraw()

func _process(dt: float) -> void:
	clock+=dt
	queue_redraw()

func _draw() -> void:
	var body := Rect2(0,43,630,341)
	W.relief(self,body,Color("774737"),UI.RIM,24,8)
	draw_style_box(UI.box(Color("362330"),Color("bc7f55"),17,2),body.grow(-16))
	var header := Rect2(88,0,454,82)
	W.relief(self,header,W.BERRY,UI.RIM,15,4)
	UI.text(self,header.grow(-9),LocaleManager.text("FORAGE"),36,Color("ffdda0"))
	var art := Vector2(120,175)
	draw_circle(art+Vector2.DOWN*5,76,UI.INK,true,-1,true)
	draw_circle(art,76,UI.RIM,true,-1,true)
	draw_circle(art,72,Color("265955"),true,-1,true)
	draw_circle(art,64,Color("367768"),true,-1,true)
	Cap.leaf(self,art+Vector2(-9,32),-2.32,1.8)
	Cap.leaf(self,art+Vector2(7,34),-.15,1.65)
	Cap.paint(self,art+Vector2(0,7+sin(clock*3)*2),1.53,.065*sin(clock*2))
	UI.text(self,Rect2(207,105,379,42),LocaleManager.text("GOAL"),23)
	var done := found==total
	var label := LocaleManager.text("DONE") if done else "%d / %d"%[found,total]
	UI.text(self,Rect2(218,144,358,58),label,46,UI.UP if done else Color("ffdf88"))
	var stride := minf(30,324.0/total)
	for i in total:
		var at := Vector2(397+(i-(total-1)*.5)*stride,226)
		draw_circle(at,10,Color("a26750"),true,-1,true)
		draw_circle(at,8,UI.UP if i<found else UI.INK,true,-1,true)
	draw_line(Vector2(48,266),Vector2(582,266),Color("9a644b"),2,true)
	UI.text(self,Rect2(38,274,554,40),LocaleManager.text("FINAL_REWARD" if last_wave else "PRIZE"),23,Color("9af5c7"))
	UI.text(self,Rect2(41,315,548,36),LocaleManager.text("OPTIONAL"),21)
	if begin:
		var hint := LocaleManager.text("MOVE_HINT")
		draw_string_outline(UI.FONT,Vector2(0,509),hint,1,630,23,7,UI.INK)
		draw_string(UI.FONT,Vector2(0,509),hint,1,630,23,UI.PAPER)
