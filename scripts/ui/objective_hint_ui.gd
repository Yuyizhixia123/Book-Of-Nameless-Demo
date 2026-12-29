extends CanvasLayer

const PANEL_OFFSET := Vector2(28.0, 28.0)
const PANEL_SIZE := Vector2(272.0, 76.0)

const TURN_REACH := 158.0
const ARROW_MARGIN := 32.0
const HEAD_CLEARANCE := 54.0
var _residents: Array[AnimatedSprite2D] = []

var _first_steps: PanelContainer
var _first_steps_left := 0.0
var _root: Control
var _objective_label: Label
var _header_label: Label
var _current_hint := ""
var _pointer := Node2D.new()
var _player: Node2D
var _scene: Node
var _target: Node2D
var _prompt: Area2D
var _height := 0.
var _turn := Vector2.ZERO
var _use_turn := false
var _next_update := 0
var _route_origin := Vector2.ZERO


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 80
	process_priority = 1  # Place the arrow after the interaction detector has chosen a prompt.
	_build_interface()
	_connect_story_state()
	_refresh_objective()


func _process(delta: float) -> void:
	if _scene != get_tree().current_scene:
		_clear_first_steps()
		_scene = get_tree().current_scene
		_player = _scene.find_child("Player", true, false) if _scene else null
		_residents.clear()
		if _scene and _scene.name == &"GrayBookTown" and _player:
			for body in _player.get_parent().get_children():
				if body is CharacterBody2D and body != _player:
					_residents.append(body.get_node_or_null(^"AnimatedSprite2D") as AnimatedSprite2D)
		_update_destination()
	_update_visibility()
	if _root.visible:
		var journal := get_node_or_null("/root/TravelJournal")
		_header_label.text = "行  迹    ·    Esc 手记" if journal and journal.can_use_journal() else "行  迹"
		_place_pointer()
		if _first_steps:
			_update_first_steps(delta)


# Only a new journey calls this. Share Root's visibility with the objective.
func show_first_steps() -> void:
	if _first_steps:
		return
	_first_steps = PanelContainer.new()
	_first_steps.name = "FirstSteps"
	_first_steps.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := _make_panel_style()
	style.set_content_margin_all(10)
	style.content_margin_left = 22
	style.content_margin_right = 22
	_first_steps.add_theme_stylebox_override("panel", style)
	_root.add_child(_first_steps)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 36)
	_first_steps.add_child(row)
	for pair in [["WASD / 方向键", "移动"], ["Shift", "按住慢走"], ["F", "调查 / 交谈"], ["B", "行囊"], ["Esc", "手记"]]:
		var group := HBoxContainer.new()
		group.mouse_filter = Control.MOUSE_FILTER_IGNORE
		group.add_theme_constant_override("separation", 12)
		row.add_child(group)
		for i in 2:
			var label := Label.new()
			label.text = pair[i]
			label.mouse_filter = Control.MOUSE_FILTER_IGNORE
			label.add_theme_font_size_override("font_size", 24)
			label.add_theme_color_override("font_color", Color("edc47a") if i == 0 else Color("eee6cf"))
			group.add_child(label)
	_first_steps.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 72)
	_first_steps_left = 12.0


func _update_first_steps(delta: float) -> void:
	# Give someone looking around longer to read. Count only playable time.
	if get_tree().paused:
		return
	if not _player.velocity.is_zero_approx():
		_first_steps_left = minf(_first_steps_left, 5.0)
	_first_steps_left -= delta
	if _first_steps_left <= 0.0:
		_clear_first_steps()
		return
	_first_steps.modulate.a = minf(1.0, _first_steps_left / 0.45)
	var prompt: Rect2 = _player.get_node("InteractionDetector").get_prompt_rect()
	var area := _first_steps.get_global_rect().grow(ARROW_MARGIN)
	_first_steps.visible = not prompt.has_area() and not (_pointer.visible and area.has_point(_pointer.position))


func _clear_first_steps() -> void:
	if _first_steps:
		_first_steps.queue_free()
		_first_steps = null


