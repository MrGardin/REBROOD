extends Node
## godot --headless --fixed-fps 60 res://tests/GladeChecks.tscn
var failures := 0
var checks := 0

func verify(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)

func _ready() -> void:
	var field := preload("res://game/scenes/Field.tscn").instantiate()
	add_child(field)
	var zone := preload("res://game/quests/Territory.gd").new()
	add_child(zone)
	await get_tree().process_frame
	verify(field.find_children("*","Node3D",true,false).is_empty(),"2D scenery")
	var forest := field.get_node("Woodland") as Node2D
	verify(forest.y_sort_enabled,"root-based Y sort is active")
	var trees := 0
	var shrubs := 0
	for node in field.find_children("*","Sprite2D",true,false):
		var plant := node as Sprite2D
		if plant.texture == field.TREES:
			trees += 1
		elif plant.texture == field.UNDERSTORY:
			shrubs += 1
		else:
			continue
		verify(plant.get_parent()==forest and plant.z_index==0 and plant.z_as_relative,
				"every tree and shrub shares the same sort group and Z")
		var base := -plant.get_rect().position.y
		verify(base>=440.0 and base<512.0,"sort pivot excludes transparent padding")
	verify(trees>0 and shrubs>0,"both atlases are in use")
	verify(field.get_node("RootShadows").get_index()<forest.get_index(),"shadows stay underneath")
	var center := Vector2(613,-490)
	for duration in [37.0,63.0,102.0]:
		zone.reset(center,duration)
		var r := zone.radius
		var axes: Vector2 = zone.ink.get_shader_parameter("axes")
		verify(axes.is_equal_approx(Vector2(r,.66*r)),"projected axes")
		verify((zone.surface.scale*zone.surface.texture.get_size()).is_equal_approx(
				2.0*Vector2(zone.ink.get_shader_parameter("extent"))),"shader footprint")
		for k in 32:
			var ray := Vector2.from_angle(TAU*k/32.0)*axes
			verify(zone.contains_world(center+ray*.999),"inside projected ring")
			verify(not zone.contains_world(center+ray*1.001),"outside projected ring")
			zone.trace(center+ray*1.001)
		verify(zone.covered==0,"no brush from outside")
		zone.trace(zone.ground_to_world(Vector2.DOWN*(r-1.25)))
		var first := zone.covered
		zone.trace(center+Vector2.DOWN*(axes.y+1))
		zone.trace(zone.ground_to_world(Vector2.UP*(r-1.25)))
		verify(first>0 and zone.covered==first*2,"re-entry without a chord")
		zone.trace(zone.ground_to_world(Vector2.RIGHT*(r-1.25)))
		verify(zone.covered==first*3,"teleport without a chord")
		verify(zone.mask.get_pixel(zone.mask.get_width()>>1,zone.mask.get_height()>>1).r==0.0,"center stays clear")
		for i in 180:
			zone.trace(zone.ground_to_world(Vector2.from_angle(i*.09)*r*.56))
		var area := 0
		var painted := 0
		for y in zone.mask.get_height():
			for x in zone.mask.get_width():
				var p := (Vector2(x,y)+Vector2.ONE*.5)*zone.CELL - Vector2.ONE*r
				if p.length_squared()<=r*r: area+=1
				if zone.mask.get_pixel(x,y).r8>=128: painted+=1
		verify(area==zone.area and painted==zone.covered,"mask equals progress")
		zone.seal()
		zone.reset(center,duration)
		verify(not zone.won and zone.covered==0 and zone.visible,"wave reset cancels fade")
	print("GLADE CHECKS ",checks," failures=",failures)
	Score.shutdown(1 if failures else 0)
