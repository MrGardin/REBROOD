extends Node
class_name MutationSlotsController
## Owns mutation inventory/game slots, unlock UI, drag/drop, persistence and slot layout.

const B = preload("res://game/scripts/Balance.gd")
signal copy_requested(index: int)
signal slots_changed
signal upgrade_requested
signal hover_target_created(control: Control)
signal ui_control_created(control: Control)

const LOCKED_SLOT_OVERLAY_SCRIPT: Script = preload("res://shop/LockedSlotOverlay.gd")
const ORBIT_SLOT_TEXTURE: Texture2D = preload("res://art/shop/05-orbit-tile.svg")
const ORB_SLOT_TEXTURE := preload("res://art/shop/socket-offer.svg")
const SLOT_COUNT := 8
const INVENTORY_SLOT_COUNT := 6
const INITIAL_UNLOCKED_GAME_SLOTS := 3
const DROP_HIGHLIGHT_PULSE_SPEED := 5.0
const SLOT_UNLOCK_TIME := 0.42
const UPGRADE_FLIGHT_TIME := 0.42
const GAME_SLOT_ICON_SCALE := 0.80
const SOCKET_DIAMETER_SCALE := 0.88

class CircleDropHighlight extends Control:
	var tint := Color("ff8278")

	func set_tint(value: Color) -> void:
		if tint == value:
			return
		tint = value
		queue_redraw()

	func _draw() -> void:
		if size.x <= 0.0 or size.y <= 0.0:
			return
		var short_side := minf(size.x, size.y)
		draw_texture_rect(preload("res://family/pearl.svg"),Rect2((size-Vector2.ONE*short_side)*.5,Vector2.ONE*short_side),false,Color(tint,.72))

@export var orbit_radii := Vector2(202.0, 202.0)
@export var slot_size := Vector2(90.0, 90.0)
@export var inventory_origin := Vector2(36.0, 153.0) # Панель сдвинута влево на 25 px: держим содержимое по центру ячеек.
@export var inventory_slot_size := Vector2(48.0, 48.0)
@export var inventory_step := 80.0
@export var upgrade_position := Vector2(735.0, 510.0)
@export var upgrade_group_size := Vector2(555.0, 116.0)
@export var upgrade_counter_position := Vector2(8.0, 15.0)
@export var upgrade_counter_size := Vector2(190.0, 82.0)
@export var upgrade_button_position := Vector2(260.0, 12.0)
@export var upgrade_button_size := Vector2(250.0, 68.0)
@export var upgrade_price_size := Vector2(72.0, 30.0)
@export var upgrade_price_y := 65.0


var _moving_face := -1
var _face_marker: Panel
var _sockets: MutationSockets

var _orbit_layer: CanvasLayer
var _foreground_layer: CanvasLayer
var _purchase_animating := false
var _font: Font
var _upgrade_texture: Texture2D
var _shop_button_texture: Texture2D
var _interaction_guard: Callable
var _slots: Array[TextureRect] = []
var _slot_items: Array[TextureRect] = []
var _slot_locks: Array[Control] = []
var _inventory_slots: Array[Control] = []
var _inventory_items: Array[TextureRect] = []
var _game_highlights: Array[Control] = []
var _inventory_highlights: Array[Control] = []
var _upgrade_group: Control
var _upgrade_button: TextureButton
var _upgrade_counter: Label
var _upgrade_button_label: Label
var _upgrade_price_plaque: TextureRect
var _unlocked_count := INITIAL_UNLOCKED_GAME_SLOTS
var _upgrade_animating := false
var _drop_animating := false
var _drag_active := false
var _drag_source_slot := -1
var _drag_source_inventory := false
var _drag_source_item: TextureRect
var _drag_icon: TextureRect
var _drag_lift: Tween
var _active_highlight: Control
var _time := 0.0
var _layout_scale := 1.0

var is_busy: bool:
	get:
		return _upgrade_animating or _drop_animating or _drag_active or _purchase_animating

func setup(
	orbit_layer: CanvasLayer,
	foreground_layer: CanvasLayer,
	font: Font,
	upgrade_button_texture: Texture2D,
	shop_button_texture: Texture2D,
	interaction_guard: Callable
) -> void:
	add_to_group("mutation_drag")
	_sockets = RunSession.mutation_sockets
	_orbit_layer = orbit_layer
	_foreground_layer = foreground_layer
	_font = font
	_upgrade_texture = upgrade_button_texture
	_shop_button_texture = shop_button_texture
	_interaction_guard = interaction_guard
	_build_slots()
	_build_upgrade_control()
	refresh()

func refresh() -> void:
	if _orbit_layer == null or is_busy:
		return
	for icon in _slot_items + _inventory_items:
		if is_instance_valid(icon):
			icon.queue_free()
	_slot_items.fill(null)
	_inventory_items.fill(null)
	_restore_state()
	_refill()
	_refresh_visuals()

func set_unlocked_count(count: int) -> void:
	if _orbit_layer == null or is_busy:
		return
	var minimum := INITIAL_UNLOCKED_GAME_SLOTS
	for i in range(SLOT_COUNT):
		if has_game_item(i):
			minimum = maxi(minimum, ElementInventory.unlock_order().find(i) + 1)
	_unlocked_count = clampi(count, minimum, SLOT_COUNT)
	_refresh_visuals()
	_persist()
	slots_changed.emit()

func get_equipped_elements() -> Array[ElementData]:
	var result: Array[ElementData] = []
	var catalog := ElementInventory.get_catalog()
	for icon in _slot_items:
		var id := _icon_id(icon)
		if id == &"":
			continue
		for data in catalog:
			if data != null and data.element_id == id:
				result.append(data)
				break
	return result

func free_inventory_count() -> int:
	return _inventory_items.count(null)

func get_first_free_inventory_slot() -> int:
	for i in range(_inventory_items.size()):
		if not is_instance_valid(_inventory_items[i]):
			return i
	return -1

func has_inventory_item(index: int) -> bool:
	return index >= 0 and index < _inventory_items.size() and is_instance_valid(_inventory_items[index])

