extends "res://scripts/interaction/interactable.gd"

const Handover := preload("res://scripts/story/counter_key.gd")
var _handover: Handover


func _try_start_dialogue(actor: Node) -> bool:
	if not super._try_start_dialogue(actor):
		return false
	if not StoryState.is_complete(&"chapter1_returned_to_luka") \
			or StoryState.is_complete(&"chapter1_lodging_granted"):
		return true
	var desk := get_node_or_null("../../CounterForeground/Reception") as Node2D
	if not desk or not actor is CharacterBody2D:
		return true
	# The four optional ink lines are tagged. This is the narrator's first
	# regular line in the report, whether or not we just tried another sheet.
	var report := _get_resolved_dialogue_lines()
	for i in report.size():
		if report[i].begins_with("旁白："):
			_handover = Handover.new()
			desk.add_child(_handover)
			_handover.begin(get_parent(), actor, i)
			DialogueUI.dialogue_advanced.connect(_handover.next_line)
			break
	return true


func _on_dialogue_finished(completed: bool) -> void:
	if is_instance_valid(_handover):
		DialogueUI.dialogue_advanced.disconnect(_handover.next_line)
		_handover.finish()
		_handover = null
	super._on_dialogue_finished(completed)
