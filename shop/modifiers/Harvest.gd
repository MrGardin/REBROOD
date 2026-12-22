extends Node2D
# One render pass, independent of the number of attached nodes.
var paths := []
var clock := 0.0
func play(plan: Dictionary, slots: MutationSlotsController, panel: MutationTotals) -> void:
	if plan.is_empty() or plan.events.is_empty(): return
	var nodes := {}
	for host in slots._slot_items:
		if not is_instance_valid(host): continue
		var id := slots._icon_id(host)
		nodes[id] = {-1:host.get_global_transform()*(host.size*0.5)}
		for tile in host.get_children():
			if tile is ModifierTile:
				nodes[id][tile.get_meta("face")] = tile.get_global_transform()*(tile.size*0.5)
	var start := 0.0
	for phase in 3:
		var count := 0
		var fed := {}
		for e in plan.events:
			if e[0]!=phase: continue
			var group: Dictionary = nodes[e[1]]
			var a: Vector2 = group[e[2]]
			var b: Vector2
			var color := Color("83d7ff")
			if phase == 2:
				var label: Label = panel.labels[e[3]]
				b = label.get_global_transform()*(label.size*0.5)
				color = [Color("ff9961"),Color("ffe8a3"),Color("ff7187"),Color("95ef84")][MutationSockets.PARAMETERS.find(e[3])]
			else: b = group[e[3]]
			if phase==1:
				if fed.has(e[1]):
					paths.append([a,a,group[-1],start,0.22,color,1])
					continue
				fed[e[1]]=true
				var ring := RunSession.mutation_sockets.faces(e[1])
				for j in ring:
					if ring[j].kind=="gain":
						paths.append([a,group[-1],group[j],start+0.025*(count%7),0.3,color,3])
				count+=1
				continue
			if phase==0:
				var host := slots._slot_items[RunSession.mutation_sockets.equipped.find(e[1])]
				for tile in host.get_children():
					if not tile is ModifierTile: continue
					var face: int = tile.get_meta("face")
					if face == e[2]:
						var suction := tile.create_tween().set_parallel()
						suction.tween_property(tile,"scale",Vector2(0.1,0.1),0.26)
						suction.tween_property(tile,"global_position",b-tile.pivot_offset,0.26).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
					elif face == e[3]:
						var pop := tile.create_tween()
						pop.tween_property(tile,"scale",Vector2.ONE*1.4,0.12).set_delay(0.24)
						pop.tween_property(tile,"scale",Vector2.ONE,0.18)
			var arc := a.direction_to(b).orthogonal()*minf(145,24+a.distance_to(b)*0.22)*(1 if count%2 else -1)
			paths.append([a,(a+b)*0.5+arc,b,start+0.025*(count%7),0.6 if phase==2 else 0.3,color,phase])
			count += 1
		if count: start += (0.61 if phase==2 else 0.34)+minf(0.15,0.025*(count-1))
	var tw := create_tween()
	tw.tween_method(_tick,0.0,start,start)
	tw.tween_callback(panel.reward.bind(plan.delta))
	tw.tween_method(_tick,start,start+0.65,0.65)
	await tw.finished

func _tick(t: float) -> void:
	clock=t
	queue_redraw()

func _draw() -> void:
	for f in paths:
		var t: float = (clock-f[3])/f[4]
		if t<0 or t>1.55: continue
		var col: Color = f[5]
		if t<1:
			for j in range(5,-1,-1):
				var x := maxf(0,t-j*0.045)
				var p: Vector2 = f[0].bezier_interpolate(f[1],f[1],f[2],x*x)
				var r := (9.0-j*1.4)*(0.8+0.35*sin(PI*x))
				draw_circle(p,r*1.7,Color(col,0.16),true,-1,true)
				draw_circle(p,r,col,true,-1,true)
				draw_circle(p-Vector2.ONE*r*0.25,r*0.47,Color.WHITE,true,-1,true)
				if f[6]==0 and j==0: draw_string(ModifierTile.FONT,p+Vector2(-10,-9),"×2",0,-1,19,col)
		else:
			var u := (t-1)/0.55
			for j in (12 if f[6]==1 else 7):
				var dir := Vector2.from_angle(j*2.4+u*0.45)
				draw_circle(f[2]+dir*sqrt(u)*(64 if f[6]==1 else 29),5*(1-u),Color(col,1-u),true,-1,true)
