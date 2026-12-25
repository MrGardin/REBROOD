extends Node
## Route budget with the live coverage mask, no combat. Start 235 units beyond
## the far edge, plus three seconds for orientation. Use the starter speed.
const B=preload("res://game/scripts/Balance.gd")
const Route=preload("res://tests/NectarRoute.gd")
const QUEEN=preload("res://data/queens/StarterQueen.tres")
func _ready() -> void:
	await get_tree().process_frame
	var failures:=0
	var zone:=preload("res://game/quests/Territory.gd").new()
	add_child(zone)
	var wm:=WaveManager.new()
	for wave in range(1,17):
		var seconds:=wm.duration_for_wave(wave)
		zone.reset(Vector2.ZERO,seconds)
		var elapsed:=3.
		var p:=Vector2.DOWN*(zone.radius+235)
		var level:=1
		var reached: Array[float]=[]
		for goal in Route.route(zone):
			while p!=goal and level<=6:
				p=p.move_toward(goal,QUEEN.move_speed*.1)
				elapsed+=.1
				zone.trace(p)
				while level<=6 and zone.covered*100>=zone.area*B.goal(wave,level):
					reached.append(snappedf(elapsed,.1))
					level+=1
		print("Wave ",wave," seconds ",seconds," by level ",reached)
		if reached.size()!=6 or elapsed>seconds*.85: failures+=1
	wm.free()
	print("ROUTE CHECKS failures=",failures)
	Score.shutdown(1 if failures else 0)
