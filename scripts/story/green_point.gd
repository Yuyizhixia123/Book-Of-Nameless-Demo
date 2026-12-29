extends "res://scripts/story/hand_pose.gd"

const TURN := preload("res://assets/actors/green_glance.png")
const WOOL := Color("545443")
const FOLD := Color("31302b")
const EDGE := Color("77735c")
const SIDE := -1
# Milliseconds, facing from the rain sequence, arm position.
# Start with a small pivot. Look back before lowering the hand.
const POSES := [
	[0, SIDE, 0], [406, 3, 0], [498, 2, 0], [586, 1, 1],
	[662, SIDE, 2], [745, SIDE, 3], [811, SIDE, 4],
	[905, SIDE, 5], [1032, SIDE, 4], [1580, 1, 4],
	[1668, 2, 4], [1752, 3, 4], [1910, 3, 3],
	[1998, 3, 2], [2084, 3, 1], [2160, 3, 0], [2250, SIDE, 0],
]
# Elbow and palm, on the original 48 x 60 grid.
const ARM := [
	[32,33,32,38], [33,33,34,38], [35,33,37,36],
	[35,32,40,31], [37,30,42,27], [37,29,42,25],
]

var _sprite: AnimatedSprite2D
var _pose := 0
var _elapsed := 0.0
var _return_step := 0


func begin(sprite: AnimatedSprite2D) -> void:
	_sprite = sprite
	scale = sprite.scale
	position = sprite.position + (sprite.offset - Vector2(24, 30)) * scale
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	hide()


func next_line() -> void:
	# Let quick readers continue immediately. Skip the hold, not the return.
	_elapsed = 0.0
	if _pose == 0:
		_restore()
		return
	_return_step = -1 if _pose < 9 else 1
	if _pose == 8:
		_pose = 6


func finish() -> void:
	_restore()
	queue_free()


func _restore() -> void:
	set_process(false)
	hide()
	_sprite.show()


func _process(delta: float) -> void:
	_elapsed += delta * 1000.0
	var last := _pose
	if _return_step:
		while _elapsed >= 44.0:
			_pose += _return_step
			_elapsed -= 44.0
	else:
		while _pose + 1 < POSES.size() and _elapsed >= POSES[_pose + 1][0]:
			_pose += 1
	if _pose >= POSES.size() - 1 or (_return_step < 0 and _pose <= 0):
		_restore()
	elif _pose != last:
		_sprite.hide()
		show()
		queue_redraw()


func _draw() -> void:
	var front := _sprite.sprite_frames.get_frame_texture(&"idle_down", 0)
	var head: int = POSES[_pose][1]
	var arm: int = POSES[_pose][2]
	var pivot := _pose == 1 or _pose == 15
	var body := Rect2(0, 24, 30, 22)
	var hem := Rect2(30, 40, 12, 6)
	var feet := Rect2(0, 46, 48, 14)
	var boots := _sprite.sprite_frames.get_frame_texture(&"idle_left", 0) if pivot else front
	draw_texture_rect_region(boots, feet, feet)
	draw_texture_rect_region(front, body, body)
	draw_texture_rect_region(front, hem, hem)
	_box(Vector2i(29, 28), 2, 12, INK)
	_box(Vector2i(29, 29), 1, 6, Color("434343"))
	_box(Vector2i(29, 36), 1, 4, Color("5b5b58"))
	_box(Vector2i(30, 38), 1, 4, INK)
	_box(Vector2i(31, 40), 1, 3, Color("434343"))
	_arm(arm)
	if head == SIDE:
		var face := _sprite.sprite_frames.get_frame_texture(&"idle_right", 0)
		draw_texture_rect_region(face, Rect2(-1, 0, 48, 26), Rect2(0, 0, 48, 26))
	else:
		draw_texture_rect_region(TURN, Rect2(15, 7, 20, 19), Rect2(20 * head, 0, 20, 19))


func _arm(pose: int) -> void:
	var shoulder := Vector2i(31, 28)
	var points: Array = ARM[pose]
	var elbow := Vector2i(points[0], points[1])
	var palm := Vector2i(points[2], points[3])
	var cuff := palm + Vector2i((Vector2(elbow - palm).normalized() * 2.6).round())
	_stroke(shoulder, elbow, 6, INK)
	_stroke(elbow, cuff, 5, INK)
	_stroke(shoulder, elbow, 4, WOOL)
	_stroke(elbow, cuff, 3, FOLD)
	_stroke(shoulder + Vector2i.UP, elbow + Vector2i.UP, 1, EDGE)
	_stroke(elbow, cuff, 1, WOOL)
	if pose >= 3:
		# A slight bend at the elbow and a folded thumb under the index finger.
		_stroke(elbow + Vector2i.UP, cuff + Vector2i.UP, 1, EDGE)
		_box(cuff, 1, 2, FOLD)
		_box(palm + Vector2i(-2, -2), 6, 4, INK)
		_box(palm + Vector2i(-1, -3), 6, 3, INK)
		_box(palm + Vector2i(-1, -2), 5, 1, SKIN)
		_box(palm + Vector2i(-1, -1), 3, 2, Color("c67a48"))
		_box(palm + Vector2i(-1, -1), 2, 1, Color("ffde97"))
		return
	_box(palm - Vector2i(2, 2), 5, 5, INK)
	_box(palm - Vector2i(1, 1), 3, 2, SKIN)
	_box(palm, 2, 1, Color("e99962"))
	_box(palm + Vector2i(-1, 1), 2, 1, Color("c67a48"))
