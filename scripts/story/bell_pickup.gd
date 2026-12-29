extends "res://scripts/interaction/interactable.gd"

const BellPose := preload("res://scripts/story/bell_pose.gd")
var _pose: BellPose


func _try_start_dialogue(actor: Node) -> bool:
	if not super._try_start_dialogue(actor):
		return false
	if not is_instance_valid(actor) or not story_event_on_dialogue_finished:
		return true
	var lamp := actor.get_node_or_null("CarriedLamp") as Node2D
	var prop := get_node_or_null(highlight_target_path) as Sprite2D
	var sprite := actor.get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
	if lamp and lamp.visible and prop and prop.visible and sprite and sprite.visible:
		_pose = BellPose.new()
		actor.add_child(_pose)
		actor.move_child(_pose, lamp.get_index())
		_pose.begin(sprite, lamp, prop)
		DialogueUI.dialogue_advanced.connect(_pose.inspect_now, CONNECT_ONE_SHOT)
	return true


func _on_dialogue_finished(completed: bool) -> void:
	# Resolve the original story event only after the last line. The prop
	# should still be available on a cancelled reading.
	if is_instance_valid(_pose):
		_pose.finish()
		_pose = null
	super._on_dialogue_finished(completed)
