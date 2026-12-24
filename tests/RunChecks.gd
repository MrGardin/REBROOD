extends Node
const FX = preload("res://effects/Resonance.gd")
var failed := 0
func verify(ok: bool, why: String) -> void:
	if not ok:
		failed+=1
		push_error(why)

func _ready() -> void:
	seed(312)
	var bus := AudioServer.get_bus_index("SFX")
	var capture := AudioEffectCapture.new()
	capture.buffer_length=1.0
	AudioServer.add_bus_effect(bus,capture)
	var game = load("res://game/scenes/Game.tscn").instantiate()
	await get_tree().process_frame
	get_tree().root.add_child(game)
	get_tree().current_scene=game
	await get_tree().process_frame
	while game.hatching or not game.wave_manager.is_wave_running: await get_tree().process_frame
	game.forage.dismiss()
	await get_tree().create_timer(0.75).timeout
	var mob = preload("res://units/robots/tierA/TierA.tscn")
	var ally = mob.instantiate()
	game.add_child(ally)
	ally.global_position = game.queen.global_position+Vector2(320,0)
	var target = mob.instantiate()
	game.add_child(target)
	target.global_position=ally.global_position+Vector2.DOWN*15
	target.runtime_stats.set_max_health(1000,true)
	var hp: float=target.runtime_stats.health
	FX.tag(ally,&"curse")
	await get_tree().create_timer(0.19).timeout
	verify(target.runtime_stats.health<hp,"curse attack")
	FX.tag(target,&"nectar")
	target.runtime_stats.take_damage(2000)
	await get_tree().process_frame
	verify(game.has_node("StatRewards") and game.get_node("StatRewards").get_child_count()>0,"nectar UI")
	var webbed = mob.instantiate()
	game.add_child(webbed)
	webbed.global_position=game.queen.global_position+Vector2(380,0)
	FX.tag(webbed,&"web")
	verify(webbed.runtime_stats.webbed,"web")
	await get_tree().create_timer(3.05).timeout
	verify(not is_instance_valid(ally),"curse expired")
	await get_tree().create_timer(2.75).timeout
	verify(not is_instance_valid(webbed),"hatch")
	game.wave_manager._finish_wave()
	while game._shop_instance==null or game._shop_instance._busy: await get_tree().process_frame
	var shop=game._shop_instance
	await shop._purchase_element(0)
	var ctrl: MutationSlotsController=shop._slots_controller
	var target_i: int = ElementInventory.unlock_order()[0]
	ctrl._start_drag(0,true)
	await ctrl._finish_drag(false,ctrl._slots[target_i].get_global_rect().get_center())
	await get_tree().process_frame
	verify(shop._shop_hint_container.size.x<=302,"hint width")
	for j in 3:
		var rec := MutationSockets.roll(1)
		if j>0:
			rec.kind="double" if j==1 else "feed"
			rec.tier=1
		await ctrl.add_purchased_modifier(rec,shop._modifier_cards[0])
		ctrl._start_drag(0,true)
		await ctrl._finish_drag(false,ctrl._face_center(ctrl._slot_items[target_i],j))
		verify(shop._shop_hint_container.size.x<=302,"modifier hint width")
	await shop._on_continue_pressed()
	while game._shop_transition_in_progress: await get_tree().process_frame
	verify(RunSession.current_wave==2 and game.wave_manager.is_wave_running and not RunSession.shop_pending,"wave resumed")
	verify(ElementInventory.get_equipped_elements().size()==1,"retained loadout")
	verify(game._shop_instance==null,"shop freed")
	await get_tree().create_timer(0.86).timeout
	game.queue_free()
	await get_tree().process_frame
	for key in Foley.CUES:
		capture.clear_buffer()
		Foley.next_at.clear()
		Foley.cue(key)
		await get_tree().create_timer(0.22).timeout
		var count := capture.get_frames_available()
		var peak := 0.0
		for frame in capture.get_buffer(count): peak=maxf(peak,absf(frame.x))
		verify(peak>0.00002 and peak<1.0,"SFX "+key+" peak "+str(peak))
		print("cue ",key," samples=",count," peak=",peak)
	AudioServer.remove_bus_effect(bus,0)
	await get_tree().create_timer(1.2).timeout
	print("RUN CHECKS failures=",failed)
	await get_tree().process_frame
	Score.shutdown(1 if failed>0 else 0)
