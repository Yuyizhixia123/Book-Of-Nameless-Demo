extends Node2D

const COVER := preload("res://scripts/cover.gdshader")
# Stay inside the silhouette. A sleeve brushing the eaves should not open
# a second hole once the head and torso have already cleared the corner.
const PROBES := [
	Vector2(0, -42), Vector2(-3, -36), Vector2(3, -36),
	Vector2(0, -31), Vector2(-3, -24), Vector2(3, -24),
	Vector2(0, -20), Vector2(0, -12), Vector2(0, -5),
]

class Cover:
	var art: Sprite2D
	var bounds: Rect2
	var material: ShaderMaterial
	var canopy: bool
	var anticipate: bool
	var deciduous := false
	var phase := 0.0
	var upper_only: bool
	var reveal_area: Polygon2D
	var amount := 0.0

	func _init(sprite: Sprite2D) -> void:
		art = sprite
		bounds = sprite.global_transform * sprite.get_rect()
		canopy = art.get_meta(&"canopy", false)
		anticipate = canopy or art.get_meta(&"early_reveal", false)
		upper_only = art.get_meta(&"upper_body_only", false)
		reveal_area = art.get_node_or_null(^"RevealArea") as Polygon2D
		# A bar can carry hanging cloth below the bar texture. Include its full
		# reveal area in the quick bounds check before sampling the head.
		if reveal_area:
			for point in reveal_area.polygon:
				bounds = bounds.expand(reveal_area.to_global(point))
		# Leave distant foliage on the shared canvas material.
		if canopy:
			var tree := str(art.get_parent().name)
			deciduous = not tree.begins_with("Spruce") and not tree.begins_with("Cypress")
			phase = bounds.position.dot(Vector2(.004, .002))
			bounds = bounds.grow(5.0)
			return
		_prepare_material()
		art.material = material
		for layer in art.get_parent().get_children():
			if layer.name.begins_with("WindowGlow"):
				layer.material = material
			elif layer.name == &"FieldHouseLight":
				for pane in layer.get_children():
					pane.material = material

	func _prepare_material() -> void:
		material = ShaderMaterial.new()
		material.shader = COVER
		material.set_shader_parameter(&"upper_body_only", upper_only)
		if art.has_meta(&"reveal_strength"):
			material.set_shader_parameter(&"reveal_strength", art.get_meta(&"reveal_strength"))
		if art.has_meta(&"reveal_radius"):
			material.set_shader_parameter(&"reveal_radius", art.get_meta(&"reveal_radius"))

	func coverage(feet: Vector2, unit: float) -> float:
		if feet.y >= art.get_parent().global_position.y or not art.is_visible_in_tree():
			return 0.0
		if not bounds.intersects(Rect2(feet - Vector2(10, 46) * unit, Vector2(20, 46) * unit)):
			return 0.0
		# A continuous area avoids flicker between isolated pixels along a roof ridge or between leaves.
		if reveal_area:
			var head := reveal_area.to_local(feet + Vector2.UP * 31.0 * unit)
			return 1.0 if Geometry2D.is_point_in_polygon(head, reveal_area.polygon) else 0.0
		var left := false
		var right := false
		for probe in PROBES:
			if upper_only and probe.y > -30:
				break
			if art.is_pixel_opaque(art.to_local(feet + probe * unit)):
				if probe.x == 0:
					return 1.0
				left = left or probe.x < 0
				right = right or probe.x > 0
		return 1.0 if left and right else 0.0

	func update(feet: Vector2, unit: float, delta: float, ahead: Vector2) -> void:
		var target := coverage(feet, unit)
		# Only start the fade early. The opening stays on the current sprite.
		if target == 0.0 and anticipate and not ahead.is_zero_approx() \
				and bounds.has_point(feet + ahead + Vector2.UP * 34.0 * unit) \
				and feet.y < art.get_parent().global_position.y:
			target = coverage(feet + ahead, unit)
		if target == 0.0 and amount == 0.0:
			return
		amount = move_toward(amount, target, delta * 8.0)
		if canopy:
			if amount == 0.0:
				art.material = null
				return
			if material == null:
				_prepare_material()
			if art.material != material:
				art.material = material
		material.set_shader_parameter(&"feet", feet)
		material.set_shader_parameter(&"pixel_scale", unit)
		material.set_shader_parameter(&"reveal", amount)


