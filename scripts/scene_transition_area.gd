extends Area2D

@export_file("*.tscn") var target_scene_path: String
@export var target_spawn_point: StringName
@export var story_event_id: StringName = &""
@export var required_story_flag: StringName = &""
@export var blocked_dialogue_speaker: String = ""
@export var blocked_dialogue_lines: PackedStringArray = []

var _blocked_dialogue_locked_until_msec := 0


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node) -> void:
	if body.name != &"Player":
		return
	if target_scene_path.is_empty() or target_spawn_point == &"":
		return
	if _is_story_blocked():
		_show_blocked_dialogue()
		return

	var transition_state = get_node_or_null("/root/SceneTransitionState")
	if transition_state == null:
		push_error("Missing SceneTransitionState autoload.")
		return

	if transition_state.is_transition_locked():
		return
	_record_story_event()
	transition_state.call_deferred("transition_to", target_scene_path, target_spawn_point)


func _is_story_blocked() -> bool:
	if required_story_flag == &"":
		return false

	var story_state := get_node_or_null("/root/StoryState")
	if story_state == null or not story_state.has_method("is_complete"):
		return false

	return not bool(story_state.call("is_complete", required_story_flag))


func _show_blocked_dialogue() -> void:
	if blocked_dialogue_lines.is_empty():
		return
	if Time.get_ticks_msec() < _blocked_dialogue_locked_until_msec:
		return

	var dialogue_ui := get_node_or_null("/root/DialogueUI")
	if dialogue_ui == null or not dialogue_ui.has_method("start_dialogue"):
		return

	if bool(dialogue_ui.call("start_dialogue", blocked_dialogue_lines, blocked_dialogue_speaker)):
		_blocked_dialogue_locked_until_msec = Time.get_ticks_msec() + 800


func _record_story_event() -> void:
	if story_event_id == &"":
		return

	var story_state := get_node_or_null("/root/StoryState")
	if story_state != null and story_state.has_method("record_story_event"):
		story_state.call("record_story_event", story_event_id)
