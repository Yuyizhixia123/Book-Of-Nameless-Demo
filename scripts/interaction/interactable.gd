extends Area2D

signal interacted(interactor: Node)

const ACTION_INTERACT: StringName = &"interact"
const ACTION_TALK: StringName = &"talk"
const ACTION_INSPECT: StringName = &"inspect"
const ACTION_PICK_UP: StringName = &"pick_up"
const ACTION_ENTER: StringName = &"enter"
const ACTION_READ: StringName = &"read"
const ACTION_OPEN: StringName = &"open"
const ACTION_USE: StringName = &"use"

const HIGHLIGHT_SHADER := preload("res://scripts/cover.gdshader")

const ACTION_LABELS := {
	ACTION_INTERACT: "互动",
	ACTION_TALK: "对话",
	ACTION_INSPECT: "查看",
	ACTION_PICK_UP: "捡起",
	ACTION_ENTER: "进入",
	ACTION_READ: "阅读",
	ACTION_OPEN: "打开",
	ACTION_USE: "使用",
}

@export var interaction_id: StringName = &""
@export var interaction_action: StringName = &"interact"
@export var interaction_action_label: String = ""
@export var interaction_priority: int = 0
@export var prompt_text: String = ""
@export var debug_message: String = ""
@export var enabled: bool = true
# For doors and signs, the reachable spot can be well in front of the object.
@export_node_path("Node2D") var inspection_target_path := NodePath("")
@export var highlight_enabled: bool = true
@export var highlight_target_path: NodePath = NodePath("")
@export var highlight_color: Color = Color(0.96, 0.78, 0.32, 1.0)
# Measured in source texels. Small props cut from larger sheets can need more.
@export_range(1.0, 5.0, 0.5, "or_greater") var highlight_outline_size: float = 2.0
@export var dialogue_speaker: String = ""
@export var dialogue_lines: PackedStringArray = []
@export_file("*.png") var dialogue_portrait_path: String = ""
@export var story_event_id: StringName = &""
@export var story_event_on_dialogue_finished: bool = true
@export var delegate_interaction_to_signal: bool = false

var _highlighted_items: Array[CanvasItem] = []
var _original_materials: Dictionary = {}


func _ready() -> void:
	add_to_group("interactables")


func _exit_tree() -> void:
	set_interaction_highlighted(false)


func can_interact(_interactor: Node) -> bool:
	return enabled


func get_available_interaction_actions(_interactor: Node) -> Array[Dictionary]:
	if not enabled:
		return []

	return [{
		"id": interaction_action,
		"label": _get_action_label(interaction_action),
		"priority": interaction_priority,
		"source": interaction_id,
	}]


func get_current_interaction_action(interactor: Node) -> Dictionary:
	var actions := get_available_interaction_actions(interactor)
	if actions.is_empty():
		return {}

	var selected_action := actions[0]
	for action in actions:
		if int(action.get("priority", 0)) > int(selected_action.get("priority", 0)):
			selected_action = action

	return selected_action


func get_interaction_prompt(interactor: Node) -> String:
	if not prompt_text.is_empty():
		return prompt_text

	var action := get_current_interaction_action(interactor)
	if action.is_empty():
		return ""

	return "F %s" % String(action.get("label", "互动"))


func set_interaction_highlighted(value: bool) -> void:
	if not value or not enabled or not highlight_enabled:
		_clear_highlight()
		return

	_apply_highlight()


func interact(interactor: Node) -> void:
	if not can_interact(interactor):
		return

	interacted.emit(interactor)
	if delegate_interaction_to_signal:
		return

	if _try_start_dialogue(interactor):
		return

	_record_story_event()

	if not debug_message.is_empty():
		print(debug_message)


