extends Node

const STEP_AHEAD := 0.60
const Point := preload("res://scripts/story/green_point.gd")
const GreenWalk := preload("res://scripts/story/green_walk.gd")

@export var player_path: NodePath
@export var green_path: NodePath
@export var arrival_marker_path: NodePath
@export var departure_marker_path: NodePath
@export var patrol_path: NodePath
@export var green_speed: float = 144.0

var _home_position := Vector2.ZERO
var _running := false
var _lead_time := 0.0
var _guard: CharacterBody2D
var _visitor: CharacterBody2D
var _walk: GreenWalk


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_physics_process(false)
	var green := get_node_or_null(green_path) as Node2D
	if green != null:
		_home_position = green.global_position
	call_deferred("_try_start_intro")


func _try_start_intro() -> void:
	if not is_inside_tree():
		return
	var story_state := get_node_or_null("/root/StoryState")
	if story_state == null or not bool(story_state.call("is_story_progress_enabled")):
		return
	if not bool(story_state.call("is_complete", &"prologue_reached_town")) or bool(story_state.call("is_complete", &"chapter1_started")):
		return
	_run_intro()


func _run_intro() -> void:
	if _running:
		return
	_running = true

	var player := get_node_or_null(player_path)
	var green := get_node_or_null(green_path) as CharacterBody2D
	var arrival_marker := get_node_or_null(arrival_marker_path) as Marker2D
	if player == null or green == null or arrival_marker == null:
		_abort_intro()
		return

	_set_player_movement(player, false)
	_face(player, &"right")
	green.set_physics_process(false)
	_set_green_interaction(green, false)
	green.global_position = arrival_marker.global_position
	_face(green, &"left")

	var story_state := get_node_or_null("/root/StoryState")
	var dialogue_ui := get_node_or_null("/root/DialogueUI")
	if story_state == null or dialogue_ui == null:
		_abort_intro()
		return

	var lines: PackedStringArray = story_state.call("get_prologue_sequence_lines", &"gray_book_town_arrival")
	if lines.is_empty() or not bool(dialogue_ui.call("start_dialogue", lines, "格林", "", &"directed")):
		_abort_intro()
		return
	var point := Point.new()
	green.add_child(point)
	point.begin(green.get_node("AnimatedSprite2D"))
	dialogue_ui.dialogue_advanced.connect(point.next_line, CONNECT_ONE_SHOT)
	await dialogue_ui.dialogue_finished
	if is_instance_valid(point):
		point.finish()

	# Use the collision-aware patrol from the very first step. The player
	# can catch up before the bend, stop to read the board or leave town.
	_guard = green
	_visitor = player
	var route: Array[Vector2] = []
	var departure := get_node_or_null(departure_marker_path) as Marker2D
	if departure:
		route.append(departure.global_position)
	for waypoint in get_node(patrol_path).get_children():
		if waypoint is Marker2D:
			route.append(waypoint.global_position)
	route.append(_home_position)
	_lead_time = STEP_AHEAD
	_walk = GreenWalk.new(green, player, green_speed, route)
	set_physics_process(true)


func _physics_process(delta: float) -> void:
	if get_tree().paused:
		return
	if _running:
		_lead_time -= delta
		if _lead_time <= 0.0:
			_release_control()
	var here := _guard.global_position
	var player := _visitor.global_position
	var final_approach := false
	if _walk.on_last_leg() and player.distance_to(_home_position) < 100.0:
		if here.distance_to(_home_position) <= 90.0:
			_finish_patrol()
			return
		# Stand within the normal patrol radius instead of pushing the visitor.
		for shift in [Vector2.RIGHT, Vector2.LEFT, Vector2.DOWN, Vector2.UP]:
			var spot: Vector2 = _home_position + shift * 88.0
			if _walk.try_stop_at(spot):
				final_approach = true
				break
	if _walk.advance(delta, final_approach):
		_finish_patrol()


func _release_control() -> void:
	# A save made as soon as the journal becomes available must skip the intro.
	StoryState.record_story_event(&"green_town_arrival")
	_set_player_movement(_visitor, true)
	_running = false


func _finish_patrol() -> void:
	if _running:
		_release_control()
	_walk = null
	set_physics_process(false)
	_face(_guard, &"down")
	_guard.set_physics_process(true)
	_set_green_interaction(_guard, true)


func _abort_intro() -> void:
	var player := get_node_or_null(player_path)
	if player != null:
		_set_player_movement(player, true)
	var green := get_node_or_null(green_path) as CharacterBody2D
	if green != null:
		green.global_position = _home_position
		green.set_physics_process(true)
		_set_green_interaction(green, true)
	_running = false


func _set_player_movement(player: Node, enabled: bool) -> void:
	if player.has_method("set_movement_enabled"):
		player.call("set_movement_enabled", enabled)


func _face(actor: Node, direction_name: StringName) -> void:
	if actor.has_method("face_direction"):
		actor.call("face_direction", direction_name)


func _set_green_interaction(green: Node, enabled: bool) -> void:
	var interactable := green.get_node_or_null("Interactable")
	if interactable != null:
		interactable.set("enabled", enabled)
