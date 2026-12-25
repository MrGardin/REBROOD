extends Node
## Geometric lower bound. No dodging, no damage. Never teleport between goals.
const J=preload("res://game/quests/Tasks.gd")
const DT:=1./30.
var g
var q
var hero
func _ready() -> void:
	await get_tree().process_frame
	RunSession.start_new_run()
	g=preload("res://game/scenes/Game.tscn").instantiate()
	get_tree().root.add_child(g)
	get_tree().current_scene=g
	q=g.forage
	hero=g.queen
	while not q.intro: await get_tree().process_frame
	g.wave_manager.set_process(false)
	g.enemy_spawner.set_process(false)
	hero.get_node("ContactDamageArea").monitoring=false
	hero.get_node("SwarmSpawner").suspended=true
	var failures:=0
	for id in [J.DUCK,J.BROTHER,J.RAM,J.THIEF,J.BUBBLE,J.GARDEN,J.FISH]:
		for wave in [1,8,16]:
			var samples: Array[float]=[]
			for trial in 8:
				var result:=pace(id,wave,trial)
				samples.append(snappedf(result,.1))
				q.stop(wave)
				await get_tree().process_frame
			samples.sort()
			var span: float=g.wave_manager.duration_for_wave(wave)
			print("route ",id," wave ",wave," min/median/max ",[samples[0],samples[4],samples[7]]," / ",span)
			if samples[4]>span: failures+=1
	g.queue_free()
	await get_tree().process_frame
	print("ROUTE SAMPLES failures=",failures)
	Score.shutdown(int(failures>0))

func pace(id: int,wave: int,trial: int) -> float:
	hero.position=Vector2.ZERO
	q.rng.seed=472+trial
	q.forced=id
	q.start(wave,g.wave_manager.duration_for_wave(wave))
	q.dismiss()
	q.set_process(false)
	var s=q.play
	var dest:=Vector2.ZERO
	for j in 4200:
		var me: Vector2=hero.position
		match id:
			J.DUCK: dest=s.objects[0] if s.objects.size() else s.home
			J.GARDEN,J.FISH: dest=s.home if s.held else s.pos
			J.THIEF: dest=s.pos
			J.RAM:
				dest=s.home
				if s.state=="warn" or s.state=="go":
					var lane: Vector2=s.pos.direction_to(s.aim)
					var foot:=Geometry2D.get_closest_point_to_segment(s.home,s.pos,s.aim)
					if foot.distance_to(s.home)<70.: dest=s.home+lane.orthogonal()*139.
			J.BROTHER,J.BUBBLE:
				var center: Vector2=s.pos
				var target: Vector2=s.home if id==J.BROTHER else s.objects[s.score%4]
				var normal:=target.direction_to(center)
				var d:=center.direction_to(me)
				var shift:=normal.angle_to(d)
				dest=center+normal*65.
				if absf(shift)>.48:
					dest=center+normal.rotated(shift-.5*signf(shift))*138.
		hero.position=me.move_toward(dest,DT*220.)
		q._process(DT)
		if q.finished: return q.elapsed
	return 140.