func _update_destination() -> void:
	_target = null
	_prompt = null
	_next_update = 0
	_use_turn = false
	if not is_instance_valid(_scene):
		return
	var step := StoryState.get_current_step()
	var path := ""
	_height = 46.
	_objective_label.text = _current_hint
	match _scene.name:
		&"GrayBookTown":
			match step:
				&"chapter1_met_norwen", &"chapter1_lodging_granted":
					path = "Transitions/ToGrayBookLibraryInterior"
					_height = 125.
				&"chapter1_town_tour_complete":
					path = "YSortObjects/Sela"
					if StoryState.is_complete(&"chapter1_visited_general_store"):
						path = "YSortObjects/Marlow"
					elif StoryState.is_complete(&"chapter1_visited_apothecary"):
						path = "YSortObjects/Bain"
					_height = 132.
				&"chapter1_luka_request_accepted", &"chapter1_returned_to_luka":
					path = "YSortObjects/Luka"
					_height = 124.
				&"chapter1_entered_forest", &"chapter1_found_bell", &"chapter1_seen_memory":
					path = "Transitions/ToNamelessForestShallow"
					if step != &"chapter1_entered_forest":
						_objective_label.text = "回东南林口 · 再进森林"
				&"chapter1_complete":
					path = "Interactables/FieldHouse"
					_height = 140.
		&"GrayBookLibraryInterior":
			if step in [&"chapter1_met_norwen", &"chapter1_lodging_granted"]:
				path = "YSortObjects/Norwen"
				_height = 156.
				_objective_label.text = "询问柜台后的诺温"
			else:
				path = "Transitions/ToGrayBookTown"
				_objective_label.text = "出馆 · " + _current_hint
		&"NamelessForestShallow":
			if step == &"chapter1_found_bell":
				path = "Interactables/BellShardInteractable"
				_height = 60.
			elif step == &"chapter1_seen_memory":
				path = "Interactables/MemoryShardInteractable"
				_height = 72.
			else:
				path = "Transitions/ToGrayBookTown"
				_objective_label.text = "向西回镇 · " + _current_hint
		&"RoadToTown":
			path = "Transitions/ToGrayBookTown"
			if StoryState.is_complete(&"prologue_reached_town"):
				_objective_label.text = "向东返回灰书镇"
		&"Main", &"OldStation":
			path = "OldStation/Transitions/ToRoadToTown" if _scene.name == &"Main" else "Transitions/ToRoadToTown"
	if _scene.name == &"OldStation" and StoryState.is_complete(&"prologue_reached_town"):
		_objective_label.text = "沿铁轨向东回到林道"
	var panel := _root.get_node("ObjectivePanel") as PanelContainer
	panel.size = Vector2(maxf(PANEL_SIZE.x, _objective_label.get_minimum_size().x + 32.), PANEL_SIZE.y)
	if not path.is_empty():
		_target = _scene.get_node_or_null(path)
		if _target is CharacterBody2D:
			_prompt = _target.get_node_or_null(^"Interactable") as Area2D
		elif _target is Area2D:
			_prompt = _target


# Use the entrance in view, not the arrow's heading around passing residents.
func _show_library_landmark(point: Vector2) -> void:
	var gate := _scene.get_node("SpawnPoints/FromRoadToTown") as Node2D
	var on_main_street := absf(_route_origin.y - gate.global_position.y) < 210.0
	var screen := Rect2(Vector2.ZERO, _root.size).grow(-64.0)
	if screen.has_point(point):
		_objective_label.text = "灰书馆 · 正门在钟下"
	elif on_main_street and point.x >= screen.end.x:
		_objective_label.text = "沿主街向东 · 灰书馆"
	else:
		_objective_label.text = _current_hint


