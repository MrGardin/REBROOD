extends Control
const W=preload("res://menu/Widgets.gd")
const UI=preload("res://scripts/BroodUI.gd")
const Cap=preload("Cap.gd")
const A=preload("Illustration.gd")
const J=preload("Tasks.gd")
const Film=preload("Lesson.gd")
var total:=0
var found:=0
var kind:=0
var last_wave:=false
var begin: Button
var clock:=0.
var stage:=Node2D.new()
func _lesson()->void:
	Film.show_case(stage,kind,clock)


func setup(q: Control,intro: bool) -> void:
	name="QuestCard"
	total=q.need
	found=q.count
	kind=q.kind
	last_wave=q.manager.get_current_wave_number()==RunSession.TOTAL_WAVES
	size=Vector2(630,384)
	texture_filter=TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var screen:=Control.new()
	screen.position=Vector2(29,93)
	screen.size=Vector2(287,188)
	screen.clip_contents=true
	screen.mouse_filter=MOUSE_FILTER_IGNORE
	add_child(screen)
	screen.add_child(stage)
	stage.scale=Vector2.ONE*1.19
	stage.position=Vector2(-42,-129)
	stage.draw.connect(_lesson)
	if intro:
		begin=W.make(self,Rect2(154,400,322,65),"Begin",W.GREEN,29,"play",q.dismiss)
		begin.grab_focus()
	_retranslate_interface()

func _retranslate_interface() -> void:
	if begin:
		begin.caption=LocaleManager.text("BEGIN")
		begin.queue_redraw()
	queue_redraw()

func _process(dt: float) -> void:
	clock+=dt
	stage.queue_redraw()
	queue_redraw()

func _draw() -> void:
	var body:=Rect2(0,18,630,365)
	W.relief(self,body,Color("55324c"),Color("d89595"),32,7)
	draw_style_box(UI.box(Color("2d1d34"),Color("804066"),25,2),body.grow(-10))
	W.relief(self,Rect2(22,0,586,73),Color("773958"),Color("ffa4ae"),27,4)
	A.pic(self,J.MARKS[kind],Vector2(68,36),67.,.05*sin(clock*3.))
	UI.text(self,Rect2(105,2,478,66),LocaleManager.text("JOB"+str(kind)),31,Color("ffe9b6"))
	draw_style_box(UI.box(Color("346058"),Color("6fd3af"),17,3,3),Rect2(21,85,303,204))
	var phase:=fposmod(clock,Film.PERIOD)/Film.PERIOD
	var step:=0 if phase<.27 else (1 if phase<.655 else 2)
	UI.text(self,Rect2(334,81,270,35),LocaleManager.text("DO"+str(kind)),23)
	UI.text(self,Rect2(333,117,274,39),J.progress(kind,found,total),34,UI.UP if found==total else Color("ffdf88"))
	Cap.bar(self,Rect2(349,164,242,13),found,total)
	for i in 3:
		var y:=187.+i*34.
		if i==step:
			draw_style_box(UI.box(Color("59344d"),Color("8b4766"),14,1),Rect2(333,y,277,33))
		if i<step or (i==2 and phase>.86):
			A.sprite(self,preload("res://art/morph/quest/13.png"),Vector2(349,y+16),25.)
		else: UI.text(self,Rect2(337,y,24,32),str(i+1),18,UI.RIM)
		UI.text(self,Rect2(362,y,241,32),LocaleManager.text("STEP_"+["A","B","C"][i]+str(kind)),17,UI.PAPER if i==step else Color("d7b5cc"))
	draw_style_box(UI.box(Color("41263e"),Color("60334b"),21,1),Rect2(22,301,586,62))
	var x:=66. if last_wave else 114.
	UI.stamp(self,preload("res://art/shop/coin.png"),Rect2(x,310,44,44))
	UI.text(self,Rect2(x+44,303,68,53),"+2",30,UI.RIM)
	A.pic(self,15,Vector2(x+151,328),54.)
	UI.text(self,Rect2(x+183,303,234,53),LocaleManager.text("PRIZE"),21,UI.UP)
	if last_wave: UI.text(self,Rect2(491,303,107,53),LocaleManager.text("FINAL_REWARD"),18,UI.RIM)
	if begin:
		UI.text(self,Rect2(0,477,630,46),LocaleManager.text("MOVE_HINT"),22)
