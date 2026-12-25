extends Node2D
## Damage and all timed cues use the same arena clock. One owner for both
## drawing layers, including the few particles that outlive their source.
const R=preload("Roster.gd")
const SHEET=preload("res://art/units/parade/bursts.png")
const P:=Vector2(1.,.66)
enum { COMET, BUBBLE, RUSH, FLARE, SHIELD, HEAL, BOOST, SWIRL, STEAM, POP, GLINT, CHIP, DUST, MINT, ROSE, BUD }
# Exact native atlas rectangles. Do not sample a neighbour at reduced scale.
const TILES:=[
	Rect2(41,119,258,140),Rect2(366,77,217,222),Rect2(659,82,232,214),Rect2(955,64,246,241),
	Rect2(45,350,254,270),Rect2(348,361,245,249),Rect2(655,367,236,230),Rect2(951,361,253,248),
	Rect2(37,668,267,232),Rect2(328,636,288,283),Rect2(670,667,208,214),Rect2(980,672,208,212),
	Rect2(24,979,294,202),Rect2(359,964,253,226),Rect2(665,964,244,229),Rect2(954,961,244,231)]
const LIMIT:=152
var queen: Node2D
var shots: Array[Dictionary]=[]
var effects: Array[Dictionary]=[]
var motes: Array[Dictionary]=[]
var gate:=0.
var clock:=0.
var finale:=false
var ground: Node2D

func _ready() -> void:
	z_index=3030
	texture_filter=TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	ground=Node2D.new()
	ground.z_as_relative=false
	ground.z_index=-3100
	add_child(ground)
	ground.draw.connect(_ground)

static func _stamp(canvas: CanvasItem, tile: int, point: Vector2, size: float, angle:=0., alpha:=1., ratio:=Vector2.ONE) -> void:
	if size<1. or alpha<=.01: return
	var crop: Rect2=TILES[tile]
	var span:=crop.size*(size/maxf(crop.size.x,crop.size.y))
	canvas.draw_set_transform(point,angle,ratio)
	canvas.draw_texture_rect_region(SHEET,Rect2(-span*.5,span),crop,Color(1.,1.,1.,clampf(alpha,0.,1.)),false,true)

func mote(icon: int, p: Vector2, v: Vector2, size: float, span: float, angle:=0., spin:=0., gravity:=0., floor_fx:=false) -> void:
	if motes.size()>=LIMIT: return
	motes.append({"icon":icon,"p":p,"v":v,"size":size,"span":span,"age":0.,"angle":angle,"spin":spin,"g":gravity,"floor":floor_fx})

func scatter(bot) -> void:
	var w: float=bot.visual.width
	var at: Vector2=bot.global_position+Vector2.DOWN*w*.1
	var signature: int=[GLINT,COMET,CHIP,DUST,SHIELD,BUBBLE,HEAL,MINT,BUBBLE,ROSE,SWIRL,BUD,
			BOOST,GLINT,BUD,CHIP,MINT,SWIRL,GLINT][bot.kind]
	var amount: int=4+bot.rank*3
	mote(STEAM,at,Vector2.UP*40.,w*.78,.35,0.,.75)
	for i in amount:
		var v:=Vector2.from_angle((i+.3)*TAU/amount+bot.kind)*w
		mote(signature if i%2==0 else CHIP,at+v*.06,v*1.24-Vector2.DOWN*w*.73,
			w*(.195+.06*(i%3)),.43+.035*(i%4),v.angle(),(-1. if i%2 else 1.)*6.,w*4.7)
	if bot.rank>0: mote(POP,at,Vector2.UP*21.,w*.68,.29)

func impact(point: Vector2, scale: float, icon:=POP) -> void:
	mote(icon,point,Vector2.UP*21.,scale,.23,-.2,1.35)
	for i in 4:
		var ray:=Vector2.from_angle(i*PI*.5+.47)
		mote(GLINT,point+ray*scale*.16,ray*scale*2.,scale*.33,.31,0.,3.)

func block(bot) -> void:
	var at: Vector2=bot.global_position+Vector2(0.,-bot.visual.width*.18)
	impact(at,31.,MINT)
	Foley.cue("bot_bubble")

func land(bot) -> void:
	var at: Vector2=bot.global_position+Vector2.DOWN*bot.visual.width*.28
	for i in [-1.,1.]:
		mote(DUST,at,Vector2(i*87.,-31.),bot.visual.width*.48,.34,0. if i>0 else PI,i*.34,45.,true)
	impact(at,bot.visual.width*.35,FLARE)

func spread(bot, direction: Vector2, n: int, speed: float, gap: float, power: float) -> void:
	var origin: Vector2=bot.global_position
	var tile:=BUBBLE if bot.kind==R.BELL else COMET
	for i in n:
		var heading:=direction.rotated((i-(n-1)*.5)*gap)
		var point: Vector2=origin+heading*(26.+bot.rank*22.)
		shots.append({"by":bot,"p":point,"v":heading*speed,"life":3.7,"power":power,"tile":tile})
	mote(FLARE,origin+direction*bot.visual.width*.26,direction*67.,bot.visual.width*.37,.21)

