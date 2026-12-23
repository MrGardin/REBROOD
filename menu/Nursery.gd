extends Control
## Depth-sorted brood around the wordmark. Pointer input is local to the design canvas.
const LOGO = preload("res://art/menu/logo.svg")
const QUEEN = preload("res://art/units/zergs/queen1.png")
const EGG = preload("res://art/units/zergs/egg.png")
const PETS = [preload("res://art/units/zergs/grublet.png"),preload("res://mutations/forms/001.png"),
	preload("res://mutations/forms/018.png"),preload("res://mutations/forms/080.png"),
	preload("res://mutations/forms/023.png"),preload("res://mutations/forms/065.png")]
const GLINT = preload("res://art/shop/glint.svg")
const CENTER := Vector2(616,222)
var ink := ShaderMaterial.new()
var clock := 0.0
var cursor := Vector2.ZERO
var spring := 0.0
var actors: Array[Dictionary] = []
var reading := false
var grab := -1
var hover := -1
var press := Vector2.ZERO
var flick := Vector2.ZERO

func _ready() -> void:
	size = Vector2(1232,706)
	ink.shader = preload("res://menu/SporePool.gdshader")
	var pool := ColorRect.new()
	pool.material = ink
	pool.position = Vector2(-600,-600)
	pool.size = size+Vector2(1200,1200)
	pool.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(pool)
	pool.show_behind_parent = true
	for i in 8:
		actors.append({"p":CENTER,"v":Vector2.ZERO,"radius":0.0,"stage":-1 if i%3==0 else i%6,"pop":0.0,"depth":0.0})

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and grab>=0:
		flick = event.velocity.limit_length(1050)
	if not event is InputEventMouseButton or event.button_index != MOUSE_BUTTON_LEFT: return
	if event.pressed:
		press = event.position
		flick = Vector2.ZERO
		grab = _hit(press)
		if grab>=0: Foley.cue("lift")
		elif _on_logo(press):
			spring = 1.0
			for a in actors: a.v += CENTER.direction_to(a.p)*390
			Foley.cue("feed")
	elif grab>=0:
		var a := actors[grab]
		if press.distance_to(event.position)<10:
			a.stage = (a.stage+1)%PETS.size()
			a.pop = 1.0
			a.v = Vector2(0,-310)
			Foley.cue("hatch")
		else:
			a.v = flick
			Foley.cue("drop")
		grab = -1
	accept_event()

func _on_logo(p: Vector2) -> bool:
	return Rect2(290,100,655,235).has_point(p) or p.distance_to(Vector2(606,371))<65

func _hit(p: Vector2) -> int:
	var best := -1
	for i in actors.size():
		if actors[i].p.distance_to(p)<actors[i].radius and (best<0 or actors[best].depth<actors[i].depth):
			best = i
	return best

func _process(delta: float) -> void:
	var dt := minf(delta,.045)
	clock += dt
	spring = maxf(0,spring-dt*1.65)
	var mouse := get_local_mouse_position()
	if grab>=0 and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT): grab = -1
	cursor = cursor.lerp(((mouse-size*.5)/500).limit_length(1),1-exp(-dt*6))
	ink.set_shader_parameter("drift",cursor*.036)
	hover = _hit(mouse)
	mouse_default_cursor_shape = CURSOR_DRAG if grab>=0 else (CURSOR_POINTING_HAND if hover>=0 or _on_logo(mouse) else CURSOR_ARROW)
	for i in actors.size():
		var a := actors[i]
		var t := TAU*i/actors.size()+clock*.255
		var depth := sin(t)
		var target := CENTER+Vector2(490*cos(t),171*depth+12*sin(clock*2+i))+cursor*(14+depth*11)
		# Leave the queen visible as the front row crosses the center.
		if depth>0: target.y -= 7*depth
		if grab==i:
			a.p = mouse
			a.v = Vector2.ZERO
		else:
			if a.radius==0: a.p = target
			a.v += ((target-a.p)*25-a.v*6)*dt
			a.p += a.v*dt
		a.depth = 2.0 if grab==i else depth
		a.radius = 49+depth*11+(10 if i==hover else 0)
		a.pop = maxf(0,a.pop-2*dt)
	queue_redraw()

func _draw() -> void:
	# Two currents of translucent winged seeds drifting in the eddies.
	for i in 15:
		var u := fposmod(i*.618+clock*(.013+.002*(i%4)),1)
		var a := u*TAU+i*.73
		var p := Vector2(616,335)+Vector2(702*cos(a),418*sin(a))*(.74+.09*sin(i*7.1+clock*.35))
		var wave := sin(clock*1.2+i)
		draw_set_transform(p+cursor*(i%3)*10,a+1.1+wave*.38,Vector2.ONE*(.73+.25*wave))
		for side in [-1,1]:
			var h: float = side*(.7+.24*sin(clock*3+i))
			draw_colored_polygon([Vector2(-2,0),Vector2(-13,-4*h),Vector2(-23,-14*h),Vector2(-12,-14*h),Vector2(-4,-9*h)],Color("ffdb852c"))
			draw_line(Vector2(-1,0),Vector2(-18,-11*h),Color("ffebaa38"),1.7,true)
		draw_line(Vector2(-3,0),Vector2(4,0),Color("ffdb8670"),3,true)
	draw_set_transform(Vector2.ZERO)
	if reading: return
	for i in actors.size():
		if actors[i].depth<0 or _behind_queen(i): _actor(i)
	var bounce := spring*sin(spring*TAU*1.5)
	draw_set_transform(CENTER+cursor*8+Vector2(0,5*sin(clock*1.9)),.018*sin(clock)+cursor.x*.034,Vector2(1+.069*bounce,1-.10*bounce))
	BroodUI.stamp(self,LOGO,Rect2(-359,-178,718,356),10)
	draw_set_transform(Vector2(616,354+sin(clock*2.3)*5)+cursor*13,-.06+cursor.x*.10,Vector2(1-.12*bounce,1+.16*bounce))
	BroodUI.stamp(self,QUEEN,Rect2(-89,-89,178,178),7)
	draw_set_transform(Vector2.ZERO)
	for i in actors.size():
		if actors[i].depth>=0 and not _behind_queen(i): _actor(i)

func _behind_queen(i: int) -> bool:
	return i!=grab and actors[i].depth>.93

func _actor(i: int) -> void:
	var a := actors[i]
	var s: float = a.radius*1.2
	var f: float = sin(a.pop*PI*2)*.18
	draw_set_transform(a.p,sin(clock*2.4+i)*.14+clampf(a.v.x*.0005,-.32,.32),Vector2(1+f,1-f))
	BroodUI.stamp(self,EGG if a.stage<0 else PETS[a.stage],Rect2(-s,-s,2*s,2*s),6)
	for j in 6:
		if a.pop<=0: break
		var p: Vector2 = Vector2.RIGHT.rotated(j*TAU/6.0)*s*(1.7-a.pop)
		draw_texture_rect(GLINT,Rect2(p-Vector2.ONE*13,Vector2.ONE*26),false,Color(1,1,1,a.pop))
	draw_set_transform(Vector2.ZERO)
