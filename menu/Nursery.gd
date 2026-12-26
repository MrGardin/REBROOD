extends Control
## Depth-sorted brood around the wordmark. Pointer input is local to the design canvas.
const LOGO = preload("res://art/menu/logo.svg")
const EGG = preload("res://art/units/zergs/egg.png")
const PETS := [0,1,2,4,8,16,32,64,3,9,18,72,27,85,95]
const Doll = preload("res://mutations/Hatchling.gd")
var cast := []
var siblings := []
var queen := preload("res://scripts/QueenPortrait.gd").new()
var front := Node2D.new()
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
	add_child(queen)
	var d:=preload("res://family/Regalia.gd").random_look()
	var empty:=Genes.new()
	queen.preview(d,empty)
	front.name = "FrontRow"
	front.draw.connect(_front_row)
	add_child(front)
	for i in 8:
		var pet := Doll.new()
		add_child(pet)
		pet.try_on(d,empty)
		cast.append(pet)
		var sibling := Doll.new()
		add_child(sibling)
		sibling.try_on(d,empty)
		siblings.append(sibling)
		actors.append({"p":CENTER,"v":Vector2.ZERO,"radius":0.0,"stage":-1 if i%3==0 else [0,1,2,4,7,5,6,8][i],"pop":0.0,"depth":0.0})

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
		if depth>0: target.y -= 7*depth+179.*smoothstep(.87,.987,depth)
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
		var pet = cast[i]
		pet.visible = not reading and a.stage>=0
		var sibling = siblings[i]
		sibling.visible=pet.visible and PETS[a.stage]==32
		sibling.set_process(sibling.visible)
		pet.set_process(pet.visible)
		if pet.visible:
			if pet.mask!=PETS[a.stage]:
				pet.dress(PETS[a.stage])
				pet.react(PETS[a.stage] if a.stage<8 else 0)
			pet.show_behind_parent=depth<0 or _behind_queen(i)
			pet.position=a.p
			pet.rotation=sin(clock*2.4+i)*.14+clampf(a.v.x*.0005,-.32,.32)
			var stretch: float=sin(a.pop*PI*2)*.18
			pet.scale=Vector2(1.+stretch,1.-stretch)*a.radius*.0048
			pet.running=clampf(a.v.length()/350.,0.,1.)
			if sibling.visible:
				sibling.dress(32)
				sibling.show_behind_parent=pet.show_behind_parent
				sibling.running=pet.running
				pet.scale*=.58
				sibling.scale=pet.scale
				pet.scale.x*=-1.
				pet.position.x-=a.radius*.53
				sibling.position=a.p+Vector2(a.radius*.53,0)
				sibling.rotation=-pet.rotation
	queen.visible = not reading
	front.visible = not reading
	if not reading:
		var bounce := spring*sin(spring*TAU*1.5)
		var at := Vector2(616,354+sin(clock*2.3)*5)+cursor*13
		queen.present(clock,at,170.,-.06+cursor.x*.10,cursor,&"glee" if spring>.35 else &"",bounce)
	front.queue_redraw()
	queue_redraw()

func _draw() -> void:
	if reading: return
	for i in actors.size():
		if actors[i].depth<0 or _behind_queen(i): _actor(i,self)
	var bounce := spring*sin(spring*TAU*1.5)
	draw_set_transform(CENTER+cursor*8+Vector2(0,5*sin(clock*1.9)),.018*sin(clock)+cursor.x*.034,Vector2(1+.069*bounce,1-.10*bounce))
	BroodUI.stamp(self,LOGO,Rect2(-359,-178,718,356),10)

func _front_row() -> void:
	for i in actors.size():
		if actors[i].depth>=0 and not _behind_queen(i): _actor(i,front)

func _behind_queen(i: int) -> bool:
	return i!=grab and actors[i].depth>.91

func _actor(i: int, canvas: CanvasItem) -> void:
	var a := actors[i]
	var s: float = a.radius*1.2
	var f: float = sin(a.pop*PI*2)*.18
	canvas.draw_set_transform(a.p,sin(clock*2.4+i)*.14+clampf(a.v.x*.0005,-.32,.32),Vector2(1+f,1-f))
	if a.stage<0:
		BroodUI.stamp(canvas,EGG,Rect2(-s,-s,2*s,2*s),6)
	for j in 6:
		if a.pop<=0: break
		var p: Vector2 = Vector2.RIGHT.rotated(j*TAU/6.0)*s*(1.7-a.pop)
		canvas.draw_texture_rect(GLINT,Rect2(p-Vector2.ONE*13,Vector2.ONE*26),false,Color(1,1,1,a.pop))
	canvas.draw_set_transform(Vector2.ZERO)
