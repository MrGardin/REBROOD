extends Node2D
## This canvas only follows the mouth. No stat labels or gameplay RNG.
const FOOD := [preload("res://art/winter/apple.png"),preload("res://art/winter/pizza.png"),
	preload("res://art/winter/book.png"),preload("res://art/winter/donut.png"),
	preload("res://art/winter/berry.png"),preload("res://art/winter/cookie.png")]
var actor: Node2D
var age := 0.
var style := -1
var wait_time := 6.
var active := false
var bites := 0
var turn := 0.
var snack := ShaderMaterial.new()

func _ready() -> void:
	snack.shader=preload("res://shop/Snack.gdshader")
	texture_filter=TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

func start(pet: Node2D) -> void:
	cancel()
	actor=pet
	bites=0
	age=0.
	active=true
	style=posmod(style+1,FOOD.size())
	material=null if style==2 else snack
	snack.set_shader_parameter("bites",0)

func cancel() -> void:
	if is_instance_valid(actor): actor.reading=0.
	actor=null
	active=false
	wait_time=7.
	hide()

func advance(dt: float) -> void:
	if not active:
		wait_time-=dt
		return
	age+=dt
	var book := style==2
	var length := 4.6 if book else 3.2
	if age>length or not is_instance_valid(actor):
		cancel()
		return
	var u := smoothstep(0.,.39,age)*(1.-smoothstep(length-.4,length,age))
	var mouth: Transform2D = actor.jaw.get_global_transform_with_canvas()
	var k: float = absf(actor.get_global_transform_with_canvas().get_scale().x)
	var bite := pow(maxf(0.,cos((age-.81)*TAU/.91)),3.)
	if book:
		actor.reading=u
		if bites<3 and age>=.49+1.52*bites:
			Foley.cue("leaf")
			bites+=1
		turn=smoothstep(.44,1.16,fposmod(age,1.52))
		bite=0.
	elif bites<3 and age>=.76+.91*bites:
		actor.react(0)
		Foley.cue("bite")
		bites+=1
		snack.set_shader_parameter("bites",bites)
		if bites==3: actor.wink=1.
	var width := 246. if book else maxf(25.,164.-26.*bites)
	position=mouth.origin+Vector2(12.*sin(age*4.),(93.-74.*bite if not book else 117.)+80.*(1.-u))*k
	rotation=.08*sin(age*4.)-.2*bite
	scale=Vector2.ONE*maxf(.001,width*k*u)
	visible=u>.01 and (book or bites<3)
	queue_redraw()

func _draw() -> void:
	draw_texture_rect(FOOD[style],Rect2(-.5,-.5,1,1),false)
	if style==2 and turn>0. and turn<1.:
		_leaf(turn)

# Sample the ink, highlights and outline of the book's right page. The gutter
# stays pinned while the outer corner lifts first. Each strip has its own
# angle and illumination. On the back use the printed left page.
const STRIPS := 16
func _page_point(u: float, bottom: float, left: bool) -> Vector2:
	var x:=lerpf(130.-2.*bottom,211.+15.*bottom,u)
	var y:=lerpf(54.-19.*u-11.*sin(u*PI),169.-16.*u-12.*sin(u*PI),bottom)
	if left: x=256.-x
	return Vector2(x,y)/256.

func _leaf(progress: float) -> void:
	var indices:=PackedInt32Array()
	var points:=PackedVector2Array()
	var shades:=PackedColorArray()
	var uv:=PackedVector2Array()
	var shadow:=PackedVector2Array()
	var edge:=PackedVector2Array()
	var lift:=sin(PI*progress)
	for i in STRIPS+1:
		var u:=i/float(STRIPS)
		var bend:=sin(PI*u)*lift
		for row in 2:
			var bottom:=float(row)
			var theta:=progress*PI+(.22*u-.11*bottom)*lift
			var right:=_page_point(u,bottom,false)
			var spine:=_page_point(0.,bottom,false)
			var reach:=right.x-spine.x
			var x:=spine.x+reach*cos(theta)+.055*bend
			var y:=right.y-reach*sin(theta)*(.87-.34*bottom)-.05*bend
			var p:=Vector2(x,y)-Vector2.ONE*.5
			points.append(p)
			var tint:=1.-.29*lift*(1.-u)+.10*bend
			shades.append(Color(tint,tint-.045*lift,tint-.10*lift,1.))
			uv.append(_page_point(u,bottom,progress>.5))
			shadow.append(Vector2(spine.x+reach*(.68*cos(theta)+.16*lift),right.y+.02*lift)-Vector2.ONE*.5)
			if row==0: edge.append(p)
		if i<STRIPS:
			var a:=2*i
			indices.append_array(PackedInt32Array([a,a+2,a+1,a+1,a+2,a+3]))
	var last:=points.size()-1
	edge.append(points[last])
	for i in range(STRIPS-1,-1,-1): edge.append(points[2*i+1])
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(),indices,shadow,PackedColorArray([Color(.25,.08,.13,.35*lift)]))
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(),indices,points,shades,uv,
		PackedInt32Array(),PackedFloat32Array(),FOOD[2].get_rid())
	draw_polyline(edge,Color(.24,.07,.14,.90),.012,true)
