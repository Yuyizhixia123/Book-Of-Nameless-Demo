extends RefCounted

# A few steps into reach during F dialogue. The physics body never leaves its
# position, so test the full path in advance, including the other person's feet.
var path := Curve2D.new()
var sign_x := 1.0
var distance := 0.0
var _player: CharacterBody2D
var _hero: AnimatedSprite2D
var _stride := preload("res://scripts/stride.gd").new()


func begin(player: CharacterBody2D, other: CharacterBody2D, gap: float, opposite := false) -> bool:
	_player = player
	_hero = player.get_node("AnimatedSprite2D")
	var start := player.global_position
	var base := other.global_position
	var side := Vector2.RIGHT if start.x >= base.x else Vector2.LEFT
	if opposite:
		side = -side
	var goal := base + side * gap + Vector2.DOWN * 5.0
	sign_x = -side.x
	path.add_point(start)
	if not _clear(start, goal):
		var arc := ((start - base).normalized() + side).normalized()
		for turn in [base + arc * 103.0, Vector2(goal.x, start.y), Vector2(start.x, goal.y), base + arc * 89.0, base + arc * 81.0]:
			if _clear(start, turn) and _clear(turn, goal):
				path.add_point(turn)
				break
		if path.point_count == 1:
			return false
	path.add_point(goal)
	return true


func _clear(from: Vector2, to: Vector2) -> bool:
	var xform := _player.global_transform
	xform.origin = from
	return not _player.test_move(xform, to - from)


func move_to(next_distance: float) -> void:
	var next := path.sample_baked(next_distance) if next_distance > 0.0 else _player.global_position
	var offset := _player.to_local(next)
	var move := offset - _hero.position
	_hero.position = offset
	_player.queue_redraw()
	if move.length_squared() > 0.01:
		var facing := &"left" if move.x < 0 else &"right"
		if absf(move.y) > 2.0 * absf(move.x):
			facing = &"up" if move.y < 0 else &"down"
		# Facing the other person restarts idle playback at the far end.
		# On the way back, only distance should drive the frame.
		if _hero.is_playing():
			_hero.pause()
		_player.last_direction_name = facing
		_stride.advance(_hero, facing, move.length() * _player.scale.x, false)
	distance = next_distance
