extends "res://scripts/story/hand_pose.gd"

# Luka remembers the cuts under the smaller bowl. Both hands stay on the
# original sheet grid. A bent finger travels across the open palm, lifts
# between strokes, then relaxes. No marks are left on her skin.
const DRESS := Color("733343")
const SHADE := Color("50202d")
const LIGHT := Color("984954")
const WARM := Color("e99962")
# Offsets of the index fingertip from the centre of the palm, 12 fps.
const TRACE := [
	Vector2i(-3, -4), Vector2i(-3, -2),
	Vector2i(-3, -1), Vector2i(-2, -1), Vector2i(0, -1), Vector2i(2, -1), Vector2i(3, -1),
	Vector2i(2, -4), Vector2i(-1, -4),
	Vector2i(-1, -1), Vector2i(0, -1), Vector2i(1, -1),
	Vector2i(0, -4), Vector2i(-3, -4),
	Vector2i(-3, -1), Vector2i(-2, -1), Vector2i(0, -1), Vector2i(2, -1), Vector2i(3, -1),
	Vector2i(2, -3), Vector2i(-1, -4),
]
var _open := Vector2i(12, -19)
var _girl: AnimatedSprite2D
var _reach := 0.0
var _age := 0.0
var _frame := 0
var _lowering := false
var _hand := Vector2i.ZERO
var _tip := Vector2i.ZERO
var _dip := 0
var _smile := false


func begin(girl: AnimatedSprite2D, side: float, visitor: Node2D) -> void:
	_girl = girl
	# Fold her arms closer on a crowded step. Leave the visitor and lamp in place.
	var gap := (visitor.global_position - girl.global_position).abs()
	if gap.y < 90.0:
		_open.x = clampi(floori((gap.x - 28.0) / girl.global_scale.x) - 5, 8, 12)
	position = girl.position
	scale = girl.scale * Vector2(side, 1)
	texture_filter = TEXTURE_FILTER_NEAREST
	process_mode = PROCESS_MODE_WHEN_PAUSED
	_update_pose()
	girl.hide()


func _process(delta: float) -> void:
	if _lowering:
		_reach = move_toward(_reach, 0.0, delta / 0.23)
		if _reach <= 0.0:
			finish()
			return
	elif _reach < 1.0:
		_reach = move_toward(_reach, 1.0, delta / 0.44)
	else:
		_age += delta
		_frame = mini(TRACE.size() - 1, floori(_age * 12.0))
		_smile = _frame >= 19
		if _age >= 2.0:
			release()
	_update_pose()


func release() -> void:
	_lowering = true


func finish() -> void:
	_girl.show()
	hide()
	set_process(false)
	queue_free()


func _update_pose() -> void:
	var hand := Vector2i(Vector2(3, -15).lerp(_open, smoothstep(0.0, 0.8, _reach)).round())
	var tip := Vector2i(Vector2(1, -14).lerp(_open + TRACE[_frame], smoothstep(0.14, 1.0, _reach)).round())
	var dip := roundi((1.0 if _smile else 2.0) * _reach)
	if _tip != tip or _hand != hand or _dip != dip:
		_tip = tip
		_hand = hand
		_dip = dip
		queue_redraw()


func _draw() -> void:
	var art := _girl.sprite_frames.get_frame_texture(&"idle_right", 0)
	var body := Rect2(0, 25, 48, 35)
	var head := Rect2(0, 0, 48, 26)
	var origin := Vector2(-24, -53)
	# Her open hand comes from the sleeve on the far side.
	var support := _hand + Vector2i(-3, 1)
	_sleeve_to(Vector2i(2, -24), Vector2i(5, -16), support, true)
	draw_texture_rect_region(art, Rect2(origin + body.position, body.size), body)
	_box(Vector2i(-3, -26), 6, 12, SHADE)
	_box(Vector2i(-1, -23), 4, 10, DRESS)
	_box(_hand + Vector2i(-4, -1), 8, 4, INK)
	_box(_hand + Vector2i(-3, 0), 6, 2, WARM)
	_box(_hand + Vector2i(-2, 0), 5, 1, SKIN)
	_box(_hand + Vector2i(3, -2), 2, 3, INK)
	_box(_hand + Vector2i(3, -1), 1, 1, SKIN)
	# Bend the nearer wrist. Only the fingertip touches the palm.
	var wrist := _tip + Vector2i(-3, -3)
	var elbow := Vector2i(roundi(1 + _reach), roundi(-16 - 3 * _reach))
	_sleeve_to(Vector2i(-1, -24), elbow, wrist, false)
	var joint := _tip + Vector2i(-1, -2)
	_stroke(wrist, joint, 4, INK)
	_stroke(joint, _tip, 3, INK)
	_stroke(wrist, joint, 2, SKIN)
	_stroke(joint, _tip, 1, WARM)
	_box(_tip, 1, 1, SKIN)
	var tilt := Vector2i(_dip, _dip)
	draw_texture_rect_region(art, Rect2(origin + Vector2(tilt), head.size), head)
	if _dip == 2:
		_box(tilt + Vector2i(4, -34), 2, 1, Color("f4c7a6"))
		_box(tilt + Vector2i(4, -33), 2, 1, Color("44251f"))
	elif _smile:
		_box(tilt + Vector2i(4, -31), 1, 1, Color("936a56"))


func _sleeve_to(top: Vector2i, elbow: Vector2i, cuff: Vector2i, far: bool) -> void:
	_stroke(top, elbow, 6, INK)
	_stroke(elbow, cuff, 5, INK)
	_stroke(top, elbow, 4, SHADE if far else DRESS)
	_stroke(elbow, cuff, 3, SHADE)
	if not far:
		_stroke(top + Vector2i(-1, -1), elbow + Vector2i.LEFT, 1, LIGHT)
		_stroke(elbow, cuff + Vector2i.UP, 1, DRESS)
