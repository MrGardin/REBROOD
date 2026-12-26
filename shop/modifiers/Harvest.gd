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
				color = [Color("ff9961"),Color("ffe8a3"),Color("ff7187"),Color("95ef84"),Color("83d7ff"),Color("ffb259")][MutationSockets.PARAMETERS.find(e[3])]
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
			var arc := a.direction_to(b).orthogonal()*minf(145,24+a.distance_to(b)*0.22)*(1 if count%2 else -1)
			paths.append([a,(a+b)*0.5+arc,b,start+0.025*(count%7),0.6 if phase==2 else 0.3,color,phase,ModifierTile.ICONS[e[3]] if phase==2 else ModifierTile.ICONS[&"double"]])
			count += 1
		if count:
			var sound := create_tween()
			sound.tween_callback(Foley.cue.bind(["double","feed","collect"][phase])).set_delay(start)
			start += (0.61 if phase==2 else 0.34)+minf(0.15,0.025*(count-1))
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
		var glow := preload("res://art/shop/glint.svg")
		if t<1:
			var p: Vector2 = f[0].bezier_interpolate(f[1],f[1],f[2],smoothstep(0.0,1.0,t))
			for j in range(1,4):
				var x := maxf(0,t-j*0.053)
				var tail: Vector2 = f[0].bezier_interpolate(f[1],f[1],f[2],smoothstep(0.0,1.0,x))
				var w := (21.0-4*j)*sin(PI*x)
				draw_texture_rect(glow,Rect2(tail-Vector2.ONE*w/2,Vector2.ONE*w),false,Color(col,0.87))
			var span := Vector2.ONE*(15+21*sin(PI*t))
			BroodUI.stamp(self,f[7] if f.size()>7 else ModifierTile.ICONS[&"feed"],Rect2(p-span*0.5,span))
		else:
			var u := (t-1)/0.55
			for j in 3:
				var dir := Vector2.UP.rotated((j-1)*0.94+u*0.25)
				var span := Vector2.ONE*21*sin(u*PI)
				draw_texture_rect(glow,Rect2(f[2]+dir*sqrt(u)*36-span*0.5,span),false)
