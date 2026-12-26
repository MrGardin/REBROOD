extends RefCounted
const R = preload("Roster.gd")
const FX=preload("Ripples.gd")
var unit
var world
var stage
var art
var kind: int
var sequence := 0
var wait := 0.
var wind := 0.
var duration := 0.
var run := 0.
var stride := 0.
var rest := 0.
var charge := Vector2.ZERO
var aim := Vector2.ZERO
var spot := Vector2.ZERO
var time := 0.
var rush := 0.
var fortify := 0.
var pull := 0.
var egg: GrubletBirthEffect
var carry := 0.
var move := ""
var sign_x := 1.
var fast := false

func setup(actor) -> void:
	unit=actor
	world=actor.director
	stage=world.stage
	art=actor.visual
	kind=actor.kind
	wait=randf_range(.8,1.75)
	sign_x=[1.,-1.].pick_random()

func airborne() -> bool:
	return move=="hop" and run>0. and art.lift>10.

func tick(dt: float) -> void:
	var queen: Node2D=unit._queen
	var here: Vector2=unit.global_position
	var diff: Vector2=RunSession.family.focus(queen)-here
	var dist:=diff.length()
	var dir:=diff.normalized()
	var stats: RobotRuntimeStats=unit.runtime_stats
	stats.guarding=maxf(0.,stats.guarding-dt)
	stats.reserve_overflow=minf(stats.shell_rate*.28,stats.reserve_overflow+dt*stats.shell_rate*.28)
	stats.reserve=minf(stats.shell_rate,stats.reserve+dt*stats.shell_rate)
	fast=unit.rank>0 and stats.health<stats.max_health*.5
	time+=dt
	wait-=dt
	rush-=dt
	rest-=dt
	fortify-=dt
	pull-=dt
	stats.armor=19.+world.number if fortify>0 else 0.
	art.boosted=rush>0 or fortify>0 or stats.guarding>0
	art.surge=maxf(0.,art.surge-dt*4.)
	if pull>0. and dist<280. and dist>65. and queen.get_node("ContactDamageArea").monitoring:
		queen.move_and_collide(-dir*61.*dt)
	if run>0.:
		run=maxf(0.,run-dt)
		art.surge=.82
		if move=="hop": art.lift=sin(PI*run/stride)*54.
		# The border has bit 128. Robots share bit 2. Ignore that bit
		# only during the committed dash, preserving area hit detection.
		var previous_mask: int=unit.collision_mask
		unit.collision_mask=128
		_walk(charge)
		unit.collision_mask=previous_mask
		if run<=0.:
			art.lift=0.
			rest=.42 if unit.rank else .24
			if move=="hop":
				stage.land(unit)
				if unit.global_position.distance_to(queen.global_position)<57.: stage.hit(unit,stats.damage,true)
			if move=="ram" and kind==R.STAG and fast and sequence%2==1: wait=.48
		return
	if wind>0.:
		wind=maxf(0.,wind-dt)
		art.charge=1.-wind/duration
		unit.velocity=Vector2.ZERO
		if wind<=0.:
			art.charge=0.
			art.surge=1.
			_fire()
		return
	unit._update_facing(dir)
	if rest>0.:
		unit.velocity=Vector2.ZERO
		return
	var speed: float=stats.move_speed*(1.23 if rush>0 else 1.)*(1.12 if fast else 1.)
	var walk:=dir
	match kind:
		R.BELL,R.CURL,R.BEE,R.SPIDER,R.WING,R.TIDE:
			var reach:=305. if kind in [R.CURL,R.BEE] else 237.
			if dist<reach+65.:
				walk=(dir*clampf((dist-reach)/80.,-.45,1.)+dir.orthogonal()*.64*sign_x)
		R.SCOUT:
			# A subset cuts across a predictable route. Reversing direction
			# leaves their flank exposed. Never redirect an ongoing charge.
			if unit.get_meta("wave_spawn_entry_index",0)%4==0:
				walk=(diff+world.heading*minf(1.48,dist/225.)).normalized()
		R.FIN,R.RAY: walk=dir.rotated(.48*sin(time*4.4))
		R.SHELL: speed*=.5 if fortify>0. else 1.
		R.PINCH:
			walk=_egg_move(dir,dt)
			if carry>0.: speed*=1.25
	if wait<=0. and _prepare(here,dir,dist): return
	_walk(walk*speed)

func _walk(v: Vector2) -> void:
	unit.velocity=v
	unit.move_and_slide()