func has_game_item(index: int) -> bool:
	return index >= 0 and index < _slot_items.size() and is_instance_valid(_slot_items[index])

func is_game_slot_unlocked(index: int) -> bool:
	return index >= 0 and index < SLOT_COUNT and ElementInventory.unlock_order().find(index) < _unlocked_count

func create_item_icon(data: ElementData) -> TextureRect:
	var icon := TextureRect.new()
	icon.name = "InventoryItem_%s" % String(data.element_id)
	icon.set_meta("element_id", String(data.element_id))
	icon.texture = data.icon
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.z_index = 2
	ShopRelief.mount(icon)
	icon.set_meta("idle_phase", randf_range(0.0, TAU))
	ModifierTile.add_faces(icon, _sockets.faces(data.element_id), 1.0)
	return icon

func add_purchased_element(data: ElementData, source_card: Control, faces: Dictionary = {}) -> bool:
	if data == null or is_busy:
		return false
	var index := get_first_free_inventory_slot()
	if index < 0:
		return false
	_purchase_animating = true
	_sockets.attachments[data.element_id] = faces.duplicate(true)
	var icon := create_item_icon(data)
	_inventory_items[index] = icon
	_persist()
	await _animate_purchased_icon(icon, source_card, index)
	_purchase_animating = false
	_refill()
	slots_changed.emit()
	return true

func add_purchased_modifier(record: Dictionary, card: Control) -> bool:
	var index := get_first_free_inventory_slot()
	if index < 0 or is_busy:
		return false
	_purchase_animating = true
	var icon := _make_loose(record)
	_inventory_items[index] = icon
	_persist()
	await _animate_purchased_icon(icon, card, index)
	_purchase_animating = false
	_refill()
	slots_changed.emit()
	return true


func _make_loose(record: Dictionary) -> ModifierTile:
	var icon := ModifierTile.new()
	icon.setup(record)
	icon.set_meta("modifier", record)
	icon.set_meta("idle_phase", randf_range(0.0, TAU))
	return icon


func _refresh_faces(temporary: bool) -> void:
	var board: Array[StringName] = []
	for icon in _slot_items:
		board.append(&"" if temporary and icon == _drag_source_item else _icon_id(icon))
	_sockets.set_board(board, temporary)

func layout(scale_factor: float, podium_position: Vector2, podium_size: Vector2) -> void:
	_layout_scale = scale_factor
	_layout_inventory(scale_factor)
	_layout_upgrade(scale_factor)
	_layout_orbit(scale_factor, podium_position, podium_size)

func _process(delta: float) -> void:
	_time += delta
	if _drag_active and is_instance_valid(_drag_icon):
		_drag_icon.position = _mouse_canvas_position() - _drag_icon.pivot_offset
	_update_highlight()
	for slot in _slots+_inventory_slots:
		var u := (1.0+sin(1.4*_time+slot.get_index()*0.62))*0.5
		slot.self_modulate = Color(1+u*0.09,1+u*0.06,1+u*0.03)
	for items in [_inventory_items, _slot_items]:
		for item in items:
			if not is_instance_valid(item) or item == _drag_icon or item == _drag_source_item:
				continue
			if item.get_parent() == _orbit_layer:
				continue
			item.pivot_offset = item.size * 0.5
			var phase := _time * 1.65 + float(item.get_meta("idle_phase", 0.0))
			item.rotation = sin(phase * 0.72) * 0.018
			item.position = Vector2(0.0, sin(phase) * 1.5)

func cancel_drag() -> void:
	if _drag_active:
		_finish_drag(true)

func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mouse := event as InputEventMouseButton
		if mouse.button_index==MOUSE_BUTTON_RIGHT and mouse.pressed and not is_busy and not _blocked_by_shop() and not LocaleManager._menu.visible:
			var over:=inspect_at(mouse.position)
			if over.has("face"):
				get_viewport().set_input_as_handled()
				var host:TextureRect=(_inventory_items if over.inventory else _slot_items)[over.index]
				var ring:=_sockets.faces(over.id)
				_sockets.reserve.push_front(ring[over.face])
				ring.erase(over.face)
				ModifierTile.add_faces(host,ring,1. if over.inventory else 1./GAME_SLOT_ICON_SCALE)
				_refill()
				_persist()
				slots_changed.emit()
				Foley.cue("return")
				return
		if mouse.button_index == MOUSE_BUTTON_LEFT and mouse.pressed and not LocaleManager._menu.visible and not is_busy and not _blocked_by_shop():
			var hit := inspect_at(mouse.position)
			if hit.has("tile") and hit.has("face"):
				get_viewport().set_input_as_handled()
				_moving_face = hit.face
				_drag_source_slot = hit.index
				_drag_source_inventory = hit.inventory
				_drag_source_item = hit.tile
				_drag_icon = _make_loose(hit.tile._record)
				_orbit_layer.add_child(_drag_icon)
				_drag_icon.size = hit.tile.size * hit.tile.get_global_transform().get_scale().abs()
				_drag_icon.pivot_offset = _drag_icon.size*0.5
				_drag_icon.position = mouse.position - _drag_icon.pivot_offset
				_drag_icon.z_index = 20
				_drag_source_item.modulate.a = 0.25
				Foley.cue("lift")
				_drag_active = true
		if mouse.button_index == MOUSE_BUTTON_LEFT and not mouse.pressed and _drag_active:
			get_viewport().set_input_as_handled()
			_finish_drag(false, mouse.position)

