extends StaticBody2D

@onready var _wheel: Node2D = $Flywheel
@onready var _thread: Line2D = $Yarn
var _turn: Tween


func pull_yarn(_actor: Node) -> void:
	if _turn and _turn.is_running():
		_turn.kill()
	_wheel.rotation = wrapf(_wheel.rotation, -PI, PI)
	_turn = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_turn.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_turn.tween_property(_wheel, "rotation", _wheel.rotation - 2.58, 0.84)
	_turn.parallel().tween_method(_tension, 0.0, 1.0, 0.48)
	_turn.tween_method(_tension, 1.0, 0.0, 0.45)


func _tension(amount: float) -> void:
	_thread.set_point_position(0, Vector2(-68.0 + 5.0 * amount, -10.0 - 7.0 * amount))
	_thread.set_point_position(1, Vector2(-62.0, -15.0 - 11.0 * amount))
	_thread.set_point_position(3, Vector2(-55.0 - 3.0 * amount, -46.0))
