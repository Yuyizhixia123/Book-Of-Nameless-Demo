extends Area2D

# Only the existing interaction detector handles input. Keep nearby NPCs selectable.
var interaction_id: StringName:
	get: return name


@export_file("*.tscn") var destination: String
@export var landing: StringName = &"Entrance"
@export var caption := "进入"
@export var approach_from_south := true


func get_interaction_prompt(_actor: Node) -> String:
	return "F  " + caption


func can_interact(actor: Node2D) -> bool:
	if approach_from_south and actor.global_position.y < global_position.y - 32.0:
		return false
	return not get_node("/root/SceneTransitionState").is_transition_locked()


func interact(actor: Node2D) -> void:
	if can_interact(actor):
		get_node("/root/SceneTransitionState").transition_to.call_deferred(destination, landing)
