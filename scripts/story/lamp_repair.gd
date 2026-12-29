extends Node2D

# Marlow takes the lamp by its handle. The two passes use the same motion in
# reverse; a visitor to his right steps out of the path to the anvil first.
const GUEST := [
	Vector2i(-1,-14),Vector2i(3,-15),Vector2i(8,-17),Vector2i(12,-19),
	Vector2i(15,-21),Vector2i(15,-21),Vector2i(12,-20),Vector2i(7,-17),
	Vector2i(3,-16),Vector2i(-1,-14)
]
const SMITH := [
	Vector2i(-1,-15),Vector2i(4,-16),Vector2i(9,-16),Vector2i(13,-18),
	Vector2i(15,-19),Vector2i(15,-19),Vector2i(14,-20),Vector2i(12,-21),
	Vector2i(11,-20),Vector2i(12,-19)
]
enum Stage { APPROACH, TAKE, CLEAR, DELIVER, FIX, TURN, BACK, READY, GIVE, RETURN, DONE }

var _actor: CharacterBody2D
var _marlow: CharacterBody2D
var _hero: AnimatedSprite2D
var _clerk: AnimatedSprite2D
var _lamp: Node2D
var _visitor := preload("res://scripts/story/visitor_step.gd").new()
var _walk := preload("res://scripts/story/counter_step.gd").new()
var _hand := preload("res://scripts/story/pulse_pose.gd").new()
var _smith := preload("res://scripts/story/marlow_pose.gd").new()
var _work := preload("res://scripts/story/anvil_work.gd").new()
var _mark := Vector2.ZERO
var _meet := 0.
var _age := 0.
var _line := 0
var _fix := -1
var _stage := Stage.APPROACH


func begin(player: CharacterBody2D, marlow: CharacterBody2D, anvil: Node2D, lines: PackedStringArray) -> bool:
	add_child(_hand)
	add_child(_smith)
	add_child(_work)
	_hand.hide()
	_smith.hide()
	for i in lines.size():
		if lines[i].begins_with("旁白："):
			_fix = i
			break
	_actor = player
	_marlow = marlow
	_lamp = player.get_node("CarriedLamp")
	_mark = anvil.get_node("Smith").global_position
	if not _lamp.visible or _fix < 1 or _fix+2 >= lines.size() or not _plan():
		return false
	_hero = player.get_node("AnimatedSprite2D")
	_clerk = marlow.get_node("AnimatedSprite2D")
	_hand.setup(_hero,false)
	_smith.setup(_clerk)
	_work.setup(anvil,_smith,_lamp)
	process_mode = PROCESS_MODE_WHEN_PAUSED
	process_priority = 1
	z_index = 1
	return true


func _plan() -> bool:
	if not _visitor.begin(_actor,_marlow,92.):
		return false
	var path := _visitor.path
	_meet = path.get_baked_length()
	var waiting := path.get_point_position(path.point_count - 1)
	if _visitor.sign_x < 0.:
		var from := _actor.global_transform
		from.origin = waiting
		var move := Vector2.DOWN * 127.
		if _actor.test_move(from,move):
			return false
		waiting += move
		path.add_point(waiting)
	return _walk.can_visit(_marlow,_actor,waiting,PackedVector2Array([_mark,_marlow.global_position]))


func next_line() -> void:
	_line += 1


func _advance(next: Stage) -> void:
	_stage = next
	_age = 0.


