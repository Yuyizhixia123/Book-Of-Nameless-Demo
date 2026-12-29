extends "res://scripts/interaction/interactable.gd"

const Exchange := preload("res://scripts/story/bell_exchange.gd")
var _exchange: Exchange
@onready var _waiting := $"../Waiting"


func _try_start_dialogue(actor: Node) -> bool:
	if not super._try_start_dialogue(actor):
		return false
	if actor is CharacterBody2D and StoryState.is_complete(&"chapter1_seen_memory") and not StoryState.is_complete(&"chapter1_returned_to_luka"):
		_exchange = Exchange.new()
		actor.add_child(_exchange)
		if _exchange.begin(actor, get_parent(), _get_resolved_dialogue_lines()):
			DialogueUI.dialogue_advanced.connect(_exchange.next_line)
		else:
			_exchange.queue_free()
			_exchange = null
	elif StoryState.is_complete(&"chapter1_town_tour_complete") and not StoryState.is_complete(&"chapter1_luka_request_accepted"):
		_waiting.listen(_get_resolved_dialogue_lines())
	return true


func _on_dialogue_finished(completed: bool) -> void:
	_waiting.finish()
	if is_instance_valid(_exchange):
		DialogueUI.dialogue_advanced.disconnect(_exchange.next_line)
		_exchange.finish()
		_exchange = null
	super._on_dialogue_finished(completed)
