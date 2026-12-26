extends Node2D

const S = preload("Styles.gd")
const FX = preload("Effects.gd")
const MINE_LIFE := 3.2
const PULL := 285.0
const CELL := 150.0
var events: Array = []
var cells := {}
var mine_cells: Dictionary={}
var frame := -1
var fx = FX.new()

func _ready() -> void:
	top_level = true
	global_transform = Transform2D.IDENTITY
	add_child(fx)

func valid(r) -> bool:
	return RobotChaser.targetable(r)

func _index() -> void:
	if frame!=Engine.get_physics_frames():
		frame = Engine.get_physics_frames()
		cells.clear()
		mine_cells.clear()
		for r in get_tree().get_nodes_in_group(&"enemies"):
			if r is RobotChaser and valid(r):
				var key := Vector2i((r.global_position/CELL).floor())
				if not cells.has(key): cells[key] = []
				cells[key].append(r)
				# Each enemy occupies at most four trigger buckets. Only
				# buckets that can contain a mine within 43px are visited.
				var center: Vector2=r.global_position
				var first:=Vector2i(((center-Vector2(43,43))/86.).floor())
				for dx in 2:
					for dy in 2:
						var tile:=first+Vector2i(dx,dy)
						if not mine_cells.has(tile): mine_cells[tile]=[]
						mine_cells[tile].append(r)

func _trigger(p: Vector2) -> bool:
	_index()
	var bucket=mine_cells.get(Vector2i((p/86.).floor()))
	if bucket==null: return false
	for r in bucket:
		if is_instance_valid(r) and p.distance_squared_to(r.global_position)<=1849. and valid(r): return true
	return false

func nearby(p: Vector2, radius: float) -> Array:
	_index()
	var out := []
	var lo := Vector2i(((p-Vector2.ONE*radius)/CELL).floor())
	var hi := Vector2i(((p+Vector2.ONE*radius)/CELL).floor())
	for x in range(lo.x,hi.x+1):
		for y in range(lo.y,hi.y+1):
			var key := Vector2i(x,y)
			if not cells.has(key): continue
			for r in cells[key]:
				if is_instance_valid(r) and p.distance_squared_to(r.global_position)<=radius*radius and valid(r): out.append(r)
	return out

func closest(p: Vector2, radius: float) -> Array:
	var out := []
	for r in nearby(p,radius):
		if out.is_empty() or p.distance_squared_to(r.global_position)<p.distance_squared_to(out[0].global_position):
			out.push_front(r)
		elif out.size()<2 or p.distance_squared_to(r.global_position)<p.distance_squared_to(out[1].global_position):
			out.insert(1,r)
		if out.size()>2: out.pop_back()
	return out

func spawn(kind: String, u, bits: int, p: Vector2, life: float, radius: float) -> Dictionary:
	var power: float = u.stats.damage if is_instance_valid(u) else 0.0
	var e := {"kind":kind,"u":u,"bits":bits,"p":p,"start":p,"life":life,"age":0.0,"radius":radius,"power":power,"hits":{}}
	Foley.cue(kind)
	events.append(e)
	return e

func fire(u,bits,p: Vector2,direction: Vector2) -> void:
	var e := spawn("spit",u,bits,p,0.88,15)
	if RunSession.family.evo(1):
		var second:=spawn("spit",u,bits,p,0.88,15)
		second.v=direction.normalized().rotated(.115)*670.
	e.v = (direction.normalized() if direction.length()>0 else Vector2.LEFT)*670.0

func arc(u,bits,p,target,robot=null) -> Dictionary:
	var e := spawn("arc",u,bits,p,0.58,90)
	if RunSession.family.evo(2):
		var echo:=spawn("arc",u,bits,p,.78,84)
		echo.goal=target+Vector2(36.,-18.)
		echo.robot=null
	e.goal = target
	e.robot = robot
	return e

func mine(u,bits,p: Vector2) -> Dictionary:
	return spawn("mine",u,bits,p,MINE_LIFE,22)

func cluster(e, distance: float) -> void:
	for i in 3:
		var offset := Vector2.from_angle(i*TAU/3+e.p.x*0.02)*distance
		mine(e.u,e.bits,e.p+offset).power = e.power

func well(u,bits,p: Vector2,power: float=-1) -> void:
	var e := spawn("well",u,bits,p,1.68 if RunSession.family.evo(6) else 1.05,181 if RunSession.family.evo(6) else 132)
	if power>=0: e.power = power
	if bits & S.MINE and bits & S.WELL: cluster(e,34)

func wave(u,bits,p: Vector2,power: float=-1) -> void:
	var e := spawn("wave",u,bits,p,0.38,204 if RunSession.family.evo(4) else 150)
	if power>=0: e.power = power
	if bits & S.WELL: well(u,bits,p,e.power)
	if bits & S.MINE: cluster(e,80)

