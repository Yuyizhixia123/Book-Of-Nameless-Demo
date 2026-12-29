extends "res://scripts/interaction/interactable.gd"

const Loan := preload("res://scripts/story/lamp_loan.gd")
var _loan: Loan
@onready var _shelf: Node2D = $"../../GroceryStore/ClaimLamp"


func _ready() -> void:
	super._ready()
	StoryState.flag_changed.connect(_sync)
	StoryState.story_reset.connect(_sync)
	StoryState.debug_checkpoint_applied.connect(_sync)
	_sync()


func _sync(_flag = null, _enabled = null) -> void:
	_shelf.visible = not StoryState.is_complete(&"chapter1_visited_general_store")


func _try_start_dialogue(actor: Node) -> bool:
	if not super._try_start_dialogue(actor):
		return false
	if actor is CharacterBody2D and _shelf.visible and StoryState.is_complete(&"chapter1_visited_apothecary"):
		_loan = Loan.new()
		actor.add_child(_loan)
		if _loan.begin(actor, get_parent(), _shelf, _get_resolved_dialogue_lines()):
			DialogueUI.place_inspection(actor,get_parent())
			DialogueUI.dialogue_advanced.connect(_loan.next_line)
		else:
			_loan.queue_free()
			_loan = null
	return true


func _on_dialogue_finished(completed: bool) -> void:
	if is_instance_valid(_loan):
		DialogueUI.dialogue_advanced.disconnect(_loan.next_line)
		_loan.finish()
		_loan = null
	super._on_dialogue_finished(completed)