func _build_slots() -> void:
	_slots.resize(SLOT_COUNT)
	_slot_items.resize(SLOT_COUNT)
	_slot_locks.resize(SLOT_COUNT)
	_game_highlights.resize(SLOT_COUNT)
	for i in range(SLOT_COUNT):
		var slot := TextureRect.new()
		slot.name = "OrbitSlot_%02d" % (i + 1)
		slot.texture = ORBIT_SLOT_TEXTURE
		slot.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		slot.stretch_mode = TextureRect.STRETCH_SCALE
		slot.mouse_filter = Control.MOUSE_FILTER_STOP
		slot.gui_input.connect(_on_slot_input.bind(i, false))
		slot.set_meta("hover_mutation_slot", i)
		_orbit_layer.add_child(slot)
		ui_control_created.emit(slot)
		_slots[i] = slot
		var lock := LOCKED_SLOT_OVERLAY_SCRIPT.new() as Control
		lock.name = "LockedHatch"
		slot.add_child(lock)
		_slot_locks[i] = lock
		_game_highlights[i] = _make_circle_highlight(slot)
		_track_hover(slot)
	_inventory_slots.resize(INVENTORY_SLOT_COUNT)
	_inventory_items.resize(INVENTORY_SLOT_COUNT)
	_inventory_highlights.resize(INVENTORY_SLOT_COUNT)
	for i in range(INVENTORY_SLOT_COUNT):
		var slot := TextureRect.new()
		slot.texture = ORBIT_SLOT_TEXTURE
		slot.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		slot.name = "InventorySlot_%02d" % (i + 1)
		slot.mouse_filter = Control.MOUSE_FILTER_STOP
		slot.gui_input.connect(_on_slot_input.bind(i, true))
		slot.set_meta("hover_mutation_slot", i)
		_orbit_layer.add_child(slot)
		ui_control_created.emit(slot)
		_inventory_slots[i] = slot
		_inventory_highlights[i] = _make_highlight(slot)
		_track_hover(slot)
	_face_marker = Panel.new()
	_face_marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_face_marker.z_index = 12
	_face_marker.hide()
	_orbit_layer.add_child(_face_marker)

func _build_upgrade_control() -> void:
	_upgrade_group = Control.new()
	ui_control_created.emit(_upgrade_group)
	_upgrade_group.name = "MutationSlotsUpgrade"
	_upgrade_group.size = upgrade_group_size
	_foreground_layer.add_child(_upgrade_group)
	_upgrade_counter = Label.new()
	_upgrade_counter.name = "MutationSlotCounter"
	_upgrade_counter.text = LocaleManager.text("SHOP_SLOT_COUNTER") % [0,3]
	_upgrade_counter.position = upgrade_counter_position
	_upgrade_counter.size = upgrade_counter_size
	_upgrade_counter.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_upgrade_counter.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_upgrade_counter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_upgrade_counter.add_theme_font_override("font", _font)
	_upgrade_counter.add_theme_font_size_override("font_size", 18)
	_upgrade_counter.add_theme_color_override("font_color", Color.WHITE)
	_upgrade_counter.add_theme_color_override("font_outline_color", Color.BLACK)
	_upgrade_counter.add_theme_constant_override("outline_size", 10)
	_upgrade_group.add_child(_upgrade_counter)
	_upgrade_button = TextureButton.new()
	_upgrade_button.name = "UpgradeMutationSlotsButton"
	_upgrade_button.texture_normal = _upgrade_texture
	_upgrade_button.texture_pressed = _upgrade_texture
	_upgrade_button.texture_hover = _upgrade_texture
	_upgrade_button.texture_disabled = _upgrade_texture
	_upgrade_button.ignore_texture_size = true
	_upgrade_button.stretch_mode = TextureButton.STRETCH_SCALE
	_upgrade_button.focus_mode = Control.FOCUS_NONE
	_upgrade_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_upgrade_button.position = upgrade_button_position
	_upgrade_button.size = upgrade_button_size
	_upgrade_button.pressed.connect(_on_upgrade_pressed)
	_upgrade_group.add_child(_upgrade_button)
	_track_hover(_upgrade_button)
	_upgrade_button_label = Label.new()
	_upgrade_button_label.name = "UpgradeText"
	_upgrade_button_label.text = LocaleManager.text("SHOP_UPGRADE")
	_upgrade_button_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_upgrade_button_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_upgrade_button_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_upgrade_button_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_upgrade_button_label.add_theme_font_override("font", _font)
	_upgrade_button_label.add_theme_font_size_override("font_size", 24)
	_upgrade_button_label.add_theme_color_override("font_color", Color.WHITE)
	_upgrade_button_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_upgrade_button_label.add_theme_constant_override("outline_size", 12)
	_upgrade_button.add_child(_upgrade_button_label)
	_upgrade_price_plaque = TextureRect.new()
	_upgrade_price_plaque.name = "UpgradePricePlaque"
	_upgrade_price_plaque.texture = _shop_button_texture
	_upgrade_price_plaque.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_upgrade_price_plaque.stretch_mode = TextureRect.STRETCH_SCALE
	_upgrade_price_plaque.position = Vector2((upgrade_button_size.x-upgrade_price_size.x)*0.5, upgrade_price_y-upgrade_button_position.y)
	_upgrade_price_plaque.size = upgrade_price_size
	_upgrade_price_plaque.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_upgrade_button.add_child(_upgrade_price_plaque)
	_upgrade_price_plaque.add_child(preload("res://shop/CoinTag.gd").new())

func _restore_state() -> void:
	_unlocked_count = ElementInventory.get_unlocked_game_slot_count()
	var inventory_ids := ElementInventory.get_inventory_slot_ids()
	var game_ids := ElementInventory.get_game_slot_ids()
	var catalog := ElementInventory.get_catalog()
	var seen := {}
	var loose := _sockets.loose.duplicate(true)
	for i in range(mini(INVENTORY_SLOT_COUNT, inventory_ids.size())):
		var data := _find_data(catalog, inventory_ids[i])
		if data != null and not seen.has(data.element_id):
			var icon := create_item_icon(data)
			_inventory_items[i] = icon
			seen[data.element_id] = true
			_attach(icon, i, true)
		elif loose.has(i):
			_attach(_make_loose(loose[i]), i, true)
	for i in range(mini(SLOT_COUNT, game_ids.size())):
		var data := _find_data(catalog, game_ids[i])
		if data != null and is_game_slot_unlocked(i) and not seen.has(data.element_id):
			var icon := create_item_icon(data)
			_slot_items[i] = icon
			seen[data.element_id] = true
			_attach(icon, i, false)
	_persist()

func _find_data(catalog: Array[ElementData], id: StringName) -> ElementData:
	for data in catalog:
		if data != null and data.element_id == id:
			return data
	return null

