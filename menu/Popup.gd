extends Control
const W = preload("res://menu/Widgets.gd")
var heading := ""
var prompt := ""
var fields := []
var values := []
var meters := []

func _draw() -> void:
	var body := Rect2(0,43,size.x,size.y-43)
	W.relief(self,body,Color("55352d"),BroodUI.RIM,24,8)
	draw_style_box(BroodUI.box(Color("30202a"),Color("a36f52"),17,2),body.grow(-16))
	var cap := Rect2(56,0,size.x-112,82)
	W.relief(self,cap,W.BERRY,BroodUI.RIM,15,4)
	BroodUI.text(self,cap.grow(-10),heading,39,Color("ffdda0"))
	if prompt: BroodUI.text(self,Rect2(25,103,size.x-50,52),prompt,23)
	for i in fields.size():
		var y := 117+i*88
		BroodUI.text(self,Rect2(31,y,233,59),fields[i],27)
		var r := Rect2(353,y,249,59)
		draw_style_box(BroodUI.box(Color("1e1420"),Color("895940"),12,2),r)
		BroodUI.text(self,r.grow(-8),values[i],26,BroodUI.RIM)
		if i>=2:
			for k in 10:
				var col := Color("77dec2") if k<meters[i-2] else Color("574047")
				draw_style_box(BroodUI.box(col,col,2,0),Rect2(374+k*21,y+49,18,4))
