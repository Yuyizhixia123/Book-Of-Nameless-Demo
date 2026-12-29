extends CharacterBody2D

signal foot_landed

@export var speed: float = 100.0
@export var wait_time: float = 0.35
@export var attentive := false
@export var use_random_wander: bool = false
@export var wander_radius: float = 120.0
@export var min_walk_distance: float = 32.0
@export var max_walk_distance: float = 96.0
@export var min_idle_time: float = 1.2
@export var max_idle_time: float = 3.2
@export var min_walk_time: float = 0.35
@export var max_walk_time: float = 1.2
@export var target_reached_distance: float = 6.0
@export var patrol_offsets: PackedVector2Array = [
	Vector2(0, -42),
	Vector2(70, -42),
	Vector2(70, 42),
	Vector2(0, 42),
	Vector2(-70, 42),
	Vector2(-70, -42),
]

@onready var animated_sprite: AnimatedSprite2D = $AnimatedSprite2D

var _stride := preload("res://scripts/stride.gd").new()
var _last_position: Vector2
var _walking := false
var _running := false
var _standing := 0.0
var _watching := false
@onready var _player := get_node_or_null("../Player") as Node2D

const FACING_AXES := {
	&"down": Vector2.DOWN, &"up": Vector2.UP,
	&"right": Vector2.RIGHT, &"left": Vector2.LEFT,
}

enum WanderState { IDLE, WALK }

var _patrol_points: PackedVector2Array
var _target_index: int = 0
var _wait_remaining: float = 0.0
var _last_direction_name: StringName = &"down"
var _home_position: Vector2
var _wander_target: Vector2
var _wander_timer: float = 0.0
var _wander_state: WanderState = WanderState.IDLE
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	_last_position = global_position
	_home_position = global_position
	_wander_target = _home_position
	_rng.randomize()

	if patrol_offsets.is_empty():
		patrol_offsets = PackedVector2Array([Vector2.ZERO])

	for offset in patrol_offsets:
		_patrol_points.append(global_position + offset)

	if use_random_wander:
		_start_wander_idle()

	_play_direction_animation(&"idle", _last_direction_name)
	animated_sprite.set_frame_and_progress(_rng.randi_range(0, 2), _rng.randf())


func face_direction(direction_name: StringName) -> void:
	if direction_name not in [&"up", &"down", &"left", &"right"]:
		return
	_last_direction_name = direction_name
	velocity = Vector2.ZERO
	_play_direction_animation(&"idle", _last_direction_name)


# Called only after a player-initiated conversation actually opens. Keep
# the same diagonal threshold as the approach, including across a counter.
func face_visitor(visitor: Node2D) -> void:
	if not is_instance_valid(visitor) or not visitor.has_method("face_direction"):
		return
	var offset := visitor.global_position - global_position
	if offset.is_zero_approx():
		return
	face_direction(_visitor_facing(offset))
	visitor.face_direction(_get_direction_name(-FACING_AXES[_last_direction_name]))


func _physics_process(delta: float) -> void:
	if attentive and is_instance_valid(_player):
		var offset := _player.global_position - global_position
		var radius := 196.0 if _watching else 165.0
		if offset.length_squared() < radius * radius:
			if offset.length_squared() > 1.0:
				face_direction(_visitor_facing(offset))
			_watching = true
			return
		if _watching:
			_watching = false
			face_direction(&"down")
			_wait_remaining = wait_time
			if use_random_wander:
				_start_wander_idle()
	if not use_random_wander and _patrol_points.size() == 1:
		return
	if use_random_wander:
		_update_random_wander(delta)
		return

	if _patrol_points.is_empty():
		return

	if _wait_remaining > 0.0:
		_wait_remaining = maxf(_wait_remaining - delta, 0.0)
		if attentive and _wait_remaining < wait_time - 0.6:
			_last_direction_name = &"down"
		velocity = Vector2.ZERO
		_play_direction_animation(&"idle", _last_direction_name)
		return

	var target_position := _patrol_points[_target_index]
	var offset_to_target := target_position - global_position

	if offset_to_target.length() <= 1.0:
		_target_index = (_target_index + 1) % _patrol_points.size()
		_wait_remaining = wait_time
		velocity = Vector2.ZERO
		_play_direction_animation(&"idle", _last_direction_name)
		return

	var direction := offset_to_target.normalized()
	velocity = direction * minf(speed, offset_to_target.length() / maxf(delta, 0.001))
	move_and_slide()
	if get_position_delta().length_squared() < 0.001:
		_target_index = 0
		_wait_remaining = wait_time
		face_direction(&"down")
		return

	_last_direction_name = _get_direction_name(direction)
	_play_direction_animation(&"walk", _last_direction_name)


