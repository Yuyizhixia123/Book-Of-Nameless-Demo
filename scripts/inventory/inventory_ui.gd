extends CanvasLayer

const RelicIcon = preload("res://scripts/inventory/relic_icon.gd")
const SLOT_SIZE := Vector2(88.0, 88.0)
const DRAG_HOLD_SECONDS := 0.35
const RELIC_IDS := ["lamp", "leaking_lamp", "key", "bell"]

const COLOR_SLOT := Color("0d1c21")
const COLOR_ITEM_BAR_SLOT := Color("172c30")
const COLOR_SLOT_HOVER := Color("253f41")
const COLOR_BORDER := Color("304345")
const COLOR_ITEM_BAR_BORDER := Color("635a40")
const COLOR_BORDER_HOVER := Color("cda661")
const COLOR_OLD_GOLD := Color("e6bc70")
const COLOR_SELECTED := Color("374241")

@onready var hud_root: Control = %Hud
@onready var interface_root: Control = $Interface
@onready var item_bar_grid: GridContainer = %ItemBarGrid
@onready var bag_grid: GridContainer = %BagGrid
@onready var close_button: Button = %CloseButton
@onready var _hint: Label = %Hint
@onready var _default_hint := _hint.text
@onready var item_name_label: Label = %ItemName
@onready var item_meta_label: Label = %ItemMeta
@onready var item_description_label: Label = %ItemDescription

# Share the six immutable styles across all 32 buttons.
var _bar_style := _make_slot_style(COLOR_ITEM_BAR_SLOT, COLOR_ITEM_BAR_BORDER, 2)
var _bag_style := _make_slot_style(COLOR_SLOT, COLOR_BORDER, 2)
var _selected_style := _make_slot_style(COLOR_SELECTED, COLOR_OLD_GOLD, 3)
var _disabled_selection := _make_slot_style(COLOR_SELECTED, COLOR_OLD_GOLD, 2)
var _hover_style := _make_slot_style(COLOR_SLOT_HOVER, COLOR_BORDER_HOVER, 2)
var _focus_style := _make_slot_style(COLOR_SLOT_HOVER, COLOR_OLD_GOLD, 3)

var _panel_item_bar_buttons: Array[Button] = []
var _bag_buttons: Array[Button] = []
var _previous_pause_state := false
var _selected_container: StringName = &""
var _selected_index := -1
var _pressed_container: StringName = &""
var _pressed_index := -1
var _press_started_msec := 0
# Both controls use the same source slot. Only pointer dragging has a floating icon.
var _is_dragging := false
var _source_container: StringName = &""
var _source_index := -1
var _drag_icon: RelicIcon
var _drag_position := Vector2.ZERO
var _drag_preview: PanelContainer
var _drag_preview_label: Label


func _ready() -> void:
	hud_root.hide()
	interface_root.hide()
	close_button.pressed.connect(close_inventory)
	InventoryState.inventory_changed.connect(_refresh_slots)
	_create_drag_preview()
	_build_slots()
	_refresh_slots()


func _process(_delta: float) -> void:

	if _is_dragging:
		_update_drag_preview_position()
		return

	if not String(_pressed_container).is_empty():
		var elapsed_seconds := float(Time.get_ticks_msec() - _press_started_msec) / 1000.0
		if elapsed_seconds >= DRAG_HOLD_SECONDS:
			_begin_drag()


func _unhandled_input(event: InputEvent) -> void:
	if _is_dragging and event is InputEventMouseButton:
		var mouse_event := event as InputEventMouseButton
		if mouse_event.button_index == MOUSE_BUTTON_LEFT and not mouse_event.pressed:
			_finish_drag_at(mouse_event.position)
			get_viewport().set_input_as_handled()
			return

	if not String(_pressed_container).is_empty() and event is InputEventMouseButton:
		var mouse_event := event as InputEventMouseButton
		if mouse_event.button_index == MOUSE_BUTTON_LEFT and not mouse_event.pressed:
			_clear_press_state()
			return

	if _is_dialogue_open():
		return

	if event.is_action_pressed("inventory_toggle"):
		if interface_root.visible:
			close_inventory()
		else:
			open_inventory()
		get_viewport().set_input_as_handled()
		return

	if interface_root.visible and event.is_action_pressed("ui_cancel"):
		if _source_index >= 0 and not _is_dragging:
			_finish_move(_source_container, _source_index)
		else:
			close_inventory()
		get_viewport().set_input_as_handled()


