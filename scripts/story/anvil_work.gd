extends Node2D

# Time, near wrist, hammer angle, carrying hand, weight shift and shears.
# Pick-up and impacts are anchored to the tools, not rounded sprite pixels.
const TAKE := Vector2i(17,-13)
const TAP := Vector2i(14,-12)
const REST := Vector2i(20,-22)
const POSES := [
	[.00,Vector2i(12,-19), 0., Vector2i(12,-19),0,0],
	[.11,Vector2i(14,-16), 0., Vector2i(11,-22),1,0],
	[.22,TAKE, 0., Vector2i(11,-24),2,0],
	[.31,Vector2i(17,-18),-.38,Vector2i(12,-25),2,0],
	[.42,Vector2i(15,-22),-.69,Vector2i(15,-25),1,0],
	[.54,Vector2i(15,-24),-.72,Vector2i(18,-23),1,0],
	[.65,Vector2i(16,-25),-.76,REST,1,0],
	[.74,Vector2i(16,-20),-.42,REST,2,0],
	[.81,TAP,0.,REST,3,0],
	[.88,Vector2i(15,-17),-.30,REST,2,0],
	[1.00,Vector2i(16,-21),-.58,REST,1,0],
	[1.12,Vector2i(15,-25),-.94,REST,0,0],
	[1.23,Vector2i(17,-22),-.54,REST,1,0],
	[1.30,TAP,0.,REST,3,0],
	[1.39,Vector2i(15,-16),-.22,REST,2,0],
	[1.48,Vector2i(17,-19),-.36,Vector2i(17,-24),1,0],
	[1.59,Vector2i(18,-18),-.16,Vector2i(13,-24),1,0],
	[1.70,TAKE,0.,Vector2i(11,-23),2,0],
	[1.80,Vector2i(10,-14),0.,Vector2i(13,-23),1,0],
	[1.93,Vector2i(2,-15),0.,Vector2i(15,-23),0,0],
	[2.04,Vector2i(4,-16),0.,Vector2i(15,-23),1,2],
	[2.16,Vector2i(5,-17),0.,Vector2i(15,-23),1,2],
	[2.24,Vector2i(6,-17),0.,Vector2i(15,-23),2,1],
	[2.33,Vector2i(5,-17),0.,Vector2i(15,-23),1,1],
	[2.43,Vector2i(1,-15),0.,Vector2i(15,-23),0,0],
	[2.52,Vector2i(7,-16),0.,Vector2i(15,-23),0,0],
	[2.63,Vector2i(12,-19),0.,Vector2i(15,-23),1,0],
	[2.74,Vector2i(10,-17),0.,Vector2i(15,-23),1,0],
	[2.90,Vector2i(6,-15),0.,Vector2i(15,-23),0,0],
	[3.20,Vector2i(11,-18),0.,Vector2i(14,-21),0,0],
	[3.32,Vector2i(12,-19),0.,Vector2i(12,-19),0,0]
]
const LIGHT := 2.70
const HITS := [8,13]
var _rest: Polygon2D
var _mallet: Polygon2D
var _smith: Node2D
var _held: Node2D
var _grip: Vector2
var _face: Vector2
var _base: Vector2
var _beat := 0
var _strikes := 0
var _tap: AudioStreamPlayer


func setup(anvil: Node2D, smith: Node2D, held: Node2D) -> void:
	_smith = smith
	_held = held
	_base = anvil.get_node("Forging/LampRest").global_position
	_rest = anvil.get_node("Forging/Mallet")
	_grip = _rest.get_node("Grip").global_position
	_face = _rest.get_node("Strike").global_position
	_mallet = _rest.duplicate()
	add_child(_mallet)
	_mallet.hide()
	z_index = 2
	_tap = AudioStreamPlayer.new()
	_tap.bus = &"Foley"
	_tap.stream = preload("res://assets/audio/rivet.wav")
	add_child(_tap)


func perform(time: float) -> bool:
	while _beat + 1 < POSES.size() and time >= POSES[_beat+1][0]:
		_beat += 1
		if _beat in HITS:
			_tap.volume_db = -13. if _strikes == 0 else -9.
			_tap.pitch_scale = 1.06 if _strikes == 0 else .96
			_tap.play()
			_strikes += 1
	var frame: Array = POSES[_beat]
	var near_hand: Vector2i = frame[1]
	var support: Vector2i = frame[3]
	var wrist := _smith.to_global(near_hand)
	var bail := _smith.to_global(support)
	if support == REST:
		bail = _base - Vector2(0,70) * _held.global_scale
		support = Vector2i(_smith.to_local(bail).round())
	if near_hand == TAKE:
		wrist = _grip
	elif near_hand == TAP:
		# Touch the damaged outer lip. Never swing through the glass.
		var edge := _base + Vector2(19,-6) * _held.global_scale
		wrist = edge - (_face - _grip)
	near_hand = Vector2i(_smith.to_local(wrist).round())
	_smith.pose(near_hand, support, frame[4], -1, false, frame[5])
	_mallet.visible = _beat >= 2 and _beat < 17
	_rest.visible = not _mallet.visible
	if _mallet.visible:
		var pose := _rest.global_transform.rotated(frame[2])
		pose.origin = wrist + (_rest.global_position - _grip).rotated(frame[2])
		_mallet.global_transform = pose
	var life := clampf((time - LIGHT)/.48,0.,1.)
	var sway := sin(life * 2. * TAU) * (1. - life * .48) if life < 1. else 0.
	_held.show_repair(bail, _strikes == 2, time >= LIGHT, sway)
	return time >= POSES[-1][0]


func restore() -> void:
	_tap.stop()
	_mallet.hide()
	_rest.show()
