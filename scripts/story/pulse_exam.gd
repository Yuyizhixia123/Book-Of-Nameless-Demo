extends Node2D

const PulsePose := preload("res://scripts/story/pulse_pose.gd")
const Approach := preload("res://scripts/story/visitor_step.gd")
# Reach, support the wrist, lift, tighten, lower and let go.
const TIMES := [.0,.08,.16,.23,.31,.41,.49,.58,.70,.77,.84,.91,.98,1.06,1.16,1.30,1.42,1.49,1.61,1.82,1.94,2.02,2.11,2.22,2.32,2.42,2.51]
const WRIST := [
	Vector2i(-1,-14),Vector2i(2,-14),Vector2i(5,-14),Vector2i(8,-15),
	Vector2i(11,-15),Vector2i(13,-15),Vector2i(14,-15),Vector2i(14,-15),
	Vector2i(14,-15),Vector2i(15,-17),Vector2i(16,-19),Vector2i(16,-22),
	Vector2i(15,-25),Vector2i(14,-27),Vector2i(14,-28),Vector2i(14,-28),
	Vector2i(14,-28),Vector2i(13,-27),Vector2i(13,-26),Vector2i(13,-26),
	Vector2i(14,-24),Vector2i(15,-22),Vector2i(15,-20),Vector2i(12,-17),
	Vector2i(8,-16),Vector2i(4,-15),Vector2i(-1,-14)
]
const END := [.0,.60,1.42,1.82,1.82,2.55]
const HESITATION := .36
var _actor: CharacterBody2D
var _sela: CharacterBody2D
var _hero: AnimatedSprite2D
var _nurse: AnimatedSprite2D
var _step := Approach.new()
var _hand := PulsePose.new()
var _support := preload("res://scripts/story/case_notes.gd").new()
var _image := PulsePose.new()
var _other := PulsePose.new()
var _cast := CanvasGroup.new()
var _line := 0
var _clock := 0.
var _home := false
var _ready_pose := false
var _beat := 0
var _echo := 0


func begin(player: CharacterBody2D, sela: CharacterBody2D) -> bool:
	add_child(_cast)
	_cast.add_child(_image)
	_cast.add_child(_other)
	add_child(_hand)
	add_child(_support)
	if not _step.begin(player, sela, 79.0):
		return false
	_actor = player
	_sela = sela
	_hero = player.get_node("AnimatedSprite2D")
	_nurse = sela.get_node("AnimatedSprite2D")
	process_mode = PROCESS_MODE_WHEN_PAUSED
	process_priority = 1
	z_index = 1
	hide()
	return true


func next_line() -> void:
	_line += 1


func _place() -> void:
	_ready_pose = true
	var side := _step.sign_x
	_actor.face_direction(&"right" if side > 0 else &"left")
	_sela.face_direction(&"left" if side > 0 else &"right")
	_hero.hide()
	_nurse.hide()
	for part: PulsePose in [_hand, _support, _image, _other]:
		var nurse := part == _support or part == _other
		var source := _nurse if nurse else _hero
		var ratio := source.global_scale / global_scale
		var projected := part == _image or part == _other
		part.setup(source, nurse)
		part.transform = Transform2D(Vector2(ratio.x * (-side if nurse else side),0.0),
				Vector2(-.19,-.84) * ratio if projected else Vector2.DOWN * ratio.y,
				to_local(source.global_position))
	show()


func _process(delta: float) -> void:
	if _line == 0 or _home:
		return
	if _line >= 6 and not _ready_pose:
		_return(delta)
		return
	if not _ready_pose:
		var length := _step.path.get_baked_length()
		_step.move_to(minf(length, _step.distance + delta * (148. if _line == 1 else 214.)))
		if _step.distance < length:
			return
		_place()
	var line := mini(_line, END.size() - 1)
	if _clock >= END[line] and _line < 6:
		return
	var pace := 1.65 if _clock < END[line - 1] - .04 else 1.
	_clock = minf(END[line], _clock + delta * pace)
	while _beat < TIMES.size() - 1 and _clock >= TIMES[_beat + 1]:
		_beat += 1
	# Only the hand on the stones reacts late. Sela's shadow follows her grip.
	var delayed := _clock
	if _clock >= .70:
		delayed -= HESITATION * (1. - smoothstep(1.12, 1.42, _clock))
	while _echo < TIMES.size() - 1 and delayed >= TIMES[_echo + 1]:
		_echo += 1
	_pose()
	if _line == 5 and _clock >= END[-1]:
		_support.take_out(false)
	if _line >= 6 and _clock >= END[-1]:
		_return(delta)


func _pose() -> void:
	_raise_hand(_hand, _beat)
	_raise_hand(_image, _echo)
	var grip := _support.to_local(_hand.to_global(Vector2(WRIST[_beat] + Vector2i(-2,0))))
	var palm := Vector2i(grip.round())
	if _beat < 6 or _beat > 22:
		var reach := float(_beat) / 6. if _beat < 6 else float(26 - _beat) / 4.
		palm = Vector2i(Vector2(-1,-15).lerp(Vector2(15,-14),reach).round())
	var elbow := Vector2i(roundi(palm.x * .45), clampi(roundi(palm.y * .5) - 9, -23, -17))
	var firm := _beat >= 11 and _beat <= 17
	var look := int(_beat >= 5 and _beat <= 22)
	_support.pose(elbow, palm, firm, look)
	_other.pose(elbow, palm, firm, look)
	var fade := smoothstep(.0, .48, _clock) * (1. - smoothstep(1.94, 2.50, _clock))
	_cast.modulate = Color(.075,.055,.10,.59 * fade)


func _raise_hand(part: PulsePose, index: int) -> void:
	var hand: Vector2i = WRIST[index]
	var elbow := Vector2i(roundi((hand.x-1) * .52), clampi(roundi(hand.y * .5) - 9, -24, -17))
	var tilt := int(_beat >= 5 and _beat <= 16)
	part.pose(elbow, hand, false, -1 if _beat in [17,18] else tilt)


func _return(delta: float) -> void:
	hide()
	_hero.show()
	_nurse.show()
	_ready_pose = false
	if _step.distance > 0.:
		_step.move_to(maxf(0., _step.distance - delta * 151.))
	if _step.distance <= 0.:
		_restore()


func _restore() -> void:
	_home = true
	set_process(false)
	hide()
	_hero.position = Vector2.ZERO
	_hero.show()
	_nurse.show()
	_actor.queue_redraw()
	_sela.face_visitor(_actor)


func finish() -> void:
	if not _home:
		_restore()
	queue_free()
