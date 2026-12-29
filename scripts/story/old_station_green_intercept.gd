extends Node

const GreenWalk := preload("res://scripts/story/green_walk.gd")
const PocketPose := preload("res://scripts/story/pocket_pose.gd")
const STEP_AHEAD := 0.60

@export var player_path: NodePath
@export var green_path: NodePath
@export var trigger_path: NodePath
@export var approach_marker_path: NodePath
@export var exit_marker_path: NodePath
@export var visibility_path: NodePath
@export var signal_gap_path: NodePath
@export var lamp_side_path: NodePath
@export var rail_gap_path: NodePath
@export var green_speed: float = 144.0

var _running := false
var _walk: GreenWalk
var _lead_time := 0.0
@onready var _visibility := get_node(visibility_path)
@onready var _exit_marker := get_node(exit_marker_path) as Marker2D


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_physics_process(false)
	var trigger := get_node_or_null(trigger_path) as Area2D
	if trigger != null:
		trigger.body_entered.connect(_on_trigger_body_entered)
	call_deferred("_set_initial_state")


func _set_initial_state() -> void:
	var green := get_node_or_null(green_path) as CharacterBody2D
	if green != null:
		green.set_physics_process(false)
	_set_green_facing(&"left")


func _on_trigger_body_entered(body: Node) -> void:
	if body.name != &"Player" or _running:
		return

	var story_state := get_node_or_null("/root/StoryState")
	if story_state == null or not bool(story_state.call("is_story_progress_enabled")):
		return
	if bool(story_state.call("is_complete", &"prologue_met_green")):
		return

	_run_sequence()


func _run_sequence() -> void:
	_running = true
	var trigger := get_node_or_null(trigger_path) as Area2D
	if trigger != null:
		trigger.set_deferred("monitoring", false)

	var player := get_node_or_null(player_path) as CharacterBody2D
	var green := get_node_or_null(green_path) as CharacterBody2D
	if player == null or green == null:
		_abort_sequence()
		return

	_set_player_movement(player, false)
	_face_player(player, _direction_name(green.global_position - player.global_position))
	green.set_physics_process(false)
	_set_green_interaction(green, false)

	var route := _approach_route(player.global_position)
	for point in route:
		await _move_green_to(green, point)
	green.face_visitor(player)

	var story_state := get_node_or_null("/root/StoryState")
	var dialogue_ui := get_node_or_null("/root/DialogueUI")
	if story_state == null or dialogue_ui == null:
		_abort_sequence()
		return

	var lines: PackedStringArray = story_state.call("get_prologue_sequence_lines", &"old_station_green_intercept")
	if lines.is_empty() or not bool(dialogue_ui.call("start_dialogue", lines, "格林", "", &"directed")):
		_abort_sequence()
		return
	dialogue_ui.place_directed_speakers(player, green)
	# The first narration is the player's reaction to being asked a name.
	var pockets: PocketPose
	for i in lines.size():
		if lines[i].begins_with("旁白："):
			pockets = PocketPose.new()
			player.add_child(pockets)
			pockets.begin(player.get_node("AnimatedSprite2D"), i)
			dialogue_ui.dialogue_advanced.connect(pockets.next_line)
			break
	await dialogue_ui.dialogue_finished
	if is_instance_valid(pockets):
		dialogue_ui.dialogue_advanced.disconnect(pockets.next_line)
		pockets.finish()

	# A save while following Green must already include the conversation.
	_visibility.set_departing(true)
	story_state.call("record_story_event", &"green")
	route.pop_back()
	route.reverse()
	route.append(_exit_marker.global_position)
	_walk = GreenWalk.new(green, player, green_speed, route)
	_lead_time = STEP_AHEAD
	set_physics_process(true)


# Each route ends at a speaking position. Use the same gap on the way back.
func _approach_route(at: Vector2) -> Array[Vector2]:
	var road := (get_node(approach_marker_path) as Marker2D).global_position
	var signal_gap := (get_node(signal_gap_path) as Marker2D).global_position
	var lamp_side := (get_node(lamp_side_path) as Marker2D).global_position
	var rail_gap := (get_node(rail_gap_path) as Marker2D).global_position
	if at.y > rail_gap.y:
		# Clear the end post before turning towards the road.
		return [rail_gap + Vector2.UP * 192.0, Vector2(rail_gap.x, minf(at.y, 1030.0))]
	if at.y > lamp_side.y:
		return [Vector2(lamp_side.x, at.y - 178.0)]
	if at.y < signal_gap.y:
		var stop := Vector2(signal_gap.x, maxf(at.y + 18.0, -390.0))
		if stop.y < signal_gap.y:
			return [signal_gap, stop]
		return [signal_gap]
	var weight := smoothstep(signal_gap.y, 155.0, at.y)
	return [Vector2(lerpf(signal_gap.x, minf(road.x, at.x + 220.0), weight), at.y)]


func _physics_process(delta: float) -> void:
	if get_tree().paused:
		return
	var player := get_node(player_path) as CharacterBody2D
	if _running:
		_lead_time -= delta
		if _lead_time <= 0.0:
			_set_player_movement(player, true)
			_running = false

	# The road is wide. Let a visitor lingering on its edge keep their spot.
	var exit := _exit_marker.global_position
	var final_approach := false
	if _walk.on_last_leg() and player.global_position.distance_to(exit) < 100.0:
		for side in [Vector2.UP, Vector2.DOWN]:
			if _walk.try_stop_at(exit + side * 120.0):
				final_approach = true
				break
	if _walk.advance(delta, final_approach):
		set_physics_process(false)
		_walk = null
		_visibility.set_departing(false)
		if _running:
			_set_player_movement(player, true)
			_running = false


func _abort_sequence() -> void:
	var player := get_node_or_null(player_path)
	if player != null:
		_set_player_movement(player, true)
	var green := get_node_or_null(green_path) as CharacterBody2D
	if green != null:
		green.set_physics_process(true)
		_set_green_interaction(green, true)
	var trigger := get_node_or_null(trigger_path) as Area2D
	if trigger != null:
		trigger.set_deferred("monitoring", true)
	_running = false


func _move_green_to(green: CharacterBody2D, target: Vector2) -> void:
	var facing := _direction_name(target - green.global_position)
	while is_inside_tree() and is_instance_valid(green) and green.global_position != target:
		if get_tree().paused:
			await get_tree().physics_frame
			continue
		_set_green_facing(facing, true)
		green.global_position = green.global_position.move_toward(target, green_speed * get_physics_process_delta_time())
		await get_tree().physics_frame


func _set_player_movement(player: Node, enabled: bool) -> void:
	if player.has_method("set_movement_enabled"):
		player.call("set_movement_enabled", enabled)


func _face_player(player: Node, direction_name: StringName) -> void:
	if player.has_method("face_direction"):
		player.call("face_direction", direction_name)


func _set_green_interaction(green: Node, enabled: bool) -> void:
	var interactable := green.get_node_or_null("Interactable")
	if interactable != null:
		interactable.set("enabled", enabled)


func _set_green_facing(direction_name: StringName, walking: bool = false) -> void:
	var green := get_node_or_null(green_path)
	if green == null:
		return
	if not walking and green.has_method("face_direction"):
		green.call("face_direction", direction_name)
	elif green.has_method("_play_direction_animation"):
		green.call("_play_direction_animation", &"walk" if walking else &"idle", direction_name)


func _direction_name(direction: Vector2) -> StringName:
	if absf(direction.x) >= absf(direction.y):
		return &"left" if direction.x < 0.0 else &"right"
	return &"up" if direction.y < 0.0 else &"down"