func open_inventory() -> void:
	var scene := get_tree().current_scene
	var player := scene.find_child("Player", true, false) if scene else null
	if player and not player.movement_enabled:
		return
	if interface_root.visible:
		return

	_previous_pause_state = get_tree().paused
	interface_root.show()
	get_tree().paused = true
	_refresh_slots()

	for container in [InventoryState.ITEM_BAR_CONTAINER,InventoryState.BAG_CONTAINER]:
		var buttons := _panel_item_bar_buttons if container == InventoryState.ITEM_BAR_CONTAINER else _bag_buttons
		for index in buttons.size():
			if not InventoryState.get_container_slot(container,index).is_empty():
				_set_selected_slot(container,index)
				buttons[index].grab_focus()
				return
	close_button.grab_focus()


func close_inventory() -> void:
	if not interface_root.visible:
		return

	interface_root.hide()
	get_tree().paused = _previous_pause_state
	_clear_selection()
	_end_move(true)


func is_open() -> bool:
	return interface_root.visible


func _is_dialogue_open() -> bool:
	var dialogue_ui := get_node_or_null("/root/DialogueUI")
	return dialogue_ui != null and dialogue_ui.has_method("is_open") and bool(dialogue_ui.call("is_open"))


func _build_slots() -> void:
	for child in item_bar_grid.get_children():
		child.queue_free()
	for child in bag_grid.get_children():
		child.queue_free()

	_panel_item_bar_buttons.clear()
	for index in InventoryState.ITEM_BAR_SLOT_COUNT:
		var slot_button := _make_slot_button("ItemBarSlot%02d" % (index + 1), InventoryState.ITEM_BAR_CONTAINER, index)
		item_bar_grid.add_child(slot_button)
		_panel_item_bar_buttons.append(slot_button)

	_bag_buttons.clear()
	for index in InventoryState.BAG_SLOT_COUNT:
		var slot_button := _make_slot_button("BagSlot%02d" % (index + 1), InventoryState.BAG_CONTAINER, index)
		bag_grid.add_child(slot_button)
		_bag_buttons.append(slot_button)


func _make_slot_button(button_name: String, container: StringName, index: int, interactive: bool = true) -> Button:
	var slot_button := Button.new()
	slot_button.name = button_name
	slot_button.custom_minimum_size = SLOT_SIZE
	slot_button.focus_mode = Control.FOCUS_ALL if interactive else Control.FOCUS_NONE
	slot_button.mouse_filter = Control.MOUSE_FILTER_STOP if interactive else Control.MOUSE_FILTER_IGNORE
	slot_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if interactive else Control.CURSOR_ARROW
	slot_button.clip_text = true
	slot_button.add_theme_stylebox_override("hover", _hover_style)
	slot_button.add_theme_stylebox_override("pressed", _focus_style)
	slot_button.add_theme_stylebox_override("focus", _focus_style)
	var symbol := RelicIcon.new()
	symbol.name = "Symbol"
	slot_button.add_child(symbol)
	slot_button.focus_entered.connect(_focus_slot.bind(container,index))
	if interactive:
		slot_button.gui_input.connect(_on_slot_gui_input.bind(container, index))
	return slot_button


func _focus_slot(container: StringName, index: int) -> void:
	if not is_open() or _is_dragging:
		return
	if _source_index >= 0:
		_show_destination(container, index)
		_refresh_slots()
		return
	if InventoryState.get_container_slot(container, index).is_empty():
		_clear_selection()
	else:
		_set_selected_slot(container, index)


func _refresh_slots() -> void:
	var item_bar_slots := InventoryState.get_item_bar_slots()
	_render_slots(_panel_item_bar_buttons, item_bar_slots, InventoryState.ITEM_BAR_CONTAINER)
	_render_slots(_bag_buttons, InventoryState.get_bag_slots(), InventoryState.BAG_CONTAINER)
	_refresh_details()


