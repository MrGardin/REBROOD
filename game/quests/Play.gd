extends Node2D
## One instance per wave. No autoload timers or objects carried into the shop.
const J = preload("Tasks.gd")
const A = preload("Illustration.gd")
const R = preload("res://units/robots/parade/Roster.gd")
const P = preload("res://game/quests/Presentation.gd")
var q
var hero: Node2D
var bounds: Rect2
var kind: int
var factor: float
var t:=0.
var score:=0
var goal:=0
var home:=Vector2.ZERO
var player:=Vector2.ZERO
var objects: Array[Vector2]=[]
var kids: Array[Vector2]=[]
var route: Array[Vector2]=[]
var pins: Array=[]
var events: Array=[]
var floor_layer:=Node2D.new()
var aim:=Vector2.ZERO
var pos:=Vector2.ZERO
var v:=Vector2.ZERO
var angle:=0.
var cooldown:=0.
var danger:=0.
var flash:=0.
var state:=""
var held:=false
var attacks:=0
var flight:={}
var path:=PackedVector2Array()
var tagged:={}
var scraps: Array[Dictionary]=[]
var props: Array[Node2D]=[]
var surface: Node2D
var ribbon: Node2D
var bite:=0.
var roll:=0.
var spin:=0.
var ending:=false
var random:=RandomNumberGenerator.new()
var waves:=0
var end_time:=0.
var next_turn:=0.
var eaten:=-1

func begin(controller, id: int, wave: int) -> void:
	q=controller
	hero=q.queen
	player=hero.global_position
	kind=id
	goal=q.need
	waves=wave
	factor=(wave-1)/15.
	random.seed=q.rng.randi()
	bounds=q.arena.get_node("Field").playable_rect().grow(-140)
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	z_index=2030
	add_child(floor_layer)
	floor_layer.z_as_relative=false
	floor_layer.z_index=-3300
	floor_layer.draw.connect(_ground)
	angle=random.randf_range(0,TAU)
	home=point(player,330,angle)
	match kind:
		J.DUCK:
			home=point(player,(835+factor*672)*.73,angle)
			for i in 3:
				objects.append(point(player,(1050+factor*486)*.73,angle+(i+1)*PI*.5))
			route.append(player)
		J.CATCH:
			add_to_group("rebound")
		J.BROTHER:
			home=point(player,670+factor*680,angle)
			pos=point(player,605+factor*670,angle+PI)
			# Keep the 128 px delivery radius out of the rolling distance.
			var cut:=maxf(0.,pos.distance_to(home)-128.)*.20
			var direction:=pos.direction_to(home)
			pos+=direction*cut
			home-=direction*cut
			angle=0.
		J.RAM:
			_start_ram()
		J.THIEF:
			_steal()
		J.COIL:
			home=point(player,370,angle)
			pos=point(player,370,angle+PI)
		J.BUBBLE:
			for i in 4: objects.append(point(player,690+factor*170,angle+i*PI*.5))
			_balloon()
		J.GARDEN, J.FISH:
			home=point(player,245,angle)
			_supply()
		J.LOOP:
			q.arena.enemy_spawner.wrecked.connect(_mark_scrap)
			path.append(player)
	_update_pins()
	_prepare_art()

func point(origin: Vector2, radius: float, rad: float) -> Vector2:
	return (origin+Vector2.from_angle(rad)*radius).clamp(bounds.position,bounds.end)

func near(p: Vector2,r: float) -> bool:
	return player.distance_squared_to(p)<=r*r

func _enemies() -> Array:
	return get_tree().get_nodes_in_group("enemies").filter(RobotChaser.targetable)

func fx(id: String, a: Vector2, b: Vector2, span:=.52, art:=16) -> void:
	events.append({"key":id,"a":a,"b":b,"span":span,"life":0.,"art":art})

func reward(n:=1) -> void:
	score=mini(goal,score+n)
	flash=1.
	Foley.cue("collect")
	if score>=goal:
		end_time=t
		if is_in_group("rebound"): remove_from_group("rebound")

