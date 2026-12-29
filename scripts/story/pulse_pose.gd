extends "res://scripts/story/hand_pose.gd"

# In a side view the hands meet between the two resting profiles. The bag,
# bun, scarf and boots stay on the original character sheet.
const TEAL := Color("276455")
const SHADE := Color("13382f")
const CUFF := Color("e1c590")
var _art: Texture2D
var _nurse := false
var _elbow := Vector2i.ZERO
var _wrist := Vector2i.ZERO
var _close := false
var _tilt := 0


func setup(sprite: AnimatedSprite2D, nurse: bool) -> void:
	_nurse = nurse
	_art = sprite.sprite_frames.get_frame_texture(&"idle_right", 0)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func pose(elbow: Vector2i, wrist: Vector2i, closed: bool, tilt: int) -> void:
	if elbow == _elbow and wrist == _wrist and closed == _close and _tilt == tilt:
		return
	_elbow = elbow
	_wrist = wrist
	_close = closed
	_tilt = tilt
	queue_redraw()


func _draw() -> void:
	var origin := Vector2(-24,-53)
	var coat := Rect2(0,26,48,34)
	draw_texture_rect_region(_art, Rect2(origin + coat.position, coat.size), coat)
	# Fill the two or three exposed rows behind the lifted sleeve.
	if _nurse:
		_box(Vector2i(-3,-24), 4, 11, SHADE)
		_box(Vector2i(-2,-24), 3, 11, TEAL)
		_nurse_arm()
	else:
		_box(Vector2i(-3,-24), 4, 11, SEAM)
		_box(Vector2i(-2,-24), 3, 10, COAT)
		_sleeve(Vector2i(-1,-24), _elbow, _wrist)
	var brow := origin + Vector2(_tilt, absi(_tilt))
	draw_texture_rect_region(_art, Rect2(brow,Vector2(48,26)), Rect2(0,0,48,26))


func _nurse_arm() -> void:
	var shoulder := Vector2i(-1,-24)
	var cuff := _wrist + Vector2i((Vector2(_elbow - _wrist).normalized() * 3.).round())
	_stroke(shoulder,_elbow,6,INK)
	_stroke(_elbow,cuff,6,INK)
	_stroke(shoulder,_elbow,4,TEAL)
	_stroke(_elbow,cuff,4,TEAL)
	_stroke(shoulder + Vector2i.LEFT,_elbow + Vector2i.LEFT,1,Color("538878"))
	_stroke(_elbow + Vector2i.DOWN,cuff + Vector2i.DOWN,1,SHADE)
	_box(cuff - Vector2i(1,2), 2, 4, CUFF)
	_box(_wrist - Vector2i(2,2), 5, 5, INK)
	_box(_wrist - Vector2i(1,1), 3, 3, SKIN)
	_box(_wrist + Vector2i(-1,1), 3, 1, Color("df955b"))
	if _close:
		_box(_wrist + Vector2i(-1,-3), 4, 1, INK)
		_box(_wrist + Vector2i(0,-2), 2, 2, Color("ffdb9c"))
