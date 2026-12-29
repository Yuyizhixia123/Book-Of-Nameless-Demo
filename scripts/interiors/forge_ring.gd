extends Node2D

# The ring is taken during the repair outside, even if this is the first visit.
func _ready() -> void:
	StoryState.flag_changed.connect(_on_flag_changed)
	StoryState.story_reset.connect(_sync)
	StoryState.debug_checkpoint_applied.connect(_sync.unbind(1))
	_sync()


func _on_flag_changed(flag: StringName, _value: bool) -> void:
	if flag == StoryState.FLAG_CHAPTER1_VISITED_BLACKSMITH:
		_sync()


func _sync() -> void:
	visible = not StoryState.is_complete(StoryState.FLAG_CHAPTER1_VISITED_BLACKSMITH)
