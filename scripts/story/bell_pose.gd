extends "res://scripts/story/hand_bell.gd"

# Coordinates in the player's 48 x 60 sheet. The planted foot is (24, 53).
# Profile is drawn facing right. Front and back swap hands on screen.
const Lamp := preload("res://scripts/carried_lamp.gd")
const STEP_TIME := 0.065
const BEATS := [0.0, .08, .16, .25, .34, .53, .61, .70, .79, .89, 1.03]
const BEND := [0, 1, 2, 3, 4, 4, 3, 2, 1, 0, 0]
const CONTACT := 5
const SIDE_LAMP := [Vector2i(23,39), Vector2i(23,40), Vector2i(25,41), Vector2i(28,41), Vector2i(30,41)]
const FRONT_LAMP := [Vector2i(32,39), Vector2i(33,40), Vector2i(34,41), Vector2i(36,41), Vector2i(38,41)]
const SIDE_REACH := [
	Vector2i(29,38), Vector2i(31,39), Vector2i(34,41), Vector2i(36,45), Vector2i(38,49),
	Vector2i(38,44), Vector2i(39,39), Vector2i(39,35), Vector2i(38,30), Vector2i(37,27), Vector2i(37,28),
]
const FRONT_REACH := [
	Vector2i(15,39), Vector2i(15,40), Vector2i(14,43), Vector2i(14,47), Vector2i(15,50),
	Vector2i(15,45), Vector2i(13,40), Vector2i(10,37), Vector2i(9,32), Vector2i(9,28), Vector2i(9,29),
]
const PANTS := Color("363738")
const SOLE := Color("301c18")
const BOOT := Color("734b32")

var _lamp: Node2D
var _prop: Sprite2D
var _sprite: AnimatedSprite2D
var _art: Texture2D
var _profile: bool
var _back: bool
var _beat := -1
var _age := 0.0
var _return_speed := 1.0
var _origin: Vector2
var _home: Vector2
var _stride: Vector2
var _steps := 0
var _step := -1
var _walk: Texture2D


func begin(sprite: AnimatedSprite2D, lamp: Node2D, prop: Sprite2D) -> void:
	_sprite = sprite
	_lamp = lamp
	_prop = prop
	var left := sprite.animation == &"idle_left"
	_profile = left or sprite.animation == &"idle_right"
	_back = sprite.animation == &"idle_up"
	_art = sprite.sprite_frames.get_frame_texture(&"idle_right" if left else sprite.animation, 0)
	process_mode = Node.PROCESS_MODE_WHEN_PAUSED
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	scale = sprite.scale * Vector2(-1 if left else 1, 1)
	position = sprite.position + sprite.offset * sprite.scale - Vector2(24, 30) * scale
	_origin = position
	_home = sprite.position
	# The F prompt reaches beyond the sleeve. Step within reach while the
	# world is paused. Collision, camera and the saved location stay put.
	var reach := Vector2(15, -3) if _profile else (Vector2(14, -7) if _back else Vector2(-10, 4))
	var gap: Vector2 = get_parent().to_local(prop.global_position) / scale - reach
	if gap.length() > 10.0:
		_steps = clampi(roundi(gap.length() / 3.8), 3, 10)
		_stride = gap.round() * scale
	sprite.hide()
	_process(0.0)


func _process(delta: float) -> void:
	_age += delta * _return_speed
	var duration := _steps * STEP_TIME
	var time := _age - duration
	var index := 0
	while index + 1 < BEATS.size() and time >= BEATS[index + 1]:
		index += 1
	var remaining := BEATS[-1] + duration * 2.0 - _age
	var travel := clampf(minf(_age, remaining) / STEP_TIME, 0, _steps)
	var step := roundi(travel)
	_move_feet(travel)
	if _step != step or _beat != index:
		_step = step
		_set_beat(index)
	if remaining <= 0.0:
		set_process(false)


func _move_feet(travel: float) -> void:
	if _steps == 0:
		return
	var offset := (_stride * travel / _steps).round()
	if position == _origin + offset:
		return
	_lamp.position += _origin + offset - position
	position = _origin + offset
	_sprite.position = _home + offset
	get_parent().queue_redraw()


func _cycle() -> StringName:
	return &"walk_right" if _profile else (&"walk_up" if _back else &"walk_down")


func _set_beat(index: int) -> void:
	_beat = index
	_walk = null
	if _step > 0 and _step < _steps:
		_walk = _sprite.sprite_frames.get_frame_texture(_cycle(), _step % 8)
	var bend: int = BEND[_beat]
	var grip: Vector2 = SIDE_LAMP[bend] if _profile else FRONT_LAMP[bend]
	if _walk and _beat == 0:
		grip = Vector2(24, 53) + Lamp.HANDS[_cycle()][_step % 8]
	elif _back:
		grip.x = 48 - grip.x
	_lamp.position = position + grip * scale + Vector2(0, 26) * _lamp.scale
	if _beat >= CONTACT:
		_prop.hide()
	queue_redraw()


# The next line examines the bell. Even a quick press should find it
# in hand, without jumping ahead to a step the player hasn't taken.
func inspect_now() -> void:
	if not is_processing() or is_queued_for_deletion():
		return
	var duration := _steps * STEP_TIME
	var end := BEATS[-1] + 2.0 * duration
	var remaining := minf(minf(_age, duration), end - _age)
	_age = end - remaining
	_return_speed = maxf(1.0, remaining / 0.18)
	_process(0.0)


