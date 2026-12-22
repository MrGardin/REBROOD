class_name MutationSockets
extends RefCounted
signal loadout_changed
const SWARM := preload("res://data/swarms/Grublet.tres")
const QUEEN := preload("res://data/queens/StarterQueen.tres")
const PARAMETERS := [&"damage", &"summon_rate", &"max_health", &"health_regen"]
const NAMES := ["Урон", "Яиц/с", "Здоровье", "HP/с"]
const STEP := [0.08, 0.01, 0.5, 0.01]
const TINT := [Color("ffe1a1"), Color("54baff"), Color("d08aff"), Color("ffac32")]
const GRADES := ["Обычный", "Редкий", "Эпический", "Легендарный"]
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
	if wave >= 10 and (guaranteed or p < 0.06): tier = 3
	elif wave >= 6 and p < 0.18: tier = 2
	elif wave >= 3 and p < 0.43: tier = 1
	var kind := "gain"
	if tier == 1: kind = "feed" if randf()<0.58 else "double"
	var index := randi_range(0,3)
	return {"kind":kind, "tier":tier, "parameter":PARAMETERS[index],
		"value":STEP[index]*[1,1,2,4][tier], "growth":0.0}

static func caption(r: Dictionary) -> String:
	if r.kind == "double": return "×2"
	if r.kind == "feed": return "+10%"
	return "+" + String.num(r.value+r.growth,3)

static func hint(r: Dictionary) -> String:
	var text: String = NAMES[PARAMETERS.find(r.parameter)] + " " + caption(r) + " за каждый магазин"
	if r.kind == "feed": text = "Навсегда добавляет 10% базы каждому источнику в этой мутации за магазин"
	if r.kind == "double": text = "×2 к одному источнику по часовой стрелке, включая усилитель. Не складывается на одной цели."
	return GRADES[r.tier] + " • " + text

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
		for i in ctx.doubles:
			for step in range(1,COUNT):
				var j := (int(i)+step)%COUNT
				if not ring.has(j) or j in ctx.doubles or paired.has(j): continue
				paired[j] = true
				out.events.append([0,id,i,j])
				break
		var boost := 0.0
		for i in ctx.feeds:
			boost += 0.2 if paired.has(i) else 0.1
			if not ctx.gains.is_empty(): out.events.append([1,id,i,-1])
		for i in ctx.gains:
			var r: Dictionary = ring[i]
			r.growth += r.value*boost
			var amount: float = (r.value+r.growth)*(2 if paired.has(i) else 1)
			out.amounts[i] = amount
			out.delta[r.parameter] = out.delta.get(r.parameter,0.0)+amount
			out.events.append([2,id,i,r.parameter])
	return out

static func current() -> Dictionary:
	var q := RunSession.queen_snapshot
	return {&"damage":RunSession.swarm_profile.get("damage",SWARM.damage),
		&"max_health":q.get("max_health",QUEEN.max_health),
		&"health_regen":q.get("health_regen",QUEEN.health_regen),
		&"summon_rate":1.0/maxf(0.1,q.get("spawn_after_time",QUEEN.spawn_after_time))}
