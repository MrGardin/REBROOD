extends Sprite2D
## Animated burning overlay that mirrors a Sprite2D/AnimatedSprite2D without
## replacing the original sprite texture, material, or animation.
class_name FireCoat

const TAG: StringName = &"_grublet_fire_coat"
const BURN_SHADER: Shader = preload("res://effects/FireBurn.gdshader")

var _host: Node2D
var _material: ShaderMaterial


func setup(host: Node2D, tint: Color = Color(1.0, 0.31, 0.025, 0.92)) -> void:
	_host = host
	_material = ShaderMaterial.new()
	_material.shader = BURN_SHADER
	if host is Sprite2D and host.texture is AtlasTexture: _material.set_shader_parameter("tiles",Vector2(3,2))
	_material.set_shader_parameter(&"fire_tint", tint)
	material = _material
	process_priority = 100
	z_index = 1
	host.add_child(self)
	host.set_meta(TAG, weakref(self))
	_sync()


func _process(_delta: float) -> void:
	if not is_instance_valid(_host):
		queue_free()
		return
	_sync()


func _sync() -> void:
	if is_instance_valid(_host) and _host.has_method("paint_skin"): queue_redraw()
	if not is_instance_valid(_host):
		return
	if _host is Sprite2D:
		var source := _host as Sprite2D
		texture = source.texture
		region_enabled = source.region_enabled
		region_rect = source.region_rect
		region_filter_clip_enabled = source.region_filter_clip_enabled
		hframes = source.hframes
		vframes = source.vframes
		frame = source.frame
		centered = source.centered
		offset = source.offset
		flip_h = source.flip_h
		flip_v = source.flip_v
	elif _host is AnimatedSprite2D:
		var source := _host as AnimatedSprite2D
		var frames := source.sprite_frames
		if (
			frames != null
			and frames.has_animation(source.animation)
			and source.frame < frames.get_frame_count(source.animation)
		):
			texture = frames.get_frame_texture(source.animation, source.frame)
		else:
			texture = null
		centered = source.centered
		offset = source.offset
		flip_h = source.flip_h
		flip_v = source.flip_v

	self_modulate = _host.self_modulate


func stop() -> void:
	if is_instance_valid(_host) and _host.has_meta(TAG):
		var ref := _host.get_meta(TAG) as WeakRef
		if ref != null and ref.get_ref() == self:
			_host.remove_meta(TAG)
	queue_free()

func _draw() -> void:
	if is_instance_valid(_host) and _host.has_method("paint_skin"):
		_host.paint_skin(self)
