extends Control
## The five silhouettes share a baseline. A split below the flippers separates
## the overlapping bounding boxes of the three rightmost drawings.
const SHEET = preload("res://art/menu/pup.svg")
const FRAMES := [[20,280,280],[286,537,537],[540,798,780],[780,1050,1073],[1050,1327,1327]]
const REACTIONS := [2,1,4,3,0,1,3,4,2,1,0,4,1,3,2,4,0,1]
const SOUND := ["pup_chirp","pup_trill","pup_chirp","pup_sigh","pup_laugh"]
var clock := 0.0
var route := 0.0
var pose := 0
var left := false
var tilt := 0.0
var stretch := 0.0
var talking := 0.0
var index := -1
var attention := 0.0
var motion := 0.0
var segment := -1

func _ready() -> void:
	name = "Pup"
	size = Vector2(138,122)
	mouse_default_cursor_shape = CURSOR_POINTING_HAND
	_process(0)

func _has_point(p: Vector2) -> bool:
	var d := (p-size*.5)/Vector2(70,60)
	return d.length_squared()<1 and (pose!=3 or p.y>40)

func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT and e.pressed:
		accept_event()
		index = (index+1)%REACTIONS.size()
		pose = REACTIONS[index]
		talking = 5.8
		motion = 0
		Foley.cue(SOUND[pose])
		queue_redraw()

func _process(delta: float) -> void:
	if not visible: return
	var dt := minf(delta,.06)
	clock += dt
	attention = move_toward(attention,1.0 if get_viewport().gui_get_hovered_control()==self else 0.0,dt*6)
	if talking>0:
		talking -= dt
		motion += dt
		tilt = (.32 if pose==2 else .14)*sin(motion*13)*exp(-motion*1.5)
		stretch = .19*sin(motion*19)*exp(-motion*2.6)
	else:
		# Slow down under the cursor so a click never turns into a chase.
		route = fposmod(route+dt*(1.0-.96*attention),28.0)
		var t := fmod(route,14)
		left = route>=14
		var x := 0.0
		var y := 554.0
		var phase := 0 if t<5 else (1 if t<7.8 else (2 if t<9.5 else 3))
		if phase!=segment:
			segment=phase
			if segment==2: Foley.cue("land")
		match phase:
			0:
				var u := fmod(t,1.0)
				x = 125+85*(1-cos(PI*t/5))*.5
				y -= 4*u*(1-u)*42
				pose = 0 if u>.15 else 1
				tilt = -.14*sin(TAU*u)
				stretch = -.13*cos(TAU*u)
			1:
				var u := (t-5)/2.8
				x = lerpf(210,1096,smoothstep(0,1,u))
				y -= sin(PI*u)*438
				pose = 4
				tilt = -.41*cos(PI*u)
				stretch = .05*sin(t*13)
			2:
				x = 1096
				pose = 2
				tilt = .25*sin(t*11)*exp(7.8-t)
				stretch = -.19*cos((t-7.8)*16)*exp((7.8-t)*4)
			3:
				x = 1096-11*smoothstep(9.5,14,t)
				pose = 3 if t<13.25 else 1
				tilt = 0
				stretch = .04*sin(t*5)
		if left:
			x = 1232-x
			tilt *= -1
		position = Vector2(x,y)-size*.5
	queue_redraw()

func _draw() -> void:
	var k := (.49+.035*attention)*(1+.013*sin(clock*4))
	var face_left := position.x>547 if segment>=2 or talking>0 else left
	var flip := -1 if face_left==(pose==0) else 1
	draw_set_transform(Vector2(69,118),tilt,Vector2(flip*k*(1-stretch*.6),k*(1+stretch)))
	var frame: Array = FRAMES[pose]
	var center := (int(frame[0])+int(frame[1]))*.5
	var scale_px := SHEET.get_width()/1344.0
	for drop in [12,0]:
		for strip in 2:
			var start := int(frame[0])
			if pose==3 and strip==0: start=800
			if pose==4 and strip==1: start=1073
			var src := Rect2(start,258 if strip==0 else 448,int(frame[strip+1])-start,190 if strip==0 else 62)
			var dst := Rect2(src.position-Vector2(center,505-drop),src.size)
			draw_texture_rect_region(SHEET,dst,Rect2(src.position*scale_px,src.size*scale_px),Color("1c0b2099") if drop else Color("fff5f9"))
	draw_set_transform(Vector2.ZERO)
	if talking<=0: return
	var above := position.y>117
	var b := Rect2(clampf(position.x+69-178,18,858)-position.x,-112 if above else 146,356,90)
	if pose==3 and above: b.position.y+=32
	var tip := Vector2(69,b.end.y if above else b.position.y)
	var sign_y := 1 if above else -1
	# One continuous contour. The pointer replaces a segment of the border.
	var contour := PackedVector2Array()
	for j in 4:
		var corner: Vector2 = b.get_center() + (b.size*.5-Vector2.ONE*24)*[Vector2(1,-1),Vector2.ONE,Vector2(-1,1),Vector2(-1,-1)][j]
		for step in 13:
			contour.append(corner+Vector2.from_angle((j-1+step/12.)*PI*.5)*24)
		if j==(1 if above else 3):
			contour.append(tip+Vector2(14*sign_y,0))
			contour.append(tip+Vector2(6,19*sign_y))
			contour.append(tip-Vector2(14*sign_y,0))
	draw_set_transform(Vector2.DOWN*5)
	draw_colored_polygon(contour,BroodUI.CAST)
	draw_set_transform(Vector2.ZERO)
	draw_colored_polygon(contour,BroodUI.PAPER)
	contour.append(contour[0])
	draw_polyline(contour,BroodUI.INK,4,true)
	var lines := LocaleManager.text("PUP"+str(index)).split("\n")
	var fs := 20
	for line in lines:
		while fs>12 and BroodUI.FONT.get_string_size(line,0,-1,fs).x>326: fs-=1
	for i in lines.size():
		draw_string(BroodUI.FONT,b.position+Vector2(15,39+25*i),lines[i],HORIZONTAL_ALIGNMENT_CENTER,326,fs,BroodUI.INK)