func _render_slots(buttons: Array[Button], slots: Array[Dictionary], container: StringName) -> void:
	for index in buttons.size():
		var slot_button := buttons[index]
		var item: Dictionary = slots[index]
		var is_item_bar := container == InventoryState.ITEM_BAR_CONTAINER
		var is_selected := _selected_container == container and _selected_index == index
		var held := _source_container == container and _source_index == index
		if held:
			is_selected = _is_dragging
		_apply_slot_style(slot_button, is_item_bar, is_selected)

		var symbol := slot_button.get_node("Symbol") as RelicIcon
		if slot_button.has_focus() and item.is_empty() and _source_index >= 0 and not _is_dragging:
			symbol.item_id = InventoryState.get_container_slot(_source_container, _source_index).get("item_id", "")
			symbol.modulate.a = 0.68
		else:
			symbol.item_id = item.get("item_id", "")
			symbol.modulate.a = 0.25 if held else 1.0
		if item.is_empty():
			slot_button.text = ""
			slot_button.tooltip_text = ""
		else:
			var display_name := String(item.get("display_name", ""))
			var count := int(item.get("count", 1))
			slot_button.text = "" if symbol.item_id in RELIC_IDS else "%s\nx%d" % [display_name, count]
			slot_button.tooltip_text = "" if _is_dragging else display_name


func _show_destination(container: StringName, index: int) -> void:
	var target := InventoryState.get_container_slot(container, index)
	var action := "放下"
	if container == _source_container and index == _source_index:
		action = "放回原位"
	elif not target.is_empty():
		action = "与%s交换" % target.display_name
	_hint.text = "方向键选择位置     回车%s     Esc 取消     " % action


func _move_by_key(container: StringName, index: int) -> void:
	if _is_dragging or _pressed_index >= 0:
		return
	if _source_index >= 0:
		_finish_move(container, index)
	elif not InventoryState.get_container_slot(container, index).is_empty():
		_source_container = container
		_source_index = index
		_set_selected_slot(container, index)
		_show_destination(container, index)


func _on_slot_gui_input(event: InputEvent, container: StringName, index: int) -> void:
	if event.is_action_pressed("ui_accept"):
		_move_by_key(container, index)
		get_viewport().set_input_as_handled()
		return
	# GUI events give the pointer in the same canvas as the slot rectangles.
	if event is InputEventMouse:
		_drag_position = event.global_position
	if event is InputEventMouseButton:
		var mouse_event := event as InputEventMouseButton
		if mouse_event.button_index != MOUSE_BUTTON_LEFT:
			return

		if mouse_event.pressed:
			if _source_index < 0:
				_start_slot_press(container, index)
		elif _source_index >= 0:
			_finish_drag_at(mouse_event.global_position)
		else:
			_finish_short_press(container, index)
		get_viewport().set_input_as_handled()


func _start_slot_press(container: StringName, index: int) -> void:
	if not interface_root.visible:
		_clear_press_state()
		return

	_pressed_container = container
	_pressed_index = index
	_press_started_msec = Time.get_ticks_msec()


func _finish_short_press(container: StringName, index: int) -> void:
	_clear_press_state()
	var clicked_item := InventoryState.get_container_slot(container, index)
	if clicked_item.is_empty():
		_clear_selection()
		return

	if interface_root.visible:
		_set_selected_slot(container, index)
	else:
		_clear_selection()


func _begin_drag() -> void:
	if not interface_root.visible:
		_clear_press_state()
		return

	var item := InventoryState.get_container_slot(_pressed_container, _pressed_index)
	if item.is_empty():
		_clear_press_state()
		return

	_is_dragging = true
	_source_container = _pressed_container
	_source_index = _pressed_index
	_set_selected_slot(_source_container, _source_index)

	_drag_icon.item_id = item.item_id
	_drag_icon.visible = _drag_icon.item_id in RELIC_IDS
	_drag_preview_label.visible = not _drag_icon.visible
	_drag_preview.custom_minimum_size = Vector2(76, 76) if _drag_icon.visible else Vector2(130, 70)
	_drag_preview_label.text = "%s\nx%d" % [String(item.get("display_name", "")), int(item.get("count", 1))]
	_drag_preview.reset_size()
	_drag_preview.show()
	_update_drag_preview_position()


func _finish_drag_at(at: Vector2) -> void:
	var target := _find_slot_at_position(at)
	_finish_move(target.get("container", _source_container), target.get("index", _source_index))