func step(dt: float) -> int:
	t+=dt
	player=hero.global_position
	cooldown=maxf(0.,cooldown-dt)
	danger=maxf(0.,danger-dt)
	flash=maxf(0.,flash-dt*1.7)
	for i in range(events.size()-1,-1,-1):
		events[i].life+=dt
		if events[i].life>=events[i].span: events.remove_at(i)
	if score<goal:
		match kind:
			J.DUCK: _duck(dt)
			J.CATCH: _catch(dt)
			J.BROTHER: _push(dt,false)
			J.RAM: _ram(dt)
			J.THIEF: _chase(dt)
			J.COIL: _shock(dt)
			J.LOOP: _loop()
			J.BUBBLE: _push(dt,true)
			J.GARDEN,J.FISH: _deliver()
		_update_pins()
	elif kind==J.GARDEN and not ending:
		bite=maxf(0.,bite-dt)
		if cooldown<=0.: _devour()
	else:
		modulate.a=1.-smoothstep(1.,1.55,t-end_time)
		if modulate.a<=0.: hide()
	_sort_props()
	queue_redraw()
	floor_layer.queue_redraw()
	return score

func _duck(dt: float) -> void:
	for i in range(objects.size()-1,-1,-1):
		if near(objects[i],64):
			kids.append(objects.pop_at(i))
			Foley.cue("jump")
	if player.distance_to(route[0])>5.:
		route.push_front(player)
		if route.size()>52: route.pop_back()
	for j in kids.size():
		var dest:=route[mini(route.size()-1,(j+1)*9)]
		kids[j]=kids[j].move_toward(dest,dt*(282.+kids[j].distance_to(dest)*1.7))
	if not kids.is_empty() and near(home,100):
		var n:=kids.size()
		for i in n:
			fx("jump",kids[i],home,.39+i*.115)
			fx("splash",home,home,.72+i*.125)
		kids.clear()
		reward(n)
		Foley.cue("bot_bubble")

## An attack transfers one combatant into the landing animation. Existing missiles
## keep their own lifetime and damage. Multi-hit events cannot start extra flights.
func rebound(unit, origin: Vector2) -> void:
	if not visible or score>=goal or cooldown>0 or not flight.is_empty() or q.intro or not q.manager.is_wave_running: return
	if is_instance_valid(unit) and (unit.is_queued_for_deletion() or unit.has_meta("jumping_home")): return
	var distance:=random.randf_range(170.,265.+48.*factor)
	angle+=random.randf_range(1.45,4.65)
	pos=point(player,distance,angle)
	if near(pos,125.): pos=point(player,distance,angle+PI)
	var skin:=preload("res://mutations/Styles.gd").mask(ElementInventory.get_equipped_elements())
	flight={"from":origin,"elapsed":0.,"time":1.95-.18*factor,"skin":skin,"taken":false}
	if is_instance_valid(unit):
		unit.set_meta("jumping_home",true)
		unit.hide()
		# Keep the last segment of a dash, combined mines and delayed artillery.
		# Their effect clocks finish independently of the returning sprite.
		if unit.brood and (unit.brood.dash_time>0. or unit.brood.launch_delay>=0.):
			var grace: float=maxf(unit.brood.dash_time,unit.brood.launch_delay)
			unit.create_tween().tween_callback(unit.queue_free).set_delay(grace+.04)
		else: unit.call_deferred("queue_free")
	attacks+=1
	Foley.cue("jump")

func _catch(dt: float) -> void:
	if flight.is_empty(): return
	flight.elapsed+=dt
	var f: float=flight.elapsed/flight.time
	if not flight.taken and f>=.64 and f<=1.12 and ((player-pos)/Vector2(80.,53.)).length_squared()<=1.:
		flight.taken=true
		flight.lock=f
		flight.grab=flight.from.lerp(pos,minf(1.,f))+Vector2.UP*4.*f*maxf(0.,1.-f)*150.
		Foley.cue("lift")
	if flight.taken:
		if (f-flight.lock)*flight.time<.58 and q.manager.get_wave_time_left()>.1: return
		var at:=player+Vector2(33,-25)
		_rebirth(at,at,false)
		reward()
		flight.clear()
		cooldown=1.32
	elif f>1.12:
		fx("miss",pos,pos,1.13,flight.skin)
		flight.clear()
		Foley.cue("fall")
		cooldown=.54