func finish() -> void:
	set_process(false)
	hide()
	_move_feet(0)
	_sprite.show()
	_lamp.align_grip()
	_prop.show()
	queue_free()


func _draw() -> void:
	if _walk and _beat == 0:
		draw_texture(_walk, Vector2.ZERO)
		return
	var bend: int = BEND[_beat]
	var hand: Vector2i = SIDE_REACH[_beat] if _profile else FRONT_REACH[_beat]
	if _back:
		hand.x = 48 - hand.x
		if _beat == CONTACT - 1:
			hand += Vector2i(3, -5)
		if _beat in [CONTACT, CONTACT + 1]:
			hand += Vector2i(3, -3)
	if _profile:
		_profile_pose(bend, hand)
	else:
		_square_pose(bend, hand)
	if _beat >= CONTACT:
		_bell(hand, 0, 2 if _beat <= CONTACT + 1 else 0, _beat == CONTACT)


# Take unscaled clusters from the original resting pose.
func _part(x: int, y: int, width: int, height: int, dx: int, dy: int) -> void:
	var src := Rect2(x, y, width, height)
	draw_texture_rect_region(_art, Rect2(src.position + Vector2(dx, dy), src.size), src)


func _knee(hip: Vector2i, knee: Vector2i, foot: Vector2i) -> void:
	_stroke(hip, knee, 7, INK)
	_stroke(knee, foot, 6, INK)
	_stroke(hip, knee, 5, PANTS)
	_stroke(knee, foot, 4, PANTS)
	_stroke(knee + Vector2i(-1,-2), foot + Vector2i.LEFT, 1, Color("494948"))
	_box(foot - Vector2i(3,1), 7, 5, INK)
	_box(foot + Vector2i(-2,0), 5, 3, SOLE)
	_box(foot + Vector2i(-2,1), 3, 1, BOOT)


func _profile_pose(bend: int, hand: Vector2i) -> void:
	var drop: int = [0, 2, 5, 8, 10][bend]
	var lean: int = [0, 1, 3, 5, 7][bend]
	var waist := mini(bend, 2)
	var elbow := Vector2i(30 + bend, 34 + drop)
	if _beat >= CONTACT:
		elbow = Vector2i(34 + waist, 34 + drop)
	_sleeve(Vector2i(28 + waist, 29 + drop), elbow, hand)
	if _walk:
		var legs := Rect2(0, 42, 48, 16)
		draw_texture_rect_region(_walk, legs, legs)
	elif bend < 2:
		_part(14, 41, 20, 12, 0, 0)
	else:
		_knee(Vector2i(23,43), Vector2i(31,44), Vector2i(30,49))
		_knee(Vector2i(22,43), Vector2i(24,47), Vector2i(19,49))
	# Satchel, hem, collar, hair and face shift at different rates.
	_part(13, 25, 8, 18, 0, drop - waist)
	_part(20, 26, 13, 11, waist, drop - waist)
	_part(25, 37, 8, 4, waist, drop - waist)
	if bend < 4:
		_part(20, 40, 8, 4 - bend, waist, drop - waist)
	_part(18, 23, 15, 7, bend, drop - 1)
	_sleeve(Vector2i(23 + waist, 29 + drop - waist), Vector2i(23 + waist, 34 + drop - waist), SIDE_LAMP[bend])
	_part(12, 6, 25, 19, lean, drop)
	if bend >= 2:
		_part(18, 16, 17, 3, lean, drop + 1)


func _square_pose(bend: int, hand: Vector2i) -> void:
	var drop: int = [0, 2, 5, 8, 10][bend]
	var sign_x := -1 if _back else 1
	var lamp: Vector2i = FRONT_LAMP[bend]
	if _back:
		lamp.x = 48 - lamp.x
	var elbow := Vector2i(24 - sign_x * (9 + mini(bend,2)), 34 + drop)
	var shoulder := Vector2i(24 - sign_x * 8, 29 + drop - bend)
	if _beat >= CONTACT:
		elbow.x = 24 - sign_x * 12
	if _walk:
		var legs := Rect2(0, 42, 48, 16)
		draw_texture_rect_region(_walk, legs, legs)
	elif bend < 2:
		_part(14, 40, 20, 13, 0, 0)
	else:
		_knee(Vector2i(21,43), Vector2i(19,44), Vector2i(19,49))
		_knee(Vector2i(27,43), Vector2i(30,44), Vector2i(28,49))
	var near_shoulder := Vector2i(48 - shoulder.x, shoulder.y)
	var near_elbow := Vector2i(24 + sign_x * (9 + bend), 34 + drop)
	if _back:
		_sleeve(near_shoulder, near_elbow, lamp)
		_sleeve(shoulder, elbow, hand)
	# Exclude the hands on rows 38 and 39. Continue the coat between the cuffs.
	_part(16, 25, 16, 13, 0, drop - bend)
	_part(18, 38, 12, 2, 0, drop - bend)
	if bend < 4:
		_part(16, 40, 16, 4 - bend, 0, drop - bend)
	if not _back:
		_sleeve(near_shoulder, near_elbow, lamp)
		_sleeve(shoulder, elbow, hand)
	_part(12, 6, 24, 20, 0, drop - (bend if _back else 0))
	if not _back and bend >= 2:
		_part(13, 16, 22, 3, 0, drop + 1)
