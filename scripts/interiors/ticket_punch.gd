extends StaticBody2D

@onready var _lever: Node2D = $Handle
@onready var _paper: Node2D = $Chad
var _jam: Tween


func test_handle(actor: Node2D) -> void:
	if _jam and _jam.is_running():
		_jam.kill()
	_paper.modulate.a = 0.0
	_paper.position = Vector2(37.0, -61.0)
	_paper.rotation = 0.0
	_lever.rotation = 0.0
	# Let the paper drift past the reader's shoulder when standing directly at the press.
	var landing_x := 68.0 if to_local(actor.global_position).x < 37.0 else 6.0
	_jam = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	for stop in [0.19, 0.29]:
		_jam.tween_property(_lever, "rotation", stop, 0.125).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		_jam.tween_property(_lever, "rotation", 0.0, 0.12).set_trans(Tween.TRANS_SINE)
	_jam.tween_property(_paper, "modulate:a", 1.0, 0.04)
	_jam.parallel().tween_property(_paper, "position:x", landing_x, 0.48)
	_jam.parallel().tween_property(_paper, "position:y", 6.0, 0.48).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_jam.parallel().tween_property(_paper, "rotation", 4.3, 0.48)
	_jam.tween_property(_paper, "modulate:a", 0.0, 0.65).set_delay(1.7)
