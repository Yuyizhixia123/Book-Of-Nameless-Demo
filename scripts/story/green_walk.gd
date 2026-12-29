extends RefCounted

# The station exit and town patrol hand control back while Green is walking.
# Keep this route with the scene. No timers or callbacks survive a map change.
var _guard: CharacterBody2D
var _visitor: CharacterBody2D
var _speed: float
var _route: Array[Vector2]
var _detour: Array[Vector2] = []


func _init(guard: CharacterBody2D, visitor: CharacterBody2D, speed: float, points: Array[Vector2]) -> void:
	_guard = guard
	_visitor = visitor
	_speed = speed
	_route = points


func on_last_leg() -> bool:
	return _route.size() == 1


# Let the visitor occupy a destination without pushing them out of the way.
func try_stop_at(spot: Vector2) -> bool:
	if _visitor.global_position.distance_to(spot) <= 82.0 or not _clear(_guard.global_position, spot):
		return false
	_route[0] = spot
	_detour.clear()
	return true


func advance(delta: float, final_approach := false) -> bool:
	var here := _guard.global_position
	var player := _visitor.global_position
	if not final_approach and player.distance_to(here) <= 240.0:
		if _crossing(here, player):
			_detour.clear()
			_guard.face_direction(_guard._get_direction_name(player - here))
			return false
		# Someone who has just overtaken us may stop on the way back to
		# the main route. Check the next pace before making contact.
		if not _detour.is_empty() and here.distance_to(player) < 110.0:
			if not _clear(here, here.move_toward(_detour.front(), 36.0)):
				_detour.clear()
		if _detour.is_empty() and player.distance_to(here) <= 210.0:
			_make_room(here, player)
	var path := _route if _detour.is_empty() else _detour
	var motion: Vector2 = path.front() - here
	if motion.length() <= 0.1:
		path.pop_front()
		return _route.is_empty()
	var hit := _guard.move_and_collide(motion.limit_length(_speed * delta))
	if hit:
		# A moving visitor can change direction after the first test.
		_detour.clear()
		_guard.face_direction(_guard._get_direction_name(player - here))
	else:
		_guard._play_direction_animation(&"walk", _guard._get_direction_name(motion))
	return false


func _clear(from: Vector2, to: Vector2) -> bool:
	var start := _guard.global_transform
	start.origin = from
	return not _guard.test_move(start, to - from, null, 1.0)


# If the visitor is running across the route, wait instead of steering
# towards the side they are about to reach.
func _crossing(here: Vector2, player: Vector2) -> bool:
	var axis := here.direction_to(_route.front())
	var across := axis.cross(_visitor.velocity)
	if absf(across) < 0.6 * _visitor.velocity.length() or is_zero_approx(across):
		return false
	var t := -axis.cross(player - here) / across
	if t < -0.19 or t > 0.85:
		return false
	var ahead := axis.dot(player - here + _visitor.velocity * t)
	return ahead > 48.0 and ahead < 102.0 + _speed * maxf(t, 0.0)


func _make_room(here: Vector2, player: Vector2) -> void:
	var target: Vector2 = _route.front()
	var axis := here.direction_to(target)
	var ahead := axis.dot(player - here)
	if ahead <= 0.0:
		# Leave space beside the guard for a player running up from behind.
		if _visitor.velocity.dot(axis) <= _speed:
			return
		if here.distance_to(target) < 270.0:
			if on_last_leg():
				return
			# Near a bend, the follower may keep going straight across it.
			# Yield on the approach, before their boots catch up at the turn.
			var direction := _visitor.velocity.normalized()
			player += direction * direction.dot(target - player)
		else:
			player += axis * (112.0 - ahead)
	if Geometry2D.get_closest_point_to_segment(player, here, target).distance_to(player) > 95.0:
		return
	# When the player stands on a corner, rejoin the following segment.
	var skip := _route.size() > 1 and target.distance_to(player) < 145.0
	if skip:
		target = target.move_toward(_route[1], 210.0)
	else:
		target = here.move_toward(target, here.distance_to(player) + 220.0)
	axis = here.direction_to(target)
	var side := Vector2(-axis.y, axis.x)
	if (player - here).dot(side) > 12.0:
		side = -side
	for lead in [64.0, 104.0]:
		for width in [136.0, 101.0, 84.0]:
			for offset in [side, -side]:
				var pass_by: Vector2 = player + offset * width
				var enter: Vector2 = pass_by - axis * lead
				var leave := pass_by + axis * 64.0
				if _clear(here, enter) and _clear(enter, leave) and _clear(leave, target):
					if skip:
						_route.pop_front()
					_detour.assign([enter, leave, target])
					return
