extends Node

const B = preload("res://game/scripts/Balance.gd")
var family:=Genes.new()
var closet:=preload("res://family/Closet.gd").new()
func sync_closet()->void:
	closet.sync(mutation_sockets)
	family.wardrobe=closet.validate(family.wardrobe)

func configure_family(d:Dictionary)->void:
	closet.sync(mutation_sockets)
	family.wardrobe=closet.validate(d)
	outfit=&"crown"
	outfit_changed.emit()

func prize_kind()->String:
	return Genes.REWARDS[family.quest] if family.quest>=0 else "copy"

signal outfit_changed
var owned_hats := {}
var outfit := &"crown"
var difficulty := 1
var receipt := {}
var last_kills := 0
var awarded_wave := 0
var nectar_wave := 0
var nectar_gains := 0

func take_nectar() -> bool:
	if nectar_wave!=current_wave:
		nectar_wave=current_wave
		nectar_gains=0
	if nectar_gains>=B.NECTAR_LIMIT: return false
	nectar_gains+=1
	return true

func spend(price: int) -> bool:
	if price<=0 or price>coins: return false
	coins-=price
	return true

func wear(_id: StringName) -> void:
	configure_family({})

var pending_reward:Dictionary={}

func award_hat() -> Dictionary:
	# Settle the same record the three reels reserved, exactly once.
	if not shop_pending or claimed_wave<=awarded_wave or claimed_wave!=prize_wave: return {}
	awarded_wave=claimed_wave
	var paid:=pending_reward
	pending_reward={}
	return {"unlocked":true,"orb":paid}

signal wave_changed(wave_number: int)
signal coins_changed(amount: int)
var coins := 0:
	set(value):
		coins = clampi(value,0,B.MAX_BANK)
		coins_changed.emit(coins)
signal run_finished
signal shop_opened(next_wave_number: int)
signal shop_closed(next_wave_number: int)

const TOTAL_WAVES: int = 16

const SWARM_PROFILE_LIMITS: Dictionary = {
	"damage": Vector2(0.0, 100000.0),
	"attack_range": Vector2(0.0, 100000.0),
	"attack_speed": Vector2(0.1, 100000.0),
	"move_speed": Vector2(0.0, 100000.0)
}

var defeated := false
var quests_completed := 0
var robots_destroyed := 0
# Owned elements are already tracked by ElementInventory. Keep shop orbs separate
# from wheel rewards and from the modifiers bundled with an element.
var purchased_orbs: Array[Dictionary] = []

var prize_wave := 0
var claimed_wave := 0
var final_stop := false

func machine_ready() -> bool:
	return shop_pending and prize_wave>claimed_wave and prize_wave==(current_wave if final_stop else current_wave-1)

func claim_spin() -> Array[Dictionary]:
	var awards: Array[Dictionary] = []
	if not machine_ready(): return awards
	claimed_wave = prize_wave
	pending_reward=Genes.make(prize_kind())
	for i in 3: awards.append(pending_reward.duplicate())
	return awards

var settled_wave := 0
var run_initialized: bool = false
var run_completed: bool = false
var shop_pending: bool = false
var current_wave: int = 1
var queen_snapshot: Dictionary = {}
var swarm_profile: Dictionary = {}
var mutation_sockets := MutationSockets.new()
var _last_completed_wave: int = 0


func finish_defeat() -> void:
	if run_completed: return
	defeated = true
	run_completed = true
	shop_pending = false
	final_stop = false
	run_finished.emit()


func start_new_run(level := 1) -> void:
	difficulty=clampi(level,1,6)
	nectar_wave=0
	nectar_gains=0
	last_kills=0
	awarded_wave=0
	receipt.clear()
	family=Genes.new()
	closet=preload("res://family/Closet.gd").new()
	owned_hats.clear()
	outfit=&"crown"
	defeated = false
	quests_completed = 0
	robots_destroyed = 0
	purchased_orbs.clear()
	coins = B.START
	prize_wave = 0
	claimed_wave = 0
	pending_reward={}
	final_stop = false
	ElementInventory.reset_for_new_run()
	settled_wave = 0
	run_initialized = true
	run_completed = false
	shop_pending = false
	current_wave = 1
	queen_snapshot.clear()
	swarm_profile.clear()
	mutation_sockets.attachments.clear()
	mutation_sockets.loose.clear()
	mutation_sockets.reserve.clear()
	mutation_sockets.set_board(ElementInventory.get_game_slot_ids(), false)
	outfit_changed.emit()
	_last_completed_wave = 0
	wave_changed.emit(current_wave)


