extends Node2D
const IDS = {"spit":0,"arc":1,"mine":2,"well":3,"wave":4,"bite":6,"twin":5}
const LIMIT := 144
var ground: Node2D
const FLOOR_RATIO := 0.64
var drawing_floor := false
var white: ImageTexture
var live := []
var sparks := []
var elapsed := 0.0

func _ready() -> void:
	var img := Image.create(2,2,false,Image.FORMAT_RGBA8)
	img.fill(Color.WHITE)
	white = ImageTexture.create_from_image(img)
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://mutations/BroodFX.gdshader")
	material = mat
	z_as_relative = false
	z_index = 3300
	ground = Node2D.new()
	ground.z_as_relative = false
	ground.z_index = -3500
	ground.material = mat
	add_child(ground)
	ground.draw.connect(_floor_draw)

func _floor_draw() -> void:
	drawing_floor = true
	paint()
	drawing_floor = false

func emit(p: Vector2,r: float,id: int,life: float,v: Vector2) -> void:
	if sparks.size() < LIMIT: sparks.append([p,r,id,0.0,life,v])

func flash(p: Vector2,r: float,k: String) -> void:
	emit(p,r*1.23,5+IDS[k],0.35,Vector2.ZERO)
	var n := 3 if r<50 else 6
	for i in n:
		var dir := Vector2.from_angle(i*TAU/n+p.x*0.032)
		emit(p,5.0+float(i%4)*2.2,10 if i%2 else 11,0.31+0.043*(i%5),dir*r*(1.8+0.53*(i%3)))

func trail(a: Vector2,b: Vector2) -> void:
	if a.distance_squared_to(b)>0.9: emit((a+b)*0.5,37,8,0.24,(b-a).normalized()*9)

func render(events: Array,dt: float) -> void:
	# Coincident decals share a visual. The combat list is never
	# modified, so each trigger, explosion and damage event remains live.
	live=[]
	var visible_cells: Dictionary={}
	for e in events:
		if e.kind=="mine" or e.kind=="well":
			var spacing:=23. if e.kind=="mine" else 56.
			var tile:=Vector2i((e.p/spacing).floor())
			var key:=Vector3i(tile.x,tile.y,IDS[e.kind])
			if visible_cells.has(key):
				live[visible_cells[key]]=e
				continue
			visible_cells[key]=live.size()
		live.append(e)
	elapsed+=dt
	for i in range(sparks.size()-1,-1,-1):
		var f: Array=sparks[i]
		f[3]+=dt
		if f[3]>=f[4]: sparks.remove_at(i)
	ground.queue_redraw()
	queue_redraw()

func stamp(p: Vector2,r: float,id: int,t: float,angle:=0.0,seed_value:=0.0) -> void:
	var floor_stamp := id >= 2 and id <= 9
	if drawing_floor != floor_stamp: return
	var canvas: Node2D = ground if drawing_floor else self
	canvas.draw_set_transform(p,0.0 if floor_stamp else angle,Vector2.ONE)
	var size := Vector2(r,r*FLOOR_RATIO if floor_stamp else r)
	canvas.draw_texture_rect(white,Rect2(-size,size*2),false,Color(id/16.0,t,seed_value,1))

func _draw() -> void:
	paint()

func paint() -> void:
	for e in live:
		var t: float = e.age/e.life
		var id: int = IDS[e.kind]
		if drawing_floor and id==0: continue
		if not drawing_floor and id in [2,4]: continue
		var seed_value := fposmod(float(e.start.x)*0.013,1.0)
		var radius: float = e.radius*1.14
		var angle := 0.0
		if id<2:
			var v: Vector2 = e.v if id==0 else (e.goal-e.start+Vector2.UP*520*(1-2*t))/e.life
			angle = v.angle()
			if id==1:
				stamp(e.goal,e.radius*1.14,9,t)
				radius=33.0+6.0*sin(PI*t)
			for j in range(1,5):
				var point: Vector2=e.p-v.normalized()*j*radius*0.48+v.normalized().orthogonal()*sin(j*3.7+elapsed*21)*radius*0.19
				stamp(point,radius*(0.55-0.085*j),10+id,j*0.18)
		elif id==3:
			for j in 6:
				var u := fposmod(t*1.6+j*0.234,1.0)
				stamp(e.p+Vector2.from_angle(j*2.4-u*4.0)*radius*(1.-u)*Vector2(1,FLOOR_RATIO),5.+j%4,10,u)
		stamp(e.p,radius,id,t,angle,seed_value)
	for f in sparks:
		var u: float=f[3]/f[4]
		var q: Vector2=f[0]+f[5]*f[3]*(1.-0.42*u)
		if f[2]>=10: q.y+=110.0*f[3]*f[3]
		stamp(q,f[1]*(1.-u*0.64 if f[2]>=8 else 1.),f[2],u,f[5].angle())
