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
		turn=smoothstep(.54,.94,fposmod(age,1.52))
		bite=0.
	elif bites<3 and age>=.76+.91*bites:
		actor.react(0)
		bites+=1
		snack.set_shader_parameter("bites",bites)
		if bites==3: actor.wink=1.
	var width := 224. if book else maxf(25.,164.-26.*bites)
	position=mouth.origin+Vector2(12.*sin(age*4.),(93.-74.*bite if not book else 105.)+80.*(1.-u))*k
	rotation=.08*sin(age*4.)-.2*bite
	scale=Vector2.ONE*maxf(.001,width*k*u)
	visible=u>.01 and bites<3
	queue_redraw()

func _draw() -> void:
	draw_texture_rect(FOOD[style],Rect2(-.5,-.5,1,1),false)
	if style==2 and turn>0. and turn<1.:
		var x := .35*cos(turn*PI)
		var h := .24+.22*sin(turn*PI)
		if absf(x)<.005: return
		draw_colored_polygon(PackedVector2Array([Vector2(0,-.19),Vector2(x,-h),Vector2(x,.13),Vector2(0,.22)]),Color("fff4cf"))