## Saves the end-of-wave state. Advances current_wave, then waits for Continue.
func finish_wave(wave_number: int, new_queen_snapshot: Dictionary, health_fraction := 1.0, kills := -1) -> bool:
	if not run_initialized or run_completed or shop_pending:
		return false
	if wave_number != current_wave or wave_number == _last_completed_wave:
		return false

	queen_snapshot = new_queen_snapshot.duplicate(true)
	if receipt.get("wave",0)!=wave_number and (wave_number<TOTAL_WAVES or final_stop):
		var total := robots_destroyed if kills<0 else kills
		receipt=B.income(wave_number,coins,maxi(0,total-last_kills),health_fraction,prize_wave==wave_number)
		last_kills=robots_destroyed
		coins+=int(receipt.net)
	# The last earned spin can still help with the remaining seconds of wave 16.
	if final_stop and wave_number==TOTAL_WAVES and prize_wave==wave_number:
		shop_pending = true
		settled_wave = 0
		shop_opened.emit(current_wave)
		return true
	_last_completed_wave = wave_number

	if current_wave >= TOTAL_WAVES:
		run_completed = true
		run_finished.emit()
		return false

	current_wave += 1
	shop_pending = true
	wave_changed.emit(current_wave)
	shop_opened.emit(current_wave)
	return true


## Called only by the shop's Continue button.
func continue_from_shop() -> bool:
	if not run_initialized or run_completed or not shop_pending:
		return false

	shop_pending = false
	shop_closed.emit(current_wave)
	return true


func get_queen_snapshot() -> Dictionary:
	return queen_snapshot.duplicate(true)


func set_swarm_profile(values: Dictionary) -> void:
	for key_variant in values:
		var key: String = str(key_variant)
		if not SWARM_PROFILE_LIMITS.has(key):
			continue

		var limits: Vector2 = SWARM_PROFILE_LIMITS[key]
		var value: float = clampf(float(values[key_variant]), limits.x, limits.y)
		swarm_profile[key] = value


func get_swarm_profile() -> Dictionary:
	return swarm_profile.duplicate(true)


func apply_swarm_profile(stats: Node) -> void:
	if stats == null or not is_instance_valid(stats):
		return

	var setter_by_key: Dictionary = {
		"damage": "set_damage",
		"attack_range": "set_attack_range",
		"attack_speed": "set_attack_speed",
		"move_speed": "set_move_speed"
	}

	for key in swarm_profile:
		var setter: String = str(setter_by_key.get(key, ""))
		if not setter.is_empty() and stats.has_method(setter):
			stats.call(setter, float(swarm_profile[key]))

func settle_shop() -> Dictionary:
	if not shop_pending or settled_wave == current_wave: return {}
	settled_wave = current_wave
	var result := mutation_sockets.resolve()
	apply_numbers(result)
	family.scan(mutation_sockets,MutationSockets.current())
	if family.has("treasure"): family.free+=1
	if family.has("purse"): coins+=2
	if family.has("glutton"): coins-=3
	family.reborn=false
	family.shield=false
	family.lays=0
	family.running=0
	family.invulnerable=0
	family.charge=0
	family.slip=0
	family.molt=0
	family.struck=0
	family.attack=0
	family.dash=0
	family.last_fx.clear()
	family.ghost=null
	outfit_changed.emit()
	return result

func apply_numbers(result:Dictionary)->Dictionary:
	var v := MutationSockets.current()
	for k in result.delta:
		result.delta[k] = MutationSockets.room(k,v[k],result.delta[k])
		v[k] += result.delta[k]
	family.extra.dodge=v.dodge
	family.extra.haste=v.haste
	set_swarm_profile({"damage":v.damage})
	var missing := float(queen_snapshot.get("max_health",v.max_health))-float(queen_snapshot.get("health",v.max_health))
	queen_snapshot.merge({"health":v.max_health-missing, "max_health":v.max_health,
		"health_regen":v.health_regen,"spawn_after_time":60.0/v.summon_rate},true)
	return result
