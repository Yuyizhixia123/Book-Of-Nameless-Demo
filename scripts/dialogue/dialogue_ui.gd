extends CanvasLayer

signal dialogue_finished(completed: bool)
signal dialogue_advanced

const PANEL_MIN_SIZE := Vector2(980.0, 200.0)
const PORTRAIT_MIN_SIZE := Vector2(260.0, 260.0)
const PRESENTATION_DIRECTED: StringName = &"directed"
const PRESENTATION_STANDARD: StringName = &"standard"
const PRESENTATION_CINEMATIC_MEMORY: StringName = &"cinematic_memory"

const COLOR_PANEL := Color(0.038, 0.073, 0.085, 0.93)
const COLOR_PANEL_BORDER := Color(0.77, 0.61, 0.36, 0.85)
const COLOR_NAME := Color(0.96, 0.84, 0.55, 1.0)
const COLOR_TEXT := Color(0.91, 0.85, 0.75, 1.0)
const COLOR_SHADOW := Color(0.0, 0.0, 0.0, 0.55)

var _ledger := preload("res://scripts/ui/registration.gd").new()
var _ink_cues := {}
var _interface: Control
var _dialogue_row: HBoxContainer
var _portrait_panel: PanelContainer
var _portrait_texture: TextureRect
var _dialogue_panel: PanelContainer
var _name_label: Label
var _name_divider: ColorRect
var _body_label: Label
var _text_padding := 0.0
var _advance_mark: Label

var _lines: PackedStringArray = []
var _line_index := 0
var _speaker_name := ""
var _portrait_path := ""
var _previous_pause_state := false
var _idle_modes: Dictionary[Node, int] = {}
var _presentation_mode: StringName = PRESENTATION_STANDARD


func _ready() -> void:
	layer = 95
	_build_interface()
	_interface.hide()


func _unhandled_input(event: InputEvent) -> void:
	if not is_open():
		return

	if event.is_action_pressed("dialogue_advance") or _is_keyboard_advance(event) or _is_mouse_advance(event):
		_advance(event.position if event is InputEventMouseButton else Vector2.INF)
		get_viewport().set_input_as_handled()


func start_dialogue(
	lines: PackedStringArray,
	speaker_name: String = "",
	portrait_path: String = "",
	presentation_mode: StringName = PRESENTATION_STANDARD
) -> bool:
	if lines.is_empty() or is_open():
		return false

	_lines = PackedStringArray()
	_ink_cues.clear()
	for raw in lines:
		var line := raw
		if raw.begins_with("[ink:") and raw.contains("]"):
			var closing := raw.find("]")
			_ink_cues[_lines.size()] = raw.substr(5, closing - 5)
			line = raw.substr(closing + 1)
		_lines.append(line)
	_line_index = 0
	_speaker_name = speaker_name
	_portrait_path = portrait_path
	_presentation_mode = presentation_mode
	_previous_pause_state = get_tree().paused

	_apply_presentation_mode()
	_apply_portrait()
	# Before the first container sort the wrapping label is one pixel wide.
	# Use the actual text width so an inspection can pick an edge this frame.
	if presentation_mode in [PRESENTATION_STANDARD, PRESENTATION_DIRECTED] and not _portrait_panel.visible:
		_body_label.size.x = floorf(_dialogue_row.size.x) - _text_padding
	_show_current_line()
	_interface.show()
	# In directed conversations the scene already owns movement and interaction.
	if presentation_mode != PRESENTATION_DIRECTED:
		get_tree().paused = true
	return true


# Leave physics, patrols and other people paused. Only the two idle
# sprites and the lamp hanging from the moving hand need to advance.
func keep_idle_motion(actor: Node) -> void:
	if not is_open() or _presentation_mode != PRESENTATION_STANDARD:
		return
	var sprite := actor.get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
	if not sprite or not String(sprite.animation).begins_with("idle_"):
		return
	for part: CanvasItem in [sprite, actor.get_node_or_null("CarriedLamp")]:
		if part and part.visible and part.process_mode in [PROCESS_MODE_INHERIT, PROCESS_MODE_PAUSABLE]:
			_idle_modes[part] = part.process_mode
			part.process_mode = PROCESS_MODE_ALWAYS


# Called once when an object opens standard text. The next dialogue restores
# its own anchors in _apply_presentation_mode, even if this one is cancelled.
func place_inspection(player: Node2D, item: Node2D, below_feet: float = 22.0) -> void:
	if not is_open() or _presentation_mode != PRESENTATION_STANDARD or not _ink_cues.is_empty():
		return
	_keep_clear(player, item, 92.0, below_feet)


# Called once after the two actors stop. Keep this placement until the last line.
func place_directed_speakers(player: Node2D, speaker: Node2D) -> void:
	if is_open() and _presentation_mode == PRESENTATION_DIRECTED:
		_keep_clear(player, speaker, 120.0, 24.0)