func _finish_move(to_container: StringName, to_index: int) -> void:
	var container := _source_container
	var index := _source_index
	if to_container != container or to_index != index:
		if InventoryState.swap_slots(container, index, to_container, to_index):
			container = to_container
			index = to_index

	_end_move(false)
	if interface_root.visible:
		var buttons := _panel_item_bar_buttons if container == InventoryState.ITEM_BAR_CONTAINER else _bag_buttons
		if buttons[index].has_focus():
			_set_selected_slot(container, index)
		else:
			buttons[index].grab_focus()


func _end_move(refresh: bool) -> void:
	_hint.text = _default_hint
	_clear_press_state()
	_is_dragging = false
	_source_container = &""
	_source_index = -1
	if _drag_preview != null:
		_drag_preview.hide()
	if refresh:
		_refresh_slots()


func _clear_press_state() -> void:
	_pressed_container = &""
	_pressed_index = -1
	_press_started_msec = 0


func _set_selected_slot(container: StringName, index: int) -> void:
	_selected_container = container
	_selected_index = index
	_refresh_slots()


func _clear_selection() -> void:
	_selected_container = &""
	_selected_index = -1
	_refresh_slots()


func _refresh_details() -> void:
	if String(_selected_container).is_empty():
		_clear_details()
		return

	var item := InventoryState.get_container_slot(_selected_container, _selected_index)
	if item.is_empty():
		_clear_details()
		return

	item_name_label.text = String(item.get("display_name", ""))
	item_meta_label.text = String(item.get("category", "物品"))
	item_description_label.text = String(item.get("description", ""))


func _clear_details() -> void:
	item_name_label.text = "尚无随身物件" if InventoryState.is_empty() else "选择一件物品"
	item_meta_label.text = ""
	item_description_label.text = ""


func _find_slot_at_position(position: Vector2) -> Dictionary:
	if not interface_root.visible:
		return {}

	var item_bar_target := _find_slot_in_buttons(_panel_item_bar_buttons, position, InventoryState.ITEM_BAR_CONTAINER)
	if not item_bar_target.is_empty():
		return item_bar_target

	return _find_slot_in_buttons(_bag_buttons, position, InventoryState.BAG_CONTAINER)


func _find_slot_in_buttons(buttons: Array[Button], position: Vector2, container: StringName) -> Dictionary:
	for index in buttons.size():
		var button := buttons[index]
		if not button.is_visible_in_tree():
			continue
		if button.get_global_rect().has_point(position):
			return {
				"container": container,
				"index": index,
			}
	return {}


func _create_drag_preview() -> void:
	_drag_preview = PanelContainer.new()
	_drag_preview.name = "DragPreview"
	_drag_preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_drag_preview.z_index = 200
	_drag_icon = RelicIcon.new()
	_drag_preview.add_child(_drag_icon)
	_drag_preview.add_theme_stylebox_override("panel", _make_slot_style(COLOR_SELECTED, COLOR_OLD_GOLD, 3))

	_drag_preview_label = Label.new()
	_drag_preview_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_drag_preview_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_drag_preview_label.add_theme_color_override("font_color", Color("f0dec0"))
	_drag_preview_label.add_theme_font_size_override("font_size", 15)
	_drag_preview.add_child(_drag_preview_label)

	add_child(_drag_preview)
	_drag_preview.hide()


func _update_drag_preview_position() -> void:
	if _drag_preview == null:
		return
	var inset := Vector2(8, 8)
	var limit := get_viewport().get_visible_rect().size - _drag_preview.size - inset
	_drag_preview.position = (_drag_position + Vector2(18, 18)).clamp(inset, limit)




func _apply_slot_style(slot_button: Button, is_item_bar: bool, is_selected: bool) -> void:
	var style := _bar_style if is_item_bar else _bag_style
	if is_selected:
		style = _selected_style
	if slot_button.get_theme_stylebox("normal") == style:
		return
	slot_button.add_theme_stylebox_override("normal", style)
	slot_button.add_theme_stylebox_override("disabled", _disabled_selection if is_selected else style)


func _make_slot_style(background: Color, border: Color, border_width: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = background
	style.border_color = border
	style.set_border_width_all(border_width)
	style.set_corner_radius_all(4)
	return style
