extends CharacterBody2D

@export var speed: float = 160.0

@onready var animated_sprite: AnimatedSprite2D = $AnimatedSprite2D

var last_direction: Vector2 = Vector2.DOWN
var last_direction_name: StringName = &"down"
var movement_enabled := true
var guided_walk := false
@onready var _footstep := AudioStreamPlayer.new()
const WALK_SPEED := 128.0
var _stride := preload("res://scripts/stride.gd").new()
const STONE := preload("res://assets/audio/footfall.wav")
const SOUNDS := {
	&"stone": STONE,
	&"wood": preload("res://assets/audio/step_wood.wav"),
	&"leaves": preload("res://assets/audio/step_leaves.wav"),
	&"water": preload("res://assets/audio/step_puddle.wav"),
	&"soil": preload("res://assets/audio/step_soil.wav"),
	&"grass": preload("res://assets/audio/step_grass.wav"),
	&"gravel": preload("res://assets/audio/step_gravel.wav"),
}
const LEVEL_DB := {&"grass": -11.0, &"soil": -9.5, &"gravel": -10.5, &"water": -3.0, &"leaves": -13.0}
var _ground := preload("res://scripts/ground_surface.gd").new()
var _prop_scale: Vector2
@onready var _lantern := preload("res://scripts/carried_lamp.gd").new()


func _ready() -> void:
	_prop_scale = animated_sprite.scale * 0.15
	animated_sprite.position = Vector2.ZERO
	animated_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	animated_sprite.stop()
	var level := get_node_or_null("../..")
	if level == null:
		level = get_parent()
	_ground.bind(level)
	_lantern.name = "CarriedLamp"
	_lantern.scale = _prop_scale
	add_child(_lantern)
	_footstep.bus = &"Footsteps"
	_footstep.stream = STONE
	add_child(_footstep)
	_stride.rest(animated_sprite, last_direction_name)


func _physics_process(delta: float) -> void:
	if not movement_enabled and not guided_walk:
		velocity = Vector2.ZERO
		_stride.rest(animated_sprite, last_direction_name)
		return

	var input_direction := Vector2(
		Input.get_action_strength("move_right") - Input.get_action_strength("move_left"),
		Input.get_action_strength("move_down") - Input.get_action_strength("move_up")
	)

	if guided_walk:
		input_direction = Vector2.RIGHT
	if input_direction != Vector2.ZERO:
		last_direction = input_direction.normalized()
		last_direction_name = _get_direction_name(last_direction)
	var walking := guided_walk or Input.is_action_pressed(&"walk")
	velocity = input_direction.normalized() * (minf(WALK_SPEED, speed) if walking else speed)
	move_and_slide()
	var travel_speed := get_real_velocity().length()
	if travel_speed <= 8.0 or input_direction == Vector2.ZERO:
		_stride.rest(animated_sprite, last_direction_name, delta)
		return

	var running := not walking and travel_speed > WALK_SPEED * 1.2
	if _stride.advance(animated_sprite, last_direction_name, get_position_delta().length(), running):
		var kind := land_step(global_position, animated_sprite)
		var step: AudioStream = SOUNDS.get(kind, STONE)
		if _footstep.stream != step:
			_footstep.stream = step
		_footstep.volume_db = step_level_db(kind)
		if not running:
			_footstep.volume_db -= 3.5
		_footstep.pitch_scale = randf_range(.94,1.05) * (.97 if _stride.phase < 1.0 else 1.03)
		_footstep.play()


func step_level_db(kind: StringName) -> float:
	return LEVEL_DB.get(kind, -8.0)


# Escort and player share a surface lookup, but have separate sound emitters.
func land_step(feet: Vector2, pose: AnimatedSprite2D = null) -> StringName:
	var offset := _stride.sole_offset(pose) if pose else Vector2.ZERO
	var kind := _ground.at(feet, offset)
	if kind == &"water":
		_ground.ripple(feet + offset)
	return kind


func set_movement_enabled(value: bool) -> void:
	guided_walk = false
	movement_enabled = value
	if movement_enabled:
		return

	velocity = Vector2.ZERO
	_stride.rest(animated_sprite, last_direction_name)


func face_inspection(point: Vector2) -> void:
	if not movement_enabled or guided_walk:
		return
	var offset := point - global_position
	var axis := maxf(absf(offset.x), absf(offset.y))
	# On a diagonal either profile can work. Keep a pose already facing the prop.
	var facing := last_direction_name
	var along := offset.x if facing == &"right" else -offset.x
	if facing in [&"up", &"down"]:
		along = offset.y if facing == &"down" else -offset.y
	if along < 0.8 * axis:
		if absf(offset.x) >= absf(offset.y):
			facing = &"right" if offset.x > 0.0 else &"left"
		else:
			facing = &"down" if offset.y > 0.0 else &"up"
	face_direction(facing)


func face_direction(direction_name: StringName) -> void:
	if direction_name != &"down" and direction_name != &"up" and direction_name != &"left" and direction_name != &"right":
		return

	velocity = Vector2.ZERO
	last_direction_name = direction_name
	match direction_name:
		&"left":
			last_direction = Vector2.LEFT
		&"right":
			last_direction = Vector2.RIGHT
		&"up":
			last_direction = Vector2.UP
		_:
			last_direction = Vector2.DOWN
	_stride.rest(animated_sprite, last_direction_name)
	# A dialogue can pause the tree before the lamp gets its next frame.
	if _lantern != null and _lantern.visible:
		_lantern.align_grip()


func _get_direction_name(direction: Vector2) -> StringName:
	# Diagonal movement keeps its full vector, but uses the side profile.
	if not is_zero_approx(direction.x):
		return &"left" if direction.x < 0.0 else &"right"
	return &"up" if direction.y < 0.0 else &"down"


func _draw() -> void:
	# A short inspection step can offset the sprite from its fixed collision body.
	draw_set_transform(animated_sprite.position, 0., _prop_scale * Vector2(1.,.32))
	draw_circle(Vector2.ZERO,82.,Color(.045,.04,.03,.17))
	draw_circle(Vector2.ZERO,58.,Color(.035,.03,.025,.25))
