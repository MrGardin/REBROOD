extends Node
const ROBOT = preload("res://units/robots/tierA/TierA.tscn")
const FIGHTER = preload("res://units/zergs/grublet/Grublet.tscn")
const FX = preload("res://effects/Resonance.gd")
var failures := 0
var assertions := 0
func check(ok: bool, reason: String) -> void:
	assertions+=1
	if not ok:
		failures+=1
		push_error(reason)

func mob(x: int) -> RobotChaser:
	var r = ROBOT.instantiate()
	add_child(r)
	r.position=Vector2(x,0)
	r.runtime_stats.set_max_health(1000,true)
	r.set_physics_process(false)
	return r

func _ready() -> void:
	await get_tree().process_frame
	seed(552)
	RunSession.start_new_run()
	await combat()
	await offers()
	await get_tree().create_timer(.75).timeout
	print("REGRESSION CHECKS ",assertions," failures=",failures)
	get_tree().quit(1 if failures else 0)

func combat() -> void:
	var arena := preload("res://mutations/Arena.gd").new()
	arena.name="BroodArena"
	add_child(arena)
	var u = FIGHTER.instantiate()
	add_child(u)
	u.set_physics_process(false)
	var web := mob(12)
	var ally := mob(29)
	var enemy := mob(89)
	var next := mob(208)
	check(arena.nearby(Vector2.ZERO,100).size()==3,"populated index")
	u._find_robot()
	check(u._robot==web,"initial closest")
	FireBurn.apply_to(web,u,10,3,.05)
	FireBurn.apply_to(ally,u,10,3,.05)
	FX.tag(web,&"web")
	check(not u._has_target(),"drop cached webbed")
	u._find_robot()
	check(u._robot==ally,"ignore webbed")
	FX.tag(ally,&"curse")
	check(not u._has_target(),"drop cached ally")
	u._find_robot()
	check(u._robot==enemy and u._has_target(),"retarget hostile")
	check(arena.nearby(Vector2.ZERO,100)==[enemy],"invalidate same-frame index")
	var stats := QueenRuntimeStats.new()
	add_child(stats)
	var area := QueenContactDamageArea.new()
	area.queen_health=stats
	add_child(area)
	var old := stats.health
	for r in [web,ally]:
		area._damage_enemy(r)
		u._damage_robot(r,r.global_position)
		r.runtime_stats.take_damage(5000)
		FireBurn.apply_to(r,u,20,2,.05)
	check(stats.health==old,"queen contact")
	ally.ailments.target=web
	ally.ailments.seek=1
	ally.ailments.advance(.01)
	ally.ailments.seek=0
	ally.ailments.advance(.01)
	check(ally.ailments.target==enemy,"allied robot ignores web")
	var ally_origin := ally.position
	var mine = arena.mine(u,0,Vector2.ZERO)
	check(arena.advance(mine,.2,{}),"no friendly mine detonation")
	arena.fire(u,0,Vector2.ZERO,Vector2.RIGHT)
	var shot = arena.events.back()
	check(arena.advance(shot,.06,{}),"spit passes allies")
	arena.sweep(u,Vector2.ZERO,Vector2(125,0),{})
	arena.burst(mine,160,1.0)
	arena.arc(u,0,Vector2.ZERO,web.position,web)
	arena.wave(u,0,Vector2.ZERO)
	arena.well(u,0,Vector2(130,0))
	var shock := FX.new()
	shock.bind_data(ElementInventory.find_element(&"spark"))
	var origin := mob(-50)
	var before := enemy.runtime_stats.health
	shock.on_hit(u,origin.runtime_stats,origin.position,10,false)
	check(is_equal_approx(enemy.runtime_stats.health,before-5.0) and is_equal_approx(next.runtime_stats.health,996.75),"chain skips allies")
	check(get_tree().get_node_count_in_group("spark_links")==2,"two discharges")
	var elite := mob(390)
	elite.rank=1
	FX.tag(elite,&"web")
	FX.tag(elite,&"curse")
	check(RobotChaser.targetable(elite),"elite resistance")
	await get_tree().create_timer(.72).timeout
	for r in [web,ally]:
		check(r.runtime_stats.health==1000,"no friendly damage including delayed")
		check(not r.has_node("FireBurn"),"cancel burning")
	check(web.position.x==12 and ally.position==ally_origin,"no displacement")
	check(get_tree().get_node_count_in_group("spark_links")==0,"bolt cleanup")
	ally.ailments.advance(3.1)
	web.ailments.advance(5.6)
	check(get_tree().get_node_count_in_group("brood_eggs")==1,"egg after web expires")
	for n in [origin,enemy,next,elite,u,arena,area,stats]: n.queue_free()
	await get_tree().process_frame
	for frame in 200:
		await get_tree().physics_frame
		if get_tree().get_node_count_in_group("grublets")>0: break
	check(not is_instance_valid(ally) and not is_instance_valid(web),"expire without loot")
	var born := get_tree().get_nodes_in_group("grublets")
	print("hatch ",born.size(), " ",born[0].stats.lifetime if born else -1)
	check(born.size()==1 and born[0].stats.lifetime==1.5,"short-lived hatchling")
	for child in born: child.queue_free()

func offers() -> void:
	RunSession.finish_wave(1,{})
	var shop = preload("res://shop/Shop.tscn").instantiate()
	shop.configure_embedded_shop(self)
	add_child(shop)
	await get_tree().process_frame
	var press := InputEventMouseButton.new()
	press.button_index=MOUSE_BUTTON_LEFT
	press.pressed=true
	var sockets := RunSession.mutation_sockets
	for turn in 2:
		for i in 3:
			var card: Control=shop._modifier_cards[i]
			var hit: Control=card.get_node("BuyButton/PriceHit")
			check(card.visible and not shop._modifier_stock[i].is_empty(),"new stock")
			var count := sockets.loose.size()+sockets.reserve.size()
			var item: Dictionary=shop._modifier_stock[i].duplicate(true)
			var button: Control=hit if i%2 else card
			button.gui_input.emit(press)
			check(not card.visible and not hit.is_visible_in_tree() and shop._modifier_stock[i].is_empty(),"remove on press")
			shop._modifier_input(press,i)
			while shop._purchasing: await get_tree().process_frame
			shop._modifier_input(press,i)
			shop._layout_shop_ui()
			check(not card.visible and sockets.loose.size()+sockets.reserve.size()==count+1,"no duplicate")
			check((sockets.loose[count] if count<5 else sockets.reserve[0])==item,"exact purchase")
			check(shop._shop_hint_container.get_meta("guide")=="УЛУЧШИТЕ СВОЙ ЗАБЕГ!","persistent heading")
		if turn==0: await shop._on_reset_pressed()
	check(sockets.loose.size()==5 and sockets.reserve.size()==1,"reserve when full")
	shop.queue_free()