func _rebirth(from_position: Vector2,dest: Vector2,stolen: bool) -> void:
	var egg:=GrubletBirthEffect.new()
	egg.setup(preload("res://units/zergs/grublet/Grublet.tscn"))
	egg.egg_flight_arc=88. if stolen else 22.
	egg.egg_flight_duration=.52 if stolen else .26
	egg.incubation_time=.62
	egg.egg_spawn_radius_min_px=0.
	egg.egg_spawn_radius_max_px=0.
	egg.egg_start_offset=from_position-dest
	q.arena.add_child(egg)
	egg.add_to_group("brood_eggs")
	egg.global_position=dest
	egg.play()

func _balloon() -> void:
	var target: Vector2=objects[score%4]
	var center:=bounds.get_center()
	pos=target.move_toward(center,380.+factor*70.)
	if near(pos,122.): pos=pos.move_toward(center,160.)
	v=Vector2.ZERO
	cooldown=.4

func _push(dt: float,bubble: bool) -> void:
	# Use a soft inner fence. Enough room remains behind the target to turn it.
	var dist:=player.distance_to(pos)
	var reach:=112. if bubble else 144.
	var limit:=152. if bubble else lerpf(120.,95.,factor)
	var away:=player.direction_to(pos)
	if dist<reach:
		# Resist walking through the middle. Tangential movement stays free.
		if dist<reach*.75 and dist>.01:
			hero.global_position=pos-away*reach*.75
			player=hero.global_position
		if not bubble:
			var toward:=pos.direction_to(home)
			var assist:=smoothstep(.62,.97,away.dot(toward))
			away=away.lerp(toward,.46*assist).normalized()
		v=v.lerp(away*limit,1.-exp(-dt*(10. if bubble else 14.)))
	else: v*=exp(-dt*(3.8 if bubble else 2.15))
	var next:=pos+v*dt
	if next.x<bounds.position.x or next.x>bounds.end.x: v.x*=-.74
	if next.y<bounds.position.y or next.y>bounds.end.y: v.y*=-.74
	pos=next.clamp(bounds.position,bounds.end)
	roll+=dt*v.length()/73.
	spin=lerpf(spin,clampf(v.length()/65.,0.,1.),1.-exp(-dt*10.))
	angle+=dt*v.length()/73.*(-1. if v.x<0 else 1.)
	if v.length()<8.: angle=lerp_angle(angle,0.,1.-exp(-5.*dt))
	if bubble:
		for spike in objects:
			if near(spike,69.) and danger<=0.:
				_hazard(4,15.+floorf(factor*12.))
				danger=1.
			if pos.distance_to(spike)<83.:
				fx("burst",pos,pos,.48)
				fx("jump",pos,spike+Vector2(80,18),.62)
				Foley.cue("bot_bubble")
				reward()
				if score<goal: _balloon()
				break
	else:
		if pos.distance_to(home)<128.:
			fx("jump",pos,home,.64,2)
			fx("splash",home,home,.96)
			Foley.cue("bot_bubble")
			reward()
			return
		for bot in _enemies():
			if v.length()>23 and pos.distance_to(bot.global_position)<94 and bot.rank==0 and not bot.has_meta("bumped_at_"+str(get_instance_id())):
				bot.set_meta("bumped_at_"+str(get_instance_id()),true)
				bot.global_position=bot.global_position.move_toward(pos,-45.).clamp(bounds.position,bounds.end)
				bot.runtime_stats.take_damage(65.+waves*9)
				Foley.cue("bot_bounce")

func _hazard(id: int, damage: float) -> void:
	var stats: QueenRuntimeStats=hero.get_node("QueenRuntimeStats")
	if stats.is_dead() or not hero.get_node("ContactDamageArea").monitoring: return
	var loss:=stats.take_damage(stats.armor+damage)
	if stats.is_dead(): stats.fatal_hit={"rank":0,"damage":int(loss),"portrait":A.icon(id),"name":"CACTUS" if id==4 else "RAMMER"}
	if loss>0:
		Foley.cue("hurt")
		hero.get_node("ContactDamageArea")._show_amount_number(loss,false)

