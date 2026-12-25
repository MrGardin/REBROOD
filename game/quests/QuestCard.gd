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

func setup(q: Control,intro: bool) -> void:
	name="QuestCard"
	total=q.need
	found=q.count
	kind=q.kind
	last_wave=q.manager.get_current_wave_number()==RunSession.TOTAL_WAVES
	size=Vector2(630,384)
	texture_filter=TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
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
	queue_redraw()

func _draw() -> void:
	var body:=Rect2(0,43,630,341)
	W.relief(self,body,Color("774737"),UI.RIM,24,8)
	draw_style_box(UI.box(Color("362330"),Color("bc7f55"),17,2),body.grow(-16))
	var header:=Rect2(56,0,518,79)
	W.relief(self,header,W.BERRY,UI.RIM,15,4)
	A.pic(self,J.MARKS[kind],Vector2(103,39),60.,.05*sin(clock*3.))
	UI.text(self,Rect2(144,5,407,68),LocaleManager.text("JOB"+str(kind)),32,Color("ffdda0"))
	draw_style_box(UI.box(Color("244341"),Color("dba875"),18,3,3),Rect2(33,101,253,173))
	draw_style_box(UI.box(Color("386858"),Color("467a62"),12,2),Rect2(40,108,239,159))
	Film.show_case(self,kind,clock)
	UI.text(self,Rect2(298,97,296,50),LocaleManager.text("DO"+str(kind)),26)
	UI.text(self,Rect2(295,145,305,54),J.progress(kind,found,total),41,UI.UP if found==total else Color("ffdf88"))
	Cap.bar(self,Rect2(329,205,237,17),found,total)
	UI.text(self,Rect2(293,231,312,38),LocaleManager.text("HOW"+str(kind)),19,Color("ffc6cd"))
	draw_line(Vector2(41,291),Vector2(589,291),Color("9a644b"),2,true)
	var x:=66. if last_wave else 114.
	UI.stamp(self,preload("res://art/shop/coin.png"),Rect2(x,310,44,44))
	UI.text(self,Rect2(x+44,303,68,53),"+2",30,UI.RIM)
	A.pic(self,15,Vector2(x+151,328),54.)
	UI.text(self,Rect2(x+183,303,234,53),LocaleManager.text("PRIZE"),21,UI.UP)
	if last_wave: UI.text(self,Rect2(491,303,107,53),LocaleManager.text("FINAL_REWARD"),18,UI.RIM)
	if begin:
		UI.text(self,Rect2(0,477,630,46),LocaleManager.text("MOVE_HINT"),22)
