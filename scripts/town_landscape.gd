extends "res://scripts/outdoor_props.gd"

var _streets := AStar2D.new()
var _crossings := {}
var _lane_bends: Dictionary[Vector2, bool] = {}
@onready var _walker: CharacterBody2D = $"../YSortObjects/Player"
@onready var _arrival: Node = $"../PrologueTownIntro"
@onready var _escort: CharacterBody2D = $"../YSortObjects/Green"
@onready var _window: Node2D = $"../YSortObjects/AbandonedManor01/FieldHouseLight"

@onready var _door = $"../Interactables/FieldHouse"

func _ready() -> void:
	super()

	# Use the same bends as the paving between the south street apple trees.
	var lane := $Roads/Street007 as Line2D
	var bends := lane.points
	var south := lane.to_global(bends[0])
	var corner := lane.to_global(bends[1])
	var north := lane.to_global(bends[-1])
	var mail := $Roads/MailWalk as Line2D

	# Junctions follow the walkable side of steps and shop fronts.
	_street([-1400,651,-570,686,480,650,950,695,1420,695,2598,750,2820,755,3426,662,north.x,north.y,4300,645,4950,230])
	_street([2598,750,2598,594])
	_street([4300,645,4170,-145,4080,-710,4050,-1750,4058,-2050,4058,-2290,4257,-2490,970,-2760,-300,-2290,-315,-1040,-350,-495,-570,686])
	_street([-350,-495,-970,-540])
	_street([1420,695,1550,-535,2710,-458,2847,-483.2,3121,-533.6,4080,-710])
	_street([-570,686,-637,2050,-310,2102,92,2139,465,2120,985,1984,2150,1960,south.x,south.y,3760,1920,4800,1695])
	_street(_lane_points(lane))
	# Join at the original main road samples to keep turns clear of the library steps.
	_street([2847,-483.2] + _lane_points(mail) + [3426,662])
	# The post office forecourt opens onto the road in both directions.
	var apron := mail.to_global(mail.points[1])
	_street([apron.x,apron.y,3121,-533.6])
	# Both exits of the T-junction are open. A southbound player can turn east here.
	_street([corner.x,corner.y,3760,1920])
	_street([950,695,985,1984])
	_street([4300,645,4420,1150,4800,1695,5715,1585,6520,1700,7255,2150,7700,2170])

	_street([5715,1585,5450,2096,5456,2536,5821,2560])
	_street([4257,-2490,4980,-2490,5506,-2616,6615,-2908,7229,-2933,7390,-3040])
	_street([7390,-3040,7318,-2810,7315,-2550,7106,-2170,7074,-1870,6940,-1620,6610,-1460,6440,-1240,6195,-1030,6124,-686,6203,-240,6145,100])
	_street([4080,-710,4592,-466,4705,-300,4940,-178])
	# Pass south of the clock tower bench before rejoining the main street.
	_street([4170,-145,4610,-115,4705,-300])
	_street([4950,230,4940,-178,5289,-32,5487,-11,5760,-15,6145,100,6140,614,5740,1180,5715,1585])

	_door.interacted.connect(_enter_field_house)
	StoryState.flag_changed.connect(_sync_window)
	StoryState.debug_checkpoint_applied.connect(_sync_window)
	StoryState.story_reset.connect(_sync_window)
	_sync_window()

func _sync_window(_id = null, _value = null) -> void:
	_window.visible = StoryState.is_complete(&"chapter1_complete")
	_door.delegate_interaction_to_signal = _window.visible
	if _window.visible:
		_door.prompt_text = "F  进屋"
	elif StoryState.is_complete(&"chapter1_lodging_granted"):
		_door.prompt_text = "F  开门"
	else:
		_door.prompt_text = "F  看门牌"


func _enter_field_house(_actor: Node) -> void:
	if StoryState.is_complete(&"chapter1_complete") and not SceneTransitionState.is_transition_locked():
		SceneTransitionState.transition_to.call_deferred("res://scenes/FieldHouseInterior.tscn", &"Entrance")


