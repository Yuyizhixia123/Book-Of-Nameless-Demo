extends "res://scripts/story/hand_pose.gd"


func _bell(hand: Vector2i, swing: int = 0, lift: int = 0, loop_only: bool = false) -> void:
	# Faded loop, copper lip and the dark crack from the inventory icon.
	var cord := Color("732c20")
	var edge := Color("3c2015")
	var bronze := Color("a95f2e")
	var gold := Color("d7994d")
	var rim := Color("ffdf8f")
	var hook := hand + Vector2i(swing, 5 - lift)
	_stroke(hand, hook, 2, cord)
	_stroke(hand, hook, 1, Color("cc6241"))
	_box(hand + Vector2i(2,1), 2, 2, cord)
	_box(hand + Vector2i(3,3), 1, 2, cord)
	if loop_only:
		return
	_box(hook + Vector2i(-2,-1), 4, 11, edge)
	_box(hook + Vector2i(-3,1), 6, 6, edge)
	_box(hook + Vector2i(-4,3), 8, 5, edge)
	_box(hook + Vector2i(-2,2), 4, 5, bronze)
	_box(hook + Vector2i(-3,3), 6, 4, bronze)
	_box(hook + Vector2i(-3,3), 3, 4, gold)
	_box(hook + Vector2i(-5,6), 10, 3, edge)
	_box(hook + Vector2i(-4,7), 8, 1, gold)
	_box(hook + Vector2i(-2,2), 1, 3, rim)
	_box(hook + Vector2i(-1,9), 2, 1, bronze)
	_box(hook + Vector2i(1,4), 1, 2, edge)
	_box(hook + Vector2i(0,5), 1, 2, edge)
	_box(hook + Vector2i(1,7), 1, 1, edge)
