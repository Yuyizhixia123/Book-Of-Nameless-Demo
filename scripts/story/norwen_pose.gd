extends "res://scripts/story/hand_pose.gd"

# All poses use the same grid, face, beard and hem as idle_down. The body
# stays behind the real counter. Only the arms reaching over it draw on top.
const Hand := preload("res://scripts/story/hand_pose.gd")
const SLEEVE := Color("a17d52")
const FOLD := Color("775638")
const HEM := Color("d1ad7b")
const HAND_SHADE := Color("e99962")
var _front: Hand
var _sprite: AnimatedSprite2D
var _lean := Vector2i.ZERO
var _left := Vector2i(-7,-15)
var _right := Vector2i(7,-15)
var _drawer := false


func begin(sprite: AnimatedSprite2D, desk: Node2D) -> void:
	_sprite = sprite
	transform = sprite.transform
	texture_filter = TEXTURE_FILTER_NEAREST
	sprite.frame_changed.connect(queue_redraw)
	# Off-tree previews never attach a foreground layer.
	_front = Hand.new()
	desk.add_child(_front)
	_front.draw.connect(_reach)
	_front.global_transform = global_transform


func pose(lean: Vector2i, left: Vector2i, right: Vector2i, drawer: bool) -> void:
	_lean = lean
	_left = left
	_right = right
	_drawer = drawer
	queue_redraw()
	_front.queue_redraw()


func finish() -> void:
	_front.hide()
	_front.queue_free()
	hide()
	queue_free()


func _draw() -> void:
	var face := _sprite.sprite_frames.get_frame_texture(&"idle_down", _sprite.frame)
	var body := _sprite.sprite_frames.get_frame_texture(&"idle_down", 0)
	draw_texture_rect_region(body,Rect2(-24,-13,48,20),Rect2(0,40,48,20))
	# A stationary waist and a folded coat keep the feet planted in the lean.
	var collar := -27 + _lean.y
	for y in range(collar, -13):
		var k := float(y - collar) / float(-13 - collar)
		var x := roundi((1. - k) * _lean.x)
		var row := floori(26. + k * 14.)
		_box(Vector2i(x-6,y),13,1,INK)
		_box(Vector2i(x-5,y),11,1,FOLD)
		draw_texture_rect_region(body,Rect2(x-4,y,9,1),Rect2(20,row,9,1))
	draw_texture_rect_region(face,Rect2(Vector2(-24,-53)+Vector2(_lean),Vector2(48,26)),Rect2(0,0,48,26))
	if _drawer:
		_arm(self, 1, _right)


func _reach() -> void:
	_arm(_front, -1, _left)
	if not _drawer:
		_arm(_front, 1, _right)


func _arm(layer: Hand, side: int, palm: Vector2i) -> void:
	if layer == _front and palm.y >= -8:
		layer._box(palm + Vector2i(-2,1),6,2,Color("190c0f52"))
		layer._box(palm + Vector2i(-1,1),4,1,Color("190c0f3d"))
	var shoulder := Vector2i(side*7,-24) + _lean
	var elbow := Vector2i(roundi(lerpf(shoulder.x,palm.x,.40))+side*2, roundi(lerpf(shoulder.y,palm.y,.56)))
	var cuff := palm + Vector2i((Vector2(elbow - palm).normalized()*2.6).round())
	layer._stroke(shoulder,elbow,6,INK)
	layer._stroke(elbow,cuff,5,INK)
	layer._stroke(shoulder,elbow,4,SLEEVE)
	layer._stroke(elbow,cuff,3,FOLD)
	layer._stroke(shoulder+Vector2i(-1,-1),elbow+Vector2i.LEFT,1,HEM)
	layer._stroke(elbow+Vector2i.LEFT,cuff+Vector2i.LEFT,1,SLEEVE)
	layer._box(palm-Vector2i(2,2),5,4,INK)
	layer._box(palm-Vector2i(1,1),3,2,SKIN)
	layer._box(palm,2,1,HAND_SHADE)
