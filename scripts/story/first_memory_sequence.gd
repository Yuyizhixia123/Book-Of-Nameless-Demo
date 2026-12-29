extends Node

const EVENT_FIRST_MEMORY_SHARD: StringName = &"first_memory_shard"
const FLAG_CHAPTER1_FOUND_BELL: StringName = &"chapter1_found_bell"
const FLAG_CHAPTER1_SEEN_MEMORY: StringName = &"chapter1_seen_memory"
const CINEMATIC_PRESENTATION: StringName = &"cinematic_memory"
const CinematicLetterbox = preload("res://scripts/ui/cinematic_letterbox.gd")

@export var player_path: NodePath
@export var interactable_path: NodePath
@export_range(0.06, 0.16, 0.01) var letterbox_ratio: float = 0.10
@export_range(0.1, 1.0, 0.05) var transition_duration: float = 0.35

var _player: Node
var _interactable: Area2D
var _cinematic_overlay: CanvasLayer
var _sequence_running := false
var _glint_age := 0.0
var _spent := false
var _focused := false
@onready var _glint: Polygon2D = $"../FixedDecorations/MemoryShard/Glint"
@onready var _detector: Area2D = get_node(player_path).get_node("InteractionDetector")


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_player = get_node_or_null(player_path)
	_interactable = get_node_or_null(interactable_path) as Area2D
	_cinematic_overlay = CinematicLetterbox.new()
	_cinematic_overlay.name = "FirstMemoryCinematicLayer"
	_cinematic_overlay.letterbox_ratio = letterbox_ratio
	_cinematic_overlay.transition_duration = transition_duration
	add_child(_cinematic_overlay)

	if _interactable != null and _interactable.has_signal("interacted"):
		_interactable.interacted.connect(_on_memory_shard_interacted)

	StoryState.flag_changed.connect(_sync_shards)
	StoryState.story_reset.connect(_sync_shards)
	StoryState.debug_checkpoint_applied.connect(_sync_shards)
	_sync_shards()


func _sync_shards(_id = null, _state = null) -> void:
	var found := StoryState.is_complete(FLAG_CHAPTER1_FOUND_BELL)
	$"../FixedDecorations/BellShard".visible = not found
	$"../Interactables/BellShardInteractable".enabled = not found
	_spent = StoryState.is_complete(FLAG_CHAPTER1_SEEN_MEMORY)
	_glint.set_instance_shader_parameter(&"held", found)
	_glint.set_instance_shader_parameter(&"spent", _spent)


func _process(delta: float) -> void:
	if get_tree().paused:
		return
	if not _spent:
		_glint_age += delta
		_glint.set_instance_shader_parameter(&"elapsed", _glint_age)
	var focused: bool = _detector.is_showing_prompt_for(_interactable)
	if _focused != focused:
		_focused = focused
		_glint.set_instance_shader_parameter(&"focus", focused)


func _exit_tree() -> void:
	_restore_gameplay()


func _on_memory_shard_interacted(_interactor: Node) -> void:
	if _sequence_running:
		return

	var story_state := get_node_or_null("/root/StoryState")
	if story_state == null:
		_start_regular_dialogue()
		return

	var found_bell := bool(story_state.call("is_complete", FLAG_CHAPTER1_FOUND_BELL))
	var seen_memory := bool(story_state.call("is_complete", FLAG_CHAPTER1_SEEN_MEMORY))
	if not found_bell or seen_memory:
		_start_regular_dialogue()
		return

	_run_first_memory_sequence()


func _run_first_memory_sequence() -> void:
	_sequence_running = true
	_set_player_movement(false)
	_set_interactable_enabled(false)

	var dialogue_ui := get_node_or_null("/root/DialogueUI")
	var lines := _get_resolved_dialogue_lines()
	if dialogue_ui == null or lines.is_empty():
		_abort_sequence()
		return

	await _cinematic_overlay.play_in(true)
	if not is_inside_tree():
		return

	var started := bool(dialogue_ui.call(
		"start_dialogue",
		lines,
		String(_interactable.get("dialogue_speaker")),
		String(_interactable.get("dialogue_portrait_path")),
		CINEMATIC_PRESENTATION
	))
	if not started:
		await _cinematic_overlay.play_out()
		_abort_sequence()
		return

	var completed: bool = await dialogue_ui.dialogue_finished
	if completed:
		var story_state := get_node_or_null("/root/StoryState")
		if story_state != null:
			story_state.call("record_story_event", EVENT_FIRST_MEMORY_SHARD)

	await _cinematic_overlay.play_out()
	_restore_gameplay()


func _start_regular_dialogue() -> void:
	var dialogue_ui := get_node_or_null("/root/DialogueUI")
	var lines := _get_resolved_dialogue_lines()
	if dialogue_ui == null or lines.is_empty():
		return

	dialogue_ui.call(
		"start_dialogue",
		lines,
		String(_interactable.get("dialogue_speaker")),
		String(_interactable.get("dialogue_portrait_path"))
	)


func _get_resolved_dialogue_lines() -> PackedStringArray:
	if _interactable == null:
		return PackedStringArray()

	var fallback: PackedStringArray = _interactable.get("dialogue_lines")
	var story_state := get_node_or_null("/root/StoryState")
	if story_state == null:
		return fallback

	var resolved = story_state.call(
		"get_dialogue_lines_for_interaction",
		EVENT_FIRST_MEMORY_SHARD,
		fallback
	)
	if resolved is PackedStringArray:
		return resolved
	return fallback


func _set_player_movement(value: bool) -> void:
	if is_instance_valid(_player) and _player.has_method("set_movement_enabled"):
		_player.call("set_movement_enabled", value)


func _set_interactable_enabled(value: bool) -> void:
	if not is_instance_valid(_interactable):
		return
	_interactable.set("enabled", value)
	if not value and _interactable.has_method("set_interaction_highlighted"):
		_interactable.call("set_interaction_highlighted", false)


func _abort_sequence() -> void:
	if _cinematic_overlay != null:
		_cinematic_overlay.reset_overlay()
	_restore_gameplay()


func _restore_gameplay() -> void:
	_set_player_movement(true)
	_set_interactable_enabled(true)
	_sequence_running = false