# A few leaves travel from a nearby deciduous crown to its own patch of ground.
class FallingLeaves extends Node2D:
	var leaves: Array[Dictionary] = []
	var cooldown := 0.0

	func drop(bounds: Rect2) -> void:
		cooldown = randf_range(0.82, 2.3)
		var start := bounds.position + bounds.size * Vector2(randf_range(.25,.75), .35)
		leaves.append({"start": start, "distance": bounds.size.y * .67,
			"phase": randf() * TAU, "age": 0.0})

	func _process(delta: float) -> void:
		cooldown -= delta
		if leaves.is_empty():
			return
		for i in range(leaves.size() - 1, -1, -1):
			leaves[i].age += delta / 3.9
			if leaves[i].age >= 1.0:
				leaves.remove_at(i)
		queue_redraw()

	func _draw() -> void:
		for leaf in leaves:
			var t: float = leaf.age
			var swing := sin(t * 15.0 + float(leaf.phase))
			var p: Vector2 = leaf.start + Vector2(65.0 * t + 31.0 * swing, leaf.distance * t)
			var hue := Color("bd9848")
			hue.a = smoothstep(0, .14, t) * (1.0 - smoothstep(.83, 1.0, t))
			draw_rect(Rect2(p.round(), Vector2(7, 4)), hue)
			draw_rect(Rect2(p.round() + Vector2(signf(swing)*4,-3), Vector2(5, 3)), hue.lightened(.23))


var _wind_time := 0.0
var _fall: FallingLeaves
var _covers: Array[Cover] = []
@onready var _actor: CharacterBody2D = $"../YSortObjects/Player"
@onready var _sprite: AnimatedSprite2D = _actor.get_node("AnimatedSprite2D")

func _ready() -> void:
	for art in $"../YSortObjects".find_children("*", "Sprite2D", true, false):
		if art.material == null and (art.get_meta(&"canopy", false) or art.get_meta(&"occluder", false)):
			_covers.append(Cover.new(art))
	# Preview instances can be freed before entering the tree. Only create an
	# owned emitter in levels with a deciduous canopy.
	if _covers.any(func(c: Cover) -> bool: return c.deciduous):
		_fall = FallingLeaves.new()
		_fall.z_as_relative = false
		_fall.z_index = 1
		add_child(_fall)
		_fall.global_transform = Transform2D.IDENTITY
	set_process(not _covers.is_empty())

func _process(delta: float) -> void:
	var player := _actor.global_position
	var unit := absf(_sprite.global_scale.y)
	var ahead := Vector2.ZERO
	if not _actor.velocity.is_zero_approx():
		ahead = (_actor.get_real_velocity() * 0.10).limit_length(32.0)
	_wind_time += delta
	var source: Cover
	var count := 0
	for cover in _covers:
		if cover.canopy and cover.bounds.get_center().distance_squared_to(player) < 2300000.0:
			var gust := sin(_wind_time * 1.38 + cover.phase) + .37 * sin(_wind_time * 2.9 + cover.phase)
			cover.art.skew = gust * (.006 if cover.deciduous else .003)
			if cover.deciduous and _fall.cooldown <= 0 and cover.bounds.intersects(Rect2(player-Vector2(895,470), Vector2(1790,940))):
				count += 1
				if randi_range(1, count) == 1:
					source = cover
		cover.update(player, unit, delta, ahead)
	if source:
		_fall.drop(source.bounds)