func hurt(e,r,scale_factor: float) -> void:
	if not valid(r): return
	if is_instance_valid(e.u) and e.u.is_physics_processing():
		e.u._damage_robot(r,r.global_position,scale_factor)
	else:
		if get_tree().has_group("rebound"): get_tree().call_group("rebound","rebound",null,r.global_position)
		var victim = r.runtime_stats
		var effects := []
		var amount: float = RunSession.family.damage(e.power*scale_factor,r.global_position)
		for item in ElementInventory.get_equipped_elements():
			if not item.effect_script: continue
			var effect = item.effect_script.new()
			effect.bind_data(item)
			amount = effect.modify_damage(self,victim,amount,false)
			effects.append(effect)
		var before: float = victim.health
		victim.take_damage(amount,false)
		var impact: float = maxf(0.0,amount-victim.armor) if victim.webbed or victim.allied else before-victim.health
		RunSession.family.hit(r.global_position,before-victim.health)
		for effect in effects:
			if effect is FireEffect:
				var p: Dictionary = effect.data.parameters
				if victim.health>0: FireBurn.apply_to(victim,self,e.power*p.damage_fraction,p.duration,p.tick_interval,p.burn_color)
			else: effect.on_hit(self,victim,r.global_position,impact,false)

func burst(e, radius: float, power: float) -> void:
	fx.flash(e.p,radius,e.kind)
	for r in nearby(e.p,radius): hurt(e,r,power)

func sweep(u,a: Vector2,b: Vector2,hits: Dictionary) -> void:
	fx.trail(a,b)
	var reach: float = u.stats.attack_range+22.0
	for r in nearby(a,reach+a.distance_to(b)):
		var id: int = r.get_instance_id()
		if hits.has(id): continue
		if Geometry2D.get_closest_point_to_segment(r.global_position,a,b).distance_to(r.global_position)<=reach:
			hits[id] = true
			u._damage_robot(r,r.global_position,1.95 if RunSession.family.evo(0) else 1.35)

func impact(e,r) -> void:
	var bits: int = e.bits
	if bits & S.ARC:
		var from: Vector2 = e.u.global_position if is_instance_valid(e.u) else e.start
		arc(e.u,bits,from,r.global_position,r).power = e.power
	if bits & S.WAVE: wave(e.u,bits,e.p,e.power)
	elif bits & S.WELL: well(e.u,bits,e.p,e.power)
	if bits & S.MINE: cluster(e,22)
	fx.flash(e.p,34,"spit")
	hurt(e,r,0.8)

func advance(e,dt: float,pulls: Dictionary) -> bool:
	e.age += dt
	var t: float = minf(1.0,e.age/e.life)
	match e.kind:
		"spit":
			var dest: Vector2 = e.p+e.v*dt
			var first = null
			var best := INF
			for r in nearby(e.p,32+dt*670):
				var foot := Geometry2D.get_closest_point_to_segment(r.global_position,e.p,dest)
				if foot.distance_to(r.global_position)<31 and foot.distance_to(e.p)<best:
					first = r
					best = foot.distance_to(e.p)
			if first!=null:
				e.p = first.global_position
				impact(e,first)
				return false
			e.p = dest
		"arc":
			if valid(e.robot): e.goal = e.robot.global_position
			e.p = e.start.lerp(e.goal,t)+Vector2.UP*520.0*t*(1-t)
			if t>=1:
				burst(e,e.radius,1.1)
				if e.bits & S.WAVE: well(e.u,e.bits,e.p,e.power) # DOCX 19
				if e.bits & S.MINE: cluster(e,42)
		"mine":
			if e.age>=0.19 and _trigger(e.p):
				burst(e,97 if RunSession.family.evo(3) else 66,0.52)
				return false
		"wave":
			for r in nearby(e.p,e.radius*t):
				var id: int = r.get_instance_id()
				if e.hits.has(id): continue
				e.hits[id] = true
				hurt(e,r,1.3-0.99*e.p.distance_to(r.global_position)/e.radius)
		"well":
			for r in nearby(e.p,e.radius):
				var diff: Vector2 = e.p-r.global_position
				pulls[r] = pulls.get(r,Vector2.ZERO)+diff.limit_length(PULL*dt)
	return t<1

func _physics_process(dt: float) -> void:
	var pulls := {}
	var active := events
	events = []
	for e in active:
		if advance(e,dt,pulls): events.append(e)
	for r in pulls:
		if valid(r): r.global_position += pulls[r].limit_length(PULL*dt)
	fx.render(events,dt)