## A quest-only charging machine always appears, even if the wave has no horn bots.
func _start_ram() -> void:
	angle+=random.randf_range(1.3,3.9)
	home=point(player,470.+factor*135.,angle)
	if near(home,300): home=point(player,495.,angle+PI)
	var dir:=home.direction_to(bounds.get_center())
	if dir==Vector2.ZERO: dir=Vector2.LEFT
	pos=home+dir.rotated(.96)*282.
	state="ready"
	cooldown=1.1
	aim=pos

func _break_cage() -> void:
	fx("burst",home,home,.46)
	fx("jump",home,home+Vector2(-103,-8),.76)
	fx("stars",pos,pos,1.1,20)
	Foley.cue("bot_hiccup")
	reward()
	if score<goal: _start_ram()

func _ram(dt: float) -> void:
	for bot in _enemies():
		if bot.brain and bot.brain.move=="ram" and bot.brain.run>0 and home.distance_to(bot.global_position)<70:
			_break_cage()
			return
	match state:
		"ready":
			if cooldown<=0. and near(pos,496.):
				aim=pos+pos.direction_to(player)*565.
				state="warn"
				cooldown=1.06-.19*factor
				Foley.cue("bot_spring")
		"warn":
			if cooldown<=0.:
				state="go"
				Foley.cue("bot_whoosh")
		"go":
			var old:=pos
			pos=pos.move_toward(aim,dt*535.)
			if danger<=0 and near(pos,58.):
				danger=1.
				_hazard(20,18.+waves)
			if Geometry2D.get_closest_point_to_segment(home,old,pos).distance_to(home)<71.:
				_break_cage()
			elif pos==aim or not bounds.grow(64.).has_point(pos):
				state="return"
				cooldown=.7
				aim=point(home,284.,home.direction_to(bounds.get_center()).angle()+random.randf_range(-1.,1.))
		"return":
			if cooldown<=0:
				pos=pos.move_toward(aim,410.*dt)
				if pos==aim:
					state="ready"
					cooldown=.46

func _steal() -> void:
	angle+=random.randf_range(1.45,4.9)
	pos=point(player,450.+factor*110.,angle)
	if near(pos,340.): pos=point(player,490.,angle+PI)
	aim=pos
	next_turn=t+.8
	state="steal"
	cooldown=.8
	Foley.cue("bot_hoot")

func _chase(dt: float) -> void:
	if state=="steal" and cooldown<=0: state="escape"
	if near(pos,79.):
		_rebirth(pos+Vector2.UP*53.,player,true)
		fx("stars",pos,pos,.74,19)
		reward()
		if score<goal: _steal()
		return
	if state!="escape": return
	if t>=next_turn:
		var dir:=player.direction_to(pos).rotated(random.randf_range(-.82,.82))
		var target:=pos+dir*255.
		if not bounds.has_point(target):
			dir=dir.orthogonal()
			if not bounds.has_point(pos+dir*200.): dir=-dir
			dir=dir.lerp(pos.direction_to(bounds.get_center()),.4).normalized()
		v=dir*(160.+factor*20.)
		next_turn=t+random.randf_range(.62,1.16)
	pos=(pos+v*dt).clamp(bounds.position,bounds.end)

func _shock(dt: float) -> void:
	if not held:
		if near(home,77.) or near(pos,77.):
			if near(pos,77.):
				var tmp:=home
				home=pos
				pos=tmp
			held=true
			cooldown=8.
			Foley.cue("spark")
		return
	if cooldown<=0 or not near(home,795.):
		held=false
		Foley.cue("drop")
		return
	for bot in _enemies():
		var id: int=bot.get_instance_id()
		if t<tagged.get(id,-10.)+3.2: continue
		var foot:=Geometry2D.get_closest_point_to_segment(bot.global_position,home-Vector2(0,62),socket())
		if foot.distance_to(bot.global_position)<34.+bot.visual.width*.30:
			tagged[id]=t
			_stun(bot,1.6)
			fx("zap",foot,bot.global_position,.39)
			Foley.cue("spark")
			reward()
			if score>=goal: break

