extends "res://scripts/story/hand_pose.gd"

# A nervous habit while waiting on the library steps, then the same gesture
# on the existing narration. Painted on Luka's 48 x 60 grid, feet at row 53.
const DRESS := Color("733343")
const SHADE := Color("50202d")
const LIGHT := Color("984954")
const APRON := Color("c99d84")
const CREASE := Color("ae7a65")
# Milliseconds, head dip, grip. The head leads. The fingers tug a second
# time before the fabric drops and she looks back up.
const KEYS := [
	Vector3i(0, 0, 0), Vector3i(110, 1, 0), Vector3i(200, 2, 1),
	Vector3i(300, 2, 2), Vector3i(440, 3, 3), Vector3i(530, 3, 4),
	Vector3i(690, 3, 3), Vector3i(810, 3, 5), Vector3i(915, 3, 4),
	Vector3i(1220, 3, 3), Vector3i(1310, 2, 2), Vector3i(1390, 2, 1),
	Vector3i(1480, 1, 0), Vector3i(1570, 0, 0),
]
@onready var _luka: CharacterBody2D = get_parent()
@onready var _sprite: AnimatedSprite2D = $"../AnimatedSprite2D"
@onready var _player := get_node_or_null("../../Player") as Node2D
var _delay := 0.76
var _time := 0.0
var _pose := 0
var _cue := -1
var _leaving := false


func _ready() -> void:
	texture_filter = TEXTURE_FILTER_NEAREST
	position = _sprite.position + (_sprite.offset - Vector2(24, 30)) * _sprite.scale
	scale = _sprite.scale
	hide()
	$"../Interactable".interacted.connect(_rest)


func listen(lines: PackedStringArray) -> void:
	# The introduction is shorter if the visitor already knows her.
	for i in lines.size():
		if lines[i].begins_with("旁白：") and lines[i].contains("衣角"):
			_cue = i
			DialogueUI.dialogue_advanced.connect(_advance)
			return


func _advance() -> void:
	_cue -= 1
	if _cue == 0:
		process_mode = PROCESS_MODE_WHEN_PAUSED
		_begin()
	elif _cue < 0:
		_leaving = true


func finish() -> void:
	if DialogueUI.dialogue_advanced.is_connected(_advance):
		DialogueUI.dialogue_advanced.disconnect(_advance)
		_cue = -1
		_rest()


func _begin() -> void:
	_time = 0.0
	_pose = 0
	_leaving = false
	_sprite.hide()
	show()
	queue_redraw()


func _rest(_visitor: Node = null) -> void:
	_delay = 8.0
	process_mode = PROCESS_MODE_INHERIT
	if visible:
		hide()
		_sprite.show()


func _process(delta: float) -> void:
	if process_mode == PROCESS_MODE_INHERIT:
		if not _player:
			return
		var distance := global_position.distance_squared_to(_player.global_position)
		if not visible:
			_delay = maxf(0.0, _delay - delta)
			if _delay > 0.0 or distance < 300.0 ** 2 or distance > 1280.0 ** 2 \
					or not _sprite.visible or _sprite.animation != &"idle_down" \
					or _luka._wait_remaining < 1.9 or StoryState.is_complete(&"chapter1_returned_to_luka"):
				return
			_begin()
		elif distance < 196.0 ** 2 or _sprite.animation != &"idle_down" or _luka._wait_remaining <= 0.0:
			_rest()
			return
		elif distance < 286.0 ** 2:
			_leaving = true

	var last := _pose
	if _leaving and _pose < 8:
		# Back out from the current grip without jumping to the deepest fold.
		_time = KEYS[12 - mini(4, KEYS[_pose].z)].x
	_time += delta * (2650.0 if _leaving else 1000.0)
	while _pose + 1 < KEYS.size() and _time >= KEYS[_pose + 1].x:
		_pose += 1
	if _pose == KEYS.size() - 1:
		_rest()
	elif _pose != last:
		queue_redraw()


