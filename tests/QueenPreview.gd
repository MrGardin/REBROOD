extends Node2D
## F6. Space toggles the scarf, H cycles headwear, Enter repeats the route.
var queen := preload("res://units/zergs/queen/Queen.tscn").instantiate()
var camera := Camera2D.new()
var time := 0.
var fitted := false
var manual := false
var visual: QueenVisual

func _ready() -> void:
	RunSession.start_new_run()
	add_child(camera)
	add_child(preload("res://game/scenes/Field.tscn").instantiate())
	add_child(queen)
	queen.get_node("QueenWASD").set_physics_process(false)
	queen.get_node("SwarmSpawner").suspended = true
	visual = queen.get_node("Visual")
	_reset()

func _reset() -> void:
	time = 0.
	fitted = false
	manual = false
	queen.hide()
	queen.position = Vector2(246,87)
	visual.headwear = QueenVisual.Hat.CROWN
	visual.slime_scarf = false
	queen.show()
	camera.position = queen.position

func _unhandled_key_input(event: InputEvent) -> void:
	if not event.is_pressed() or event.is_echo(): return
	match event.keycode:
		KEY_H:
			manual = true
			visual.headwear = (visual.headwear+1)%3
		KEY_SPACE:
			manual = true
			visual.slime_scarf = not visual.slime_scarf
		KEY_ENTER: _reset()

func _process(dt: float) -> void:
	time += dt
	var direction := Vector2.ZERO
	if time>=4.98 and time<8.41:
		direction = Vector2(-1.,.72*sin(3.1*(time-5.))).normalized()
	elif time>=8.41 and time<9.65:
		direction = Vector2(.86,-.50)
	elif time>=11.32 and time<13.81:
		direction = Vector2(1.,.64*cos(3.*time)).normalized()
	if time>=7.46 and time-dt<7.46: queen.get_node("QueenRuntimeStats").take_damage(14.)
	if time>=10.66 and not fitted:
		fitted = true
		if not manual:
			visual.headwear = QueenVisual.Hat.USHANKA
			visual.slime_scarf = true
		queen.get_node("QueenRuntimeStats").add_experience(6)
	queen.position += direction*220.*dt
	camera.position = queen.position
	var zoom := 4.04-1.68*smoothstep(4.64,5.64,time)+1.34*smoothstep(9.24,10.50,time)-.94*smoothstep(11.44,12.33,time)+1.07*smoothstep(13.68,14.65,time)
	camera.zoom = Vector2.ONE*zoom*get_viewport_rect().size.y/720.
	camera.force_update_scroll()
	if time>15.34: _reset()
