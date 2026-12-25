extends RefCounted
class_name ElementInventory

const RUN_META_KEY := &"owned_element_ids"
const INVENTORY_SLOTS_META_KEY := &"mutation_inventory_slot_ids"
const GAME_SLOTS_META_KEY := &"mutation_game_slot_ids"
const UNLOCKED_SLOTS_META_KEY := &"mutation_unlocked_game_slots"
const INVENTORY_SLOT_COUNT := 6
const GAME_SLOT_COUNT := 8
const INITIAL_UNLOCKED_GAME_SLOTS := 3
const ORDER_KEY := &"mutation_order"

static func unlock_order() -> Array:
	if not RunSession.has_meta(ORDER_KEY):
		_shuffle_slots()
	return RunSession.get_meta(ORDER_KEY)

static func _shuffle_slots() -> void:
	var order := range(GAME_SLOT_COUNT)
	order.shuffle()
	var previous: Array = RunSession.get_meta(ORDER_KEY, [])
	if previous.size() == GAME_SLOT_COUNT:
		var old := previous.slice(0, INITIAL_UNLOCKED_GAME_SLOTS)
		if order.slice(0, INITIAL_UNLOCKED_GAME_SLOTS).all(func(i): return old.has(i)):
			var first: int = order[0]
			order[0] = order[INITIAL_UNLOCKED_GAME_SLOTS]
			order[INITIAL_UNLOCKED_GAME_SLOTS] = first
	RunSession.set_meta(ORDER_KEY, order)

static var _catalog: Array[ElementData] = []

static func get_catalog() -> Array[ElementData]:
	if _catalog.is_empty():
		var directory := "res://shop/elements/"
		var files: Array[String] = []
		var dir := DirAccess.open(directory)
		if dir != null:
			dir.list_dir_begin()
			var entry := dir.get_next()
			while not entry.is_empty():
				if not dir.current_is_dir():
					files.append(entry.trim_suffix(".remap"))
				entry = dir.get_next()
			dir.list_dir_end()
		files.sort()
		var seen := {}
		for file in files:
			if not file.ends_with(".tres"):
				continue
			var item := load(directory + file) as ElementData
			if item == null:
				continue
			if item.element_id == &"" or seen.has(item.element_id):
				push_warning("Invalid or duplicate element: " + file)
				continue
			seen[item.element_id] = true
			_catalog.append(item)
	return _catalog.duplicate()

# Highest priority wins; ties go to the last equipped slot clockwise.
static func active_form(items: Array[ElementData]) -> ElementData:
	var result: ElementData
	for item in items:
		var module := item.behavior_script
		if module == null or not module.can_instantiate():
			continue
		while module != null and module != SwarmBehavior:
			module = module.get_base_script()
		if module != null and (result == null or item.priority >= result.priority):
			result = item
	return result

static func active_skin(items: Array[ElementData]) -> Material:
	var blend := preload("res://effects/Infusion.gd").blend(items)
	if blend: return blend
	var result: ElementData
	for item in items:
		if item.visual_material != null and (result == null or item.priority >= result.priority):
			result = item
	return result.visual_material if result != null else null


static func is_owned(id: StringName) -> bool:
	return id in get_owned_ids()


static func get_owned_ids() -> Array[StringName]:
	var ids: Array[StringName] = []
	var raw: Variant = RunSession.get_meta(RUN_META_KEY, [])
	if raw is Array:
		for id in raw:
			ids.append(StringName(str(id)))
	return ids


static func purchase(data: ElementData) -> bool:
	if data == null or data.element_id == &"" or is_owned(data.element_id):
		return false
	if not RunSession.spend(data.price): return false
	var ids := get_owned_ids()
	ids.append(data.element_id)
	_store_ids(RUN_META_KEY, ids)
	return true


static func _store_ids(key: StringName, ids: Array[StringName]) -> void:
	var strings: Array[String] = []
	for id in ids:
		strings.append(String(id))
	RunSession.set_meta(key, strings)


static func find_element(id: StringName) -> ElementData:
	for item in get_catalog():
		if item.element_id == id:
			return item
	return null


static func get_owned_elements() -> Array[ElementData]:
	var result: Array[ElementData] = []
	for item in get_catalog():
		if is_owned(item.element_id):
			result.append(item)
	return result


static func _read_slot_ids(key: StringName, count: int) -> Array[StringName]:
	var ids: Array[StringName] = []
	var raw: Variant = RunSession.get_meta(key, [])
	for i in count:
		ids.append(StringName(str(raw[i])) if raw is Array and i < raw.size() else &"")
	return ids


static func get_inventory_slot_ids() -> Array[StringName]:
	return _read_slot_ids(INVENTORY_SLOTS_META_KEY, INVENTORY_SLOT_COUNT)


static func get_game_slot_ids() -> Array[StringName]:
	return _read_slot_ids(GAME_SLOTS_META_KEY, GAME_SLOT_COUNT)


static func get_unlocked_game_slot_count() -> int:
	return clampi(int(RunSession.get_meta(UNLOCKED_SLOTS_META_KEY, 3)), 3, GAME_SLOT_COUNT)


static func set_mutation_slot_state(
	inventory_ids: Array[StringName], game_ids: Array[StringName], unlocked_count: int
) -> void:
	var seen := {}
	var count := clampi(unlocked_count, INITIAL_UNLOCKED_GAME_SLOTS, GAME_SLOT_COUNT)
	for game in [false, true]:
		var ids: Array[StringName] = game_ids if game else inventory_ids
		var out: Array[StringName] = []
		for i in range(GAME_SLOT_COUNT if game else INVENTORY_SLOT_COUNT):
			var id := ids[i] if i < ids.size() else &""
			if (
				(game and unlock_order().find(i) >= count)
				or seen.has(id)
				or not is_owned(id)
			):
				id = &""
			out.append(id)
			if id != &"":
				seen[id] = true
		_store_ids(GAME_SLOTS_META_KEY if game else INVENTORY_SLOTS_META_KEY, out)
	RunSession.set_meta(UNLOCKED_SLOTS_META_KEY, count)


static func get_equipped_elements() -> Array[ElementData]:
	var result: Array[ElementData] = []
	var ids := get_game_slot_ids()
	for i in ids.size():
		var item := find_element(ids[i])
		if item != null and unlock_order().find(i) < get_unlocked_game_slot_count():
			result.append(item)
	return result


static func get_inventory_elements() -> Array[ElementData]:
	var result: Array[ElementData] = []
	for id in get_inventory_slot_ids():
		var item := find_element(id)
		if item != null:
			result.append(item)
	return result


static func reset_for_new_run() -> void:
	_shuffle_slots()
	for key in [
		RUN_META_KEY, INVENTORY_SLOTS_META_KEY, GAME_SLOTS_META_KEY, UNLOCKED_SLOTS_META_KEY
	]:
		if RunSession.has_meta(key):
			RunSession.remove_meta(key)