func _draw() -> void:
	var side := _sprite.animation in [&"idle_left", &"idle_right"]
	var back := _sprite.animation == &"idle_up"
	var facing := &"idle_right" if side else _sprite.animation
	if _sprite.animation == &"idle_left":
		draw_set_transform(Vector2(48, 0), 0.0, Vector2(-1, 1))
	var dip: int = KEYS[_pose].y
	var grip: int = KEYS[_pose].z
	var face := _sprite.sprite_frames.get_frame_texture(facing, 3 if _pose in [2, 3, 10] else 0)
	var art := _sprite.sprite_frames.get_frame_texture(facing, 0)
	var head := Rect2(0, 0, 48, 26)
	var body := Rect2(0, 26, 48, 34)
	if grip == 0:
		draw_texture_rect_region(art, body, body)
	elif side:
		draw_texture_rect_region(art, body, body)
		_box(Vector2i(21, 27), 6, 12, SHADE)
		_box(Vector2i(22, 27), 5, 11, DRESS)
		_box(Vector2i(25, 32), 1, 6, LIGHT)
		_profile(grip)
	else:
		# Keep the far arm, apron and legs from the sheet. The right sleeve
		# moves away from the silhouette, exposing a small strip of dress.
		for piece: Rect2 in [Rect2(0, 26, 27, 13), Rect2(0, 39, 48, 21)]:
			draw_texture_rect_region(art, piece, piece)
		_box(Vector2i(27, 26), 2, 13, Color("512f2f"))
		_box(Vector2i(27, 34), 1, 5, LIGHT if back else CREASE)
		_front(grip, back)
	var tilt := Vector2(mini(2, dip) if side else int(dip > 1), dip)
	draw_texture_rect_region(face, Rect2(tilt, head.size), head)
	if side and dip >= 2:
		# The profile sheet only shifts the head. Lower the eyelid as she
		# turns her gaze from the other person to her fingers.
		_box(Vector2i(28, 19) + Vector2i(tilt), 2, 1, Color("f4c7a6"))
		_box(Vector2i(28, 20) + Vector2i(tilt), 2, 1, Color("44251f"))


func _front(grip: int, back: bool) -> void:
	var hand: Vector2i = [
		Vector2i(30, 37), Vector2i(31, 38), Vector2i(30, 40),
		Vector2i(28, 38), Vector2i(27, 36), Vector2i(26, 36)
	][grip]
	var elbow := Vector2i(31 + int(grip >= 3), 33)
	if back:
		hand.x = maxi(hand.x + 1, 30)
		_box(Vector2i(28, 39), 2, 4, SHADE)
	elif grip >= 2:
		# Pull the stitched edge up along with the fingers.
		_box(Vector2i(27, 39), 3, 4, Color("512f2f"))
		_stroke(Vector2i(24, 43), hand, 2, CREASE)
		_stroke(Vector2i(22, 41), hand - Vector2i(2, 1), 1, CREASE)
		_stroke(Vector2i(24, 42), hand + Vector2i.LEFT, 1, APRON)
	_arm(Vector2i(29, 29), elbow, hand)


func _profile(grip: int) -> void:
	var hand: Vector2i = [
		Vector2i(24, 37), Vector2i(26, 38), Vector2i(29, 40),
		Vector2i(30, 38), Vector2i(29, 36), Vector2i(27, 36)
	][grip]
	if grip >= 2:
		_stroke(Vector2i(30, 42), hand, 2, CREASE)
		_stroke(Vector2i(28, 42), hand - Vector2i(1, 1), 1, Color("f4c7a6"))
	_arm(Vector2i(23, 29), Vector2i(22 + int(grip < 3), 34), hand)


func _arm(shoulder: Vector2i, elbow: Vector2i, hand: Vector2i) -> void:
	var wrist := hand + Vector2i((Vector2(elbow - hand).normalized() * 2.0).round())
	_stroke(shoulder, elbow, 6, INK)
	_stroke(elbow, wrist, 5, INK)
	_stroke(shoulder, elbow, 4, DRESS)
	_stroke(shoulder + Vector2i(-1, -1), elbow + Vector2i(-1, -1), 1, LIGHT)
	_stroke(elbow, wrist, 3, SHADE)
	_stroke(elbow + Vector2i.UP, wrist + Vector2i.UP, 1, DRESS)
	_box(hand - Vector2i(2, 1), 5, 4, INK)
	_box(hand, 2, 2, Color("e99962"))
	_box(hand - Vector2i(1, 0), 2, 2, SKIN)