func _place_pointer() -> void:
	# A talk prompt belongs to the NPC's child area. Leave the arrow up
	# when the player walks past a different speaker or inspection.
	var show_arrow := is_instance_valid(_target)
	if show_arrow and is_instance_valid(_prompt):
		show_arrow = not _player.get_node("InteractionDetector").is_showing_prompt_for(_prompt)
	_pointer.visible = show_arrow
	if not show_arrow:
		return
	var center := _root.size*.5
	var point := _target.get_global_transform_with_canvas().origin - Vector2(0,_height)
	if _scene.name == &"GrayBookTown":
		var now := Time.get_ticks_msec()
		if now >= _next_update or _route_origin.distance_to(_player.global_position) > 36.:
			_route_origin = _player.global_position
			_next_update = now + 125
			var approach := 88.0 if _target is CharacterBody2D else 28.0
			_turn = _scene.get_node("Landscape").next_turn(_route_origin, _target.global_position, approach)
			_use_turn = not _turn.is_equal_approx(_target.global_position)
			if StoryState.get_current_step() == &"chapter1_met_norwen":
				_show_library_landmark(point)
		if _use_turn:
			var here := _player.get_global_transform_with_canvas().origin
			var heading := _player.global_position.direction_to(_turn)
			_pointer.position = _turn_marker(here, heading)
			_pointer.rotation = heading.angle()
			_pointer.position = _pointer.position.clamp(Vector2(40,50), _root.size - Vector2(40,50))
			return
	var v := point - center
	var ratio := maxf(absf(v.x)/(center.x-55.),absf(v.y)/(center.y-63.))
	if ratio > 1.:
		_pointer.position = center + v/ratio
		_pointer.rotation = v.angle()
	else:
		_pointer.position = point + Vector2(0,4.*sin(Time.get_ticks_msec()*.003))
		_pointer.rotation = PI*.5
		if _scene.name == &"GrayBookTown" and _target is CharacterBody2D:
			_mark_speaker(point)
	if _pointer.position.x < 480. and _pointer.position.y < 136.:
		_pointer.position.y = 136.


# Keep the turn direction. Only the position moves around other labels and faces.
func _turn_marker(here: Vector2, heading: Vector2) -> Vector2:
	var reach := TURN_REACH
	var label: Rect2 = _player.get_node("InteractionDetector").get_prompt_rect()
	if label.has_area() and label.grow(ARROW_MARGIN).has_point(here + heading * reach):
		reach = (label.get_center() - here).dot(heading) + heading.abs().dot(label.size * 0.5) + ARROW_MARGIN
	var marker := here + heading * reach
	for sprite in _residents:
		if not is_instance_valid(sprite) or not sprite.is_visible_in_tree():
			continue
		var face := sprite.get_global_transform_with_canvas() * Vector2(0, -36)
		var offset := marker - face
		if offset.length_squared() >= TURN_REACH * TURN_REACH:
			continue
		var previous := _pointer.position - face
		# Sweep around the silhouette instead of jumping across it on contact.
		var angle := offset.angle()
		if previous.length() < HEAD_CLEARANCE + 12.0:
			angle = rotate_toward(previous.angle(), angle, get_process_delta_time() * 9.0)
		if offset.length() < HEAD_CLEARANCE or absf(angle_difference(angle, offset.angle())) > .001:
			marker = face + Vector2.from_angle(angle) * HEAD_CLEARANCE
	var hero := _player.get_node("AnimatedSprite2D") as AnimatedSprite2D
	var head := hero.get_global_transform_with_canvas() * Vector2(0, -36)
	if marker.distance_to(head) < HEAD_CLEARANCE:
		marker = head + head.direction_to(marker) * HEAD_CLEARANCE
	return marker


func _mark_speaker(point: Vector2) -> void:
	var player := _player.get_global_transform_with_canvas().origin
	var relative := point - player
	if absf(relative.x) < 50.0 and relative.y > -128.0 and relative.y < 18.0:
		# Behind a shopkeeper the usual down arrow would land on the player.
		_pointer.position = point + Vector2(-54.0, _height - 40.0)
		_pointer.rotation = Vector2(1.0, -0.55).angle()


func _arrow(tint: Color, factor: float) -> void:
	var shape := Polygon2D.new()
	shape.polygon = PackedVector2Array([Vector2(14,0),Vector2(-11,-10),Vector2(-5,0),Vector2(-11,10)])
	shape.color = tint
	shape.scale = Vector2.ONE*factor
	_pointer.add_child(shape)


