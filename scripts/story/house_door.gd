extends "res://scripts/interaction/interactable.gd"

const FirstNight := preload("res://scripts/story/first_night.gd")
var _night: FirstNight


func _try_start_dialogue(actor: Node) -> bool:
	if not super._try_start_dialogue(actor):
		return false
	if actor is CharacterBody2D and StoryState.is_complete(&"chapter1_lodging_granted") and not StoryState.is_complete(&"chapter1_complete"):
		_night = FirstNight.new()
		add_child(_night)
		_night.begin(actor, $"../../YSortObjects/AbandonedManor01/FieldHouseLight")
		DialogueUI.dialogue_advanced.connect(_night.next_line)
	return true


func _on_dialogue_finished(completed: bool) -> void:
	if is_instance_valid(_night):
		DialogueUI.dialogue_advanced.disconnect(_night.next_line)
		_night.finish()
		_night = null
	super._on_dialogue_finished(completed)