func _prepare(here: Vector2, dir: Vector2, dist: float) -> bool:
	wait=.21
	if dist>530. and unit.rank==0: return false
	aim=dir
	spot=RunSession.family.focus(unit._queen)
	move=""
	duration=.56
	match kind:
		R.SCOUT,R.PAIR,R.PINCH: return false
		R.FIN:
			if dist<255.: move="skim"
		R.HORN,R.STAG:
			if dist<(515. if kind==R.STAG else 336.): move="ram"
		R.HARE:
			if dist<245.: move="hop"
		R.SHELL: move="guard"
		R.BELL: move="bubble"
		R.WING: move="mend"
		R.RAY: move="fan"
		R.PULL:
			if dist<260.: move="tug"
		R.HUSH:
			if dist<250.: move="hush"
		R.CURL:
			if dist<410.: move="lob"
		R.DART: move="call"
		R.POD: move="hatch"
		R.BEE: move="hatch" if sequence%3==2 else "fan"
		R.SPIDER: move="spray" if sequence%2 else "rain"
		R.TIDE:
			if dist>585.: move="ram"
			else: move=["fan","ram","rain","spray","hatch"][sequence%5]
	if move=="": return false
	if move in ["ram","hop","skim"]:
		duration=.35 if move=="skim" else (.52 if move=="hop" else .83)
		var distance:=minf(dist+80.,540. if unit.rank else 362.)
		if move=="hop": distance=dist
		stride=distance/(670. if unit.rank else 497.)
		stride=maxf(.25,stride)
		charge=dir*distance/stride
		if move=="hop": stage.mark(unit,spot,60.,duration+stride,0.)
		else: stage.mark(unit,here,art.width*.24,duration,0.,here+dir*distance)
	elif unit.rank: duration=.8
	wind=duration
	if unit.rank>0: Foley.cue("bot_hoot" if kind==R.TIDE else "bot_spring")
	elif move in ["ram","hop","skim","fan"]: Foley.cue("bot_spring")
	return true

func _fire() -> void:
	var stats: RobotRuntimeStats=unit.runtime_stats
	var power:=roundf(stats.damage*.81)
	var here: Vector2=unit.global_position
	stage.tell(unit,move,aim)
	sequence+=1
	wait=R.DATA[kind][5]*(.74 if fast else .9)
	rest=.23
	match move:
		"ram","skim","hop":
			run=stride
			Foley.cue("bot_bounce" if move=="hop" else "bot_whoosh")
		"guard":
			fortify=2.35
			stats.armor=19.+world.number
			Foley.cue("bot_hiccup")
		"bubble":
			stage.spread(unit,aim,1,186.,0.,power)
			Foley.cue("bot_bubble")
		"fan":
			var n:=3 if not unit.rank else (5 if kind==R.BEE else 7)
			stage.spread(unit,aim,n+(2 if fast else 0),195.,.29,power)
			Foley.cue("bot_twins")
		"spray":
			var n:=14 if fast else 10
			stage.spread(unit,aim.rotated(.19),n,160.,TAU/n,power*.86)
			Foley.cue("bot_twins")
		"rain","lob":
			var n:=1 if move=="lob" else (5 if fast else 3)
			for i in n:
				var dest:=spot
				if i>0: dest+=Vector2.from_angle(TAU*(i-1)/(n-1)+time)*Vector2(155,105)
				stage.mark(unit,dest,87. if unit.rank else 70.,1.+i*.12,power)
			Foley.cue("bot_bubble")
		"mend","call":
			for other in unit.get_tree().get_nodes_in_group("enemies"):
				if other==unit or not RobotChaser.targetable(other) or other.rank>0 or not other.brain: continue
				if here.distance_to(other.global_position)>215.: continue
				if move=="call":
					other.brain.rush=2.55
					stage.gift(other,FX.BOOST)
				else:
					other.runtime_stats.heal(ceil(other.runtime_stats.max_health*.19))
					stage.gift(other,FX.HEAL)
			Foley.cue("bot_nurse" if move=="mend" else "bot_hello")
		"tug":
			pull=.94
			Foley.cue("bot_nurse")
		"hush":
			for ally in unit.get_tree().get_nodes_in_group("grublets"):
				if here.distance_to(ally.global_position)<215.:
					ally.signal_jam=.68
					stage.gift(ally,FX.SWIRL)
			Foley.cue("bot_purr")
		"hatch":
			world.helpers(here,R.FIN if kind==R.BEE else R.SCOUT,3 if fast else 2)
			Foley.cue("bot_twins")

# Snatch only settled eggs. Move the incubation point, never destroy a brood
# or copy its traits. Its existing incubation timer keeps running.
func _egg_move(dir: Vector2,dt: float) -> Vector2:
	if is_instance_valid(egg):
		carry-=dt
		if carry<=0. or not egg._idle_active:
			release_egg()
			return dir
		var point: Vector2=unit.global_position+Vector2(0,-24)
		point=point.clamp(world._spawn_rect.position,world._spawn_rect.end)
		egg.global_position=point-egg._landing_position
		egg._update_egg_y_sort(egg._landing_position)
		egg._update_shadow_y_sort()
		return -dir
	carry=0.
	if wait>0.: return dir
	var best:=340.
	var nearest: GrubletBirthEffect
	var heading:=dir
	for item in unit.get_tree().get_nodes_in_group("brood_eggs"):
		if not item is GrubletBirthEffect or not item._idle_active or item.has_meta("carried"): continue
		var diff: Vector2=item.to_global(item._landing_position)-unit.global_position
		if diff.length()<best:
			heading=diff.normalized()
			best=diff.length()
			nearest=item
	if nearest and best<48.:
		egg=nearest
		egg.set_meta("carried",true)
		carry=.95
		art.bump()
		stage.gift(unit,FX.GLINT)
		Foley.cue("bot_hiccup")
	return heading

func release_egg() -> void:
	if is_instance_valid(egg):
		egg.remove_meta("carried")
		wait=4.6
	egg=null
	carry=0.
