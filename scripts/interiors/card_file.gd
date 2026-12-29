extends StaticBody2D

@onready var _drawer: Node2D = $CardShelf
@onready var _cards: Node2D = $CardShelf/CardsInTray
@onready var _shut := _drawer.position.y
var _movement: Tween


func open_drawer(_actor: Node) -> void:
	_slide(true)
	if not DialogueUI.dialogue_finished.is_connected(_on_read):
		DialogueUI.dialogue_finished.connect(_on_read, CONNECT_ONE_SHOT)


func _on_read(_completed: bool) -> void:
	_slide(false)


func _slide(open: bool) -> void:
	if _movement and _movement.is_running():
		_movement.kill()
	_movement = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS).set_parallel()
	_movement.set_trans(Tween.TRANS_SINE)
	_movement.tween_property(_drawer, "position:y", _shut + (25.0 if open else 0.0), 0.34)
	_movement.tween_property(_cards, "modulate:a", 1.0 if open else 0.0, 0.24)
