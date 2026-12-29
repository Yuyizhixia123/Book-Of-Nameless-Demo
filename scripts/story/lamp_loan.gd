extends Node2D

const Approach := preload("res://scripts/story/visitor_step.gd")
const LIFT := [
	Vector2i(0,-15), Vector2i(5,-16), Vector2i(9,-19), Vector2i(13,-24),
	Vector2i(14,-30), Vector2i(14,-34), Vector2i(14,-34), Vector2i(15,-35),
	Vector2i(16,-32), Vector2i(15,-28), Vector2i(14,-24), Vector2i(13,-21),
]
const BEND := [0,1,2,3,3,3,3,2,2,1,0,0]
const WRAP := [
	Vector2i(5,-14), Vector2i(9,-17), Vector2i(12,-19), Vector2i(14,-20),
	Vector2i(15,-22), Vector2i(14,-24), Vector2i(12,-23), Vector2i(12,-20),
	Vector2i(14,-18), Vector2i(10,-16), Vector2i(7,-14), Vector2i.ZERO,
]
const FOLD := [0,0,0,0,-1,-2,-3,-2,-1,0,0,0]
const OFFER := [
	Vector2i(13,-21), Vector2i(14,-22), Vector2i(15,-22), Vector2i(16,-21),
	Vector2i(17,-20), Vector2i(17,-20), Vector2i(16,-19), Vector2i(12,-18),
	Vector2i(8,-16), Vector2i(3,-15), Vector2i(0,-15)
]
const ACCEPT := [
	Vector2i(-1,-14), Vector2i(2,-15), Vector2i(6,-16), Vector2i(11,-19),
	Vector2i(14,-21), Vector2i(14,-21), Vector2i(15,-20), Vector2i(13,-18),
	Vector2i(10,-17), Vector2i(5,-16), Vector2i(-1,-14)
]

enum Stage { ASIDE, FETCH, LIFTING, TURN, PRESENT, SECURE, GIVE, RETREAT, RETURN, DONE }
var _stage := Stage.ASIDE
var _step: Approach
var _shopkeeper := preload("res://scripts/story/counter_step.gd").new()
var _merchant := preload("res://scripts/story/bain_pose.gd").new()
var _hand := preload("res://scripts/story/pulse_pose.gd").new()
var _actor: CharacterBody2D
var _bain: CharacterBody2D
var _hero: AnimatedSprite2D
var _clerk: AnimatedSprite2D
var _shelf: Node2D
var _lamp: Node2D
var _ticket: Node2D
var _held: Node2D
var _meet := Vector2.ZERO
var _counter := Vector2.ZERO
var _line := 0
var _lift := -1
var _wrap := -1
var _age := 0.


func begin(actor: CharacterBody2D, bain: CharacterBody2D, shelf: Node2D, lines: PackedStringArray) -> bool:
	for i in lines.size():
		if lines[i].begins_with("旁白："):
			if _lift < 0:
				_lift = i
			else:
				_wrap = i
				break
	add_child(_merchant)
	add_child(_hand)
	hide()
	_actor = actor
	_bain = bain
	_shelf = shelf
	if _lift < 0 or _wrap < 0 or _wrap + 1 >= lines.size() or not _plan():
		return false
	_hero = actor.get_node("AnimatedSprite2D")
	_clerk = bain.get_node("AnimatedSprite2D")
	_held = actor.get_node("CarriedLamp")
	_lamp = preload("res://scenes/interiors/OldOilLamp.tscn").instantiate()
	_lamp.lit = false
	add_child(_lamp)
	for piece in [_merchant, _hand, _lamp]:
		piece.hide()
	_lamp.global_scale = shelf.global_scale
	_ticket = _lamp.get_node("Ticket")
	_merchant.setup(_clerk)
	_hand.setup(_hero, false)
	process_mode = PROCESS_MODE_WHEN_PAUSED
	process_priority = 1
	z_index = 1
	show()
	return true


func _plan() -> bool:
	_counter = _shelf.global_position + Vector2(41,67)
	var base := _bain.global_position
	for opposite: bool in [false, true]:
		_step = Approach.new()
		var left := (_actor.global_position.x < base.x) != opposite
		_meet = Vector2(_counter.x, base.y) if left else base
		if not _step.begin(_actor, _bain, 92. + base.x - _meet.x, opposite):
			continue
		var guest := _step.path.get_point_position(_step.path.point_count - 1)
		if _shopkeeper.can_visit(_bain, _actor, guest, PackedVector2Array([_counter, _meet, base])):
			return true
	return false


func next_line() -> void:
	_line += 1


func _advance(next: Stage) -> void:
	_stage = next
	_age = 0.


