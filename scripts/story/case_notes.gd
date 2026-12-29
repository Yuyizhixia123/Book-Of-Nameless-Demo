extends "res://scripts/story/pulse_pose.gd"

# Keep the pocket notebook on the same grid as the sleeve. Its two ink
# marks survive the second visit. The pen lifts before it can cross them out.
const PAPER := Color("ddc69a")
const EDGE := Color("9a704c")
const COVER := Color("653d30")
const MARK := Color("513d45")
const BEATS := [
	.0,.075,.15,.23,.31,.39,.48,.55,.62,.69,.76,.83,.91,1.09,
	1.18,1.26,1.35,1.43,1.51,1.59,1.67,1.76,1.92,2.05,2.17,2.30
]
const TIP := [
	Vector2i(4,-17),Vector2i(6,-19),Vector2i(8,-20),Vector2i(10,-21),
	Vector2i(10,-22),Vector2i(10,-22),Vector2i(11,-19),Vector2i(11,-18),
	Vector2i(12,-19),Vector2i(13,-19),Vector2i(13,-18),Vector2i(14,-19),
	Vector2i(13,-22),Vector2i(13,-22),Vector2i(12,-22),Vector2i(11,-22),
	Vector2i(10,-21),Vector2i(9,-19),Vector2i(9,-18),Vector2i(10,-19),
	Vector2i(11,-18),Vector2i(11,-21),Vector2i(10,-21),Vector2i(7,-21),
	Vector2i(5,-18),Vector2i(2,-15)
]
var _frame := -1
var _age := 0.
var _review := false
var _lift := Vector2i.ZERO
var _page := 0
var _turn := -1
var _sprite: AnimatedSprite2D
var _visitor: CharacterBody2D


func prepare_report(visitor: CharacterBody2D, lines: PackedStringArray) -> void:
	_visitor = visitor
	_sprite = get_parent().get_node("AnimatedSprite2D")
	hide()
	for i in lines.size():
		if lines[i].begins_with("旁白："):
			_turn = i
			break


func next_line() -> void:
	_page += 1
	if _page == _turn:
		var offset: float = _visitor.global_position.x - get_parent().global_position.x
		var side := 1.0 if offset >= 0. else -1.0
		if absf(offset) < 82.:
			side = -side
		# Raise the page above the visitor's hair in a head-on conversation.
		if absf(offset) < 32. and _visitor.global_position.y > _sprite.global_position.y:
			_lift = Vector2i(1,-3)
		setup(_sprite, true)
		scale = _sprite.scale * Vector2(side, 1)
		_sprite.hide()
		show()
		take_out(true)
	elif _frame >= 0:
		_stow()


func _stow() -> void:
	set_process(false)
	hide()
	_sprite.show()
	get_parent().face_visitor(_visitor)


func finish() -> void:
	if visible:
		_stow()
	queue_free()


func take_out(review: bool) -> void:
	process_mode = PROCESS_MODE_WHEN_PAUSED
	_review = review
	_frame = 0
	set_process(true)
	_turn_page()


func _process(delta: float) -> void:
	if _frame < 0:
		return
	_age += delta
	var last := 19 if _review else BEATS.size() - 1
	var before := _frame
	while _frame < last and _age >= BEATS[_frame + 1]:
		_frame += 1
	if _frame != before:
		_turn_page()
	if _frame == last:
		set_process(false)


func _turn_page() -> void:
	var tip: Vector2i = TIP[_frame]
	if _review and _frame >= 6:
		tip = Vector2i(12,-22)
		if _frame >= 9:
			tip = Vector2i(13,-20)
		if _frame >= 16:
			tip += Vector2i(mini(1,_frame-16), 16 - _frame)
	if _frame >= 2:
		tip += _lift
	var wrist := tip - Vector2i(1,3)
	if _frame == 0 or _frame == 25:
		wrist = Vector2i(-1,-15)
	var elbow := Vector2i(roundi(wrist.x * .46) - 1,clampi(roundi(wrist.y * .5) - 9, -23, -16))
	pose(elbow, wrist, false, int(_frame > 2 and (_review or _frame < 23)))
	queue_redraw()


func _nurse_arm() -> void:
	if _frame <= 0 or _frame >= 25:
		super._nurse_arm()
		return
	var hold := Vector2i(10,-15) + _lift
	if _frame < 4:
		hold += Vector2i((_frame - 4) * 2,4 - _frame)
	if not _review:
		if _frame in [14,15]:
			hold += Vector2i(14 - _frame, _frame - 14)
		if _frame >= 16:
			hold = Vector2i(10,-18)
		if _frame >= 22:
			hold += Vector2i(22 - _frame, _frame - 22) * 2
	_stroke(Vector2i(3,-22), hold, 5, INK)
	_stroke(Vector2i(3,-22), hold, 3, SHADE)
	_box(hold - Vector2i(2,2), 6, 5, INK)
	_box(hold - Vector2i(1,1), 4, 3, SKIN)
	if _review or _frame <= 15:
		_book(hold)
	elif _frame >= 18:
		_box(hold + Vector2i(-1,0), 1, 1, MARK)
		if _frame >= 20:
			_box(hold + Vector2i(1,0), 1, 1, MARK)
	var nib := _wrist + Vector2i(1,3)
	if _frame > 1 and _frame < 24:
		var end := nib - Vector2i(2,9)
		_stroke(end, nib, 2, INK)
		_stroke(end, nib - Vector2i(0,1), 1, Color("c38d53"))
		_box(end,1,1,CUFF)
	super._nurse_arm()


func _book(hold: Vector2i) -> void:
	var at := hold - Vector2i(5,6)
	if _frame < 3 or (not _review and _frame >= 14):
		_box(at + Vector2i(2,0), 6, 7, INK)
		_box(at + Vector2i(3,1), 4, 5, COVER)
		_box(at + Vector2i(6,1), 1, 5, PAPER)
		return
	_box(at,11,7,INK)
	_box(at + Vector2i(1,1),9,5,COVER)
	_box(at + Vector2i(1,1),9,4,PAPER)
	_box(at + Vector2i(5,1),1,5,COVER)
	_box(at + Vector2i(2,2),2,1,Color("af8159"))
	if _review and _frame in [5,6,7]:
		var leaf := at + Vector2i(12 - _frame, -1)
		_box(leaf, 3, 6, EDGE)
		_box(leaf, 2, 5, Color("edd9ac"))
		return
	if _frame >= 7:
		_box(at + Vector2i(6,2), 1, 2, MARK)
	if _frame >= 10 or (_review and _frame >= 8):
		_box(at + Vector2i(8,2), 1, 2, MARK)
