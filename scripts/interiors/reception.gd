extends Node2D

# The loose sheet is reserved after the first visit. It goes inside the
# ledger as soon as Norwen demonstrates that his own ink holds.
func _ready() -> void:
	StoryState.flag_changed.connect(_flags)
	StoryState.event_remembered.connect(_event)
	StoryState.story_reset.connect(refresh)
	StoryState.debug_checkpoint_applied.connect(_event)
	refresh()


func _flags(_flag: StringName, _enabled: bool) -> void:
	refresh()


func _event(_id: StringName) -> void:
	refresh()


func refresh() -> void:
	var closed := StoryState.is_complete(&"chapter1_lodging_granted")
	$Ledger/Open.visible = not closed
	$Ledger/Cover.visible = closed
	$Reserved.visible = not closed and StoryState.is_complete(&"chapter1_met_norwen") \
			and &"norwen_second_sheet" not in StoryState.remembered_events()
