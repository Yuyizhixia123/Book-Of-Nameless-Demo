extends Area2D

@export var interact_action: StringName = &"interact"
@export var prompt_screen_offset: Vector2 = Vector2(72.0, -82.0)
@export var prompt_viewport_padding: Vector2 = Vector2(10.0, 10.0)

const PROMPT_HEIGHT := 36.0
const PROMPT_MIN_WIDTH := 68.0
const PROMPT_HORIZONTAL_PADDING := 24.0
const SIDE_SWITCH_MARGIN := 12.0
const BELOW_FEET_GAP := 16.0

var _candidates: Array[Area2D] = []
var _current_target: Area2D
var _refresh_highlight := false
var _prompt_side := 0.0
var _prompt_layer: CanvasLayer
var _prompt_panel: PanelContainer
var _prompt_label: Label
var _prompt_size := Vector2(PROMPT_MIN_WIDTH, PROMPT_HEIGHT)


func _ready() -> void:
	area_entered.connect(_on_area_entered)
	area_exited.connect(_on_area_exited)
	_create_prompt()
	_update_current_target()


func _notification(what: int) -> void:
	if what == NOTIFICATION_PAUSED:
		# Keep the tie-breaker, but drop the visual cue while the world is paused.
		_set_target_highlight(_current_target, false)
		_hide_prompt()
		_refresh_highlight = true


func _exit_tree() -> void:
	_set_current_target(null)
	if _prompt_layer != null:
		_prompt_layer.queue_free()


func _process(_delta: float) -> void:
	if not get_parent().movement_enabled or _is_blocking_ui_open():
		_set_current_target(null)
		_hide_prompt()
		return

	_update_current_target()
	if Input.is_action_just_pressed(interact_action):
		_try_interact()


func _on_area_entered(area: Area2D) -> void:
	if not _is_interactable(area):
		return

	if not _candidates.has(area):
		_candidates.append(area)

	_update_current_target()


func _try_interact() -> void:
	if _current_target == null:
		return

	if _prompt_panel != null:
		_prompt_panel.visible = false

	if _current_target.has_method("interact"):
		_current_target.call("interact", get_parent())


func _on_area_exited(area: Area2D) -> void:
	_candidates.erase(area)
	_update_current_target()


func _update_current_target() -> void:
	if not can_process():
		return
	_prune_candidates()
	_set_current_target(_find_closest_available_target())
	_update_prompt()


func _set_current_target(target: Area2D) -> void:
	if _current_target == target and not _refresh_highlight:
		return

	if _current_target != target:
		_prompt_side = 0.0
	_refresh_highlight = false
	_set_target_highlight(_current_target, false)
	_current_target = target
	_set_target_highlight(_current_target, true)


func _set_target_highlight(target: Area2D, value: bool) -> void:
	if target == null or not is_instance_valid(target):
		return

	if target.has_method("set_interaction_highlighted"):
		target.call("set_interaction_highlighted", value)


func _prune_candidates() -> void:
	var valid_candidates: Array[Area2D] = []
	for candidate in _candidates:
		if is_instance_valid(candidate) and _is_interactable(candidate):
			valid_candidates.append(candidate)

	_candidates = valid_candidates


func _find_closest_available_target() -> Area2D:
	var closest_target: Area2D
	var closest_distance := INF

	for candidate in _candidates:
		if not _can_interact_with(candidate):
			continue

		var offset := candidate.global_position - global_position
		var facing: Vector2 = get_parent().last_direction
		var distance := offset.length_squared() * (1.0 - 0.35 * offset.normalized().dot(facing))
		if candidate == _current_target:
			distance *= 0.85
		if distance < closest_distance:
			closest_distance = distance
			closest_target = candidate

	return closest_target


func _is_interactable(area: Area2D) -> bool:
	return area.is_in_group("interactables") or area.has_method("interact")


func _can_interact_with(area: Area2D) -> bool:
	if area.has_method("can_interact"):
		return bool(area.call("can_interact", get_parent()))

	return true