func _try_start_dialogue(interactor: Node) -> bool:
	var resolved_lines := _get_resolved_dialogue_lines()
	if resolved_lines.is_empty():
		return false

	var dialogue_ui := get_node_or_null("/root/DialogueUI")
	if dialogue_ui == null or not dialogue_ui.has_method("start_dialogue"):
		return false

	var started := bool(dialogue_ui.call("start_dialogue", resolved_lines, dialogue_speaker, dialogue_portrait_path))
	if not started:
		return false
	if interaction_action == ACTION_TALK and interactor is Node2D and get_parent().has_method("face_visitor"):
		get_parent().face_visitor(interactor)
		dialogue_ui.keep_idle_motion(get_parent())
		dialogue_ui.keep_idle_motion(interactor)
	elif interaction_action in [ACTION_INSPECT, ACTION_READ, ACTION_PICK_UP] and interactor is Node2D:
		var focus: Node2D = self
		if not inspection_target_path.is_empty():
			var item := get_node_or_null(inspection_target_path) as Node2D
			if item:
				focus = item
		if interactor.has_method("face_inspection"):
			interactor.face_inspection(focus.global_position)
		dialogue_ui.place_inspection(interactor, focus)
		if interaction_action != ACTION_PICK_UP:
			dialogue_ui.keep_idle_motion(interactor)
	if story_event_on_dialogue_finished and dialogue_ui.has_signal("dialogue_finished"):
		dialogue_ui.dialogue_finished.connect(_on_dialogue_finished, CONNECT_ONE_SHOT)

	return true


func _get_resolved_dialogue_lines() -> PackedStringArray:
	var story_state := get_node_or_null("/root/StoryState")
	if story_state == null or not story_state.has_method("get_dialogue_lines_for_interaction"):
		return dialogue_lines

	var resolved_lines = story_state.call(
		"get_dialogue_lines_for_interaction",
		interaction_id,
		dialogue_lines
	)
	if resolved_lines is PackedStringArray:
		return resolved_lines

	return dialogue_lines


func _on_dialogue_finished(completed: bool) -> void:
	if completed:
		_record_story_event()


func _record_story_event() -> void:
	var event_id := story_event_id
	if event_id == &"":
		event_id = interaction_id
	if event_id == &"":
		return

	var story_state := get_node_or_null("/root/StoryState")
	if story_state != null and story_state.has_method("record_story_event"):
		story_state.call("record_story_event", event_id)


func _get_action_label(action_id: StringName) -> String:
	if not interaction_action_label.is_empty():
		return interaction_action_label

	return String(ACTION_LABELS.get(action_id, "互动"))


func _apply_highlight() -> void:
	var items := _get_highlight_items()
	if items.is_empty():
		return

	for item in items:
		if not is_instance_valid(item) or _original_materials.has(item):
			continue

		_original_materials[item] = item.material
		_highlighted_items.append(item)
		# A cut-out polygon can carry a hand-drawn contour on its own local grid.
		if item is Line2D:
			item.default_color = highlight_color
			item.show()
			continue

		# Keep the active world-space reveal when a nearby prop gains focus.
		var outline := item.material as ShaderMaterial
		if outline == null or outline.shader != HIGHLIGHT_SHADER:
			outline = ShaderMaterial.new()
			outline.shader = HIGHLIGHT_SHADER
		outline.set_shader_parameter("outline_color", highlight_color)
		outline.set_shader_parameter("outline_size", highlight_outline_size)
		item.material = outline


func _clear_highlight() -> void:
	for item in _highlighted_items:
		if not is_instance_valid(item):
			continue

		if item is Line2D:
			item.hide()
			continue

		var original := _original_materials.get(item) as Material
		if original is ShaderMaterial and original.shader == HIGHLIGHT_SHADER:
			original.set_shader_parameter("outline_size", 0.0)
		item.material = original

	_highlighted_items.clear()
	_original_materials.clear()


func _get_highlight_items() -> Array[CanvasItem]:
	var root := _get_highlight_root()
	if root == null:
		return []

	var items: Array[CanvasItem] = []
	_collect_highlight_items(root, items)
	return items


func _get_highlight_root() -> Node:
	if not highlight_target_path.is_empty():
		return get_node_or_null(highlight_target_path)

	return get_parent()


func _collect_highlight_items(node: Node, items: Array[CanvasItem]) -> void:
	if node.has_meta("no_outline") or (node is Sprite2D and node.texture is GradientTexture2D):
		return
	var contour := node is Line2D and bool(node.get_meta(&"focus_outline", false))
	if node is Sprite2D or node is AnimatedSprite2D or contour:
		items.append(node as CanvasItem)

	for child in node.get_children():
		_collect_highlight_items(child, items)
