extends "res://scripts/interaction/interactable.gd"

const Pulse := preload("res://scripts/story/pulse_exam.gd")
const Notes := preload("res://scripts/story/case_notes.gd")
var _exam: Pulse
var _review: Notes


func _try_start_dialogue(actor: Node) -> bool:
	if not super._try_start_dialogue(actor):
		return false
	if not actor is CharacterBody2D or not StoryState.is_complete(&"chapter1_met_norwen"):
		return true
	if StoryState.is_complete(&"chapter1_complete"):
		if StoryState.EVENT_SELA_SHADOW_REPORT not in StoryState.remembered_events():
			_review = Notes.new()
			get_parent().add_child(_review)
			_review.prepare_report(actor, _get_resolved_dialogue_lines())
			DialogueUI.dialogue_advanced.connect(_review.next_line)
	elif not StoryState.is_complete(&"chapter1_visited_apothecary"):
		_exam = Pulse.new()
		actor.add_child(_exam)
		if _exam.begin(actor, get_parent()):
			# Leave room for the second hand on the stones.
			DialogueUI.place_inspection(actor, get_parent(), 90.0)
			DialogueUI.dialogue_advanced.connect(_exam.next_line)
		else:
			_exam.queue_free()
			_exam = null
	return true


func _on_dialogue_finished(completed: bool) -> void:
	if is_instance_valid(_exam):
		DialogueUI.dialogue_advanced.disconnect(_exam.next_line)
		_exam.finish()
		_exam = null
	if is_instance_valid(_review):
		DialogueUI.dialogue_advanced.disconnect(_review.next_line)
		_review.finish()
		_review = null
	super._on_dialogue_finished(completed)