func _stun(bot, span: float) -> void:
	bot.quest_stun=span*(.27 if bot.rank>0 else 1.)
	bot.visual.bump()

# If the swarm beats the queen to a target, its chip remains catchable
# for this loop only. No extra combatant, XP or second kill is generated.
func _mark_scrap(at: Vector2) -> void:
	if score<goal and path.size()>1 and at.distance_to(player)<410.:
		scraps.append({"at":at,"until":t+4.})
		if scraps.size()>36: scraps.pop_front()

func _loop() -> void:
	while not scraps.is_empty() and scraps[0].until<=t: scraps.pop_front()
	if path.is_empty():
		path.append(player)
		return
	var last:=path[-1]
	var dist:=last.distance_to(player)
	if dist<9: return
	if dist>110:
		scraps.clear()
		path=PackedVector2Array([player])
		return
	for i in range(path.size()-10,-1,-1):
		var at=Geometry2D.segment_intersects_segment(last,player,path[i],path[i+1])
		if at==null and Geometry2D.get_closest_point_to_segment(player,path[i],path[i+1]).distance_to(player)<13.: at=player
		if at==null: continue
		var polygon:=path.slice(i+1)
		polygon.append(at)
		var n:=0
		for chip in scraps:
			if Geometry2D.is_point_in_polygon(chip.at,polygon):
				n+=1
				fx("burst",chip.at,chip.at,.36)
		for bot in _enemies():
			if not Geometry2D.is_point_in_polygon(bot.global_position,polygon): continue
			n+=1
			_stun(bot,1.95)
			bot.runtime_stats.take_damage(93+waves*20)
			fx("burst",bot.global_position,bot.global_position,.41)
		scraps.clear()
		events.append({"key":"loop","points":polygon,"span":.61,"life":0.})
		if n>0: reward(n)
		Foley.cue("nectar")
		path=PackedVector2Array([player])
		return
	path.append(player)
	if path.size()>230: path.remove_at(0)

func _supply() -> void:
	angle+=random.randf_range(1.65,4.63)
	pos=point(home,735.+factor*100.,angle)
	if near(pos,365.): pos=point(home,732.,angle+PI)

func _deliver() -> void:
	if not held and near(pos,65) and cooldown<=0.:
		held=true
		Foley.cue("lift")
		fx("burst",pos,pos,.36)
	elif held and near(home,105):
		held=false
		cooldown=.73
		var fish:=kind==J.FISH
		fx("return" if fish else "pour",carry_point(),home,.56 if fish else .72,5 if fish else 6)
		events.back()["mirror"]=tail_sign()
		Foley.cue("pup_chirp" if fish else "bot_bubble")
		reward()
		if score<goal: _supply()
		elif fish:
			Foley.cue("pup_laugh")
		else: cooldown=.74

func _devour() -> void:
	# Search locally. No bosses, converted robots or webbed targets.
	var bot: RobotChaser
	var radius:=495.
	for candidate in _enemies():
		if candidate.rank!=0: continue
		var d:=home.distance_to(candidate.global_position)
		if d<radius:
			bot=candidate
			radius=d
	cooldown=.24
	if not bot: return
	bite=1.
	cooldown=3.6
	eaten=bot.kind
	events.append({"key":"eat","life":0.,"span":.72,"a":bot.global_position,"b":home+Vector2(-18,-60),"tex":bot.visual.texture,"width":bot.visual.width})
	bot.hide()
	bot.runtime_stats.set_health(0.)
	Foley.cue("feed")

func socket() -> Vector2:
	return player+Vector2(34.*tail_sign(),13.)

func tail_sign() -> float:
	return -float(hero.get_node("Visual").facing)

func carry_point() -> Vector2:
	var visual:=hero.get_node("Visual") as QueenVisual
	# The neck joint follows the stride and already mirrors with the queen.
	return visual.doll.neck.to_global(Vector2(-85.,177. if kind==J.FISH else 199.))

