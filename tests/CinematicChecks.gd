extends Node
## godot --headless --fixed-fps 60 res://tests/CinematicChecks.tscn
const Field = preload("res://game/scenes/Field.gd")
var failures := 0
var count := 0
func check(ok: bool, label: String) -> void:
	count+=1
	if not ok:
		failures+=1
		if failures<=10: push_error(label)

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	await get_tree().process_frame
	RunSession.start_new_run()
	seed(84031)
	var game = preload("res://game/scenes/Game.tscn").instantiate()
	get_tree().root.add_child(game)
	get_tree().current_scene=game
	var queen: CharacterBody2D = game.queen
	var wm: WaveManager = game.wave_manager
	var spawner: EnemyWaveSpawner = game.enemy_spawner
	var stage = game.bite
	check(stage.hero.texture==preload("res://art/units/zergs/grublet.png"),"shop sprite")
	check(stage.find_children("*","Node3D",true,false).is_empty(),"2D only")
	check(game.hatching and not queen.visible and not wm.is_wave_running, "egg first")
	await get_tree().create_timer(.78).timeout
	var hatch = game.get_node("RoyalHatch")
	check(hatch.split>0 and not hatch.baby.visible and hatch.petals.size()==3, "illuminated shell")
	get_tree().paused=true
	var still: float=hatch.split
	await get_tree().create_timer(.35).timeout
	check(hatch.split==still, "hatching pause")
	get_tree().paused=false
	await get_tree().create_timer(.47).timeout
	check(hatch.baby.visible and hatch.opening>.12 and hatch.petals[0].rotation<0 and hatch.petals[1].rotation>0 and not wm.is_wave_running,"split before combat")
	await wm.wave_started
	check(not game.hatching and queen.visible and game.forage.intro!=null,"queen and briefing")
	check(wm.get_wave_time_left()==37 and spawner._elapsed==0 and not queen.can_process(),"no lost time")
	# Independent bounds from actual Game.tscn wall positions and half-thickness.
	var bounds := Rect2(-1215.67,-1223.67,2450.34,2452.34).grow(-45.95)
	var field = game.get_node("Field")
	check(field.playable_rect().grow(-45.95).position.distance_to(bounds.position)<.1,"meadow follows collision")
	for screen in [Vector2(960,540),Vector2(1920,1080),Vector2(2560,1440),Vector2(3440,1440),Vector2(3840,2160)]:
		var market := Field.shop_zoom(screen,game.game_camera.zoom.x)
		var old_zoom := Field.shop_zoom(Vector2(960,540),game.game_camera.zoom.x)
		for zoom in [market,game.game_camera.zoom.x,old_zoom]:
			var forest := Field.forest_bounds(screen,zoom)
			var frame: Vector2 = screen/zoom
			for x in [-1177.,1196.]:
				for y in [-1185.,1190.]:
					var view := Rect2(Vector2(x,y)-frame*.5,frame).grow(12)
					check(forest.encloses(view),"forest coverage "+str(screen)+" "+str(zoom))
	var origin := queen.position
	var samples := 0
	for x in [-1177.,0.,1196.]:
		for y in [-1185.,0.,1190.]:
			queen.position=Vector2(x,y)
			queen.velocity=queen.position.normalized()*120
			for recovery in [false,true]:
				for i in 1000:
					var p := spawner._get_spawn_position(recovery)
					var d := queen.position.distance_to(p)
					check(bounds.has_point(p),"outside wall "+str(p))
					check(absf(d-300)<.01 if recovery else (d>=449.99 and d<=600.01),"radius")
					samples+=1
			check(spawner._spawn_enemy(spawner.wave_configs[0].enemy_entries[0],0,false),"spawn")
	for bot in get_tree().get_nodes_in_group("wave_spawned_enemies"):
		check(bounds.has_point(bot.global_position),"instantiated robot")
	spawner._remove_managed_enemies()
	print("Spawn samples ",samples)
	queen.position=origin
	queen.velocity=Vector2.ZERO
	game.forage.dismiss()
	var combat: Vector2=game.game_camera.zoom
	wm._finish_wave()
	while not stage.running: await get_tree().process_frame
	check(stage.market and stage.caption==LocaleManager.text("SHOP_TITLE") and stage.sweets.size()==7,"localized title")
	await get_tree().create_timer(.98).timeout
	check(stage.eaten>0 and stage.eaten<7 and game.game_camera.zoom.x<combat.x,"bite during pullback")
	get_tree().paused=true
	var locked: Vector2=stage.mouth
	var paused_zoom: Vector2=game.game_camera.zoom
	await get_tree().create_timer(.4).timeout
	check(locked==stage.mouth and game.game_camera.zoom==paused_zoom,"synchronized pause")
	get_tree().paused=false
	while not game._shop_instance or game._shop_instance._busy: await get_tree().process_frame
	check(stage.eaten==7 and not stage.visible and not stage.running,"dormant shop")
	game._shop_instance._on_continue_pressed()
	while not stage.running: await get_tree().process_frame
	check(stage.caption=="2" and stage.sweets.size()==1 and not stage.market,"next wave")
	await get_tree().create_timer(.457).timeout
	var tile_pos: Vector2 = stage.sweets[0].position
	check(tile_pos.distance_to(stage.plate.transform*(stage.hero.transform*Vector2(-27,-348)))<113.,"forehead bounce")
	await get_tree().create_timer(.15).timeout
	check(stage.sweets[0].position.x<tile_pos.x and stage.sweets[0].position.y<tile_pos.y,"rebound")
	while game._shop_transition_in_progress: await get_tree().process_frame
	check(stage.eaten==1 and not stage.visible and game.game_camera.zoom.is_equal_approx(combat),"return to combat")
	check(not game.hatching and queen.visible and wm.is_wave_running and RunSession.current_wave==2,"no repeat hatch")
	for wave in [4,8,12,16]:
		stage.begin(false,wave)
		for frame in 121:
			stage._pose(frame/120.)
			check(stage.leader==stage.R.LEADERS[wave] and stage.rig.kind==stage.leader and stage.challenger.visible and stage.sweets[0].visible and stage.eaten==0,"actual enemy, no bite")
		await get_tree().process_frame
	stage.begin(false,3)
	check(not stage.challenger.visible and not stage.alert.visible,"reset after threat")
	for label in ["SHOP","商店","16"]:
		stage._prepare(label,label!="16")
		for tile in stage.sweets:
			check(tile.width>1. and tile.fs>0,"2D glyph "+label)
	game.queue_free()
	await get_tree().process_frame
	print("CINEMATIC CHECKS ",count," failures=",failures)
	Score.shutdown(1 if failures else 0)