func _update_random_wander(delta: float) -> void:
	if wander_radius <= target_reached_distance:
		velocity = Vector2.ZERO
		_play_direction_animation(&"idle", _last_direction_name)
		return

	if _wander_state == WanderState.IDLE:
		_wander_timer = maxf(_wander_timer - delta, 0.0)
		velocity = Vector2.ZERO
		_play_direction_animation(&"idle", _last_direction_name)
		if _wander_timer <= 0.0:
			_start_wander_walk()
		return

	var distance_from_home := global_position.distance_to(_home_position)
	var offset_to_target := _wander_target - global_position
	if distance_from_home > wander_radius:
		offset_to_target = _home_position - global_position

	if offset_to_target.length() <= target_reached_distance or _wander_timer <= 0.0:
		_start_wander_idle()
		return

	var direction := offset_to_target.normalized()
	var movement_speed := minf(speed, offset_to_target.length() / maxf(delta, 0.001))
	velocity = direction * movement_speed
	move_and_slide()

	var home_offset := global_position - _home_position
	if home_offset.length() > wander_radius:
		global_position = _home_position + home_offset.normalized() * wander_radius

	_last_direction_name = _get_direction_name(direction)
	_play_direction_animation(&"walk", _last_direction_name)
	_wander_timer = maxf(_wander_timer - delta, 0.0)


func _start_wander_idle() -> void:
	_wander_state = WanderState.IDLE
	_wander_timer = _rand_range_safe(min_idle_time, max_idle_time)
	velocity = Vector2.ZERO
	_play_direction_animation(&"idle", _last_direction_name)


func _start_wander_walk() -> void:
	_wander_state = WanderState.WALK
	_wander_timer = _rand_range_safe(min_walk_time, max_walk_time)
	_wander_target = _pick_wander_target()


func _pick_wander_target() -> Vector2:
	if global_position.distance_to(_home_position) > wander_radius:
		return _home_position

	var min_distance := minf(min_walk_distance, max_walk_distance)
	var max_distance := maxf(min_walk_distance, max_walk_distance)
	for _attempt in 8:
		var angle := _rng.randf_range(0.0, TAU)
		var distance := _rng.randf_range(min_distance, max_distance)
		var candidate := global_position + Vector2.RIGHT.rotated(angle) * distance
		var home_offset := candidate - _home_position
		if home_offset.length() > wander_radius:
			candidate = _home_position + home_offset.normalized() * wander_radius
		if candidate.distance_to(global_position) > target_reached_distance * 2.0:
			return candidate

	return _home_position


func _rand_range_safe(from: float, to: float) -> float:
	var lower := minf(from, to)
	var upper := maxf(from, to)
	return _rng.randf_range(lower, upper)


func _visitor_facing(offset: Vector2) -> StringName:
	var next := _get_direction_name(offset)
	if not _watching or next == _last_direction_name:
		return next
	# Give a visitor near the diagonal room to shuffle without flipping the pose.
	var previous_axis: Vector2 = FACING_AXES[_last_direction_name]
	if previous_axis.dot(offset) >= 0.8 * maxf(absf(offset.x), absf(offset.y)):
		return _last_direction_name
	return next


func _get_direction_name(direction: Vector2) -> StringName:
	if absf(direction.x) >= absf(direction.y):
		if direction.x < 0.0:
			return &"left"
		return &"right"

	if direction.y < 0.0:
		return &"up"
	return &"down"


func _play_direction_animation(state: StringName, direction_name: StringName) -> void:
	_last_direction_name = direction_name
	_running = state == &"run" and animated_sprite.sprite_frames.has_animation(&"run_down")
	_walking = state in [&"walk", &"run"]
	if not _walking:
		_stride.rest(animated_sprite, direction_name)


# Escort scenes move Green directly, with physics disabled. Track displacement
# in both modes, ignoring teleports and gaps between consecutive physics ticks.
func _process(delta: float) -> void:
	var distance := global_position.distance_to(_last_position)
	_last_position = global_position
	if not _walking or distance > 64.0:
		_standing = 0.0
		return
	if distance < 0.001:
		_standing += delta
		if _standing > 0.09:
			_stride.rest(animated_sprite, _last_direction_name)
		return
	_standing = 0.0
	if _stride.advance(animated_sprite, _last_direction_name, distance, _running):
		foot_landed.emit()


func _draw() -> void:
	draw_set_transform($AnimatedSprite2D.position, 0.0, $AnimatedSprite2D.scale * Vector2(1.0, 0.32))
	draw_circle(Vector2.ZERO, 12.0, Color(0.04, 0.03, 0.02, 0.18))
	draw_circle(Vector2.ZERO, 8.0, Color(0.04, 0.03, 0.02, 0.23))
