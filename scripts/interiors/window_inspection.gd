extends "res://scripts/interaction/interactable.gd"

# If the lamp is hidden by the player's head, step just far enough to see it.
# As in the bell exchange, the body, camera and saved location stay put.
var _step: Tween
var _stride := preload("res://scripts/stride.gd").new()


func _try_start_dialogue(actor: Node) -> bool:
	if not super._try_start_dialogue(actor):
		return false
	if not actor is CharacterBody2D or not actor.has_method("face_direction"):
		return true
	var sprite := actor.get_node("AnimatedSprite2D") as AnimatedSprite2D
	var pixel := sprite.global_scale.x
	var offset: Vector2 = actor.global_position - $OldOilLamp.global_position
	if absf(offset.x) >= 12.0 * pixel or offset.y > 49.0 * pixel:
		return true
	var side := -1.0 if offset.x <= 0.0 else 1.0
	var distance := side * pixel * 15.0 - offset.x
	if actor.test_move(actor.global_transform, Vector2(distance, 0.0)):
		return true
	var walk := _slide.bind(actor, sprite)
	var rest := _stride.rest.bind(sprite, &"up")
	var duration := absf(distance) / 136.0
	_step = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_step.tween_method(walk, 0.0, distance, duration)
	_step.tween_callback(rest)
	_step.tween_interval(1.65)
	_step.tween_method(walk, distance, 0.0, duration)
	_step.tween_callback(rest)
	get_node("/root/DialogueUI").dialogue_finished.connect(_restore.bind(actor, sprite), CONNECT_ONE_SHOT)
	return true


func _slide(x: float, actor: CharacterBody2D, sprite: AnimatedSprite2D) -> void:
	var delta_x := x - sprite.position.x * actor.global_scale.x
	sprite.position.x = x / actor.global_scale.x
	actor.queue_redraw()
	if absf(delta_x) > 0.01:
		_stride.advance(sprite, &"left" if delta_x < 0.0 else &"right", absf(delta_x), false)


func _restore(_completed: bool, actor: CharacterBody2D, sprite: AnimatedSprite2D) -> void:
	_step.kill()
	sprite.position.x = 0.0
	actor.queue_redraw()
	_stride.rest(sprite, &"up")
