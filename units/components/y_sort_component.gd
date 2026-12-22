extends Node
class_name YSortComponent

@export var target_node: Node2D
@export var sort_origin: Node2D
@export var use_parent_if_target_missing: bool = true

@export var z_offset: int = 0
@export var z_multiplier: float = 1.0

@export var y_threshold: float = 2.0

var _node: Node2D
var _origin: Node2D
var _last_y: float = -100000.0

func _ready() -> void:
	_node = target_node
	if _node == null and use_parent_if_target_missing:
		_node = get_parent() as Node2D
	_origin = sort_origin if sort_origin != null else _node

	if _node == null:
		set_process(false)
		return

	_apply(_origin.global_position.y)

func _process(_delta: float) -> void:
	if _node == null:
		return
	var y: float = _origin.global_position.y

	if absf(y - _last_y) < y_threshold:
		return
	_apply(y)

func _apply(y: float) -> void:
	_last_y = y
	_node.z_index = clampi(int(y * z_multiplier) + z_offset, -3000, 3000)
