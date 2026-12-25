class_name GrubletDeathEffect
extends Node

@export_group("References")
@export var stats_path := ^"../SwarmRuntimeStats"
@export var visual_path := ^"../Visual"
## Set to a marker at the feet if Shadow is not centered on the ground.
@export var ground_path := ^"../Shadow"

@export_group("Pop")
@export_range(0.06, 0.30, 0.01) var pop_duration := 0.14
@export_range(1.05, 1.8, 0.01) var pop_expand := 1.30
@export_range(5, 24, 1) var drop_count := 12

@export_group("Slime Puddle")
@export var auto_color := true
## Used when auto_color is off, or no readable pixels are available.
@export var puddle_color := Color("9753b6")
@export var puddle_display_size := Vector2(66, 25)
@export_range(0.1, 5.0, 0.1) var puddle_lifetime := 1.4
@export_range(0.05, 1.5, 0.05) var puddle_fade_time := 0.45
@export_range(-16, 0, 1) var puddle_z_offset := -1

static var _palette_cache: Dictionary = {}
var _spent := false

func _ready() -> void:
	var stats := get_node_or_null(stats_path)
	if stats != null and stats.has_signal(&"expired"):
		stats.connect(&"expired", play_death)
	else:
		push_warning("DeathEffect: не найден сигнал expired по пути %s" % stats_path)

func play_death() -> void:
	Foley.cue("fall")
	if _spent:
		return
	_spent = true
	var unit := get_parent() as Node2D
	if unit == null:
		return
	var visual := get_node_or_null(visual_path) as Sprite2D
	if visual == null or visual.texture == null:
		push_warning("DeathEffect: не найден Visual с текстурой")
		unit.queue_free()
		return
	var anchor := get_node_or_null(ground_path) as Node2D
	var rect := visual.get_rect()
	var center := visual.to_global(rect.get_center())
	var foot := visual.to_global(rect.get_center() + Vector2.DOWN * rect.size.y * 0.38)
	if anchor != null:
		foot = anchor.global_position
	# Capture a plain sprite, not a duplicate with the live pulse script attached.
	var body := Sprite2D.new()
	body.texture = visual.texture
	body.region_enabled = visual.region_enabled
	body.region_rect = visual.region_rect
	body.region_filter_clip_enabled = visual.region_filter_clip_enabled
	body.hframes = visual.hframes
	body.vframes = visual.vframes
	body.frame = visual.frame
	body.centered = visual.centered
	body.offset = visual.offset
	body.flip_h = visual.flip_h
	body.flip_v = visual.flip_v
	body.texture_filter = visual.texture_filter
	body.material = visual.material
	var tint := Color.WHITE
	var layer: CanvasItem = visual
	var depth := visual.z_index
	var z_relative := visual.z_as_relative
	while layer != null and layer != unit.get_parent():
		tint *= layer.modulate
		layer = layer.get_parent() as CanvasItem
		if z_relative and layer != null:
			depth += layer.z_index
			z_relative = layer.z_as_relative
	# Include any remaining inherited z indices above the shared parent.
	while z_relative and layer != null:
		layer = layer.get_parent() as CanvasItem
		if layer != null:
			depth += layer.z_index
			z_relative = layer.z_as_relative
	body.modulate = tint
	var doll = visual.get_node_or_null("Hatchling")
	if doll:
		body.self_modulate.a = 0.
		doll.reparent(body,false)
		doll.manual=true
		doll.dying=true
		doll.animate(0.)
	var color := puddle_color
	if auto_color:
		color = _sample_color(visual) * tint
	color.a = 1.0
	var fx := Burst.new()
	fx.name = "GrubletSlimeBurst"
	var host := unit.get_parent()
	host.add_child(fx)
	fx.top_level = true
	fx.global_transform = Transform2D(0.0, foot)
	fx.z_as_relative = false
	fx.z_index = -3540 + puddle_z_offset
	fx.add_child(body)
	body.global_transform = visual.global_transform
	body.z_as_relative = false
	body.z_index = clampi(depth,-3000,3000)
	fx.configure(body, center - foot, color, puddle_display_size.abs(), drop_count,
		pop_duration, pop_expand, puddle_lifetime, puddle_fade_time)
	unit.hide()
	unit.queue_free()

