extends "res://scripts/story/hand_pose.gd"

# The coat, face and trouser frames come from Bain's 48 x 60 sheet. His
# folded cuff and the hand around the tag move on that same pixel grid.
const LINEN := Color("e3c590")
const EDGE := Color("ad885a")
const RUST := Color("814514")
const GOLD := Color("bc7c1e")
var _sprite: AnimatedSprite2D
var _sheet: SpriteFrames
var _fist := Vector2i.ZERO
var _bend := 0
var _other := Vector2i.ZERO
var _foot := -1
var _front := false


func setup(sprite: AnimatedSprite2D) -> void:
	_sprite = sprite
	_sheet = sprite.sprite_frames
	sprite.frame_changed.connect(queue_redraw)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func pose(fist: Vector2i, bend := 0, other := Vector2i.ZERO, foot := -1, front := false) -> void:
	if _fist == fist and _bend == bend and _other == other and _foot == foot and _front == front:
		return
	_fist = fist
	_bend = bend
	_other = other
	_foot = foot
	_front = front
	queue_redraw()


func _draw() -> void:
	var origin := Vector2(-24,-53)
	if _front:
		var front := _sheet.get_frame_texture(&"idle_down", 0)
		# Crop away the resting left sleeve before the lamp crosses the vest.
		for area in [Rect2(0,0,48,26), Rect2(17,26,31,15), Rect2(0,41,48,19)]:
			draw_texture_rect_region(front,Rect2(origin + area.position,area.size),area)
		var turn := roundi((_fist.x + 9) * .35)
		_arm(Vector2i(-7,-24), Vector2i(-8+turn,-18), _fist)
		return
	var idle := _sheet.get_frame_texture(&"idle_right",0)
	var boots := _sheet.get_frame_texture(&"walk_right",_foot) if _foot >= 0 else idle
	draw_texture_rect_region(boots, Rect2(-24,-10,48,17), Rect2(0,43,48,17))
	var shifted := Vector2i(_bend >> 1, _bend >> 1)
	var upper := Vector2i(_bend, _bend)
	var coat := Rect2(0,25,48,18)
	draw_texture_rect_region(idle, Rect2(origin + coat.position + Vector2(shifted), coat.size), coat)
	# Waistcoat under the raised arm, with the belt continuing behind it.
	_box(Vector2i(-4,-27)+shifted,6,14,RUST)
	_box(Vector2i(-3,-27)+shifted,4,9,GOLD)
	_box(Vector2i(-4,-18)+shifted,6,2,INK)
	_box(Vector2i(-4,-16)+shifted,5,2,Color("764726"))
	if _other != Vector2i.ZERO:
		_arm(Vector2i(4,-24),Vector2i(7,-18),_other)
	var head := Rect2(0,0,48,25)
	var face := idle
	if _bend == 0 and _foot < 0 and String(_sprite.animation).begins_with("idle_"):
		face = _sheet.get_frame_texture(&"idle_right",_sprite.frame)
	draw_texture_rect_region(face,Rect2(origin + Vector2(upper),head.size),head)
	var elbow := Vector2i(roundi(_fist.x*.48), clampi(roundi(_fist.y*.5)-7, -23, -17)) + shifted
	_arm(Vector2i(-1,-25)+shifted, elbow, _fist)


func _arm(shoulder: Vector2i, elbow: Vector2i, palm: Vector2i) -> void:
	var cuff := palm + Vector2i((Vector2(elbow-palm).normalized()*3.0).round())
	_stroke(shoulder,elbow,7,INK)
	_stroke(elbow,cuff,6,INK)
	_stroke(shoulder,elbow,5,EDGE)
	_stroke(elbow,cuff,4,EDGE)
	_stroke(shoulder+Vector2i.LEFT,elbow+Vector2i.LEFT,3,LINEN)
	_stroke(elbow+Vector2i.UP,cuff+Vector2i.UP,2,LINEN)
	_box(cuff - Vector2i(1,2), 2, 4, Color("f5dfae"))
	_box(palm - Vector2i(2,2),5,4,INK)
	_box(palm - Vector2i(1,1),3,2,SKIN)
	_box(palm,2,1,Color("e59458"))
