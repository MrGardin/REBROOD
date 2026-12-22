extends Node
const INFUSE = preload("res://effects/Infusion.gd")
var host: CharacterBody2D
var web := 0.0
var curse := 0.0
var nectar := 0.0
var shock := 0.0
var cooldown := 0.0
var seek := 0.0
var target: Node2D
var mat: ShaderMaterial
var original: Material
var flags := -1
var spent := false

func bind(unit: CharacterBody2D) -> void:
	host = unit
	host.add_child(self)
	if host.visual: original = host.visual.material

func apply(id: StringName) -> void:
	if spent: return
	var normal: bool = host.rank == 0 and not host.is_in_group("boss") and not host.is_in_group("elite") and not host.is_in_group("bosses") and not host.is_in_group("elites")
	match id:
		&"nectar": nectar = 4.0
		&"spark": shock = 0.31
		&"web":
			if normal and web<=0:
				web = 5.5
				host.modulate.a = 1.0
				host.runtime_stats.webbed = true
				host.velocity = Vector2.ZERO
		&"curse":
			if normal and curse<=0:
				curse = 3.0
				host.set_meta(&"shadow_ally",true)
	refresh()

func refresh() -> void:
	var bits := (4 if curse>0 else 0) | (8 if shock>0 else 0) | (16 if nectar>0 else 0) | (32 if web>0 else 0)
	if bits == flags or not host.visual: return
	flags = bits
	if bits == 0:
		host.visual.material = original
		return
	if not mat: mat = INFUSE.make(bits)
	mat.set_shader_parameter("traits",bits)
	host.visual.material = mat

func advance(dt: float) -> bool:
	if spent: return true
	nectar = maxf(0,nectar-dt)
	shock = maxf(0,shock-dt)
	refresh()
	if web>0:
		web -= dt
		curse = maxf(0,curse-dt)
		if mat: mat.set_shader_parameter("cocoon",1.0-maxf(0,web)/5.5)
		if web<0.45:
			if host.visual: host.visual.set_process(false)
			host.modulate.a = smoothstep(0,0.45,web)
			if host.visual: host.visual.modulate = Color(1,0.65,0.72)
			if host.visual: host.visual.scale = host._visual_base_scale * lerpf(0.46,1.0,smoothstep(0,0.45,web))
		if web<=0:
			spent = true
			hatch()
			host.queue_free()
		return true
	if curse<=0: return false
	curse -= dt
	if curse<=0:
		spent = true
		host.queue_free()
		return true
	host.modulate.a = minf(1.0,curse*4.0)
	cooldown -= dt
	seek -= dt
	if seek <= 0:
		seek = 0.18
		target = null
		var best := INF
		for other in get_tree().get_nodes_in_group("enemies"):
			if other==host or other.has_meta(&"shadow_ally") or not other is RobotChaser: continue
			var d := host.global_position.distance_squared_to(other.global_position)
			if d<best:
				best = d
				target = other
	host.velocity = Vector2.ZERO
	if is_instance_valid(target) and target.is_in_group("enemies") and not target.has_meta(&"shadow_ally"):
		var offset := target.global_position-host.global_position
		host._update_facing(offset)
		if offset.length()>52.0:
			host.velocity = offset.normalized()*host.runtime_stats.move_speed
			host.move_and_slide()
		elif cooldown<=0:
			cooldown = 0.55
			target.runtime_stats.take_damage(host.runtime_stats.damage)
	return true

func hatch() -> void:
	var world := get_tree().current_scene
	if not world or RunSession.shop_pending or RunSession.run_completed: return
	var egg = load("res://units/zergs/grublet/GrubletBirthEffect.gd").new()
	egg.setup(load("res://units/zergs/grublet/Grublet.tscn"))
	egg.short_lived = true
	egg.incubation_time = 0.28
	egg.egg_flight_duration = 0.24
	egg.egg_flight_arc = 18.0
	egg.egg_spawn_radius_min_px = 0.0
	egg.egg_spawn_radius_max_px = 0.0
	egg.egg_start_offset = Vector2.ZERO
	world.add_child(egg)
	egg.add_to_group("brood_eggs")
	egg.global_position = host.global_position
	egg.play()

func on_kill() -> void:
	if spent or nectar<=0 or RunSession.shop_pending: return
	spent = true
	var queen := get_tree().get_first_node_in_group("queen")
	if not queen: return
	var stats := queen.get_node_or_null("QueenRuntimeStats") as QueenRuntimeStats
	if not stats or stats.is_dead(): return
	var index := randi_range(0,3)
	if index==1 and stats.spawn_after_time<=0.100001: index = [0,2,3].pick_random()
	var value: float = MutationSockets.STEP[index]
	match index:
		0:
			var damage := float(RunSession.swarm_profile.get("damage",MutationSockets.SWARM.damage))+value
			RunSession.set_swarm_profile({"damage":damage})
			for unit in get_tree().get_nodes_in_group("grublets"):
				if is_instance_valid(unit.stats): unit.stats.set_damage(damage)
		1:
			var rate := 1.0/maxf(0.1,stats.spawn_after_time)
			value = minf(10.0-rate,value)
			stats.set_spawn_after_time(1.0/(rate+value))
		2: stats.set_max_health(stats.max_health+value)
		3: stats.set_health_regen(stats.health_regen+value)
	var badge := Label.new()
	badge.text = MutationSockets.NAMES[index]+" +"+String.num(value,2)
	badge.add_theme_font_override("font",preload("res://AminahsSchoolbookSansSerif-Bold.ttf"))
	badge.add_theme_font_size_override("font_size",17)
	badge.add_theme_color_override("font_color",Color("f7d5ff"))
	var box := StyleBoxFlat.new()
	box.bg_color = Color("402349ef")
	box.border_color = Color("c77add")
	box.set_border_width_all(2)
	box.set_corner_radius_all(9)
	box.set_content_margin_all(5)
	badge.add_theme_stylebox_override("normal",box)
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.z_index = 3810
	get_tree().current_scene.add_child(badge)
	badge.global_position = host.global_position - Vector2(badge.get_minimum_size().x*0.5,77)
	var tw := badge.create_tween().set_parallel()
	tw.tween_property(badge,"position:y",badge.position.y-40,1.0)
	tw.tween_property(badge,"modulate:a",0.0,0.38).set_delay(0.62)
	tw.finished.connect(badge.queue_free)
