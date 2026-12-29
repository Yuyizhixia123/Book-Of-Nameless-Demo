extends "res://scripts/story/hand_pose.gd"

# Milliseconds, head dip and arm pose. Fingers slip behind the coat twice.
# End on the same planted feet, pausing briefly to look at the empty palm.
const POSES := [
	[0, 0, 0], [114, 0, 0], [302, 0, 0], [404, 1, 0],
	[480, 2, 1], [554, 3, 2], [628, 4, 3], [701, 4, 4],
	[764, 5, 5], [835, 5, 6], [995, 4, 5], [1065, 4, 4],
	[1130, 3, 3], [1235, 4, 4], [1295, 5, 5], [1362, 6, 6],
	[1435, 6, 7], [1612, 5, 6], [1678, 5, 5], [1742, 5, 4],
	[1810, 4, 8], [1875, 4, 9], [1952, 4, 10], [2030, 4, 11],
	[2320, 4, 10], [2395, 3, 9], [2465, 3, 8], [2535, 2, 2],
	[2612, 1, 1], [2685, 1, 0], [2760, 0, 0],
]
# Elbow and hand centres in the playable 48 x 60 pixel frame.
const SIDE := [
	[23,34,23,39], [21,33,23,38], [20,33,24,36], [19,32,26,34],
	[19,33,26,36], [20,34,26,38], [20,35,26,39], [21,36,26,39],
	[21,33,28,35], [23,34,30,35], [25,35,31,34], [26,35,32,32],
]
const FRONT := [
	[15,34,16,39], [14,33,15,38], [13,32,16,36], [12,32,18,34],
	[12,33,19,36], [12,34,19,38], [13,34,18,39], [13,36,18,39],
	[12,33,17,35], [11,33,16,33], [12,34,18,31], [13,34,19,30],
]
const BACK := [
	[33,34,32,39], [34,33,33,38], [35,32,33,36], [36,32,31,34],
	[36,33,31,36], [36,34,30,38], [35,34,30,39], [35,36,30,39],
	[36,33,33,35], [36,34,35,34], [36,35,36,32], [35,35,35,31],
]
# Toward the seam from either the pocket or the open palm.
const LOWER := [0, 0, 1, 2, 3, 4, 5, 6, 2, 8, 9, 10]

var _sprite: AnimatedSprite2D
var _art: Texture2D
var _side: bool
var _back: bool
var _until: int
var _frame := 0
var _time := 0.0
var _dip := 0
var _pose := 0


func begin(sprite: AnimatedSprite2D, lines_until_narration: int) -> void:
	_sprite = sprite
	_until = lines_until_narration
	var left := sprite.animation == &"idle_left"
	_side = left or sprite.animation == &"idle_right"
	_back = sprite.animation == &"idle_up"
	_art = sprite.sprite_frames.get_frame_texture(&"idle_right" if left else sprite.animation, 0)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	scale = sprite.scale * Vector2(-1 if left else 1, 1)
	position = sprite.position + sprite.offset * sprite.scale - Vector2(24, 30) * scale
	set_process(false)
	hide()


func next_line() -> void:
	_until -= 1
	if _until == 0:
		set_process(true)
	elif _until == -1 and visible and _pose != 0:
		# The next sentence starts immediately. Only lower the raised arm.
		_time = 0.0
	elif is_processing():
		_restore()


func finish() -> void:
	_restore()
	queue_free()


func _restore() -> void:
	set_process(false)
	if visible:
		hide()
		_sprite.show()


func _process(delta: float) -> void:
	_time += delta * 1000.0
	if _until < 0:
		while _time >= 24.0:
			_time -= 24.0
			_pose = LOWER[_pose]
			_dip = maxi(0, _dip - 1)
			if _pose == 0 and _dip == 0:
				_restore()
				return
			queue_redraw()
		return
	var previous := _frame
	while _frame + 1 < POSES.size() and _time >= POSES[_frame + 1][0]:
		_frame += 1
	if _frame == POSES.size() - 1:
		_restore()
	elif _frame != previous:
		_dip = POSES[_frame][1]
		_pose = POSES[_frame][2]
		_sprite.hide()
		show()
		queue_redraw()


