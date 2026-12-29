extends "res://scripts/story/hand_pose.gd"

# Marlow's rolled sleeves and apron, drawn on the same 48 x 60 grid as
# the walk. Two arms separate the lamp hand from the hammer hand.
const CLOTH := Color("c6a272")
const LINEN := Color("e7cc99")
const APRON := Color("783e2c")
const BROWN := Color("442922")
const IDLE := Vector2i(-1,-15)
var _sprite: AnimatedSprite2D
var _arm := IDLE
var _support := Vector2i.ZERO
var _lean := 0
var _step := -1
var _turn := false
var _snip := 0


func setup(sprite: AnimatedSprite2D) -> void:
	_sprite = sprite
	sprite.frame_changed.connect(queue_redraw)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func pose(arm: Vector2i, support := Vector2i.ZERO, lean := 0, step := -1, turn := false, snip := 0) -> void:
	if _arm == arm and _support == support and _lean == lean and _step == step and _turn == turn and _snip == snip:
		return
	_arm = arm
	_support = support
	_lean = lean
	_step = step
	_turn = turn
	_snip = snip
	queue_redraw()


func _draw() -> void:
	var sheet := _sprite.sprite_frames
	var origin := Vector2(-24,-53)
	if _turn:
		var face := sheet.get_frame_texture(&"idle_down",0)
		for src in [Rect2(0,0,48,26),Rect2(19,26,29,14),Rect2(0,40,48,20)]:
			draw_texture_rect_region(face,Rect2(origin+src.position,src.size),src)
		_reach(Vector2i(-8,-24),_arm,false)
		return
	var idle := sheet.get_frame_texture(&"idle_right",0)
	var feet := sheet.get_frame_texture(&"walk_right",_step) if _step >= 0 else idle
	draw_texture_rect_region(feet,Rect2(-24,-9,48,16),Rect2(0,44,48,16))
	if _support != Vector2i.ZERO:
		_reach(Vector2i(3,-24),_support,true)
	var shift := Vector2i(_lean >> 1,_lean >> 1)
	var coat := Rect2(0,25,48,19)
	draw_texture_rect_region(idle,Rect2(origin + coat.position + Vector2(shift),coat.size),coat)
	_box(Vector2i(-4,-25)+shift,6,11,APRON)
	_box(Vector2i(-4,-25)+shift,2,12,BROWN)
	_box(Vector2i(-4,-19)+shift,6,2,INK)
	_box(Vector2i(-2,-17)+shift,1,2,Color("a86443"))
	var head := idle
	if _step < 0 and _lean == 0 and String(_sprite.animation).begins_with("idle_"):
		head = sheet.get_frame_texture(&"idle_right",_sprite.frame)
	draw_texture_rect_region(head,Rect2(origin + Vector2(_lean,_lean),Vector2(48,25)),Rect2(0,0,48,25))
	_reach(Vector2i(-2,-25)+shift,_arm,false)
	if _snip != 0:
		_trim()


func _reach(root: Vector2i, palm: Vector2i, far: bool) -> void:
	var elbow := Vector2i((Vector2(root).lerp(Vector2(palm),.5)).round())
	elbow += Vector2i(1 if far else -1, 4 if palm.y < -20 else 2)
	var wrist := palm + Vector2i((Vector2(elbow - palm).normalized()*2.).round())
	_stroke(root,elbow,7,INK)
	_stroke(elbow,wrist,5,INK)
	_stroke(root,elbow,5,Color("916945") if far else CLOTH)
	_stroke(elbow,wrist,3,BROWN)
	_stroke(root+Vector2i.LEFT,elbow+Vector2i.LEFT,2,CLOTH if far else LINEN)
	_stroke(elbow+Vector2i.UP,wrist+Vector2i.UP,1,Color("804432"))
	_box(elbow-Vector2i(2,1),4,2,LINEN)
	_box(palm - Vector2i(2,2),5,4,INK)
	_box(palm - Vector2i(1,1),3,2,SKIN)
	_box(palm,2,1,Color("df8247"))


func _trim() -> void:
	var pin := _arm + Vector2i(4,-1)
	_stroke(_arm,pin,3,INK)
	for side in [-1,1]:
		var tip := pin + Vector2i(5, -1+side*(_snip-1)*2)
		_stroke(pin,tip,3,INK)
		_stroke(pin,tip,1,Color("e1dfc3"))
	_box(pin-Vector2i.ONE,2,2,Color("ca9754"))