func mark(bot, p: Vector2, size: float, duration: float, power: float, end:=Vector2.INF) -> void:
	effects.append({"by":bot,"start":bot.global_position,"p":p,"r":size,"life":duration,
		"span":duration,"power":power,"end":end})

func hit(bot, power: float, contact:=false) -> void:
	if gate>0. or not RobotChaser.targetable(bot): return
	var area:=queen.get_node("ContactDamageArea") as QueenContactDamageArea
	if not area.monitoring or not area.is_inside_tree(): return
	gate=.54
	var dir: Vector2=queen.global_position.direction_to(bot.global_position)
	if contact:
		bot.visual.bump()
		var swipe:=MINT if bot.kind in [R.PINCH,R.HARE,R.SHELL] else ROSE
		mote(swipe,queen.global_position+dir*39.,-dir*73.,54.,.25,dir.angle()-.48,4.)
	impact(queen.global_position+dir*23.,41.)
	area.receive_attack(bot,power)

func tell(bot, action: String, aim: Vector2) -> void:
	var at: Vector2=bot.global_position
	var w: float=bot.visual.width
	match action:
		"guard":
			mote(SHIELD,at,Vector2.UP*107.,w*.45,.51,-.13,.3)
			for i in [-1.,1.]: mote(MINT,at+Vector2(i*w*.32,0.),Vector2(-i*38.,-15.),w*.48,.34,PI if i<0 else 0.)
		"tug","hush","mend","call","hatch":
			var icon: int={"tug":MINT,"hush":SWIRL,"mend":HEAL,"call":BOOST,"hatch":BUD}[action]
			mote(icon,at,Vector2.UP*83.,w*.44,.55,0.,2. if action=="hush" else 0.)
			for i in 4:
				var v:=Vector2.from_angle(i*PI*.5+.34)
				mote(GLINT,at+v*.26*w,v*58.,18.,.34,i*1.4,4.)
		"rain","lob","spray": mote(FLARE,at+Vector2.UP*w*.22,Vector2.UP*32.,w*.39,.31)
		"hop","ram","skim":
			mote(DUST,at+Vector2.DOWN*w*.24,-aim*95.,w*.55,.31,aim.angle()+PI,0.,0.,true)

func gift(to: Node2D, symbol: int) -> void:
	mote(symbol,to.global_position,Vector2.UP*91.,34.,.6,0.,3. if symbol==SWIRL else 0.)

func _physics_process(dt: float) -> void:
	if (not finale and not is_instance_valid(queen)) or RunSession.defeated or is_queued_for_deletion(): return
	clock+=dt
	gate=maxf(0.,gate-dt)
	for i in range(motes.size()-1,-1,-1):
		var m:=motes[i]
		m.age+=dt
		if m.age>=m.span: motes.remove_at(i)
	if finale and motes.is_empty():
		queue_free()
		return
	for i in range(shots.size()-1,-1,-1):
		var shot:=shots[i]
		shot.life-=dt
		if shot.life<=0. or not RobotChaser.targetable(shot.by):
			mote(STEAM,shot.p,Vector2.UP*22.,23.,.23)
			shots.remove_at(i)
			continue
		shot.p+=shot.v*dt
		if shot.p.distance_squared_to(queen.global_position)<34.*34.:
			hit(shot.by,shot.power)
			shots.remove_at(i)
	for i in range(effects.size()-1,-1,-1):
		var fx:=effects[i]
		fx.life-=dt
		if not RobotChaser.targetable(fx.by):
			effects.remove_at(i)
		elif fx.life<=0.:
			if fx.power>0.:
				if ((queen.global_position-fx.p)/P).length()<=fx.r: hit(fx.by,fx.power)
				impact(fx.p,fx.r*1.15)
				for k in 5:
					var dir:=Vector2.from_angle(TAU*k/5.)*P
					mote(DUST,fx.p+dir*19.,dir*150.,48.,.33,dir.angle(),0.,0.,true)
				Foley.cue("bot_bounce")
			effects.remove_at(i)
	queue_redraw()
	ground.queue_redraw()

func _particles(canvas: Node2D, below: bool) -> void:
	for m in motes:
		if m.floor!=below: continue
		var t: float=m.age/m.span
		var pos: Vector2=m.p+m.v*m.age*(1.-t*.28)+Vector2.DOWN*.5*m.g*m.age*m.age
		var size: float=m.size*(.48+.61*smoothstep(0.,.22,t))*(1.-.39*t)
		_stamp(canvas,m.icon,pos,size,m.angle+m.spin*m.age,1.-smoothstep(.55,1.,t))