func _persist() -> void:
	var inventory: Array[StringName] = []
	for icon in _inventory_items:
		inventory.append(_icon_id(icon))
	var game: Array[StringName] = []
	for icon in _slot_items:
		game.append(_icon_id(icon))
	ElementInventory.set_mutation_slot_state(inventory, game, _unlocked_count)
	_sockets.loose.clear()
	for i in _inventory_items.size():
		if _inventory_items[i] is ModifierTile:
			_sockets.loose[i] = _inventory_items[i].get_meta("modifier")
	_refresh_faces(false)

func _icon_id(icon: TextureRect) -> StringName:
	if not is_instance_valid(icon):
		return &""
	return StringName(String(icon.get_meta("element_id", "")))

func _refresh_visuals() -> void:
	for i in _inventory_slots.size():
		var slot := _inventory_slots[i] as TextureRect
		var shape := ORB_SLOT_TEXTURE if _inventory_items[i] is ModifierTile else ORBIT_SLOT_TEXTURE
		slot.texture = shape
	for i in range(SLOT_COUNT):
		var unlocked := is_game_slot_unlocked(i)
		_slot_locks[i].visible = not unlocked
		_slots[i].mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if unlocked else Control.CURSOR_ARROW
	if is_instance_valid(_upgrade_button):
		_upgrade_price_plaque.visible = _unlocked_count < SLOT_COUNT
		_upgrade_price_plaque.get_child(0).amount=B.unlock(_unlocked_count)
		_upgrade_button.disabled = _upgrade_animating or _unlocked_count >= SLOT_COUNT or RunSession.coins<B.unlock(_unlocked_count)
		_upgrade_button.mouse_default_cursor_shape = Control.CURSOR_ARROW if _upgrade_button.disabled else Control.CURSOR_POINTING_HAND
	_retranslate_interface()

func _on_upgrade_pressed() -> void:
	if is_busy or _blocked_by_shop() or _unlocked_count >= SLOT_COUNT:
		return
	if not RunSession.spend(B.unlock(_unlocked_count)): return
	Foley.cue("unlock")
	_upgrade_animating = true
	upgrade_requested.emit()
	_refresh_visuals()
	var next_slot: int = ElementInventory.unlock_order()[_unlocked_count]
	var hatch := _slot_locks[next_slot]
	hatch.visible = true
	hatch.modulate.a = 1.0
	_slots[next_slot].scale = Vector2(0.82, 0.82)
	_unlocked_count += 1
	_refresh_visuals()
	hatch.visible = true
	hatch.modulate.a = 1.0
	_persist()
	var tween := create_tween().set_parallel(true)
	tween.tween_property(hatch, "modulate:a", 0.0, SLOT_UNLOCK_TIME).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(_slots[next_slot], "scale", Vector2(1.12,1.12), SLOT_UNLOCK_TIME*0.62).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.chain().tween_property(_slots[next_slot], "scale", Vector2.ONE, SLOT_UNLOCK_TIME*0.38).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN_OUT)
	await tween.finished
	hatch.visible = false
	hatch.modulate.a = 1.0
	_upgrade_animating = false
	_refresh_visuals()
	slots_changed.emit()

func _layout_inventory(scale_factor: float) -> void:
	for i in range(_inventory_slots.size()):
		_inventory_slots[i].position = ((inventory_origin + Vector2(0.0, inventory_step*i))*scale_factor).round()
		_inventory_slots[i].size = (inventory_slot_size*scale_factor).round()
		_inventory_slots[i].pivot_offset = _inventory_slots[i].size*0.5
		_inventory_slots[i].set_meta("hover_base_scale", Vector2.ONE)

func _layout_upgrade(scale_factor: float) -> void:
	_upgrade_group.position = (upgrade_position*scale_factor).round()
	_upgrade_group.size = upgrade_group_size
	_upgrade_group.scale = Vector2.ONE*scale_factor
	_upgrade_group.pivot_offset = Vector2.ZERO
	_upgrade_button.set_meta("hover_base_scale", Vector2.ONE)
	BroodUI.style(_upgrade_counter,19)
	BroodUI.style(_upgrade_button_label,24)
	_upgrade_button_label.position.y = -5

func _layout_orbit(scale_factor: float, podium_position: Vector2, podium_size: Vector2) -> void:
	if _slots.is_empty(): return
	var position := (podium_position*scale_factor).round()
	var size := (podium_size*scale_factor).round()
	var center := position+size*0.5
	var radii := orbit_radii*scale_factor
	var dimensions := (slot_size*0.986*scale_factor).round()
	for i in range(SLOT_COUNT):
		var slot_center: Vector2 = center+radii * Vector2.UP.rotated(i*TAU/SLOT_COUNT)
		_slots[i].size = dimensions
		_slots[i].position = (slot_center-dimensions*0.5).round()
		_slots[i].pivot_offset = dimensions*0.5
		_slots[i].set_meta("hover_base_scale",Vector2.ONE)

func _on_slot_input(event: InputEvent, index: int, inventory: bool) -> void:
	if not event is InputEventMouseButton: return
	var mouse := event as InputEventMouseButton
	if not mouse.pressed or is_busy or _blocked_by_shop(): return
	if inventory and mouse.button_index == MOUSE_BUTTON_RIGHT and _inventory_items[index] is ModifierTile:
		var loose := _inventory_items[index]
		if not _sockets.reserve.is_empty():
			Foley.cue("deal")
			_sockets.reserve.append(loose.get_meta("modifier"))
			loose.hide()
			loose.queue_free()
			_inventory_items[index] = null
			_attach(_make_loose(_sockets.reserve.pop_front()),index,true)
			_persist()
			slots_changed.emit()
		return
	if mouse.button_index != MOUSE_BUTTON_LEFT: return
	if _blocked_by_shop() or is_busy: return
	var items := _inventory_items if inventory else _slot_items
	if index < 0 or index >= items.size() or not is_instance_valid(items[index]): return
	var hit_slot := _inventory_slots[index] if inventory else _slots[index]
	if mouse.position.distance_to(hit_slot.size*.5)>hit_slot.size.x*.5: return
	if not inventory and not is_game_slot_unlocked(index): return
	get_viewport().set_input_as_handled()
	if inventory and items[index] is ModifierTile and items[index].get_meta("modifier").kind in Genes.QUEST:
		copy_requested.emit(index)
		return
	_start_drag(index, inventory)