func _is_blocking_ui_open() -> bool:
	return (
		_is_autoload_ui_open("DialogueUI")
		or _is_autoload_ui_open("InventoryUI")
		or _is_autoload_ui_open("DevDebugUI")
	)


func _is_autoload_ui_open(autoload_name: String) -> bool:
	var ui := get_node_or_null("/root/%s" % autoload_name)
	return ui != null and ui.has_method("is_open") and bool(ui.call("is_open"))


func _create_prompt() -> void:
	_prompt_layer = CanvasLayer.new()
	_prompt_layer.name = "InteractionPromptLayer"
	_prompt_layer.layer = 90
	add_child(_prompt_layer)

	_prompt_panel = PanelContainer.new()
	_prompt_panel.name = "PromptPanel"
	_prompt_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_prompt_panel.custom_minimum_size = _prompt_size
	_prompt_panel.size = _prompt_size
	_prompt_panel.pivot_offset = _prompt_size * 0.5
	_prompt_panel.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_prompt_layer.add_child(_prompt_panel)

	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.105, 0.075, 0.048, 0.9)
	panel_style.border_color = Color(0.72, 0.56, 0.28, 0.95)
	panel_style.border_width_left = 2
	panel_style.border_width_top = 2
	panel_style.border_width_right = 2
	panel_style.border_width_bottom = 2
	panel_style.corner_radius_top_left = 4
	panel_style.corner_radius_top_right = 4
	panel_style.corner_radius_bottom_left = 4
	panel_style.corner_radius_bottom_right = 4
	panel_style.shadow_color = Color(0.0, 0.0, 0.0, 0.42)
	panel_style.shadow_size = 4
	panel_style.shadow_offset = Vector2(0.0, 2.0)
	_prompt_panel.add_theme_stylebox_override("panel", panel_style)

	_prompt_label = Label.new()
	_prompt_label.name = "PromptLabel"
	_prompt_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_prompt_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_prompt_label.add_theme_font_size_override("font_size", 20)
	_prompt_label.add_theme_color_override("font_color", Color(0.96, 0.86, 0.58, 1.0))
	_prompt_label.add_theme_color_override("font_outline_color", Color(0.06, 0.045, 0.035, 0.88))
	_prompt_label.add_theme_constant_override("outline_size", 2)
	_prompt_panel.add_child(_prompt_label)

	_prompt_panel.visible = false


func is_showing_prompt_for(target: Node2D) -> bool:
	return target == _current_target and _prompt_panel != null and _prompt_panel.is_visible_in_tree()


func get_prompt_rect() -> Rect2:
	if _prompt_panel != null and _prompt_panel.is_visible_in_tree():
		return _prompt_panel.get_global_rect()
	return Rect2()


func _update_prompt() -> void:
	if _prompt_label == null or _prompt_panel == null:
		return

	if _current_target == null:
		_hide_prompt()
		return

	var prompt := "F"
	if _current_target.has_method("get_interaction_prompt"):
		prompt = String(_current_target.call("get_interaction_prompt", get_parent()))

	if _prompt_label.text != prompt:
		_prompt_label.text = prompt
		_resize_prompt(prompt)
	_prompt_panel.visible = not prompt.is_empty()
	_position_prompt()


func _hide_prompt() -> void:
	if _prompt_panel != null:
		_prompt_panel.visible = false


func _resize_prompt(prompt: String) -> void:
	var prompt_width := maxf(PROMPT_MIN_WIDTH, _prompt_label.get_theme_font("font").get_string_size(prompt, HORIZONTAL_ALIGNMENT_LEFT, -1, _prompt_label.get_theme_font_size("font_size")).x + PROMPT_HORIZONTAL_PADDING)
	_prompt_size = Vector2(prompt_width, PROMPT_HEIGHT)
	_prompt_panel.custom_minimum_size = _prompt_size
	_prompt_panel.size = _prompt_size
	_prompt_panel.pivot_offset = _prompt_size * 0.5


