extends "res://scripts/story/hand_bell.gd"

# A short reach in the gap beside Luka. Only the sprite and its shadow step out.
const Palm := preload("res://scripts/story/luka_palm.gd")
const WALK_SPEED := 145.0
const OFFER := [Vector2i(7,-15), Vector2i(10,-16), Vector2i(12,-19), Vector2i(14,-21), Vector2i(15,-23)]
# The wrist leads each swing. The loop lags, and the second swing travels farther.
const TIMES := [.00,.07,.15,.23,.31,.42,.52,.65,.73,.82,.92,1.05,1.28,1.39,1.47,1.56,1.66,1.77,1.9]
const WRIST := [
	Vector2i(0,-16),Vector2i(4,-17),Vector2i(8,-19),Vector2i(12,-21),
	Vector2i(15,-23),Vector2i(14,-24),Vector2i(11,-24),Vector2i(10,-25),
	Vector2i(12,-26),Vector2i(9,-24),Vector2i(11,-25),Vector2i(10,-25),
	Vector2i(10,-25),Vector2i(8,-23),Vector2i(14,-28),Vector2i(8,-23),
	Vector2i(12,-26),Vector2i(9,-24),Vector2i(9,-23)
]
const SWAY := [0,0,0,0,0,1,2,0,0,1,0,0,0,1,-1,1,2,-2,0]
const CUFF := [
	Vector2i(4,-15), Vector2i(5,-13), Vector2i(8,-11), Vector2i(11,-12),
	Vector2i(14,-13), Vector2i(11,-13), Vector2i(9,-12), Vector2i(11,-12),
	Vector2i(14,-13), Vector2i(12,-13), Vector2i(9,-12)
]
const CONTACT := 4
var _player: CharacterBody2D
var _luka: CharacterBody2D
var _hero: AnimatedSprite2D
var _girl: AnimatedSprite2D
var _lamp: Node2D
var _step := preload("res://scripts/story/visitor_step.gd").new()
var _line := 0
var _take_line := -1
var _lower_line := -1
var _palm_line := -1
var _palm: Palm
var _sign := 1.0
var _show_time := 0.0
var _age := 0.0
var _beat := 0
var _hand := -1
var _home := false
var _wipe := 0.0
var _tuck := 0.0
var _last_pose := Vector4i(-1, -1, -1, -1)


func begin(player: CharacterBody2D, luka: CharacterBody2D, lines: PackedStringArray) -> bool:
	# The optional camp exchange comes after both gestures.
	for i in lines.size():
		if lines[i].begins_with("旁白："):
			if _take_line < 0:
				_take_line = i
			elif _lower_line < 0:
				_lower_line = i
			elif lines[i].contains("掌心"):
				_palm_line = i
				break
	if _take_line < 0 or _lower_line < 0 or not _step.begin(player, luka, 88.0):
		return false
	_player = player
	_luka = luka
	_hero = player.get_node("AnimatedSprite2D")
	_girl = luka.get_node("AnimatedSprite2D")
	_lamp = player.get_node("CarriedLamp")
	_girl.frame_changed.connect(queue_redraw)
	_sign = _step.sign_x
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	process_mode = PROCESS_MODE_WHEN_PAUSED
	process_priority = 1
	z_index = 1
	return true


func next_line() -> void:
	_line += 1
	queue_redraw()
	if _line > _take_line:
		_age = maxf(_age, TIMES[-1])
	if _line == _palm_line and not is_processing():
		_open_palm()
	elif is_instance_valid(_palm):
		_palm.release()


func _open_palm() -> void:
	_palm = Palm.new()
	_luka.add_child(_palm)
	_palm.begin(_girl, -_sign, _player)


func _process(delta: float) -> void:
	if _line > _lower_line:
		_tuck += delta
		if _tuck >= .28 or _home:
			_return(delta)
			return
	elif _line == _lower_line:
		_wipe += delta
	var length := _step.path.get_baked_length()
	if _step.distance < length:
		var speed := WALK_SPEED if _line == 0 else maxf(WALK_SPEED, length / .2)
		_step.move_to(minf(length, _step.distance + delta * speed))
		if _step.distance < length:
			_align_lamp()
			return
	if _hand == -1:
		_player.face_direction(&"right" if _sign > 0 else &"left")
		_luka.face_direction(&"left" if _sign > 0 else &"right")
	_align_lamp()
	_show_time += delta
	_hand = mini(4, floori(_show_time / .07)) if _line == 0 else 4
	if _line >= _take_line:
		_age += delta
		while _beat + 1 < TIMES.size() and _age >= TIMES[_beat + 1]:
			_beat += 1
		_girl.hide()
		if _beat > CONTACT:
			_hand = maxi(0, 4 - (_beat - CONTACT) * 2)
	var pose := Vector4i(_hand, _beat, mini(CUFF.size(), floori(_wipe * 8.0)), floori(_tuck * 20.0))
	if pose != _last_pose:
		_last_pose = pose
		queue_redraw()