func _ground() -> void:
	_particles(ground,true)
	for fx in effects:
		var t: float=1.-fx.life/fx.span
		if fx.end!=Vector2.INF:
			# Interlocking, traveling chevrons rather than a targeting ray.
			var path: Vector2=fx.end-fx.p
			var n:=clampi(int(path.length()/53.),2,9)
			var heading:=path.angle()
			for i in n:
				var u: float=(i+.65)/n
				var pulse:=smoothstep(-.25,.07,t-u)
				_stamp(ground,RUSH,fx.p+path*u,clampf(fx.r*1.65,28.,52.)*(.8+.2*pulse),heading,.38+.54*pulse)
			continue
		# Project little inward-facing petals onto the playable ground plane.
		var r: float=fx.r
		for j in 6:
			var axis:=Vector2.from_angle(TAU*j/6.+(1.-t)*.49)
			var arrow:=axis*P
			_stamp(ground,ROSE if fx.power>0. else RUSH,fx.p+arrow*r*(1.05-.14*t),r*.45,arrow.angle()+PI,.63+.32*t)
		_stamp(ground,FLARE,fx.p,r*(.34+.6*t*t),0.,.56+.4*t,P)

func _signals(bot) -> void:
	var b=bot.brain
	if not b or not bot.runtime_stats.hostile(): return
	var at: Vector2=bot.global_position
	var w: float=bot.visual.width
	var top: Vector2=at+Vector2.UP*w*.5
	if bot.visual.reach>.21 and bot.visual.contact<=0. and is_instance_valid(queen):
		var heading:=at.direction_to(queen.global_position)
		_stamp(self,GLINT,at+heading*w*.35,bot.visual.reach*26.,clock*4.)
	if b.fortify>0.:
		var t:=clampf(b.fortify/.28,0.,1.)
		_stamp(self,SHIELD,top+Vector2.DOWN*(6.+sin(clock*6.)*2.),w*.36*t)
		for i in [-1.,1.]:
			_stamp(self,MINT,at+Vector2(i*w*.405,5.),w*.33,0. if i>0 else PI,t*.94)
	if b.rush>0.: _stamp(self,BOOST,top,21.,0.,minf(1.,b.rush*3.))
	if b.carry>0.: _stamp(self,GLINT,top,23.,clock*3.)
	if b.pull>0. and is_instance_valid(queen):
		for i in 3:
			var f:=fposmod(clock*1.8+i/3.,1.)
			_stamp(self,MINT,queen.global_position.lerp(at,f),28.,queen.global_position.direction_to(at).angle(),sin(f*PI))
	if b.run>0. and b.move!="hop":
		var dir: Vector2=b.charge.normalized()
		for i in [-1.,1.]:
			_stamp(self,DUST,at-dir*w*.35+dir.orthogonal()*i*w*.14,w*.5,dir.angle()+PI,.67)
	if b.wind<=0.: return
	var progress: float=bot.visual.charge
	match b.move:
		"mend","call","hatch","guard","tug","hush":
			var icon: int={"mend":HEAL,"call":BOOST,"hatch":BUD,"guard":SHIELD,"tug":MINT,"hush":SWIRL}[b.move]
			_stamp(self,icon,top,w*(.19+.22*progress),clock*3. if icon==SWIRL else 0.)
			for i in 3:
				var a:=Vector2.from_angle(i*TAU/3.+progress*2.)
				_stamp(self,GLINT,at+a*P*w*(.76-.43*progress),18.,clock*5.)
		"spray","fan","bubble","lob","rain":
			var n:=5 if b.move=="spray" else (3 if b.move=="fan" else 1)
			for i in n:
				var v: Vector2=b.aim.rotated(TAU*i/n if n==5 else (i-(n-1)*.5)*.35)
				if b.move in ["lob","rain"]: v=Vector2.UP
				_stamp(self,BUBBLE,at+v*w*.43,9.+progress*13.,0.,.95)
		"ram","skim","hop":
			_stamp(self,FLARE,at+b.aim*w*.39,11.+progress*13.,progress*.42)

func _draw() -> void:
	if finale:
		_particles(self,false)
		return
	for bot in get_tree().get_nodes_in_group("wave_spawned_enemies"):
		if bot is RobotChaser and bot.director==get_parent() and not bot._is_dying: _signals(bot)
	for shot in shots:
		var v: Vector2=shot.v
		var p: Vector2=shot.p
		_stamp(self,FLARE,p-v*.098,12.,clock*4.,.58)
		_stamp(self,shot.tile,p,v.length()*.16,v.angle())
	for fx in effects:
		if fx.power<=0.: continue
		var t: float=1.-fx.life/fx.span
		var p: Vector2=fx.start.lerp(fx.p,t)-Vector2.DOWN*110.*sin(t*PI)
		_stamp(self,BUBBLE,p,35.+sin(PI*t)*9.,t*.65)
		_stamp(self,GLINT,p+Vector2(-11,-11),13.,clock*4.)
	_particles(self,false)