func _process(delta: float) -> void:
	if _line < _lift - 1:
		return
	var fast := (_stage < Stage.SECURE and _line > _lift) or (_stage == Stage.SECURE and _line > _wrap)
	_age += delta * (1.75 if fast else 1.)
	var speed := 230. if fast else 150.
	match _stage:
		Stage.ASIDE:
			var length := _step.path.get_baked_length()
			_step.move_to(minf(length, _step.distance + delta * speed * 1.25))
			if _step.distance >= length:
				_actor.face_direction(&"right" if _step.sign_x > 0 else &"left")
				_advance(Stage.FETCH)
		Stage.FETCH:
			if _shopkeeper.walk_to(_counter, delta * speed):
				_bain.face_direction(&"left")
				if _line >= _lift:
					_clerk.hide()
					_show_merchant(-1.)
					_merchant.pose(LIFT[0])
					_advance(Stage.LIFTING)
		Stage.LIFTING:
			var i := mini(floori(_age * 15.), LIFT.size() - 1)
			_merchant.pose(LIFT[i], BEND[i])
			if i >= 5:
				_shelf.hide()
				_lamp.show()
				_grip(_merchant.to_global(LIFT[i]))
			if i == LIFT.size() - 1:
				_advance(Stage.TURN if _step.sign_x < 0 else Stage.PRESENT)
		Stage.TURN:
			var x := roundi(lerpf(-13.,13.,smoothstep(.03,.32,_age)))
			var palm := Vector2i(x, -20)
			var front := absi(x) <= 9
			_show_merchant(1.0 if front or x > 0 else -1.0)
			_merchant.pose(palm if front else Vector2i(absi(x),-20), 0, Vector2i.ZERO, -1, front)
			_grip(_clerk.global_position + Vector2(palm) * _clerk.global_scale)
			if _age >= .32:
				_advance(Stage.PRESENT)
		Stage.PRESENT:
			var arrived := _shopkeeper.walk_to(_meet, delta * speed)
			_show_merchant(-_step.sign_x)
			_merchant.pose(LIFT[-1], 0, Vector2i.ZERO, -1 if arrived else _clerk.frame)
			_grip(_merchant.to_global(LIFT[-1]))
			if arrived:
				_bain.face_direction(&"left" if _step.sign_x > 0 else &"right")
				if _line >= _wrap:
					_advance(Stage.SECURE)
		Stage.SECURE:
			_wrap_tag()
		Stage.GIVE:
			_give()
		Stage.RETREAT:
			if _shopkeeper.walk_to(_bain.global_position, delta * speed):
				_bain.face_direction(&"left" if _step.sign_x > 0 else &"right")
				_advance(Stage.RETURN)
			_follow_hand()
		Stage.RETURN:
			_step.move_to(maxf(0., _step.distance - delta * speed * 1.25))
			if _step.distance <= 0.:
				_shopkeeper.restore(_actor)
				_advance(Stage.DONE)
			_follow_hand()
		Stage.DONE:
			_follow_hand()


func _show_merchant(direction: float) -> void:
	_merchant.global_transform = Transform2D(0., _clerk.global_scale * Vector2(direction,1.), 0., _clerk.global_position)
	_merchant.show()


func _grip(at: Vector2) -> void:
	_lamp.global_position = at + Vector2.DOWN * 26. * _lamp.global_scale


func _wrap_tag() -> void:
	var i := mini(floori(_age * 14.), WRAP.size() - 1)
	var wrist := Vector2i(13,-21 + int(FOLD[i]))
	var pinch: Vector2i = WRAP[i]
	if i in [3,4,5,6,7]:
		pinch.x += roundi(-_step.sign_x * 3.)
	_merchant.pose(wrist, int(i >= 2 and i < 9), pinch)
	_grip(_merchant.to_global(wrist))
	_ticket.position = Vector2(0,-26) + Vector2(FOLD[i] * 4, FOLD[i] * 2)
	if i == WRAP.size() - 1 and _line > _wrap:
		_hero.hide()
		_hand.global_transform = Transform2D(0., _hero.global_scale * Vector2(_step.sign_x,1.), 0., _hero.global_position)
		_hand.show()
		_advance(Stage.GIVE)
		_give()


func _give() -> void:
	var i := mini(floori(_age * 13.), OFFER.size() - 1)
	var wrist: Vector2i = ACCEPT[i]
	_hand.pose(Vector2i(roundi(wrist.x * .45),-18),wrist,false,int(i >= 3 and i < 8))
	_merchant.pose(OFFER[i], int(i >= 3 and i < 7))
	_grip(_merchant.to_global(OFFER[i]) if i <= 5 else _hand.to_global(wrist))
	if i == OFFER.size() - 1:
		_hand.hide()
		_merchant.hide()
		_clerk.show()
		_hero.show()
		_advance(Stage.RETREAT)


func _follow_hand() -> void:
	# Use the normal walk grips, including the half-cycle for a left turn.
	_held.align_grip()
	z_index = 0
	show_behind_parent = _held.show_behind_parent
	_lamp.global_position = _actor.to_global(_held.position + _hero.position)


func finish() -> void:
	set_process(false)
	hide()
	_hero.position = Vector2.ZERO
	_hero.show()
	_actor.queue_redraw()
	_shopkeeper.restore(_actor)
	_shelf.show()
	queue_free()