func _position_prompt() -> void:
	if _current_target == null or _prompt_panel == null or not _prompt_panel.visible:
		return

	var player := get_parent() as Node2D
	if player == null:
		return

	var player_screen_position := player.get_global_transform_with_canvas().origin
	var prompt_size := _prompt_panel.size
	if prompt_size == Vector2.ZERO:
		prompt_size = _prompt_size

	var viewport_size := get_viewport_rect().size
	var prompt_position := player_screen_position + Vector2(-prompt_size.x * 0.5, BELOW_FEET_GAP)
	var below := bool(_current_target.get_meta(&"prompt_below_player", false))
	if _current_target.has_meta(&"prompt_bottom_y"):
		# A prop may extend below the player, for example the spindle's wool basket.
		var edge := Vector2(0.0, float(_current_target.get_meta(&"prompt_bottom_y")))
		var base := _current_target.get_global_transform_with_canvas() * edge
		prompt_position.y = maxf(prompt_position.y, base.y + BELOW_FEET_GAP)
		below = true
	# Keep floor labels within the open space on either side of nearby furniture.
	if below and _current_target.has_meta(&"prompt_left_x"):
		var left := Vector2(float(_current_target.get_meta(&"prompt_left_x")), 0.0)
		var start := _current_target.get_global_transform_with_canvas() * left
		prompt_position.x = maxf(prompt_position.x, start.x)
	if below and _current_target.has_meta(&"prompt_right_x"):
		var right := Vector2(float(_current_target.get_meta(&"prompt_right_x")), 0.0)
		var limit := _current_target.get_global_transform_with_canvas() * right
		prompt_position.x = minf(prompt_position.x, limit.x - prompt_size.x)
	var fits_below := prompt_position.y + prompt_size.y <= viewport_size.y - prompt_viewport_padding.y
	# The door prompt stays on the lintel even if the shopkeeper walks past.
	var anchor := _current_target.get_node_or_null(^"PromptAnchor") as Marker2D
	if anchor:
		prompt_position = anchor.get_global_transform_with_canvas().origin - prompt_size * 0.5
	elif not fits_below or not below:
		# Prefer the side facing away from the target. Leave room for the actual label width.
		var gap := maxf(prompt_screen_offset.x, 34.0 + prompt_size.x * 0.5)
		var target_canvas := _current_target.get_global_transform_with_canvas()
		var dx := player_screen_position.x - target_canvas.origin.x
		var side := 1.0 if dx > 0.0 else -1.0
		if _prompt_side != 0.0 and absf(dx) <= SIDE_SWITCH_MARGIN:
			side = _prompt_side
		# A wide prop with a second object directly below needs room on either side.
		var keep_clear := float(_current_target.get_meta(&"prompt_half_width", 0.0)) * target_canvas.x.length()
		var edge_gap := keep_clear + SIDE_SWITCH_MARGIN + prompt_size.x * 0.5 if keep_clear > 0.0 else 0.0
		var distance := maxf(gap, edge_gap - side * dx) if keep_clear > 0.0 else gap
		var reach := distance + prompt_size.x * 0.5 + prompt_viewport_padding.x
		# At a screen edge, keep the forced side until the other side has cleared the margin.
		if _prompt_side == -side:
			reach += SIDE_SWITCH_MARGIN
		var space := player_screen_position.x if side < 0.0 else viewport_size.x - player_screen_position.x
		_prompt_side = -side if space < reach else side
		if _prompt_side != side and keep_clear > 0.0:
			distance = maxf(gap, edge_gap - _prompt_side * dx)
		prompt_position = player_screen_position + Vector2(distance * _prompt_side, prompt_screen_offset.y) - prompt_size * 0.5

	prompt_position.x = clampf(
		prompt_position.x,
		prompt_viewport_padding.x,
		viewport_size.x - prompt_size.x - prompt_viewport_padding.x
	)
	prompt_position.y = clampf(
		prompt_position.y,
		prompt_viewport_padding.y,
		viewport_size.y - prompt_size.y - prompt_viewport_padding.y
	)

	_prompt_panel.position = prompt_position.round()