func _process(delta: float) -> void:
	var pace := 1.
	if _line >= _fix and _stage <= Stage.DELIVER:
		pace = 1.5
	if _line > _fix and _stage <= Stage.READY:
		pace = 1.72 if _line >= _fix + 2 else 1.3
	_age += delta * pace
	var travel := 165. * delta * pace
	match _stage:
		Stage.APPROACH:
			var there := _step_to(_meet,travel)
			if there:
				_face()
			_lamp.align_grip()
			_lamp.position += _hero.position
			if there and _line >= _fix-1:
				_advance(Stage.TAKE)
				_exchange(false)
		Stage.TAKE:
			if _exchange(false):
				_hero.show()
				_hand.hide()
				_advance(Stage.CLEAR)
		Stage.CLEAR:
			if _visitor.sign_x > 0.:
				if _turn(1.,false):
					_advance(Stage.DELIVER)
			else:
				_carry(1.,false)
				if _step_to(_visitor.path.get_baked_length(),travel):
					_actor.face_direction(&"up")
					_advance(Stage.DELIVER)
		Stage.DELIVER:
			var at_work := _walk.walk_to(_mark,travel)
			_carry(1.,false,not at_work)
			if at_work:
				_marlow.face_direction(&"right")
				if _line >= _fix:
					_advance(Stage.FIX)
		Stage.FIX:
			if _work.perform(_age) and _line > _fix:
				_advance(Stage.TURN)
		Stage.TURN:
			if _turn(-1.,true):
				_advance(Stage.BACK)
		Stage.BACK:
			var at_home := _walk.walk_to(_marlow.global_position,travel)
			_carry(-1.,true,not at_home)
			if at_home:
				_marlow.face_direction(&"left")
				_advance(Stage.READY)
		Stage.READY:
			var ready := true
			if _visitor.sign_x < 0.:
				var there := _step_to(_meet,travel)
				ready = _turn(1.,true) and there
			else:
				_carry(-1.,true)
			if ready:
				_face()
				if _line >= _fix + 2:
					_advance(Stage.GIVE)
					_exchange(true)
		Stage.GIVE:
			if _exchange(true):
				_smith.hide()
				_hand.hide()
				_clerk.show()
				_hero.show()
				_advance(Stage.RETURN)
		Stage.RETURN:
			if _step_to(0.,travel):
				_walk.restore(_actor)
				_advance(Stage.DONE)
				# DialogueUI keeps the player's own grip and flame alive.
				set_process(false)
			_lamp.walk_from_repair(_hero.position)


func _step_to(goal: float, amount: float) -> bool:
	if not is_equal_approx(_visitor.distance,goal):
		_visitor.move_to(move_toward(_visitor.distance,goal,amount))
	return is_equal_approx(_visitor.distance,goal)


func _face() -> void:
	_actor.face_direction(&"right" if _visitor.sign_x > 0 else &"left")
	_marlow.face_direction(&"left" if _visitor.sign_x > 0 else &"right")


func _place(direction: float) -> void:
	_clerk.hide()
	_smith.show()
	_smith.global_transform = Transform2D(0., _clerk.global_scale * Vector2(direction,1.), 0., _clerk.global_position)


func _exchange(repaired: bool) -> bool:
	var step := mini(floori(_age*14.), GUEST.size()-1)
	var i := GUEST.size()-1-step if repaired else step
	_place(-_visitor.sign_x)
	_hero.hide()
	_hand.show()
	_hand.global_transform = Transform2D(0., _hero.global_scale * Vector2(_visitor.sign_x,1.), 0., _hero.global_position)
	var wrist: Vector2i = GUEST[i]
	_hand.pose(Vector2i(roundi(wrist.x*.45),-18),wrist,false,int(i in [3,4,5,6]))
	_smith.pose(SMITH[i],Vector2i.ZERO,int(i in [3,4,5,6]))
	var grip := _hand.to_global(wrist) if i < 5 else _smith.to_global(SMITH[i])
	_lamp.show_repair(grip,repaired,repaired)
	return step == GUEST.size()-1


func _carry(dir: float, repaired: bool, walking := false) -> void:
	_place(dir)
	_smith.pose(SMITH[-1],Vector2i.ZERO,0,_clerk.frame if walking else -1)
	_lamp.show_repair(_smith.to_global(SMITH[-1]),repaired,repaired)


func _turn(dir: float, repaired: bool) -> bool:
	var x := roundi(lerpf(-12.,12.,smoothstep(0.,.29,_age))*dir)
	var front := absi(x) <= 9
	_place(1. if front or x>0 else -1.)
	var fist := Vector2i(x if front else absi(x),-19)
	_smith.pose(fist,Vector2i.ZERO,0,-1,front)
	_lamp.show_repair(_smith.to_global(fist),repaired,repaired)
	return _age >= .29


func finish() -> void:
	set_process(false)
	hide()
	_work.restore()
	_hero.position = Vector2.ZERO
	_hero.show()
	_actor.queue_redraw()
	_walk.restore(_actor)
	_lamp.resume_grip()
	queue_free()
