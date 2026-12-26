extends Node
var failures := 0
var assertions := 0
var game
var bag := RunSession.mutation_sockets

func check(ok: bool, reason: String) -> void:
	assertions += 1
	if not ok:
		failures+=1
		push_error(reason)

func mouse(p: Vector2, down: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index=MOUSE_BUTTON_LEFT
	e.position=p
	e.pressed=down
	get_viewport().push_input(e,true)

func _ready() -> void:
	await get_tree().process_frame
	seed(350)
	RunSession.start_new_run()
	game = preload("res://game/scenes/Game.tscn").instantiate()
	game.forage.forced=0 # Exercise the original coverage path deterministically.
	get_tree().root.add_child(game)
	get_tree().current_scene=game
	await get_tree().process_frame
	await get_tree().process_frame
	while game.hatching or not game.wave_manager.is_wave_running: await get_tree().process_frame
	var wm: WaveManager=game.wave_manager
	var q = game.forage
	q.rng.seed = 456
	var stats: QueenRuntimeStats=game._get_queen_stats()
	stats.set_health(100)
	for i in 10: stats._on_regen_timer_timeout()
	check(stats.health==125,"integer regen")
	stats.set_health(200)
	stats.add_experience(7)
	check(game.game_hud._left_panel.exp_bar.level_number==2 and stats.experience==1,"XP level and carry")
	check(MutationSockets.current()=={&"damage":40,&"max_health":200,&"health_regen":25,&"summon_rate":20,&"dodge":0,&"haste":0},"starting stats")
	var prev := 0.0
	for wave in range(1,17):
		check(q.intro!=null,"briefing on each wave")
		q.dismiss()
		check(Score.current in Score.WAVES,"field music")
		var rate := MutationSockets.jackpot_odds(wave)
		check(rate>prev,"increasing chance")
		prev = rate
		check(wm.duration_for_wave(wave)==roundf(25+65*(wave-1)/15.0)+12,"duration")
		check(q.count==0 and q.need==preload("res://game/scripts/Balance.gd").goal(wave,1) and q.field.covered==0 and wm.is_wave_running,"fresh quest")
		var success := wave!=2
		if success:
			q.elapsed = q.duration*.72
			var z = q.field
			var box := Rect2(z.global_position-Vector2.ONE*z.radius,Vector2.ONE*z.radius*2)
			check(game.get_node("Field").playable_rect().grow(-80).encloses(box),"reachable ring")
			game.queen.position = z.global_position + Vector2.RIGHT*(z.radius+1)
			q._process(.01)
			check(z.covered==0,"outside brush cannot paint")
			game.queen.position = z.global_position + Vector2.RIGHT*(z.radius-1)
			q._process(.01)
			var first: int = z.covered
			q._process(.1)
			check(z.covered==first and first>0,"stationary")
			game.queen.position = z.global_position + Vector2.RIGHT*(z.radius+1)
			q._process(.1)
			game.queen.position = z.global_position + Vector2.LEFT*(z.radius-1)
			q._process(.1)
			check(z.covered==first*2,"no re-entry chord")
			var middle := floori(z.mask.get_width()*.5)
			check(z.mask.get_pixel(middle,middle).r==0,"center still bare")
			game.queen.position = z.global_position + Vector2.RIGHT*(z.radius-1)
			q._process(.1)
			check(z.covered==first*2,"revisit")
			preload("res://tests/NectarRoute.gd").complete(q)
			check(q.finished and q.count==q.need and z.covered*100>=q.need*z.area,"complete")
			var earned := RunSession.quests_completed
			q._process(.1)
			check(earned==RunSession.quests_completed,"only one prize")
		else:
			check(not q.finished,"second quest skipped")
		var remaining := wm.get_wave_time_left()
		if wave!=16: wm._finish_wave()
		while not game._shop_instance or game._shop_instance._busy: await get_tree().process_frame
		var shop=game._shop_instance
		check(Score.current==Score.SHOPS[(wave-1)%3],"new shop record")
		var ctrl: MutationSlotsController=shop._slots_controller
		check((shop.machine!=null)==success,"eligible shop "+str(wave))
		if success:
			var machine=shop.machine
			if wave==1:
				var close: Vector2=machine.get_global_transform()*machine.MINIMIZE.get_center()
				mouse(close,true)
				mouse(close,false)
				check(not machine.expanded and not shop._interaction_locked(),"defer")
				var dock: Vector2 = machine.get_global_rect().get_center()
				mouse(dock,true)
				mouse(dock,false)
				check(machine.expanded and RunSession.machine_ready(),"reopen")
			var p: Vector2=machine.get_global_transform()*machine.KNOB
			mouse(p,true)
			var drag := InputEventMouseMotion.new()
			drag.position=p+Vector2.DOWN*160*machine.scale.y
			drag.button_mask=MOUSE_BUTTON_MASK_LEFT
			get_viewport().push_input(drag,true)
			mouse(drag.position,false)
			check(machine.results.size()==3 and shop._interaction_locked(),"real lever pull")
			check(RunSession.claim_spin().is_empty(),"no duplicate spin")
			if machine.results.is_empty(): break
			var n := bag.reserve.size()+bag.loose.size()
			while machine.visible: await get_tree().process_frame
			check(bag.reserve.size()+bag.loose.size()==n+1,"one prize per spin")
			check(RunSession.award_hat().is_empty(),"same spin cannot pay twice")
			check(RunSession.outfit==&"crown","preserve chosen outfit")
			check(machine.stopped==3 and machine.reels.all(func(strip): return strip.offset==0),"all hats centered")
			for r in machine.results: check(r.kind=="nectar_q","task prize")
		if wave==1:
			check(bag.loose[0].kind=="nectar_q" and not bag.loose.has(1),"no automatic copy")
			ctrl.receive_prizes([Genes.make("copy")])
			ctrl._start_drag(0,true)
			await ctrl._finish_drag(false,ctrl._inventory_slots[1].get_global_rect().get_center())
			var gains: Array[Dictionary]=[Genes.number(0,0),Genes.number(3,0)]
			ctrl.receive_prizes(gains)
			shop.wardrobe.open(1)
			check(not shop.wardrobe.choices.is_empty(),"nectar can target loose stat")
			shop.wardrobe._redeem(shop.wardrobe.choices[0])
			gains[0]=bag.loose[2]
			check(ctrl.copy_orb(0,gains[0]),"copy loose stat")
			shop._open_wardrobe()
			shop.wardrobe._choose("head",2)
			shop.wardrobe._choose("neck",1)
			shop.wardrobe._choose("back",3)
			shop.wardrobe._choose("tail",1)
			shop.wardrobe._choose("pet",1)
			shop.wardrobe._choose("body",1)
			shop.wardrobe._choose("kid",5)
			check(not shop.wardrobe.draft.has("pet"),"unowned item rejected")
			shop.wardrobe._apply()
			shop.wardrobe.close()
			await shop._purchase_element(0)
			var extra: Array[Dictionary]=[]
			for i in 5: extra.append(MutationSockets.roll(wave))
			ctrl.receive_prizes(extra)
			check(ctrl.free_inventory_count()==0 and bag.reserve.size()==3,"overflow")
			var next: Dictionary=bag.reserve[0]
			var slot := ElementInventory.unlock_order()[0] as int
			ctrl._start_drag(1,true)
			check(bag.reserve.size()==3,"pickup does not refill")
			await ctrl._finish_drag(true)
			check(bag.reserve.size()==3 and not bag.loose.has(1),"cancel")
			ctrl._start_drag(1,true)
			await ctrl._finish_drag(false,ctrl._slots[slot].get_global_rect().get_center())
			check(bag.reserve.size()==2 and bag.loose[1]==next,"equip consumes one")
			next=bag.reserve[0]
			ctrl._start_drag(0,true)
			check(bag.reserve.size()==2,"no early refill")
			await ctrl._finish_drag(false,ctrl._face_center(ctrl._slot_items[slot],0))
			check(bag.reserve.size()==1 and bag.loose[0]==next,"socket consumes one")
		if wave==2:
			check(bag.reserve.size()==1,"queue persistence")
			await shop._purchase_element(0)
			check(bag.reserve.size()==2 and ctrl.free_inventory_count()==0,"buy host when full")
		await shop._on_continue_pressed()
		while game._shop_transition_in_progress: await get_tree().process_frame
		check(wm.is_wave_running,"resume")
		var model=game.queen.get_node("Visual").doll
		check(model.jewels.pins.has_all(["hat","collar"]) and not model.hat.visible,"combat wardrobe after shop")
		check(RunSession.family.wardrobe.kid==5,"heredity choice survived shop")
		print("WAVE ",wave," OK, inventory=",bag.loose.size()," queue=",bag.reserve.size())
		if wave==16:
			check(not q.visible and wm.get_wave_time_left()<=remaining and wm.get_wave_time_left()>remaining-1,"final wave resumes")
			game.enemy_spawner._elapsed=3.
			game.enemy_spawner._update_population_targets()
			game.enemy_spawner.leader.runtime_stats.set_health(0.)
			while not RunSession.run_completed: await get_tree().process_frame
			check(not RunSession.shop_pending,"finish once")
	game.queue_free()
	await get_tree().process_frame
	RunSession.start_new_run()
	check(bag.reserve.is_empty() and bag.loose.is_empty() and RunSession.prize_wave==0,"reset")
	print("QUEST CHECKS ",assertions," failures=",failures)
	# Even --fixed-fps uses a real-time audio mixer.
	Engine.max_fps=60
	Score.shutdown(1 if failures else 0)
