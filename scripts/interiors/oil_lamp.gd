@tool
extends Node2D

# A cold insert replaces only the glass and the damaged edge. The grip and
# point of contact with the sill are identical in both versions.
@export var lit := true:
	set(value):
		lit = value
		if is_node_ready():
			_refresh()


func _ready() -> void:
	_refresh()


func _refresh() -> void:
	$Glass/Cold.visible = not lit
	for part in [$Glass/GlassEdge, $Glass/Chamber, $Glass/Light, $Glass/Flame, $Glass/HammerMark]:
		part.visible = lit


func repair_pose(straight: bool, burning: bool, sway: float) -> void:
	if lit != burning:
		lit = burning
	$Glass/Cold/Chip.visible = not straight
	$Glass/Cold/BentLip.visible = not straight
	$Glass/HammerMark.visible = straight or burning
	$Glass/Flame.position.x = sway
	$Glass/Flame.scale.y = 1. - absf(sway) * .21
