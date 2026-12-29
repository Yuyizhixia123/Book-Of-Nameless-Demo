extends RefCounted

# A paused interaction can show the shopkeeper taking two or three steps.
# Keep collision bodies and the patrol exactly where the player found them.
var _body: CharacterBody2D
var _sprite: AnimatedSprite2D
var _stride := preload("res://scripts/stride.gd").new()


func can_visit(body: CharacterBody2D, visitor: CharacterBody2D, guest_stop: Vector2, stops: PackedVector2Array) -> bool:
	_body = body
	_sprite = body.get_node("AnimatedSprite2D")
	var feet: CollisionShape2D = body.get_node("Feet")
	var space := body.get_world_2d().direct_space_state
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = feet.shape
	query.collision_mask = body.collision_mask
	# The visitor always moves first. Test against the new mark, not the
	# paused body at the starting point which may be in the middle of the path.
	query.exclude = [body.get_rid(), visitor.get_rid()]
	var start := body.global_position
	for stop in stops:
		if start.is_equal_approx(stop):
			continue
		var nearest := Geometry2D.get_closest_point_to_segment(guest_stop, start, stop)
		if nearest.distance_to(guest_stop) < 78.:
			return false
		var transform := feet.global_transform
		transform.origin += start - body.global_position
		query.transform = transform
		query.motion = Vector2.ZERO
		if not space.intersect_shape(query, 1).is_empty():
			return false
		query.motion = stop - start
		if space.cast_motion(query)[0] < 1.0:
			return false
		start = stop
	return true


func walk_to(goal: Vector2, travel: float) -> bool:
	var here := _sprite.global_position
	var next := here.move_toward(goal, travel)
	var move := next - here
	if move.length_squared() > .0001:
		var facing := &"left" if move.x < 0 else &"right"
		if absf(move.y) > 2.0 * absf(move.x):
			facing = &"up" if move.y < 0 else &"down"
		if _sprite.is_playing():
			_sprite.pause()
		_stride.advance(_sprite, facing, move.length(), false)
		_sprite.global_position = next
		_body.queue_redraw()
	return next.is_equal_approx(goal)


func restore(visitor: CharacterBody2D) -> void:
	_sprite.position = Vector2.ZERO
	_sprite.show()
	_body.queue_redraw()
	_body.face_visitor(visitor)
