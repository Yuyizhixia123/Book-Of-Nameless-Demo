extends Node

@export var player_path: NodePath
@export var green_path: NodePath
@export var waypoints_path: NodePath

@onready var _caption: Label = $RoadCaptions/Caption
@onready var _player = get_node(player_path)
@onready var _green = get_node(green_path)
@onready var _start: Marker2D = $"../SpawnPoints/FromOldStation"
@onready var _steps: AudioStreamPlayer = $GreenSteps
# Set the dirt path level in the editor. Keep the same surface balance as the player.
@onready var _step_trim: float = _steps.volume_db - _player.step_level_db(&"soil")
const Glance := preload("res://scripts/story/green_glance.gd")
var _glance: Glance
var _lines := PackedStringArray()
var _path := PackedVector2Array()
var _starts := PackedFloat32Array()
var _started := false
var _index := -1
const END_OF_SPEECH := 1190.0


func _ready() -> void:
	_caption.hide()
	if not StoryState.is_story_progress_enabled() or not StoryState.is_complete(&"prologue_met_green") or StoryState.is_complete(&"prologue_reached_town"):
		set_physics_process(false)
		return

	_player.set_movement_enabled(false)
	_player.face_direction(&"right")
	_green.set_physics_process(false)
	_green.foot_landed.connect(_green_step)
	_green.face_direction(&"right")
	_green.add_collision_exception_with(_player)
	_player.add_collision_exception_with(_green)
	_path.append(_green.global_position)
	for waypoint in get_node(waypoints_path).get_children():
		if waypoint is Marker2D:
			_path.append(waypoint.global_position)
	_path.append(Vector2(1600, -78))
	_lines = StoryState.get_prologue_sequence_lines(&"road_to_town")
	# Budget more of the route for long replies and keep the last silence.
	var weight := 0.0
	for line in _lines:
		_starts.append(weight)
		weight += 12.0 + line.length()
	var first := _start.global_position.x + 124.0
	for i in _starts.size():
		_starts[i] = lerpf(first, END_OF_SPEECH, _starts[i] / weight)
	_starts.append(END_OF_SPEECH)
	_glance = Glance.new()
	_green.add_child(_glance)
	_glance.begin(_green.animated_sprite, _lines, _starts)
	var camera: Camera2D = _player.get_node("Camera2D")
	camera.zoom = Vector2(1.16, 1.16)
	camera.limit_left = -1540
	camera.limit_right = 1680
	camera.position = Vector2(64, -68)


func _green_step() -> void:
	var kind: StringName = _player.land_step(_green.global_position, _green.animated_sprite)
	var sound: AudioStream = _player.SOUNDS.get(kind, _player.STONE)
	if _steps.stream != sound:
		_steps.stream = sound
	_steps.volume_db = _player.step_level_db(kind) + _step_trim
	_steps.play()


func _physics_process(_delta: float) -> void:
	if not _started:
		# Wait for the spawn/legacy save position and the previous transition lock.
		if SceneTransitionState.is_transition_locked():
			return
		_started = true
		_player.global_position = _start.global_position
		_player.face_direction(&"right")
		_player.guided_walk = true
		_player.get_node("Camera2D").reset_smoothing()

	var x: float = _player.global_position.x
	# Ease into step, then let Green pull slightly ahead near the gate.
	var lead := 180.0 - 76.0 * smoothstep(-1200.0, -680.0, x) + 36.0 * smoothstep(840.0, 1370.0, x)
	var next_x := x + lead
	for i in range(1, _path.size()):
		var a := _path[i-1]
		var b := _path[i]
		if next_x <= b.x:
			_green.global_position = a.lerp(b, clampf(inverse_lerp(a.x, b.x, next_x), 0, 1))
			break
	_green._play_direction_animation(&"walk", &"right")
	_update_caption(x)
	_glance.follow(x, _player.WALK_SPEED)


func _update_caption(x: float) -> void:
	if x < _starts[0] or x >= END_OF_SPEECH:
		_caption.hide()
		return
	if x >= _starts[_index + 1]:
		_index += 1
		var line := _lines[_index]
		var speaker := line.get_slice("：", 0)
		var body := line.substr(speaker.length() + 1)
		_caption.text = ("我" if speaker == "玩家" else speaker) + "    " + body
		_caption.add_theme_color_override("font_color", Color("fff1d5") if speaker == "格林" else Color("e1edf0"))
		_caption.show()
	_caption.modulate.a = smoothstep(0.0, 18.0, x - _starts[_index]) * smoothstep(0.0, 17.0, _starts[_index + 1] - x)