func _keep_clear(player: Node2D, subject: Node2D, above: float, below: float) -> void:
	var feet := player.get_global_transform_with_canvas().origin
	var target := subject.get_global_transform_with_canvas().origin
	var focus := Rect2(feet, Vector2.ZERO).expand(target).grow_individual(36.0, above, 36.0, below)
	if focus.intersects(_dialogue_row.get_global_rect()):
		_dialogue_row.anchor_top = 0.06
		_dialogue_row.anchor_bottom = 0.27


func close_dialogue(completed: bool = false) -> void:
	if not is_open():
		return

	for part in _idle_modes:
		if is_instance_valid(part):
			part.process_mode = _idle_modes[part]
	_idle_modes.clear()
	_ledger.clear()
	_interface.hide()
	_lines = PackedStringArray()
	_line_index = 0
	_speaker_name = ""
	_portrait_path = ""
	_presentation_mode = PRESENTATION_STANDARD
	_apply_presentation_mode()
	get_tree().paused = _previous_pause_state
	dialogue_finished.emit(completed)


func is_open() -> bool:
	return _interface != null and _interface.visible


func is_dialogue_open() -> bool:
	return is_open()


func _advance(click := Vector2.INF) -> void:
	if not is_open() or _ledger.busy():
		return
	_line_index += 1
	if _line_index >= _lines.size():
		close_dialogue(true)
		return

	_show_current_line(click)
	dialogue_advanced.emit()


func _show_current_line(click := Vector2.INF) -> void:
	var cue := str(_ink_cues.get(_line_index, ""))
	_ledger.present(cue,click)
	var line := _parse_speaker_prefix(_lines[_line_index])
	var speaker_name := String(line.get("speaker", _speaker_name))
	var narration := speaker_name in ["", "旁白", "调查"]
	_name_label.text = "我" if speaker_name == "玩家" else speaker_name
	_name_label.visible = not narration
	_name_divider.visible = not narration
	_body_label.add_theme_color_override("font_color", Color("c5d3c7") if narration else COLOR_TEXT)
	_body_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER if narration else VERTICAL_ALIGNMENT_TOP
	_body_label.text = String(line.get("body", ""))
	_advance_mark.text = "空格  /  回车    继续   ▾" if _line_index + 1 < _lines.size() else "空格  /  回车    收起   ◆"
	if cue in ["offer","retry"]:
		_advance_mark.text = "点击纸面选位置    /    空格落笔"
	_advance_mark.visible = not _ledger.busy()


func _parse_speaker_prefix(raw_line: String) -> Dictionary:
	var separator_index := raw_line.find("：")
	if separator_index <= 0 or separator_index > 8:
		return {
			"speaker": _speaker_name,
			"body": raw_line
		}

	var speaker_name := raw_line.substr(0, separator_index).strip_edges()
	var body := raw_line.substr(separator_index + 1).strip_edges()
	if speaker_name.is_empty() or body.is_empty():
		return {
			"speaker": _speaker_name,
			"body": raw_line
		}

	return {
		"speaker": speaker_name,
		"body": body
	}


func _apply_portrait() -> void:
	_portrait_texture.texture = null
	_portrait_panel.visible = false

	if _portrait_path.is_empty():
		return

	var portrait := load(_portrait_path) as Texture2D
	if portrait == null:
		return

	_portrait_texture.texture = portrait
	_portrait_panel.visible = true


func _is_keyboard_advance(event: InputEvent) -> bool:
	var key_event := event as InputEventKey
	if key_event == null or not key_event.pressed or key_event.echo:
		return false

	return key_event.keycode == KEY_SPACE or key_event.keycode == KEY_ENTER or key_event.keycode == KEY_KP_ENTER


func _is_mouse_advance(event: InputEvent) -> bool:
	var mouse_event := event as InputEventMouseButton
	if mouse_event == null or not mouse_event.pressed:
		return false

	return mouse_event.button_index == MOUSE_BUTTON_LEFT