func _start_drag(index: int, inventory: bool) -> void:
	var items := _inventory_items if inventory else _slot_items
	_drag_source_item = items[index]
	_drag_source_slot = index
	_drag_source_inventory = inventory
	Foley.cue("lift")
	_drag_active = true
	var grab := _drag_source_item.size * 0.5
	var basis := _drag_source_item.get_global_transform()
	if _drag_source_item is ModifierTile:
		_drag_icon = _make_loose(_drag_source_item.get_meta("modifier"))
	else:
		_drag_icon = TextureRect.new()
		_drag_icon.texture = ORBIT_SLOT_TEXTURE
		var mutation := create_item_icon(ElementInventory.find_element(_icon_id(_drag_source_item)))
		mutation.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		mutation.offset_left = 7.0
		mutation.offset_right = -7.0
		mutation.offset_top = 7.0
		mutation.offset_bottom = -7.0
		_drag_icon.add_child(mutation)
		ModifierTile.clear_faces(mutation)
		ModifierTile.add_faces(_drag_icon, _sockets.faces(_icon_id(_drag_source_item)))
	_drag_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_drag_icon.stretch_mode = _drag_source_item.stretch_mode
	_drag_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_drag_icon.size = _drag_source_item.size
	_drag_icon.pivot_offset = grab
	_drag_icon.scale = basis.get_scale()
	if not inventory:
		_drag_icon.scale /= GAME_SLOT_ICON_SCALE
	_drag_icon.rotation = basis.get_rotation()
	_drag_icon.z_index = 20
	_orbit_layer.add_child(_drag_icon)
	ShopRelief.mount(_drag_icon)
	_drag_icon.position = _mouse_canvas_position()-grab
	_drag_source_item.modulate.a = 0.26
	_refresh_faces(true)
	_drag_lift = create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_drag_lift.tween_property(_drag_icon,"scale",_drag_icon.scale*1.07,0.12)
	_drag_lift.tween_property(_drag_icon,"rotation",0.0,0.12)

func _move_or_swap(src: int, from_bag: bool, dst: int, to_bag: bool) -> void:
	if src == dst and from_bag == to_bag: return
	if _blocked_target({"inventory": from_bag, "index": src}): return
	if _blocked_target({"inventory": to_bag, "index": dst}): return
	var source: Array = _inventory_items if from_bag else _slot_items
	var dest: Array = _inventory_items if to_bag else _slot_items
	var item: TextureRect = source[src]
	var other: TextureRect = dest[dst]
	if not is_instance_valid(item): return
	source[src] = null
	dest[dst] = null
	if is_instance_valid(other): _attach(other, src, from_bag)
	_attach(item, dst, to_bag)

func _finish_drag(cancelled: bool, point: Vector2 = Vector2.ZERO) -> void:
	if not _drag_active: return
	_drag_active = false
	_drop_animating = true
	if is_instance_valid(_drag_lift): _drag_lift.kill()
	_hide_highlights()
	var target := {} if cancelled else _drop_target(point)
	if _moving_face >= 0:
		if target.has("face") and not _blocked_target(target) and target.face != _moving_face:
			var owner_icon := _inventory_items[_drag_source_slot] if _drag_source_inventory else _slot_items[_drag_source_slot]
			await _glide(owner_icon,target.face)
			var ring := _sockets.faces(_icon_id(owner_icon))
			var old: Dictionary = ring[_moving_face]
			if ring.has(target.face): ring[_moving_face] = ring[target.face]
			else: ring.erase(_moving_face)
			ring[target.face] = old
			slots_changed.emit()
			ModifierTile.add_faces(owner_icon,ring,1.0 if _drag_source_inventory else 1.0/GAME_SLOT_ICON_SCALE,target.face)
			_persist()
		else:
			_drag_source_item.modulate.a = 1.0
			Foley.cue("return")
		_moving_face = -1
		_clear_drag()
		return
	if target.is_empty() or _blocked_target(target):
		target={"inventory":_drag_source_inventory,"index":_drag_source_slot}
	var inventory := bool(target.inventory)
	var index := int(target.index)
	var slot: Control = _inventory_slots[index] if inventory else _slots[index]
	if target.has("face"):
		var host := _inventory_items[index] if inventory else _slot_items[index]
		var id := _icon_id(host)
		var faces := _sockets.faces(id)
		faces[int(target.face)] = _drag_source_item.get_meta("modifier")
		_sockets.attachments[id] = faces
		_inventory_items[_drag_source_slot] = null
		_persist()
		_drag_source_item.hide()
		await _glide(host,target.face)
		ModifierTile.add_faces(host, faces, 1.0 if inventory else 1.0 / GAME_SLOT_ICON_SCALE, target.face)
		_drag_source_item.queue_free()
		_clear_drag()
		return
	_move_or_swap(_drag_source_slot, _drag_source_inventory, index, inventory)
	_drag_source_item.modulate.a = 1.0
	_drag_source_item.hide()
	_persist()
	var start := _drag_icon.get_global_transform()*(_drag_icon.size*0.5)
	var start_size := _drag_icon.size*_drag_icon.scale
	var angle := _drag_icon.rotation
	_drag_icon.pivot_offset = _drag_icon.size*0.5
	var tween := create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_update_drop_flight(0.0,slot,start,start_size,angle)
	tween.tween_method(_update_drop_flight.bind(slot,start,start_size,angle),0.0,1.0,0.16)
	await tween.finished
	Foley.cue("return" if index==_drag_source_slot and inventory==_drag_source_inventory else "drop")
	_drag_source_item.show()
	_clear_drag()