func _sample_color(s: Sprite2D) -> Color:
	var tex := s.texture
	var region := s.region_rect if s.region_enabled else Rect2(Vector2.ZERO, tex.get_size())
	var cell := region.size / Vector2(s.hframes, s.vframes)
	var src := Rect2i(Rect2(region.position + Vector2(s.frame_coords) * cell, cell))
	var key := "%s:%s" % [tex.get_instance_id(), src]
	if _palette_cache.has(key):
		return _palette_cache[key]
	var img := tex.get_image()
	if img == null or img.is_empty():
		return puddle_color
	if img.is_compressed() and img.decompress() != OK:
		return puddle_color
	src = src.intersection(Rect2i(Vector2i.ZERO, img.get_size()))
	var scores := PackedFloat32Array()
	var sums := PackedVector3Array()
	scores.resize(13)
	sums.resize(13)
	for y in range(src.position.y, src.end.y, maxi(1, ceili(src.size.y / 48.0))):
		for x in range(src.position.x, src.end.x, maxi(1, ceili(src.size.x / 48.0))):
			var c := img.get_pixel(x, y)
			if c.a < 0.55:
				continue
			var bin_id := 12 if c.s < 0.15 else roundi(c.h * 12.0) % 12
			var weight := c.a * (0.18 + c.s) * (0.15 + c.v)
			scores[bin_id] += weight
			sums[bin_id] += Vector3(c.r, c.g, c.b) * weight
	var best := 0
	for i in range(1, scores.size()):
		if scores[i] > scores[best]:
			best = i
	if scores[best] <= 0.0:
		return puddle_color
	var rgb := sums[best] / scores[best]
	var result := Color(rgb.x, rgb.y, rgb.z)
	_palette_cache[key] = result
	return result


class Burst extends Node2D:
	var body: Sprite2D
	var origin: Vector2
	var pigment: Color
	var size_px: Vector2
	var windup: float
	var expansion: float
	var hold: float
	var fade: float
	var elapsed := 0.0
	var last_hit := 0.0
	var initial_transform: Transform2D
	var targets := PackedVector2Array()
	var durations := PackedFloat32Array()
	var heights := PackedFloat32Array()
	var radii := PackedFloat32Array()

	func configure(sprite: Sprite2D, center: Vector2, color: Color, size_arg: Vector2,
			count: int, anticipation: float, inflate: float, linger: float, fade_out: float) -> void:
		body = sprite
		initial_transform = sprite.transform
		origin = center
		pigment = color
		size_px = size_arg.max(Vector2(4, 3))
		windup = maxf(anticipation, 0.01)
		expansion = inflate
		hold = linger
		fade = maxf(fade_out, 0.01)
		var phase := randf() * TAU
		for i in range(count):
			var angle := phase + TAU * (i + randf_range(-0.26, 0.26)) / count
			var ring := randf_range(0.18, 0.42)
			targets.append(Vector2.from_angle(angle) * size_px * ring)
			var flight := randf_range(0.19, 0.41)
			durations.append(flight)
			heights.append(randf_range(0.25, 0.68) * size_px.x)
			radii.append(randf_range(0.044, 0.087) * size_px.x)
			last_hit = maxf(last_hit, flight)

	func _process(delta: float) -> void:
		elapsed += delta
		var t := elapsed - windup
		if t < 0.0:
			var s := lerpf(1.0, expansion, pow(elapsed / windup, 1.7))
			body.transform = Transform2D(0.0, origin) * Transform2D(0.0,
				Vector2.ONE * s, 0.0, Vector2.ZERO) * Transform2D(0.0, -origin) * initial_transform
			return
		if is_instance_valid(body):
			body.hide()
			body.queue_free()
			body = null
		var fade_age := t - last_hit - hold
		if fade_age >= fade:
			queue_free()
			return
		modulate.a = 1.0 - smoothstep(0.0, fade, fade_age)
		if t <= last_hit + 0.15 or t - delta <= last_hit + 0.15:
			queue_redraw()

	func _oval(at: Vector2, axes: Vector2, angle: float, c: Color) -> void:
		draw_set_transform(at, angle, axes)
		draw_circle(Vector2.ZERO, 1.0, c, true, -1.0, true)

	func _draw() -> void:
		var t := elapsed - windup
		if t < 0.0:
			return
		var mass := 0.0
		for i in range(targets.size()):
			mass += smoothstep(0.0, 0.12, t - durations[i])
		if mass > 0.0:
			var fill := sqrt(mass / targets.size())
			var core := size_px * 0.42 * fill
			# All rims first, then all fills: overlapping wet marks merge visually.
			for pass_id in range(2):
				var c := pigment.darkened(0.26) if pass_id == 0 else pigment
				var k := 1.0 if pass_id == 0 else 0.91
				_oval(Vector2.ZERO, core * k, 0.0, c)
				for i in range(targets.size()):
					if t >= durations[i]:
						var spread := lerpf(0.75, 1.8, smoothstep(0.0, 0.12, t - durations[i]))
						_oval(targets[i], Vector2(1, 0.48) * radii[i] * spread * k, 0.0, c)
			_oval(-core * Vector2(0.22, 0.37), core * Vector2(0.26, 0.08), -0.06, pigment.lightened(0.28))
		for i in range(targets.size()):
			var p := t / durations[i]
			if p >= 1.0:
				continue
			var pos := origin.lerp(targets[i], p) + Vector2.UP * (4.0 * heights[i] * p * (1.0 - p))
			var vel := targets[i] - origin + Vector2.UP * (4.0 * heights[i] * (1.0 - 2.0 * p))
			var axes := Vector2(1.30, 0.85) * radii[i]
			_oval(pos, axes, vel.angle(), pigment)
			_oval(pos + Vector2(-0.2, -0.28) * radii[i], axes * 0.25, vel.angle(), pigment.lightened(0.43))