func _build_interface() -> void:
	_interface = Control.new()
	_interface.name = "Interface"
	_interface.mouse_filter = Control.MOUSE_FILTER_STOP
	_interface.set_anchors_preset(Control.PRESET_FULL_RECT)
	_interface.gui_input.connect(_on_interface_gui_input)
	add_child(_interface)

	_ledger.name = "Registration"
	_interface.add_child(_ledger)
	_ledger.stroke_finished.connect(func(): _advance_mark.show())
	_dialogue_row = HBoxContainer.new()
	_dialogue_row.name = "DialogueRow"
	_dialogue_row.anchor_left = 0.13
	_dialogue_row.anchor_top = 0.73
	_dialogue_row.anchor_right = 0.87
	_dialogue_row.anchor_bottom = 0.94
	_dialogue_row.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_dialogue_row.grow_vertical = Control.GROW_DIRECTION_BOTH
	_dialogue_row.add_theme_constant_override("separation", 18)
	_interface.add_child(_dialogue_row)

	_portrait_panel = PanelContainer.new()
	_portrait_panel.name = "PortraitPanel"
	_portrait_panel.custom_minimum_size = PORTRAIT_MIN_SIZE
	_portrait_panel.visible = false
	_portrait_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.075, 0.052, 0.04, 0.72), Color(0.35, 0.25, 0.15, 0.7), 2))
	_dialogue_row.add_child(_portrait_panel)

	var portrait_margin := MarginContainer.new()
	portrait_margin.name = "PortraitMargin"
	portrait_margin.add_theme_constant_override("margin_left", 10)
	portrait_margin.add_theme_constant_override("margin_top", 10)
	portrait_margin.add_theme_constant_override("margin_right", 10)
	portrait_margin.add_theme_constant_override("margin_bottom", 10)
	_portrait_panel.add_child(portrait_margin)

	_portrait_texture = TextureRect.new()
	_portrait_texture.name = "PortraitTexture"
	_portrait_texture.ignore_texture_size = true
	_portrait_texture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_portrait_texture.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_portrait_texture.size_flags_vertical = Control.SIZE_EXPAND_FILL
	portrait_margin.add_child(_portrait_texture)

	_dialogue_panel = PanelContainer.new()
	_dialogue_panel.name = "DialoguePanel"
	_dialogue_panel.custom_minimum_size = PANEL_MIN_SIZE
	_dialogue_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_dialogue_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_dialogue_panel.add_theme_stylebox_override("panel", _make_panel_style(COLOR_PANEL, COLOR_PANEL_BORDER, 2))
	_dialogue_row.add_child(_dialogue_panel)

	var dialogue_margin := MarginContainer.new()
	dialogue_margin.name = "DialogueMargin"
	dialogue_margin.add_theme_constant_override("margin_left", 34)
	dialogue_margin.add_theme_constant_override("margin_top", 24)
	dialogue_margin.add_theme_constant_override("margin_right", 34)
	dialogue_margin.add_theme_constant_override("margin_bottom", 20)
	_dialogue_panel.add_child(dialogue_margin)
	# Measure the empty margins and border before the labels add their own minimum.
	_text_padding = _dialogue_panel.get_minimum_size().x

	var text_column := VBoxContainer.new()
	text_column.name = "TextColumn"
	text_column.add_theme_constant_override("separation", 12)
	dialogue_margin.add_child(text_column)

	_name_label = Label.new()
	_name_label.name = "NameLabel"
	_name_label.add_theme_color_override("font_color", COLOR_NAME)
	_name_label.add_theme_color_override("font_outline_color", Color(0.03, 0.025, 0.02, 0.9))
	_name_label.add_theme_constant_override("outline_size", 2)
	_name_label.add_theme_font_size_override("font_size", 24)
	text_column.add_child(_name_label)

	_name_divider = ColorRect.new()
	_name_divider.name = "NameDivider"
	_name_divider.custom_minimum_size = Vector2(0.0, 2.0)
	_name_divider.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_name_divider.color = Color(0.58, 0.51, 0.34, 0.6)
	text_column.add_child(_name_divider)

	_body_label = Label.new()
	_body_label.name = "BodyLabel"
	_body_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body_label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_body_label.add_theme_color_override("font_color", COLOR_TEXT)
	_body_label.add_theme_color_override("font_outline_color", Color(0.03, 0.025, 0.02, 0.82))
	_body_label.add_theme_constant_override("outline_size", 2)
	_body_label.add_theme_font_size_override("font_size", 29)
	text_column.add_child(_body_label)

	_advance_mark = Label.new()
	_advance_mark.name = "AdvanceMark"
	_advance_mark.text = "空格  /  回车    继续   ▾"
	_advance_mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_advance_mark.add_theme_color_override("font_color", COLOR_NAME)
	_advance_mark.add_theme_color_override("font_outline_color", Color(0.03, 0.025, 0.02, 0.9))
	_advance_mark.add_theme_constant_override("outline_size", 2)
	_advance_mark.add_theme_font_size_override("font_size", 17)
	text_column.add_child(_advance_mark)

	_set_mouse_filter_for_dialogue(_interface)


func _apply_presentation_mode() -> void:
	if _dialogue_row == null:
		return

	if _presentation_mode == PRESENTATION_CINEMATIC_MEMORY:
		_dialogue_row.anchor_left = 0.15
		_dialogue_row.anchor_top = 0.67
		_dialogue_row.anchor_right = 0.85
		_dialogue_row.anchor_bottom = 0.885
		return

	_dialogue_row.anchor_left = 0.13
	_dialogue_row.anchor_top = 0.73
	_dialogue_row.anchor_right = 0.87
	_dialogue_row.anchor_bottom = 0.94


func _make_panel_style(background: Color, border: Color, border_width: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = background
	style.border_color = border
	style.set_border_width_all(border_width)
	style.set_corner_radius_all(2)
	style.shadow_color = COLOR_SHADOW
	style.shadow_size = 10
	style.shadow_offset = Vector2(0.0, 4.0)
	return style


func _on_interface_gui_input(event: InputEvent) -> void:
	if is_open() and _is_mouse_advance(event):
		_advance(event.position)
		_interface.accept_event()


func _set_mouse_filter_for_dialogue(control: Control) -> void:
	for child in control.get_children():
		var child_control := child as Control
		if child_control == null:
			continue

		child_control.mouse_filter = Control.MOUSE_FILTER_PASS
		_set_mouse_filter_for_dialogue(child_control)
