extends RefCounted

# Distances are in sheet pixels. Frames 0 and 4 are opposite foot contacts.
const WALK_STEP := 14.0
const RUN_STEP := 28.0
const TURN_GRACE := 0.08
const POSE_HOLD := 0.02
var phase := 0.0
var moving := false
var _stopped_for := INF


# Supply delta for a natural stop. A scripted pose or interaction ends the stride.
func rest(sprite: AnimatedSprite2D, facing: StringName, delta := 0.0) -> void:
	_stopped_for = _stopped_for + delta if delta > 0.0 else INF
	moving = false
	# Don't flash a single idle frame between two movement keys.
	if _stopped_for <= POSE_HOLD and String(sprite.animation).ends_with("_" + String(facing)):
		return
	var idle := StringName("idle_" + String(facing))
	if sprite.animation != idle or not sprite.is_playing():
		sprite.play(idle)


func advance(sprite: AnimatedSprite2D, facing: StringName, distance: float, run: bool) -> bool:
	if not moving:
		sprite.pause()
		if _stopped_for > TURN_GRACE:
			phase = 0.65
		_stopped_for = 0.0
		moving = true
	var last_foot := floori(phase)
	var step := RUN_STEP if run else WALK_STEP
	var pixel_size := maxf(0.01, absf(sprite.global_scale.y))
	phase = fposmod(phase + distance / (step * pixel_size), 2.0)
	var action := StringName(("run_" if run else "walk_") + String(facing))
	if sprite.animation != action:
		sprite.animation = action
	sprite.frame = floori(phase * 4.0) % 8
	return last_foot != floori(phase)


# On the 48 × 60 actor sheets frames 0 and 4 plant opposite boots. Only
# the lead boot hits the water, even with a sideways pose on a diagonal.
func sole_offset(sprite: AnimatedSprite2D) -> Vector2:
	var side := -1.0 if sprite.frame < 4 else 1.0
	var offset: Vector2
	match sprite.animation:
		&"walk_right", &"run_right":
			offset = Vector2(8, 0)
		&"walk_left", &"run_left":
			offset = Vector2(-8, 0)
		&"walk_down", &"run_down":
			offset = Vector2(3 * side, 1)
		&"walk_up":
			offset = Vector2(-3 * side, -2)
		&"run_up":
			offset = Vector2(-3 * side, -5)
	return offset * sprite.global_scale
