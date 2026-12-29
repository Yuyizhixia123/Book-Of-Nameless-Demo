extends RefCounted

# Resolve at foot contact, in each patch's local space. No viewport or map-name tests.
var _base: StringName
var _patches: Array[Node2D] = []
var _water: Sprite2D
var _waves := {}

func bind(level: Node) -> void:
	_base = level.get_meta(&"surface", &"wood" if level.is_in_group("wood_floor") else &"stone")
	_patches.clear()
	for node in level.get_tree().get_nodes_in_group(&"footing"):
		if level.is_ancestor_of(node):
			_patches.append(node)
	_patches.sort_custom(func(a, b): return a.get_meta(&"priority", 0) > b.get_meta(&"priority", 0))


func at(feet: Vector2, water_offset := Vector2.ZERO) -> StringName:
	_water = null
	for patch in _patches:
		if not is_instance_valid(patch) or not patch.is_visible_in_tree():
			continue
		var local := patch.to_local(feet)
		if patch is Line2D:
			var distance := _line_distance(patch, local)
			if distance > 0.82:
				continue
			if distance > 0.54 and patch.has_meta(&"shoulder"):
				return patch.get_meta(&"shoulder")
		elif patch is Polygon2D:
			if patch.get_meta(&"footprint", &"") == &"drift":
				if (local / Vector2(191, 55)).length_squared() > 1.0:
					continue
			elif not Geometry2D.is_point_in_polygon(local, patch.polygon):
				continue
		elif patch is Sprite2D:
			var footprint: StringName = patch.get_meta(&"footprint", &"oval")
			if footprint == &"water":
				local = patch.to_local(feet + water_offset)
			var rect: Rect2 = patch.get_rect()
			if not rect.has_point(local):
				continue
			match footprint:
				&"oval":
					if ((local - rect.get_center()) / rect.size).length() > 0.425:
						continue
				&"pixels":
					if not patch.is_pixel_opaque(local):
						continue
				&"water":
					var q := (local - rect.get_center()) * 2.0 / rect.size
					var seed_value: float = patch.material.get_shader_parameter(&"seed")
					var bank := q.length() + 0.09 * sin(q.x * 8.0 + seed_value) + 0.067 * sin(q.y * 11.0 + q.x * 4.0)
					if bank > 0.8:
						continue
					_water = patch
		else:
			continue
		return patch.get_meta(&"surface")
	return _base


func _line_distance(line: Line2D, p: Vector2) -> float:
	var path := line.points
	var closest := INF
	for i in range(1, path.size()):
		var projected := Geometry2D.get_closest_point_to_segment(p, path[i-1], path[i])
		closest = minf(closest, projected.distance_squared_to(p))
	return sqrt(closest) * 2.0 / maxf(1.0, line.width)


func ripple(feet: Vector2) -> void:
	if not is_instance_valid(_water):
		return
	var pool := _water
	var rect := pool.get_rect()
	# The next step often lands before the last ring has faded. Carry the
	# previous wave forward on this puddle's new clock, even when walking back.
	var previous := Vector3(0.5, 0.5, 1.0)
	var wave: Tween = _waves.get(pool)
	if wave and wave.is_valid():
		var point: Vector2 = pool.get_instance_shader_parameter(&"impact")
		previous = Vector3(point.x, point.y, pool.get_instance_shader_parameter(&"age"))
		wave.kill()
	pool.set_instance_shader_parameter(&"previous_step", previous)
	pool.set_instance_shader_parameter(&"impact", (pool.to_local(feet) - rect.position) / rect.size)
	pool.set_instance_shader_parameter(&"age", 0.0)
	wave = pool.create_tween()
	_waves[pool] = wave
	wave.tween_method(func(t: float): pool.set_instance_shader_parameter(&"age", t), 0.0, 1.0, 0.54)