func _glide(host: Control, face: int) -> void:
	var start := _drag_icon.position+_drag_icon.pivot_offset
	var initial := _drag_icon.scale
	var target := _face_center(host,face)
	var height := clampf(start.distance_to(target)*0.24,6,28)*_layout_scale
	var flight := create_tween()
	flight.tween_method(func(t: float):
		var end := _face_center(host,face)
		var p := start.lerp(end,t)+Vector2.UP*(4*t*(1-t)*height)
		_drag_icon.position=p-_drag_icon.pivot_offset
		var diameter: float = host.size.x*host.get_parent().get_global_transform().get_scale().x*0.38
		_drag_icon.scale=initial.lerp(Vector2.ONE*diameter/_drag_icon.size.x,t)*(1+0.09*sin(PI*t))
		_drag_icon.rotation=0.12*sin(PI*t)
	,0.0,1.0,0.22).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await flight.finished

func can_stock() -> bool:
	return free_inventory_count()>0

func can_buy_mutation() -> bool:
	# A full bag of orbs must never prevent obtaining the first host.
	return can_stock() or _inventory_items.any(func(item): return item is ModifierTile)

func make_room_for_mutation() -> void:
	if can_stock(): return
	for i in range(_inventory_items.size()-1,-1,-1):
		var item := _inventory_items[i]
		if item is ModifierTile:
			_sockets.reserve.push_front(item.get_meta("modifier"))
			item.hide()
			item.queue_free()
			_inventory_items[i] = null
			return

func receive_prizes(records: Array[Dictionary]) -> void:
	_sockets.reserve.append_array(records)
	if not is_busy: _refill()
	slots_changed.emit()

func _refill() -> void:
	if _sockets.reserve.is_empty(): return
	while not _sockets.reserve.is_empty() and can_stock():
		var tile := _make_loose(_sockets.reserve.pop_front())
		_attach(tile,get_first_free_inventory_slot(),true)
		tile.bloom = 0
		tile.create_tween().tween_property(tile,"bloom",1.0,.46)
	_persist()

func _clear_drag() -> void:
	_refill()
	if is_instance_valid(_drag_icon):
		_drag_icon.queue_free()
	_drag_icon = null
	_drag_source_item = null
	_drag_source_slot = -1
	_drop_animating = false
	_refresh_visuals()
	slots_changed.emit()


func _update_drop_flight(t: float, slot: Control, start: Vector2, start_size: Vector2, angle: float) -> void:
	if not is_instance_valid(_drag_icon): return
	var xf := slot.get_global_transform()
	var half := _drag_icon.size*0.5
	_drag_icon.position = start.lerp(xf*(slot.size*0.5),t)-half
	var target_icon_scale := 0.71 if _drag_icon is ModifierTile else 1.0
	var target_size := slot.size * xf.get_scale() * target_icon_scale
	_drag_icon.scale = start_size.lerp(target_size,t)/_drag_icon.size
	_drag_icon.rotation = lerp_angle(angle,xf.get_rotation(),t)

func _contains(slot: Control, point: Vector2) -> bool:
	var local := slot.get_global_transform().affine_inverse()*point
	return local.distance_to(slot.size*0.5)<=slot.size.x*0.5

func _find_target(point: Vector2) -> Dictionary:
	for i in range(_inventory_slots.size()):
		if _contains(_inventory_slots[i],point):
			return {"inventory":true,"index":i}
	for i in range(_slots.size()):
		if _contains(_slots[i],point):
			return {"inventory":false,"index":i}
	return {}

func _drop_target(point: Vector2) -> Dictionary:
	if not _drag_source_item is ModifierTile:
		return _find_target(point)
	var best := INF
	var result := {}
	for inventory: bool in [true, false]:
		var items := _inventory_items if inventory else _slot_items
		var slots: Array = _inventory_slots if inventory else _slots
		for i in items.size():
			var id := _icon_id(items[i])
			if id == &"":
				continue
			var slot: Control = slots[i]
			var host: TextureRect = items[i]
			var local := host.get_global_transform().affine_inverse()*point
			var distance := local.distance_to(host.size*0.5)*host.scale.x/slot.size.x
			if distance > 0.75*slot.scale.x: continue
			if distance < 0.19*slot.scale.x and _moving_face < 0:
				for j in MutationSockets.COUNT:
					if not _sockets.faces(id).has(j): return {"inventory":inventory,"index":i,"face":j}
			for j in MutationSockets.COUNT:
				var d := point.distance_to(_face_center(host,j))/slot.size.x
				if d < best:
					best = d
					result = {"inventory":inventory,"index":i,"face":j}
	return _find_target(point) if result.is_empty() else result


func _blocked_target(target: Dictionary) -> bool:
	var inventory := bool(target.inventory)
	var items: Array = _inventory_items if inventory else _slot_items
	var index := int(target.index)
	if index < 0 or index >= items.size(): return true
	if not inventory and not is_game_slot_unlocked(index): return true
	if _moving_face >= 0:
		return not target.has("face") or inventory != _drag_source_inventory or index != _drag_source_slot
	if target.has("face"):
		return _sockets.faces(_icon_id(items[index])).has(int(target.face))
	if _drag_source_item is ModifierTile:
		return not inventory or (_icon_id(items[index]) != &"")
	if not _drag_source_inventory and items[index] is ModifierTile:
		return true
	return false

func _make_highlight(slot: Control) -> Panel:
	var panel := Panel.new()
	panel.name = "DropTargetHighlight"
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.visible = false
	panel.z_index = 3
	panel.modulate.a = 0.8
	panel.set_meta("valid_style",_drop_style(Color("70e6a1")))
	panel.set_meta("invalid_style",_drop_style(Color("ff8278")))
	panel.add_theme_stylebox_override("panel",panel.get_meta("invalid_style"))
	panel.set_meta("valid_state",false)
	slot.add_child(panel)
	return panel


func _make_circle_highlight(slot: Control) -> Control:
	var highlight := CircleDropHighlight.new()
	highlight.name = "CircleDropTargetHighlight"
	highlight.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	highlight.mouse_filter = Control.MOUSE_FILTER_IGNORE
	highlight.visible = false
	highlight.z_index = 3
	highlight.modulate.a = 0.8
	highlight.set_meta("valid_state", false)
	slot.add_child(highlight)
	return highlight

