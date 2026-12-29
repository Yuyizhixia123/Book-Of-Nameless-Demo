extends Node

@export var target_path: NodePath
@export var visible_from_flag: StringName = &""
@export var hidden_after_flag: StringName = &""

var _collision_states: Dictionary = {}
var _departing := false


func _ready() -> void:
	_connect_story_state()
	_update_visibility()


# Commit story progress immediately, but keep the actor solid until the exit.
func set_departing(active: bool) -> void:
	_departing = active
	_update_visibility()


func _connect_story_state() -> void:
	var story_state := get_node_or_null("/root/StoryState")
	if story_state == null:
		return

	story_state.flag_changed.connect(_on_story_state_changed)
	story_state.story_reset.connect(_on_story_state_changed)
	story_state.debug_checkpoint_applied.connect(_on_story_state_changed)


func _on_story_state_changed(_arg1 = null, _arg2 = null) -> void:
	_update_visibility()


func _update_visibility() -> void:
	var target := get_node_or_null(target_path)
	if target == null:
		return

	var should_show := _departing or _should_show()
	if target is CanvasItem:
		target.visible = should_show

	_apply_collision_state(target, should_show)


func _should_show() -> bool:
	var story_state := get_node_or_null("/root/StoryState")
	if story_state == null or not story_state.has_method("is_complete"):
		return true

	if visible_from_flag != &"" and not bool(story_state.call("is_complete", visible_from_flag)):
		return false
	if hidden_after_flag != &"" and bool(story_state.call("is_complete", hidden_after_flag)):
		return false

	return true


func _apply_collision_state(node: Node, enabled: bool) -> void:
	var collision_object := node as CollisionObject2D
	if collision_object != null:
		_apply_collision_object_state(collision_object, enabled)

	for child in node.get_children():
		_apply_collision_state(child, enabled)


func _apply_collision_object_state(collision_object: CollisionObject2D, enabled: bool) -> void:
	var instance_id := collision_object.get_instance_id()
	var area := collision_object as Area2D
	if not _collision_states.has(instance_id):
		_collision_states[instance_id] = {
			"layer": collision_object.collision_layer,
			"mask": collision_object.collision_mask,
			"monitoring": area.monitoring if area != null else false,
			"monitorable": area.monitorable if area != null else false,
		}

	var state: Dictionary = _collision_states[instance_id]
	collision_object.set_deferred("collision_layer", int(state["layer"]) if enabled else 0)
	collision_object.set_deferred("collision_mask", int(state["mask"]) if enabled else 0)
	if area != null:
		area.set_deferred("monitoring", enabled and bool(state["monitoring"]))
		area.set_deferred("monitorable", enabled and bool(state["monitorable"]))
