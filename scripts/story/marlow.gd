extends "res://scripts/interaction/interactable.gd"

const Repair := preload("res://scripts/story/lamp_repair.gd")
@onready var _anvil: Node2D = $"../../Scenery/TownLife/Anvil001"
var _repair: Repair


func _try_start_dialogue(actor: Node) -> bool:
	if not super._try_start_dialogue(actor):
		return false
	if not actor is CharacterBody2D or StoryState.is_complete(&"chapter1_visited_blacksmith"):
		return true
	if StoryState.is_complete(&"chapter1_visited_general_store"):
		_repair = Repair.new()
		actor.add_child(_repair)
		if _repair.begin(actor, get_parent(), _anvil, _get_resolved_dialogue_lines()):
			DialogueUI.place_inspection(actor,get_parent(),126.)
			DialogueUI.dialogue_advanced.connect(_repair.next_line)
		else:
			_repair.queue_free()
			_repair = null
	return true


func _on_dialogue_finished(completed: bool) -> void:
	if is_instance_valid(_repair):
		DialogueUI.dialogue_advanced.disconnect(_repair.next_line)
		_repair.finish()
		_repair = null
	super._on_dialogue_finished(completed)
