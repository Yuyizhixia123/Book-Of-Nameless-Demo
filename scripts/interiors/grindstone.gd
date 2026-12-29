extends StaticBody2D

@onready var _wheel: Node2D = $Stone
@onready var _pedal: Node2D = $Pedal
@onready var _ripples: Node2D = $Ripples
@onready var _silt: Node2D = $Silt
var _turn: Tween
var _target_angle := 0.0


func turn_halfway(_actor: Node) -> void:
	if _turn and _turn.is_running():
		_turn.kill()
	_wheel.rotation = fmod(_target_angle, TAU)
	_target_angle = _wheel.rotation + PI
	# The inspection panel pauses the world. Finish this single, local motion while it is open.
	_turn = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS).set_parallel()
	_turn.tween_property(_pedal, "position:y", 4.0, 0.11)
	_turn.tween_property(_pedal, "position:y", 0.0, 0.34).from(4.0).set_delay(0.12)
	_turn.tween_property(_wheel, "rotation", _target_angle, 0.78).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_silt.position.y = 0.0
	_silt.modulate.a = 1.0
	_turn.tween_property(_silt, "position:y", 4.0, 0.86).set_delay(0.18)
	_turn.tween_property(_silt, "modulate:a", 0.0, 0.52).set_delay(0.52)
	_turn.tween_property(_ripples, "modulate:a", 0.85, 0.18)
	_turn.tween_property(_ripples, "modulate:a", 0.0, 0.66).from(0.85).set_delay(0.18)
