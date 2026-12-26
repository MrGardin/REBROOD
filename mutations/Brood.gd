extends "Styles.gd"

# One independent clock set per grublet. Active ordnance belongs to the wave.
const Arena = preload("Arena.gd")
var bits: int
var field
var dash_time := 0.0
var cooldown := 0.0
var windup := 0.0
var goal: Vector2
var origin: Vector2
var struck := {}
var travel := 0.0
var shot := 0.0
var mortar := 0.18
var pulse := 0.1
var gravity := 0.0
var launch_delay := -1.0
var center: Vector2
var side := 1.0

func _init(u, flags: int) -> void:
	bits = flags
	var root: Node = u.get_tree().current_scene
	if root == null: root = u.get_parent()
	field = root.get_node_or_null("BroodArena")
	if field == null:
		field = Arena.new()
		field.name = "BroodArena"
		root.add_child(field)
	side = [-1.0,1.0].pick_random()

func tick(u, dt: float) -> void:
	if not is_instance_valid(field) or field.is_queued_for_deletion(): return
	var p: Vector2 = u.global_position
	var period: float = clampf(u.stats.get_attack_interval(),0.35,4.0)
	shot -= dt
	mortar -= dt
	pulse -= dt
	gravity -= dt
	cooldown -= dt
	if launch_delay >= 0:
		launch_delay -= dt
		if launch_delay < 0:
			u.visual.react(ARC)
			field.arc(u,bits,p,center)
	var targets: Array = field.closest(p,520.0)
	if targets.size():
		var aim: Vector2 = targets[0].global_position
		if bits & WELL and gravity <= 0:
			center = aim
			u.visual.react(WELL)
			field.well(u,bits,center)
			gravity = period*2.6
			if bits & ARC: launch_delay = 0.25
		if bits & SPIT and shot <= 0:
			shot = period*0.92
			u.visual.react(SPIT)
			field.fire(u,bits,p,aim-p)
			if bits & ARC:
				var second: Vector2 = targets[1].global_position-p if targets.size()>1 else (aim-p).rotated(0.42)
				field.fire(u,bits,p,second)
		if bits & ARC and mortar <= 0:
			mortar = period*1.9
			u.visual.react(ARC)
			field.arc(u,bits,p,aim,targets[0])
		if bits & WAVE and pulse <= 0 and p.distance_to(aim)<155:
			pulse = period*1.5
			u.visual.react(WAVE)
			field.wave(u,bits,p)
		if bits & DASH and cooldown<=0 and windup<=0 and dash_time<=0 and u._behavior.can_dash() and p.distance_to(aim)<(335 if RunSession.family.evo(0) else 245):
			goal = aim
			windup = 0.12
			if bits & WELL:
				if gravity < period*2.6-0.1: field.well(u,bits,goal)
				windup = 0.35
			else:
				goal += p.direction_to(aim)*74.0
			struck.clear()
			u._face(goal-p)
	if windup>0:
		windup -= dt
		u._pose(0,0.22,-0.12)
		if windup<=0:
			Foley.cue("dash")
			dash_time = 0.24
			u.visual.react(DASH)
			origin = p
			if bits & MINE:
				u.visual.react(MINE)
				field.mine(u,bits,p)
	elif dash_time>0:
		var before := dash_time
		dash_time = maxf(0,dash_time-dt)
		var q := origin.lerp(goal,1.0-pow(dash_time/0.24,2))
		u.global_position = q
		u._pose(10, -0.16, 0.12)
		u.emit_trail(p,q,before==0.24,dash_time<=0)
		field.sweep(u,p,q,struck)
		if before==0.24 or (before>0.14 and dash_time<=0.14):
			if bits & WAVE:
				u.visual.react(WAVE)
				field.wave(u,bits,q)
			if bits & SPIT:
				u.visual.react(SPIT)
				var normal := origin.direction_to(goal).orthogonal()
				field.fire(u,bits,q,normal)
				field.fire(u,bits,q,-normal)
			if bits & ARC and before==0.24:
				u.visual.react(ARC)
				for i in mini(2,targets.size()): field.arc(u,bits,q,targets[i].global_position,targets[i])
		if dash_time<=0:
			cooldown = period*1.55
			u._pose(0,0,0)
			u._search_left = 0.0
			if bits & MINE:
				u.visual.react(MINE)
				field.mine(u,bits,q)
	else:
		u._behavior.tick(u,dt)
		if bits & MINE and (u._behavior.can_roam() or (u._behavior.can_dash() and not u._has_target())):
			var heading := Vector2.from_angle(side*0.6)
			if targets.size(): heading = p.direction_to(targets[0].global_position).rotated(side*1.25)
			else:
				var queen := u.get_tree().get_first_node_in_group("queen") as Node2D
				if queen: heading = p.direction_to(queen.global_position).rotated(side*1.12)
			u.global_position += heading*u.stats.move_speed*dt
	if bits & MINE:
		var distance := p.distance_to(u.global_position)
		var step := 82.0-travel
		while step<=distance and distance>0:
			u.visual.react(MINE)
			field.mine(u,bits,p.lerp(u.global_position,step/distance))
			step += 82.0
		travel = fmod(travel+distance,82.0)
