extends Node

signal inventory_changed

const ITEM_BAR_CONTAINER := &"item_bar"
const BAG_CONTAINER := &"bag"

const ITEM_BAR_COLUMNS := 8
const ITEM_BAR_SLOT_COUNT := ITEM_BAR_COLUMNS

const COLUMNS := 8
const ROWS := 3
const SLOT_COUNT := COLUMNS * ROWS
const BAG_COLUMNS := COLUMNS
const BAG_ROWS := ROWS
const BAG_SLOT_COUNT := SLOT_COUNT



var _item_bar_slots: Array[Dictionary] = []
var _bag_slots: Array[Dictionary] = []


func _ready() -> void:
	_initialize_empty_slots()
	StoryState.flag_changed.connect(_sync_story_items)
	StoryState.story_reset.connect(_sync_story_items)
	StoryState.debug_checkpoint_applied.connect(_sync_story_items)


func _sync_story_items(_flag = null, _value = null) -> void:
	_set_story_item("bell", "破碎铃铛", "一条褪色的红绳，系着一只不再出声的铜铃。", StoryState.is_complete(&"chapter1_found_bell") and not StoryState.is_complete(&"chapter1_returned_to_luka"))
	_set_story_item("key", "旧居钥匙", "诺温借给你的黄铜钥匙。镇口北侧，门牌上写着外勤记录员旧居。", StoryState.is_complete(&"chapter1_lodging_granted"))
	# Marlow returns the same lamp to its chosen slot, even in the bag.
	if StoryState.is_complete(&"chapter1_visited_blacksmith"):
		_set_story_item("lamp", "旧油灯", "灯底留着敲打的印子。纸签上写着西站拾得。",
				not StoryState.is_complete(&"chapter1_complete"), "leaking_lamp")
	else:
		_set_story_item("leaking_lamp", "漏油的旧灯", "贝恩借出的灯，得先请玛洛敲平灯底。",
				StoryState.is_complete(&"chapter1_visited_general_store"), "lamp")


func _set_story_item(id: String, title: String, description: String, owned: bool, previous_id := "") -> void:
	var item := {"item_id": id, "display_name": title, "description": description, "category": "随身物件"}
	for container in [ITEM_BAR_CONTAINER, BAG_CONTAINER]:
		var slots := _get_container_slots(container)
		for index in slots.size():
			var held: String = slots[index].get("item_id", "")
			if held == id or (not previous_id.is_empty() and held == previous_id):
				if not owned:
					set_slot(container, index, {})
				elif held != id:
					set_slot(container, index, item)
				return
	if owned:
		add_item(item)


func get_slot(index: int) -> Dictionary:
	return get_container_slot(BAG_CONTAINER, index)


func get_slots() -> Array[Dictionary]:
	return get_bag_slots()


func get_item_bar_slots() -> Array[Dictionary]:
	return _copy_slots(_item_bar_slots)


func get_bag_slots() -> Array[Dictionary]:
	return _copy_slots(_bag_slots)


func get_container_slot(container: StringName, index: int) -> Dictionary:
	var slots := _get_container_slots(container)
	if index < 0 or index >= slots.size():
		return {}
	return slots[index].duplicate(true)


func set_slot(container: StringName, index: int, item: Dictionary) -> bool:
	var slots := _get_container_slots(container)
	if index < 0 or index >= slots.size():
		return false

	slots[index] = _normalize_item(item)
	inventory_changed.emit()
	return true


func swap_slots(from_container: StringName, from_index: int, to_container: StringName, to_index: int) -> bool:
	var from_slots := _get_container_slots(from_container)
	var to_slots := _get_container_slots(to_container)
	if from_index < 0 or from_index >= from_slots.size():
		return false
	if to_index < 0 or to_index >= to_slots.size():
		return false

	var from_item: Dictionary = from_slots[from_index]
	from_slots[from_index] = to_slots[to_index]
	to_slots[to_index] = from_item
	inventory_changed.emit()
	return true


func add_item(item: Dictionary, preferred_container: StringName = ITEM_BAR_CONTAINER) -> bool:
	var normalized := _normalize_item(item)
	if normalized.is_empty():
		return false

	if _add_item_to_first_empty_slot(preferred_container, normalized):
		return true

	var fallback_container := BAG_CONTAINER
	if preferred_container == BAG_CONTAINER:
		fallback_container = ITEM_BAR_CONTAINER

	return _add_item_to_first_empty_slot(fallback_container, normalized)


func is_empty() -> bool:
	for slot in _item_bar_slots:
		if not slot.is_empty():
			return false
	for slot in _bag_slots:
		if not slot.is_empty():
			return false
	return true


func reset() -> void:
	_initialize_empty_slots()
	inventory_changed.emit()


func _copy_slots(slots: Array[Dictionary]) -> Array[Dictionary]:
	var slots_copy: Array[Dictionary] = []
	for slot in slots:
		slots_copy.append(slot.duplicate(true))
	return slots_copy


func _get_container_slots(container: StringName) -> Array[Dictionary]:
	match container:
		ITEM_BAR_CONTAINER:
			return _item_bar_slots
		BAG_CONTAINER:
			return _bag_slots
		_:
			var empty_slots: Array[Dictionary] = []
			return empty_slots


func _add_item_to_first_empty_slot(container: StringName, item: Dictionary) -> bool:
	var slots := _get_container_slots(container)
	for index in slots.size():
		if slots[index].is_empty():
			slots[index] = item.duplicate(true)
			inventory_changed.emit()
			return true
	return false


func _normalize_item(item: Dictionary) -> Dictionary:
	if item.is_empty():
		return {}

	var item_id := String(item.get("item_id", ""))
	if item_id.is_empty():
		return {}

	return {
		"item_id": item_id,
		"display_name": String(item.get("display_name", item_id)),
		"description": String(item.get("description", "")),
		"count": max(1, int(item.get("count", 1))),
		"category": String(item.get("category", "物品")),
	}


func _initialize_empty_slots() -> void:
	_item_bar_slots.clear()
	for _index in ITEM_BAR_SLOT_COUNT:
		_item_bar_slots.append({})

	_bag_slots.clear()
	for _index in BAG_SLOT_COUNT:
		_bag_slots.append({})


func slot_order() -> Array:
	var order := []
	for slot in _item_bar_slots + _bag_slots:
		order.append(slot.get("item_id", ""))
	return order


func restore_slots(order: Array) -> void:
	_initialize_empty_slots()
	_sync_story_items()
	var remaining := {}
	for slot in _item_bar_slots + _bag_slots:
		if not slot.is_empty():
			remaining[slot.item_id] = slot
	_initialize_empty_slots()
	for index in mini(order.size(), ITEM_BAR_SLOT_COUNT + BAG_SLOT_COUNT):
		var id = order[index]
		if remaining.has(id):
			if index < ITEM_BAR_SLOT_COUNT:
				_item_bar_slots[index] = remaining[id]
			else:
				_bag_slots[index - ITEM_BAR_SLOT_COUNT] = remaining[id]
			remaining.erase(id)
	for item in remaining.values():
		add_item(item)
	inventory_changed.emit()