func _prepare_art() -> void:
	if kind in [J.FISH,J.DUCK,J.BROTHER]:
		surface=preload("Water.gd").new()
		add_child(surface)
		surface.position=home
	elif kind==J.LOOP:
		ribbon=preload("Ribbon.gd").new()
		add_child(ribbon)
	for i in 5:
		var node:=Node2D.new()
		node.z_as_relative=false
		node.draw.connect(_draw_prop.bind(node,i))
		props.append(node)
		add_child(node)
	_sort_props()

func _draw_prop(node: Node2D,i: int) -> void:
	P.prop(node,self,i)

func _sort_props() -> void:
	if surface: surface.advance(t,flash)
	if ribbon: ribbon.advance(path,events)
	var feet: Array=[]
	match kind:
		J.DUCK:
			for kid in objects: feet.append(kid.y+26.)
			for kid in kids: feet.append(kid.y+24.)
		J.BROTHER: feet=[pos.y+58.]
		J.RAM: feet=[home.y+44.,pos.y+37.]
		J.THIEF: feet=[pos.y+37.]
		J.COIL: feet=[home.y+26.,pos.y+26.]
		J.BUBBLE:
			for spike in objects: feet.append(spike.y+25.)
			feet.append(pos.y+48.)
		J.GARDEN: feet=[home.y+26.,pos.y+25.,hero.z_index+1]
		J.FISH: feet=[home.y+264.*A.waterline(t),pos.y+25.,hero.z_index+1]
	for i in props.size():
		var node:=props[i]
		node.visible=i<feet.size()
		if node.visible:
			node.z_index=3120 if i==2 and kind in [J.GARDEN,J.FISH] else clampi(int(feet[i]),-3000,3000)
			node.queue_redraw()

# Footprints include room for half the egg. The quest does not own eggs.
func free_landing(point_world: Vector2) -> bool:
	if not visible or ending: return true
	if kind in [J.FISH,J.DUCK,J.BROTHER] and ((point_world-home)/Vector2(168,119)).length_squared()<1.: return false
	if kind in [J.GARDEN,J.RAM,J.COIL] and point_world.distance_to(home)<118.: return false
	for obj in objects:
		if point_world.distance_to(obj)<93.: return false
	if kind==J.DUCK or kind==J.LOOP: return true
	if kind==J.CATCH and flight.is_empty(): return true
	if kind in [J.GARDEN,J.FISH] and held: return true
	return point_world.distance_to(pos)>=(125. if kind==J.BROTHER else 94.)

func _update_pins() -> void:
	pins.clear()
	if score>=goal: return
	match kind:
		J.DUCK:
			for kid in objects: pins.append([kid,1])
			if kids.size()>0 or objects.is_empty(): pins.append([home,0])
		J.CATCH:
			if not flight.is_empty() and not flight.taken: pins.append([pos,3])
		J.BROTHER: pins=[[pos,2],[home,0]]
		J.RAM: pins=[[home,12],[pos,20]]
		J.THIEF: pins=[[pos,19]]
		J.COIL:
			pins=[[home,13]]
			if not held: pins.append([pos,13])
		J.BUBBLE:
			pins=[[pos,16]]
			var sorted:=objects.duplicate()
			sorted.sort_custom(func(a,b): return pos.distance_to(a)<pos.distance_to(b))
			for i in 2: pins.append([sorted[i],4])
		J.GARDEN,J.FISH:
			pins=[[home,22 if kind==J.FISH else 8+floori(3.*score/goal)]] if held else [[pos,5 if kind==J.FISH else 7]]

func finish_effects() -> void:
	ending=true
	# The final shop suspends combat as soon as the reward is earned.
	# Render the already committed jump / catch / bite during cleanup.
	if is_in_group("rebound"): remove_from_group("rebound")
	var tween:=create_tween()
	tween.tween_method(_advance_outro,0.,1.,1.3)
	tween.tween_callback(queue_free)

func _advance_outro(u: float) -> void:
	var delta:=maxf(0.,end_time+1.6*u-t)
	if delta>0.: step(delta)

func _ground() -> void:
	P.ground(floor_layer,self)

func _draw() -> void:
	P.paint(self)