func _drop_style(tint: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.set_border_width_all(2)
	style.set_corner_radius_all(128)
	style.anti_aliasing = true
	style.bg_color = Color(tint,0.085)
	style.border_color = tint.lightened(0.16)
	style.shadow_color = BroodUI.CAST
	style.shadow_size = 2
	style.shadow_offset = Vector2(0,2)
	return style

func _update_highlight() -> void:
	if not _drag_active: return
	var target := _drop_target(_mouse_canvas_position())
	if target.is_empty():
		_hide_highlights()
		return
	var i := int(target.index)
	if target.has("face"):
		if _active_highlight != null: _hide_highlights()
		var slot: Control = _inventory_slots[i] if bool(target.inventory) else _slots[i]
		var center := _face_center(_inventory_items[i] if target.inventory else _slot_items[i],target.face)
		_face_marker.size = slot.size * slot.scale * 0.38
		_face_marker.position = center - _face_marker.size * 0.5
		var blocked := _blocked_target(target)
		if not _face_marker.visible or _face_marker.get_meta("blocked", not blocked) != blocked:
			_face_marker.add_theme_stylebox_override("panel", _drop_style(Color("ff8278") if blocked else Color("70e6a1")))
			_face_marker.set_meta("blocked", blocked)
		_face_marker.show()
		return
	_face_marker.hide()
	var list: Array[Control] = _inventory_highlights if bool(target.inventory) else _game_highlights
	if i < 0 or i >= list.size(): return
	var panel: Control = list[i]
	var can_drop := not _blocked_target(target)
	if bool(panel.get_meta("valid_state",false)) != can_drop:
		if panel is Panel:
			panel.add_theme_stylebox_override("panel",panel.get_meta("valid_style") if can_drop else panel.get_meta("invalid_style"))
		else:
			panel.call("set_tint", Color("70e6a1") if can_drop else Color("ff8278"))
		panel.set_meta("valid_state",can_drop)
	if panel != _active_highlight:
		_hide_highlights()
		_active_highlight=panel
		panel.show()
	panel.modulate.a=0.90+0.10*(0.5+0.5*sin(_time*DROP_HIGHLIGHT_PULSE_SPEED))

func _hide_highlights() -> void:
	if is_instance_valid(_face_marker):
		_face_marker.hide()
	if is_instance_valid(_active_highlight): _active_highlight.hide()
	_active_highlight=null

func _attach(icon: TextureRect,index: int,inventory: bool) -> void:
	var targets: Array = _inventory_slots if inventory else _slots
	if not is_instance_valid(icon) or index < 0 or index >= targets.size(): return
	var target: Control=targets[index]
	var old_parent:=icon.get_parent()
	if old_parent!=null: old_parent.remove_child(icon)
	target.add_child(icon)
	icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	icon.position=Vector2.ZERO
	icon.scale=Vector2.ONE
	icon.rotation=0.0
	icon.pivot_offset=target.size*0.5
	icon.scale = Vector2.ONE * (0.71 if icon is ModifierTile else (1.0 if inventory else GAME_SLOT_ICON_SCALE))
	if not icon is ModifierTile:
		ModifierTile.add_faces(icon, _sockets.faces(_icon_id(icon)), 1.0 if inventory else 1.0 / GAME_SLOT_ICON_SCALE)
	icon.set_meta("idle_base_position",Vector2.ZERO)
	icon.modulate.a=1.0
	icon.visible=true
	icon.mouse_filter=Control.MOUSE_FILTER_IGNORE
	icon.z_index=2
	if inventory: _inventory_items[index]=icon
	else: _slot_items[index]=icon
	_refresh_visuals()

func _animate_purchased_icon(icon: TextureRect,source_card: Control,index: int) -> void:
	if index<0 or index>=_inventory_slots.size():
		icon.queue_free()
		return
	var target:=_inventory_slots[index]
	var start:=source_card.get_global_transform()*(source_card.size*0.5)
	var finish:=target.get_global_transform()*(target.size*0.5)
	var control: Vector2=(start+finish)*0.5+Vector2((finish.x-start.x)*0.48,-70.0*_layout_scale)
	_orbit_layer.add_child(icon)
	icon.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	icon.size=target.size
	icon.pivot_offset=icon.size*0.5
	icon.position=start-icon.size*0.5
	icon.scale=Vector2(0.42,0.42)
	icon.modulate.a=0.0
	var tween:=create_tween().set_parallel(true)
	if not icon is ModifierTile:
		tween.tween_property(source_card,"modulate:a",0.0,0.22)
	tween.tween_method(_purchase_flight.bind(icon,start,control,finish),0.0,1.0,UPGRADE_FLIGHT_TIME).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(icon,"scale",Vector2.ONE,UPGRADE_FLIGHT_TIME).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(icon,"modulate:a",1.0,UPGRADE_FLIGHT_TIME*0.72).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	await tween.finished
	Foley.cue("drop")
	if is_instance_valid(icon): _attach(icon,index,true)
	_persist()

func _purchase_flight(progress: float,icon: TextureRect,start: Vector2,control: Vector2,finish: Vector2) -> void:
	if not is_instance_valid(icon): return
	var inv:=1.0-progress
	var point:=inv*inv*start+2.0*inv*progress*control+progress*progress*finish
	icon.position=point-icon.size*0.5

func _on_window_focus_out() -> void:
	cancel_drag()

func _notification(what: int) -> void:
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT: cancel_drag()

func _track_hover(control: Control) -> void:
	hover_target_created.emit(control)

func _blocked_by_shop() -> bool:
	return _interaction_guard.is_valid() and bool(_interaction_guard.call())

func _mouse_canvas_position() -> Vector2:
	return get_viewport().get_mouse_position()

func _face_center(host: Control, i: int) -> Vector2:
	return host.get_global_transform()*(host.size*(Vector2.ONE*0.5+MutationSockets.offset(i)/host.scale.x))

func inspect_at(point: Vector2) -> Dictionary:
	for inventory: bool in [true,false]:
		var items := _inventory_items if inventory else _slot_items
		for i in items.size():
			var host: TextureRect = items[i]
			if not is_instance_valid(host) or not host.is_visible_in_tree(): continue
			var hit := {"index":i,"inventory":inventory,"id":_icon_id(host)}
			for tile in host.get_children():
				if tile is ModifierTile and not tile._record.is_empty() and _over_icon(tile,point):
					hit.tile = tile
					hit.face = tile.get_meta("face")
					return hit
			if _over_icon(host,point):
				if host is ModifierTile: hit.tile = host
				return hit
	return {}

func _over_icon(icon: Control, point: Vector2) -> bool:
	var p := icon.get_global_transform().affine_inverse()*point
	return p.distance_to(icon.size*0.5) <= icon.size.x*0.51

func _retranslate_interface() -> void:
	if is_instance_valid(_upgrade_button_label):
		_upgrade_button_label.text = LocaleManager.text("SHOP_UPGRADE")
		var used := 0
		for icon in _slot_items:
			if is_instance_valid(icon): used+=1
		_upgrade_counter.text = LocaleManager.text("SHOP_SLOT_COUNTER") % [used,_unlocked_count]

func copy_options() -> Array[Dictionary]:
	var choices: Array[Dictionary]=[]
	for index in _inventory_items.size():
		var item := _inventory_items[index]
		if item is ModifierTile:
			var record: Dictionary=item.get_meta("modifier")
			if record.kind=="gain":
				choices.append({"record":record,"slot":index+1,"id":&""})
	for j in _sockets.reserve.size():
		if _sockets.reserve[j].kind=="gain": choices.append({"record":_sockets.reserve[j],"slot":j+1,"id":&"","reserve":true})
	for host in _inventory_items+_slot_items:
		var id := _icon_id(host)
		if id==&"" or not ElementInventory.is_owned(id): continue
		var ring := _sockets.faces(id)
		for face in MutationSockets.COUNT:
			if ring.has(face) and ring[face].kind=="gain":
				choices.append({"record":ring[face],"slot":face+1,"id":id})
	return choices

func copy_orb(index: int, source: Dictionary) -> bool:
	if is_busy or not has_inventory_item(index): return false
	var tile := _inventory_items[index] as ModifierTile
	if not tile or tile._record.kind!="copy": return false
	for entry in copy_options():
		if not is_same(source,entry.record): continue
		if source.parameter not in MutationSockets.PARAMETERS or source.value<=0: return false
		var clone := source.duplicate(true)
		tile._record=clone
		tile.set_meta("modifier",clone)
		tile.bloom=0.
		tile.create_tween().tween_property(tile,"bloom",1.,.55)
		_persist()
		slots_changed.emit()
		Foley.cue("collect")
		return true
	return false

func _remove_at(i:int)->void:
	var tile:=_inventory_items[i]
	tile.hide()
	tile.queue_free()
	_inventory_items[i]=null

func erase_number(record:Dictionary)->bool:
	for i in _inventory_items.size():
		var item:=_inventory_items[i]
		if item is ModifierTile and is_same(item._record,record):
			_remove_at(i)
			return true
	for ring in _sockets.attachments.values():
		for j in ring.keys():
			if is_same(ring[j],record):
				ring.erase(j)
				return true
	for i in _sockets.reserve.size():
		if is_same(_sockets.reserve[i],record):
			_sockets.reserve.remove_at(i)
			return true
	return false

func redeem(index:int,token:Dictionary,choice:Dictionary)->bool:
	if is_busy or not has_inventory_item(index): return false
	var tile:=_inventory_items[index] as ModifierTile
	if not tile or not is_same(tile._record,token) or token.kind not in Genes.QUEST: return false
	var src:Dictionary=choice.get("record",{})
	var stat:int=choice.get("stat",-1)
	var k:String=token.kind
	var gifts:Array[Dictionary]=[]
	if k in ["seed","plush","nectar_q","bubble","copy"]:
		if not copy_options().any(func(x):return is_same(x.record,src)): return false
		if k=="copy": return copy_orb(index,src)
		if k in ["seed","plush"] and src.tier>=3: return false
		if k=="plush":
			var partner:Dictionary=choice.partner
			if is_same(partner,src) or partner.tier!=src.tier or partner.parameter!=src.parameter or not erase_number(partner): return false
			src.growth+=partner.growth
		if k in ["seed","plush","bubble"]:
			if k=="bubble" and (stat<0 or stat>=6 or MutationSockets.PARAMETERS[stat]==src.parameter): return false
			var next:=Genes.number(stat if k=="bubble" else MutationSockets.PARAMETERS.find(src.parameter),src.tier+(0 if k=="bubble" else 1))
			next.growth=roundi(float(src.growth)*next.value/maxi(1,src.value))
			src.merge(next,true)
		if k=="nectar_q": src.growth+=src.value*5
	elif k=="candy": RunSession.family.free+=3
	elif k=="gear" and _unlocked_count<SLOT_COUNT:
		_unlocked_count+=1
		Foley.cue("unlock")
	elif k=="gear" or k=="mother":
		if stat<0 or stat>=6: return false
		for i in (2 if k=="mother" else 1): gifts.append(Genes.number(stat,2 if k=="gear" else 0))
	elif k=="overload":
		var key:StringName=choice.host
		var board:=MutationSockets.new()
		board.equipped.append(key)
		board.attachments[key]=_sockets.faces(key)
		var plan:=board.resolve(false)
		if plan.delta.is_empty(): return false
		RunSession.apply_numbers(plan)
	elif choice.has("mutation"):
		var data:ElementData=choice.mutation
		if k!="wing" or ElementInventory.is_owned(data.element_id): return false
		var ids:=ElementInventory.get_owned_ids()
		ids.append(data.element_id)
		ElementInventory._store_ids(ElementInventory.RUN_META_KEY,ids)
		_sockets.attachments[data.element_id]={}
	elif choice.has("gift"):
		gifts.append(Genes.make(choice.gift))
	else: return false
	_remove_at(index)
	if choice.has("mutation"): _attach(create_item_icon(choice.mutation),index,true)
	for i in gifts.size():
		_sockets.reserve.insert(i,gifts[i])
	_persist()
	refresh()
	slots_changed.emit()
	Foley.cue("collect")
	return true