# Use the authored curves, including the narrow gap beside the mail cart.
func _lane_points(lane: Line2D) -> Array:
	var road := []
	var points := lane.points
	var turns: PackedInt32Array = lane.get_meta(&"guide_bends", PackedInt32Array())
	for i in points.size():
		var world := lane.to_global(points[i])
		if turns.has(i):
			_lane_bends[world] = true
		road.append(world.x)
		road.append(world.y)
	return road


# Densify the segments so the nearest point also works halfway down a long street.
func _street(coords: Array) -> void:
	var previous := -1
	for i in range(0,coords.size(),2):
		var point := Vector2(coords[i],coords[i+1])
		if not _crossings.has(point):
			var id := _streets.get_available_point_id()
			_streets.add_point(id,point)
			_crossings[point] = id
		var next: int = _crossings[point]
		if previous >= 0:
			var start := _streets.get_point_position(previous)
			var steps := ceili(start.distance_to(point)/150.)
			for j in range(1,steps):
				var mid := _streets.get_available_point_id()
				_streets.add_point(mid,start.lerp(point,float(j)/steps))
				_streets.connect_points(previous,mid)
				previous = mid
			_streets.connect_points(previous,next)
		previous = next


# Test the player's footprint, including a keyboard player's first few
# steps along the nearest cardinal or diagonal.
func _can_walk_to(origin: Vector2, point: Vector2, street := false) -> bool:
	var motion := point - origin
	var from := _walker.global_transform
	from.origin = origin
	var axis := Vector2.RIGHT.rotated(snappedf(motion.angle(), PI / 4.0))
	var first := axis * minf(motion.length(), 70.0)
	if street and _arrival.is_physics_processing():
		# Green yields to the visitor on his way to the clock. Ignore him
		# only in the route preview, never in the player's own movement.
		var probe := PhysicsTestMotionParameters2D.new()
		probe.from = from
		probe.margin = _walker.safe_margin
		probe.exclude_bodies = [_escort.get_rid()]
		probe.motion = motion
		if PhysicsServer2D.body_test_motion(_walker.get_rid(), probe):
			return false
		probe.motion = first
		return not PhysicsServer2D.body_test_motion(_walker.get_rid(), probe)
	return not _walker.test_move(from, motion) and not _walker.test_move(from, first)


func next_turn(origin: Vector2, target: Vector2, approach: float = 28.0) -> Vector2:
	var distance := origin.distance_to(target)
	if distance <= 125.0 or (distance < 550.0 and _can_walk_to(origin, target.move_toward(origin, approach))):
		return target
	var path := _streets.get_point_path(_streets.get_closest_point(origin), _streets.get_closest_point(target))
	# Point to a usable bend before taking a shortcut through a shop front.
	var lead := 0
	while lead + 1 < path.size() and origin.distance_to(path[lead]) < 335.0:
		# Take the tight bend beside the lamp before aiming across the square.
		if lead > 0 and _lane_bends.has(path[lead]) and origin.distance_to(path[lead]) >= 130.0:
			break
		lead += 1
	for i in range(lead, -1, -1):
		if origin.distance_to(path[i]) > 38.0 and _can_walk_to(origin, path[i], true):
			return path[i]
	return _rejoin_street(origin, path, lead, target)


# When even the nearest street sample is behind a railing or a resident,
# look for one short, walkable turn back onto the existing route. Only do
# this if all the ordinary bearings failed. The same footprint and eight
# keyboard directions apply on both sides of the bend.
func _rejoin_street(origin: Vector2, path: PackedVector2Array, lead: int, target: Vector2) -> Vector2:
	var best := target
	var cost := INF
	for reach in [80.0, 144.0]:
		for axis in 8:
			var turn := origin + Vector2.from_angle(axis * PI / 4.0) * float(reach)
			if not _can_walk_to(origin, turn, true):
				continue
			var length: float = reach
			for i in range(lead, -1, -1):
				var trial := length + turn.distance_to(path[i])
				if trial < cost and _can_walk_to(turn, path[i], true):
					best = turn
					cost = trial
				if i > 0:
					length += path[i].distance_to(path[i - 1])
		if cost < INF:
			break
	return best
