class_name MutationSockets
extends RefCounted
signal loadout_changed
const SWARM := preload("res://data/swarms/Grublet.tres")
const QUEEN := preload("res://data/queens/StarterQueen.tres")
const PARAMETERS := [&"damage", &"summon_rate", &"max_health", &"health_regen"]
# Damage, eggs per minute, HP, HP restored per 10 seconds.
const STEP := [1, 1, 3, 1]
const CAPS := {&"damage":240, &"summon_rate":132, &"max_health":800, &"health_regen":175}

static func room(key: StringName, base: int, bonus: int) -> int:
	return clampi(bonus,0,maxi(0,CAPS[key]-base))

static func jackpot_odds(wave: int) -> float:
	var t := clampf((wave-1)/15.0,0,1)
	return .005 + .115*t*t

static func prize(wave: int) -> Dictionary:
	var t := clampf((wave-1)/15.0,0,1)
	var p := randf() - jackpot_odds(wave)
	var tier := 3 if p<0 else (2 if p<.05+.16*t else (1 if p<.27+.24*t else 0))
	var i := randi_range(0,3)
	return {"kind":"gain","tier":tier,"parameter":PARAMETERS[i],
		"value":STEP[i]*(tier+1),"growth":0}

const TINT := [Color("ffe1a1"), Color("54baff"), Color("d08aff"), Color("ffac32")]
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
	var p := randf()
	var tier := 0
	if guaranteed or (wave>=6 and p < jackpot_odds(wave)*.65): tier = 3
	elif wave >= 6 and p < 0.18: tier = 2
	elif wave >= 3 and p < 0.43: tier = 1
	var kind := "gain"
	if tier == 1: kind = "feed" if randf()<0.58 else "double"
	var index := randi_range(0,3)
	return {"kind":kind, "tier":tier, "parameter":PARAMETERS[index],
		"value":STEP[index]*[1,1,3,4][tier], "growth":0}

# Keep previews, arrows and settlement on the same clockwise ordering.
static func links(ring: Dictionary) -> Dictionary:
	var result := {}
	for i in COUNT:
		if not ring.has(i) or ring[i].kind != "double": continue
		for step in range(1,COUNT):
			var j := (i+step)%COUNT
			if not ring.has(j) or ring[j].kind=="double" or j in result.values(): continue
			result[i]=j
			break
	return result

# Custom handlers classify records into local resolution phases.
func register_kind(id: String, handler: Callable) -> void:
	handlers[id] = handler
func _gain(i: int, ctx: Dictionary) -> void: ctx.gains.append(i)
func _feed(i: int, ctx: Dictionary) -> void: ctx.feeds.append(i)
func _double(i: int, ctx: Dictionary) -> void: ctx.doubles.append(i)

func resolve() -> Dictionary:
	var out := {"events":[], "delta":{}, "amounts":{}}
	for id in equipped:
		if id == &"": continue
		var ring := faces(id)
		var ctx := {"gains":[], "feeds":[], "doubles":[], "ring":ring}
		for i in COUNT:
			if ring.has(i): handlers[ring[i].kind].call(i,ctx)
		var paired := {}
		var pairs := links(ring)
		for i in pairs:
			paired[pairs[i]] = true
			out.events.append([0,id,i,pairs[i]])
		var boost := 0
		for i in ctx.feeds:
			boost += 2 if paired.has(i) else 1
			if not ctx.gains.is_empty(): out.events.append([1,id,i,-1])
		for i in ctx.gains:
			var r: Dictionary = ring[i]
			# Keep growth in tenths of a point and carry the remainder forward.
			r.growth += int(r.value)*boost
			var amount := floori((int(r.value)*10+int(r.growth))*(2 if paired.has(i) else 1)/10.0)
			out.amounts[i] = amount
			out.delta[r.parameter] = out.delta.get(r.parameter,0)+amount
			out.events.append([2,id,i,r.parameter])
	return out

static func current() -> Dictionary:
	var q := RunSession.queen_snapshot
	return {&"damage":roundi(RunSession.swarm_profile.get("damage",SWARM.damage)),
		&"max_health":roundi(q.get("max_health",QUEEN.max_health)),
		&"health_regen":roundi(q.get("health_regen",QUEEN.health_regen)),
		&"summon_rate":roundi(60.0/maxf(0.1,q.get("spawn_after_time",QUEEN.spawn_after_time)))}