func _part(x: int, y: int, w: int, h: int, shift := Vector2.ZERO) -> void:
	var src := Rect2(x, y, w, h)
	draw_texture_rect_region(_art, Rect2(src.position + shift, src.size), src)


func _draw() -> void:
	if _pose == 0:
		_part(12, 26, 24, 28)
	elif _side:
		_profile(_pose, _dip)
	else:
		_square(_pose, _dip)
	var neck := Vector2(24, 26)
	var lean := 1 if _side or _back else -1
	var shift := Vector2(lean * int(_dip >= 2), int((_dip + 1) / 2.0))
	var tilt := float(_dip) * (1.8 if _side else 0.85 if _back else -0.85)
	draw_set_transform(neck + shift, deg_to_rad(tilt))
	_part(12, 6, 24, 20, -neck)
	if _side and _dip >= 3:
		_box(Vector2i(4, -7), 1, 3, Color("191110"))
		_box(Vector2i(5, -6), 1, 1, Color("ebb789"))
	if _frame == 1 and not _back:
		_box(Vector2i(5 if _side else -1, -3), 2, 1, Color("5d2f24"))


func _profile(pose: int, dip: int) -> void:
	_part(14, 41, 20, 12)
	_part(12, 26, 9, 15)
	_part(26, 26, 8, 15)
	_box(Vector2i(21, 26), 5, 15, SEAM)
	_box(Vector2i(21, 26), 5, 4, INK)
	_box(Vector2i(22, 29), 4, 5, COAT)
	_box(Vector2i(21, 35), 5, 2, Color("613f28"))
	_box(Vector2i(22, 37), 4, 3, COAT)
	_box(Vector2i(23, 38), 3, 1, INK)
	_box(Vector2i(26, 37), 2, 1, INK)
	_box(Vector2i(23, 39), 3, 1, Color("b16f51"))
	_arm(SIDE[pose], Vector2i(23, 29 + int(dip >= 4)), pose, 25)


func _square(pose: int, dip: int) -> void:
	_part(12, 41, 24, 12)
	if _back:
		_arm(BACK[pose], Vector2i(32, 29 + int(dip >= 4)), pose, 30)
		_box(Vector2i(29, 28), 3, 13, INK)
		_box(Vector2i(29, 29), 2, 12, COAT)
		_part(12, 26, 18, 15)
	else:
		_part(19, 26, 17, 15)
		_box(Vector2i(16, 27), 3, 14, INK)
		_box(Vector2i(17, 28), 2, 13, COAT)
		_arm(FRONT[pose], Vector2i(16, 29 + int(dip >= 4)), pose, 18)


func _arm(points: Array, shoulder: Vector2i, pose: int, pocket: int) -> void:
	var hand := Vector2i(points[2], points[3])
	_sleeve(shoulder, Vector2i(points[0], points[1]), hand)
	if pose in [5, 6, 7]:
		_box(Vector2i(pocket - 2, 38), 5, 1, INK)
		_box(Vector2i(pocket - 2, 39), 6, 2, COAT)
		_box(Vector2i(pocket - 2, 39), 3, 1, Color("b16f51"))
		_box(Vector2i(pocket + 2, 37), 1, 2, SEAM)
	elif pose >= 10:
		var palm := hand - Vector2i(2, 2)
		# Curl the fingertips up. A tilted thumb breaks the flat silhouette.
		_box(palm + Vector2i(2, -1), 3, 2, INK)
		_box(palm + Vector2i(0, 3), 4, 2, INK)
		_box(palm + Vector2i(3, 0), 1, 2, Color("fed89b"))
		_box(palm + Vector2i(1, 1), 1, 1, SKIN)
		_box(palm + Vector2i(1, 2), 3, 1, SKIN)
		_box(palm + Vector2i(1, 3), 2, 1, Color("e99962"))
		_box(palm + Vector2i(3, 2), 1, 1, Color("e99962"))
