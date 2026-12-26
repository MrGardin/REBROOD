class_name MutationSockets
extends RefCounted
signal loadout_changed
const SWARM := preload("res://data/swarms/Grublet.tres")
const QUEEN := preload("res://data/queens/StarterQueen.tres")
const PARAMETERS := [&"damage", &"summon_rate", &"max_health", &"health_regen", &"dodge", &"haste"]
# Damage, eggs per minute, HP, HP restored per 10 seconds.
const STEP := [1, 1, 3, 1, 1, 1]
const CAPS := {&"damage":240, &"summon_rate":132, &"max_health":800, &"health_regen":175,&"dodge":50,&"haste":65}

static func room(key: StringName, base: int, bonus: int) -> int:
	return clampi(bonus,0,maxi(0,CAPS[key]-base))

static func jackpot_odds(wave: int) -> float:
	return lerpf(.002,.057,progress(wave))

static func progress(wave:int)->float:
	return pow(clampf((wave-1.)/15.,0.,1.),1.65)

const TINT := [Color("ffe1a1"), Color("54baff"), Color("d08aff"), Color("ffac32"),Color("d95176"),Color("5ce5d8")]
var attachments := {}
var loose := {}
var reserve: Array[Dictionary] = []
var equipped: Array[StringName] = []
var handlers := {"gain": _gain, "feed": _feed, "double": _double}

func set_board(board: Array[StringName], temporary: bool) -> void:
	if not temporary:
		equipped = board.duplicate()
		loadout_changed.emit()

func faces(id: StringName) -> Dictionary:
	return attachments.get(id, {})

const COUNT := 5

static func offset(i: int, _n := COUNT) -> Vector2:
	return Vector2.UP.rotated(TAU*i/COUNT)*0.51

static func roll(wave: int, guaranteed := false) -> Dictionary:
	if wave==1 and not guaranteed: return Genes.number(randi_range(0,5),0)

	return offer(wave,guaranteed)

static func offer(wave:int,guaranteed:=false)->Dictionary:
	if guaranteed: return Genes.number(randi_range(0,5),3)
	var u:=progress(wave)
	var p:=randf()
	var gold:=lerpf(.002,.068,u)
	var epic:=lerpf(.014,.158,u)
	if p<gold: return Genes.make(Genes.GOLD.pick_random())
	if p<gold+epic: return Genes.make(Genes.EPIC.pick_random())
	if p<gold+epic+.06: return Genes.make(Genes.HEX.pick_random())
	if p<gold+epic+.22: return Genes.make(Genes.RARE.pick_random())
	p=randf()
	var tier:=3 if p<jackpot_odds(wave) else (2 if p<lerpf(.024,.235,u) else (1 if p<lerpf(.34,.55,u) else 0))
	return Genes.number(randi_range(0,5),tier)

# Keep previews, arrows and settlement on the same clockwise ordering.
static func links(ring: Dictionary) -> Dictionary:
	var result := {}
	for i in COUNT:
		if not ring.has(i) or ring[i].kind != "double": continue
		for step in range(1,COUNT):
			var j := (i+step)%COUNT
			if not ring.has(j) or ring[j].kind not in ["gain","feed"] or j in result.values(): continue
			result[i]=j
			break
	return result

# Custom handlers classify records into local resolution phases.
func register_kind(id: String, handler: Callable) -> void:
	handlers[id] = handler
func _gain(i: int, ctx: Dictionary) -> void: ctx.gains.append(i)
func _feed(i: int, ctx: Dictionary) -> void: ctx.feeds.append(i)
func _double(i: int, ctx: Dictionary) -> void: ctx.doubles.append(i)

func resolve(grow:=true) -> Dictionary:
	var out := {"events":[], "delta":{}, "amounts":{}}
	for id in equipped:
		if id == &"": continue
		var ring := faces(id)
		var ctx := {"gains":[], "feeds":[], "doubles":[], "ring":ring}
		for i in COUNT:
			if ring.has(i) and handlers.has(ring[i].kind): handlers[ring[i].kind].call(i,ctx)
		var paired := {}
		var pairs := links(ring)
		for i in pairs:
			paired[pairs[i]] = true
			out.events.append([0,id,i,pairs[i]])
		var kinds:=ring.values().map(func(r):return r.kind)
		var best:=-1
		var boost := 3*kinds.count("tiara")
		for i in ctx.feeds:
			boost += 2 if paired.has(i) else 1
			if not ctx.gains.is_empty(): out.events.append([1,id,i,-1])
		for i in ctx.gains:
			var r: Dictionary = ring[i]
			# Keep growth in tenths of a point and carry the remainder forward.
			if grow: r.growth += int(r.value)*boost
			var amount := floori((int(r.value)*10+int(r.growth))*(2 if paired.has(i) else 1)/10.0)
			amount+=kinds.count("tune")
			if "dice" in kinds and RunSession.current_wave%2==0: amount*=2
			if "galaxy" in kinds: amount=floori(amount*1.5)
			out.amounts[i] = amount
			if best<0 or amount>out.amounts[best]: best=i
			out.delta[r.parameter] = out.delta.get(r.parameter,0)+amount
			out.events.append([2,id,i,r.parameter])
		if "mirror" in kinds and best>=0:
			out.delta[ring[best].parameter]+=out.amounts[best]
			out.amounts[best]*=2
	return out

static func current() -> Dictionary:
	var q := RunSession.queen_snapshot
	return {&"dodge":RunSession.family.extra.dodge,&"haste":RunSession.family.extra.haste,&"damage":roundi(RunSession.swarm_profile.get("damage",SWARM.damage)),
		&"max_health":roundi(q.get("max_health",QUEEN.max_health)),
		&"health_regen":roundi(q.get("health_regen",QUEEN.health_regen)),
		&"summon_rate":roundi(60.0/maxf(0.1,q.get("spawn_after_time",QUEEN.spawn_after_time)))}