func _build_interface() -> void:
	_root = Control.new()
	_root.name = "Root"
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	_root.add_child(_pointer)
	_arrow(Color("191910"),1.44)
	_arrow(Color("ffdb87"),1.)

	var panel := PanelContainer.new()
	panel.name = "ObjectivePanel"
	panel.position = PANEL_OFFSET
	panel.size = PANEL_SIZE
	panel.custom_minimum_size = PANEL_SIZE
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", _make_panel_style())
	_root.add_child(panel)

	var margin := MarginContainer.new()
	margin.name = "Margin"
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_theme_constant_override("margin_left", 12)
	margin.add_theme_constant_override("margin_top", 8)
	margin.add_theme_constant_override("margin_right", 12)
	margin.add_theme_constant_override("margin_bottom", 8)
	panel.add_child(margin)

	var column := VBoxContainer.new()
	column.name = "Column"
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", 4)
	margin.add_child(column)

	var title_label := Label.new()
	_header_label = title_label
	title_label.name = "TitleLabel"
	title_label.text = "行  迹"
	title_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_label.add_theme_color_override("font_color", Color(0.72, 0.60, 0.36, 1.0))
	title_label.add_theme_font_size_override("font_size", 16)
	column.add_child(title_label)

	_objective_label = Label.new()
	_objective_label.name = "ObjectiveLabel"
	_objective_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_objective_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	_objective_label.add_theme_color_override("font_color", Color(0.92, 0.86, 0.72, 1.0))
	_objective_label.add_theme_font_size_override("font_size", 22)
	column.add_child(_objective_label)


func _connect_story_state() -> void:
	var story_state := get_node_or_null("/root/StoryState")
	if story_state == null:
		return

	var callable := Callable(self, "_on_story_state_changed")
	if story_state.has_signal("current_step_changed") and not story_state.current_step_changed.is_connected(callable):
		story_state.current_step_changed.connect(callable)
	if story_state.has_signal("story_reset") and not story_state.story_reset.is_connected(callable):
		story_state.story_reset.connect(callable)
	if story_state.has_signal("debug_checkpoint_applied") and not story_state.debug_checkpoint_applied.is_connected(callable):
		story_state.debug_checkpoint_applied.connect(callable)
	if story_state.has_signal("debug_story_mode_changed") and not story_state.debug_story_mode_changed.is_connected(callable):
		story_state.debug_story_mode_changed.connect(callable)


func _refresh_objective() -> void:
	var hint := ""
	var story_state := get_node_or_null("/root/StoryState")
	if story_state != null:
		if story_state.has_method("get_current_objective_hint"):
			hint = String(story_state.call("get_current_objective_hint"))
		elif story_state.has_method("get_current_objective"):
			hint = String(story_state.call("get_current_objective"))

	_current_hint = hint.strip_edges()
	_objective_label.text = _current_hint
	_update_destination()
	_update_visibility()


func _update_visibility() -> void:
	if _root == null:
		return

	_root.visible = is_instance_valid(_player) and _player.movement_enabled and not _current_hint.is_empty() \
		and not _is_autoload_open("/root/TravelJournal") \
		and not _is_story_scene_test_mode() \
		and not _is_autoload_open("/root/DialogueUI") \
		and not _is_autoload_open("/root/InventoryUI") \
		and not _is_autoload_open("/root/DevDebugUI")


func _is_story_scene_test_mode() -> bool:
	var story_state := get_node_or_null("/root/StoryState")
	if story_state == null or not story_state.has_method("get_debug_story_mode"):
		return false

	return StringName(story_state.call("get_debug_story_mode")) == &"scene_test"


func _is_autoload_open(node_path: NodePath) -> bool:
	var node := get_node_or_null(node_path)
	return node != null and node.has_method("is_open") and bool(node.call("is_open"))


func _on_story_state_changed(_arg1: Variant = null, _arg2: Variant = null) -> void:
	_refresh_objective()


func _make_panel_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.035, 0.07, 0.085, 0.86)
	style.border_color = Color(0.81, 0.66, 0.4, 0.82)
	style.border_width_left = 4
	style.border_width_top = 1
	style.border_width_right = 1
	style.border_width_bottom = 1
	style.corner_radius_top_left = 1
	style.corner_radius_top_right = 6
	style.corner_radius_bottom_right = 6
	style.corner_radius_bottom_left = 1
	return style
