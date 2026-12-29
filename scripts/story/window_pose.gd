extends "res://scripts/story/hand_pose.gd"

# The handle, both hands and their shadows use the original 48 x 60 grid.
const GRIP := [
	Vector2i(16,39),Vector2i(13,38),Vector2i(10,35),Vector2i(8,31),
	Vector2i(7,26),Vector2i(7,21),Vector2i(7,17),Vector2i(8,14),Vector2i(9,15)
]
const ELBOW := [
	Vector2i(16,34),Vector2i(14,34),Vector2i(12,34),Vector2i(11,33),
	Vector2i(10,31),Vector2i(9,28),Vector2i(9,24),Vector2i(10,22),Vector2i(10,22)
]
const HAND := [
	Vector2i(32,39),Vector2i(34,38),Vector2i(36,37),Vector2i(38,35),Vector2i(39,32),
	Vector2i(40,29),Vector2i(40,26),Vector2i(40,24),Vector2i(39,22),Vector2i(39,21)
]
const CROOK := [
	Vector2i(32,34),Vector2i(33,34),Vector2i(34,34),Vector2i(35,33),Vector2i(36,33),
	Vector2i(37,33),Vector2i(37,32),Vector2i(37,31),Vector2i(36,29),Vector2i(36,28)
]
var _frame := 0
var _leg_axis := Vector2.DOWN
var _frames: SpriteFrames
var _left := -1
var _right := -1
var _face := &"idle_up"


func setup(sprite: AnimatedSprite2D, wall := false) -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_frames = sprite.sprite_frames
	scale = sprite.scale
	if wall:
		scale *= 1.57


func project(travel: float) -> void:
	# Fold the shadow at the skirting. The boots meet the original foot anchor.
	var next := scale / 1.57 * Vector2(travel, 9)
	if next != position:
		position = next
		_leg_axis = Vector2.DOWN - position / scale / 11.0
		queue_redraw()


func pose(left: int, right: int, face: StringName, frame := 0) -> void:
	if _left != left or _right != right or _face != face or _frame != frame:
		_frame = frame
		_left = left
		_right = right
		_face = face
		queue_redraw()


func _draw() -> void:
	if _left < 0:
		return
	var art := _frames.get_frame_texture(_face, _frame)
	var legs := Rect2(0, 42, 48, 11)
	draw_set_transform_matrix(Transform2D(Vector2.RIGHT, _leg_axis, Vector2(-24,-11) - _leg_axis * 42.0))
	draw_texture_rect_region(art, legs, legs)
	draw_set_transform(Vector2(-24, -53))
	if _face != &"idle_up":
		var coat := Rect2(0, 0, 48, 42)
		draw_texture_rect_region(art, coat, coat)
		return
	for region in [Rect2(17,25,14,17), Rect2(16,40,16,2), Rect2(12,6,24,20)]:
		draw_texture_rect_region(art, region, region)
	_sleeve(Vector2i(15,29), ELBOW[_left], GRIP[_left])
	var hand: Vector2i = HAND[_right]
	_sleeve(Vector2i(32,29), CROOK[_right], hand)
	if _right >= 8:
		_box(hand - Vector2i(2,4), 5, 4, INK)
		_box(hand - Vector2i(1,3), 3, 4, SKIN)
		_box(hand + Vector2i(0,-4), 1, 1, SKIN)
		_box(hand - Vector2i(0,2), 1, 1, Color("df9456"))
		_box(hand + Vector2i(1,-1), 1, 3, Color("dc8653"))
		_box(hand - Vector2i(3,2), 1, 2, INK)
		_box(hand - Vector2i(2,2), 1, 2, SKIN)