func _align_lamp() -> void:
	_lamp.align_grip()
	_lamp.position += _hero.position


func _return(delta: float) -> void:
	if not _home:
		_home = true
		_girl.show()
		queue_redraw()
	if _step.distance > 0.0:
		_step.move_to(maxf(0.0, _step.distance - delta * WALK_SPEED))
		_align_lamp()
	if _step.distance <= 0.0:
		_restore()
		# A fast reader can reach the bowl before the return walk ends.
		# Skip the gesture if they have already left that line.
		if _line == _palm_line:
			_open_palm()


func _restore() -> void:
	set_process(false)
	hide()
	_girl.show()
	_hero.position = Vector2.ZERO
	_girl.frame_changed.disconnect(queue_redraw)
	_player.queue_redraw()
	_luka.face_visitor(_player)
	_lamp.align_grip()


func finish() -> void:
	if is_instance_valid(_palm):
		_palm.finish()
	if is_processing():
		_restore()
	queue_free()


func _draw() -> void:
	if _home or _hand < 0:
		return
	var hero_scale := _hero.scale * Vector2(_sign, 1)
	var girl_scale := _girl.scale * Vector2(-_sign, 1)
	var girl_pos := to_local(_girl.global_position)
	var hand: Vector2i = OFFER[_hand]
	draw_set_transform(_hero.position, 0.0, hero_scale)
	if _hand > 0 or _beat <= CONTACT:
		_arm(Vector2i(6,-23), Vector2i(7 + _hand,-17 - _hand), hand, false)
	if _beat < CONTACT:
		_bell(hand)
		_box(hand - Vector2i(1,1), 2, 1, SKIN)
	if _line < _take_line:
		return
	draw_set_transform(girl_pos, 0.0, girl_scale)
	if _tuck >= .15:
		_bell(_grip())
	_luka_pose()
	if _beat >= CONTACT and _tuck < .15:
		var grip := girl_pos + Vector2(_grip()) * girl_scale
		draw_set_transform(grip, 0.0, Vector2(-_sign, 1) * _hero.scale)
		_bell(Vector2i.ZERO, SWAY[_beat])
		_box(Vector2i(-1,-1), 2, 1, SKIN)
	if _wipe >= .25:
		draw_set_transform(girl_pos, 0.0, girl_scale)
		var hand_at: Vector2i = CUFF[mini(CUFF.size() - 1, floori(_wipe * 8.0))]
		hand_at.x -= roundi(_tuck * 19.0)
		_arm(Vector2i(1,-22), Vector2i(3,-13), hand_at, true)


func _grip() -> Vector2i:
	if _tuck > 0:
		return Vector2i(9 - roundi(_tuck * 30.0), -25 + roundi(_tuck * 19.0))
	if _wipe > 0:
		return Vector2i(9, -23 - mini(3, roundi(_wipe * 11.0)))
	return WRIST[_beat]


func _luka_pose() -> void:
	var art := _girl.sprite_frames.get_frame_texture(&"idle_right", _girl.frame)
	var origin := Vector2(-24,-53)
	var lower := Rect2(0, 25, 48, 35)
	draw_texture_rect_region(art, Rect2(origin + lower.position, lower.size), lower)
	# Reveal dress folds underneath the original resting sleeve.
	_box(Vector2i(-3,-26), 5, 12, Color("50202d"))
	_box(Vector2i(-2,-22), 4, 9, Color("733343"))
	_box(Vector2i(1,-22), 1, 8, Color("984954"))
	var hand := _grip()
	var elbow := Vector2i(roundi(hand.x * .46) - 1, -18 if hand.y > -23 else -20)
	_arm(Vector2i(-1,-24), elbow, hand, true)
	var tilt := 2 if _wipe >= .12 else int(_beat in [5,6,7,12,13,15])
	draw_texture_rect_region(art, Rect2(origin + Vector2(tilt,tilt), Vector2(48,26)), Rect2(0,0,48,26))


func _arm(shoulder: Vector2i, elbow: Vector2i, hand: Vector2i, dress: bool) -> void:
	var dark := Color("50202d") if dress else Color("50382b")
	var cloth := Color("733343") if dress else Color("8a664a")
	var light := Color("984954") if dress else Color("b39773")
	var cuff := hand + Vector2i((Vector2(elbow - hand).normalized() * 2.0).round())
	_stroke(shoulder, elbow, 6, INK)
	_stroke(elbow, cuff, 5, INK)
	_stroke(shoulder, elbow, 4, cloth)
	_stroke(shoulder + Vector2i(-1,-1), elbow + Vector2i(-1,-1), 1, light)
	_stroke(elbow, cuff, 3, dark)
	_stroke(elbow + Vector2i.UP, cuff + Vector2i.UP, 1, cloth)
	_box(hand - Vector2i(2,2), 5, 4, INK)
	_box(hand - Vector2i(1,1), 3, 2, SKIN)
	_box(hand, 2, 1, Color("e99962"))
