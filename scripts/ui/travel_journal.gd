extends CanvasLayer

const SoundPage := preload("res://scripts/ui/sound_page.gd")
const Slots := preload("res://scripts/story/save_slots.gd")
const GOLD := Color("e7c17b")
const NOTES_PER_PAGE := 5
const PAPER := Color("eee6cf")
const MUTED := Color("adc0b4")
# Fallbacks for old saves with obstructed feet. Clear positions stay put.
const RECOVERY_POINTS := {
	&"OldStation": ^"SpawnPoints/FromTicketOffice",
	&"RoadToTown": ^"SpawnPoints/FromGrayBookTown",
	&"GrayBookTown": ^"SpawnPoints/FromClinicInterior",
	&"GrayBookLibraryInterior": ^"SpawnPoints/Entrance",
	&"FieldHouseInterior": ^"SpawnPoints/Entrance",
	&"NamelessForestShallow": ^"SpawnPoints/FromGrayBookTown"
}
const CLUES := {
	"library_maps": "最后一张地图上，桥头的人家只剩铅笔点。",
	"library_register": "灰皮册里，四个问路的人，只有一个问怎么回来。",
	"library_crate": "遗物箱上的左手套，还在等一个弟弟来领。",
	"norwen_second_sheet": "同一张纸，留住了诺温的圆，留不住我的。",
	"old_station_notice_board_optional": "车站的告示褪尽了墨，纸上还有笔痕。",
	"old_station_lamp_optional": "风穿过碎灯罩，火没有灭。",
	"old_station_bent_rail_optional": "枕木上的两道拖痕断在了弯道。",
	"town_tour_inn": "登记板上有几行只写着日期和「还在」。",
	"town_tour_clocktower": "钟楼没了钟，门前的石阶却很干净。",
	"town_tour_cemetery_gate": "那块空白的碑前，有一束刚剪的花。",
	"nameless_forest_broken_sign": "木牌上的箭头指向林子深处。",
	"nameless_forest_camp_remnants": "两只木碗。小碗底下是长、短、长三道刻痕。",
	"luca_bell_shard": "红绳还在，铜铃却再也摇不响了。",
	"first_memory_shard": "「我要是忘了回家的路，你就摇响它。」"
}

var _mix := preload("res://scripts/ui/sound_mix.gd").new()
var _active := false
var _dirty := false
var _quiet := 0.0
var _loading := false
var _welcome := false
var _root: Control
var _sheet: Panel
var _sound_button: Button
var _sound_page: SoundPage
var _title: Label
var _place: Label
var _task: Label
var _notes: Label
var _status: Label
var _buttons: VBoxContainer
var _confirm := ""
var _question: Label
var _toast: Label
var _timer := 0.0
var _notice := ""
var _reviewing := false
var _cancel_review := false
var _review_button: Button
var _folio: Label
var _previous_page: Button
var _next_page: Button
var _page := 0
var _return_button := 0
var _entries: Array[String] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 105
	_build()
	StoryState.event_remembered.connect(_mark_dirty)
	StoryState.flag_changed.connect(_mark_dirty)
	InventoryState.inventory_changed.connect(_mark_dirty)
	StoryState.debug_checkpoint_applied.connect(_exclude)
	StoryState.debug_story_mode_changed.connect(_exclude)
	StoryState.story_reset.connect(_exclude)
	SceneTransitionState.debug_jumped.connect(_exclude)
	get_tree().scene_changed.connect(_on_map)
	_start.call_deferred()


func _start() -> void:
	var scene := get_tree().current_scene
	if not scene or scene.name != &"Main" or StoryState.get_debug_story_mode() != &"story":
		return
	_mix.restore()
	_active = true
	if Slots.has_files(Slots.AUTO) or Slots.has_files(Slots.MANUAL):
		_open(true)
	else:
		scene.get_node("OldStation/Atmosphere").start_waking()


func _exclude(_arg = null) -> void:
	if not _loading:
		_active = false
		_dirty = false


func _on_map() -> void:
	if _active and StoryState.get_completed_count() > 0:
		_mark_dirty()


func _mark_dirty(flag = null, enabled = null) -> void:
	if _active and not _loading:
		if enabled == true:
			match flag:
				&"chapter1_visited_general_store": _notice = "借到漏油的旧灯"
				&"chapter1_visited_blacksmith": _notice = "旧灯已修好"
				&"chapter1_found_bell": _notice = "拾起了裂开的铃铛"
				&"chapter1_returned_to_luka": _notice = "已把铃铛交还露卡"
				&"chapter1_lodging_granted": _notice = "收到了旧居钥匙"
				&"chapter1_complete": _notice = "旧灯已放到窗台"
		_dirty = true
		_quiet = 0.32


func _map() -> String:
	var scene := get_tree().current_scene
	if not scene:
		return ""
	return "OldStation" if scene.name == &"Main" else str(scene.name)


func _actor() -> CharacterBody2D:
	var scene := get_tree().current_scene
	if not scene:
		return null
	var path := "OldStation/YSortObjects/Player" if scene.name == &"Main" else "YSortObjects/Player"
	return scene.get_node_or_null(path) as CharacterBody2D


func _available() -> bool:
	if not _active or _loading or get_tree().paused or SceneTransitionState.is_transition_locked():
		return false
	if not Slots.MAPS.has(_map()) or StoryState.get_debug_story_mode() != &"story":
		return false
	var player := _actor()
	if not player or not player.movement_enabled:
		return false
	var gates := player.get_node_or_null("../../Transitions")
	if gates:
		for gate in gates.get_children():
			if gate is Area2D and gate.overlaps_body(player):
				return false
	return true


func _process(delta: float) -> void:
	if _timer > 0.:
		_toast.visible = not get_tree().paused
		_timer -= delta
		_toast.modulate.a = clampf(_timer * 3., 0., 1.)
	if not _dirty or not _available():
		return
	_quiet -= delta
	if _quiet <= 0.:
		_dirty = false
		var ok := Slots.write_slot(Slots.AUTO, _map(), _actor())
		_toast.text = "◆   已记录" if ok else "自动记录失败，请检查磁盘空间"
		if ok and not _notice.is_empty():
			_toast.text = "◆   " + _notice + "   ·   已记录"
		_notice = ""
		_timer = 2.5 if ok else 5.


func can_use_journal() -> bool:
	return _active and not _loading


func is_open() -> bool:
	return _root.visible or _reviewing


func _input(event: InputEvent) -> void:
	if _loading:
		get_viewport().set_input_as_handled()
		return
	if _reviewing:
		if event is InputEventKey and event.pressed and event.keycode in [KEY_ESCAPE, KEY_J]:
			_cancel_review = true
			if DialogueUI.is_open():
				DialogueUI.close_dialogue(false)
		elif DialogueUI.is_open() and (event is InputEventMouseButton or (event is InputEventKey and event.keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER])):
			return
		get_viewport().set_input_as_handled()
		return
	if _sound_page:
		if _sound_page.handle(event):
			get_viewport().set_input_as_handled()
		return
	if _root.visible and event is InputEventMouseButton and event.pressed:
		if event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			_turn_page(1 if event.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1)
			get_viewport().set_input_as_handled()
		return
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	if is_open():
		match event.keycode:
			KEY_ESCAPE, KEY_J:
				if _confirm != "":
					_reset()
				elif not _welcome:
					_close()
			KEY_R:
				_review_memory()
			KEY_LEFT, KEY_RIGHT:
				_turn_page(1 if event.keycode == KEY_RIGHT else -1)
			KEY_B, KEY_P, KEY_F:
				pass
			_:
				return
	elif event.keycode in [KEY_ESCAPE, KEY_J] and _available():
		_open(false)
	else:
		return
	get_viewport().set_input_as_handled()


func _show_sound() -> void:
	if _sound_page or not _confirm.is_empty() or _reviewing:
		return
	_sheet.hide()
	_sound_page = SoundPage.new()
	_root.add_child(_sound_page)
	_sound_page.closed.connect(_return_from_sound)
	_sound_page.build(self, _mix)


func _return_from_sound() -> void:
	_sound_page.hide()
	_sound_page.queue_free()
	_sound_page = null
	_sheet.show()
	_sound_button.grab_focus()


# Always return to the same journal page. The forest trigger owns all story writes.
func _review_memory() -> void:
	if _reviewing or not _root.visible or _welcome or _confirm != "" or DialogueUI.is_open():
		return
	var lines := StoryState.replay_bell_memory()
	if lines.is_empty():
		return
	_reviewing = true
	_cancel_review = false
	_root.hide()
	var memory := preload("res://scripts/ui/cinematic_letterbox.gd").new()
	add_child(memory)
	var hint := _label(memory.get_node("Overlay"), Vector2(1540,44), 310, 21, MUTED)
	hint.text = "Esc    返回手记"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hint.hide()
	await memory.play_in(false)
	if not _cancel_review and DialogueUI.start_dialogue(lines, "", "", DialogueUI.PRESENTATION_CINEMATIC_MEMORY):
		hint.show()
		await DialogueUI.dialogue_finished
		hint.hide()
	await memory.play_out()
	memory.queue_free()
	_reviewing = false
	_root.show()
	_review_button.grab_focus()


func _open(startup: bool) -> void:
	if startup:
		_notice = ""
	_welcome = startup
	_page = 0
	_return_button = 0
	get_tree().paused = true
	_root.show()
	_toast.hide()
	_reset()


func _close() -> void:
	_root.hide()
	_timer = 0.
	_toast.modulate.a = 0.
	_toast.show()
	get_tree().paused = false


func _reset() -> void:
	_confirm = ""
	_question.hide()
	_place.position.x = 456
	_buttons.position.y = 199
	_status.position.y = 602
	_status.text = ""
	var auto := Slots.read_slot(Slots.AUTO)
	var manual := Slots.read_slot(Slots.MANUAL)
	_title.text = "无名者之书" if _welcome else "旅途手记"
	_place.text = "序章   /   第一章" if _welcome else ("第一章   ·   " if StoryState.is_complete(&"chapter1_started") else "序章   ·   ") + Slots.MAPS[_map()]
	_task.text = "上次停在这里" if _welcome else StoryState.get_current_objective()
	if _task.text.is_empty():
		_task.text = "窗台上的灯还亮着。第一章已完。"
	_entries.clear()
	if _welcome:
		if auto.is_empty() and manual.is_empty():
			_task.text = "未能读取上次的记录"
		if not auto.is_empty():
			_entries.append("自动记录\n" + _describe(auto))
		elif Slots.has_files(Slots.AUTO):
			_entries.append("自动记录\n暂时无法读取。重新开始会替换这份记录。")
		if not manual.is_empty():
			_entries.append("手动记录\n" + _describe(manual))
		elif Slots.has_files(Slots.MANUAL):
			_entries.append("手动记录\n暂时无法读取。重新开始仍会保留这份记录。")
	else:
		for id in StoryState.remembered_events():
			if CLUES.has(id) and (not StoryState.TOWN_TOUR_EVENT_TO_FLAG.has(id) or StoryState.is_complete(StoryState.TOWN_TOUR_EVENT_TO_FLAG[id])):
				_entries.push_front(CLUES[id])
		if _entries.is_empty():
			_entries.append("路过时，记得停下来看看。")
	_review_button.visible = not _welcome and not StoryState.replay_bell_memory().is_empty()
	_notes_page()
	_clear_buttons()
	if not _welcome:
		_button("回到旅途", _close)
		_button("手动记录", _choose.bind("save"))
	if not auto.is_empty():
		_button("继续旅途" if _welcome else "读取自动记录", _choose.bind(Slots.AUTO))
	if not manual.is_empty():
		_button("读取手动记录", _choose.bind(Slots.MANUAL))
	if _welcome:
		_button("从旧车站重新开始", _choose.bind("new"))
	else:
		if not auto.is_empty() or not manual.is_empty():
			_button("返回书页", _choose.bind("title"))
		_status.text = "← → 或滚轮翻页     Esc 返回" if _folio.visible else "Esc   返回"
	_buttons.reset_size()
	_status.size.y = 0
	_sound_button.show()
	var first := _buttons.get_child(0) as Button
	first.focus_neighbor_top = first.get_path_to(_sound_button)
	_sound_button.focus_neighbor_bottom = _sound_button.get_path_to(first)
	_buttons.get_child(mini(_return_button, _buttons.get_child_count() - 1)).grab_focus()


func _turn_page(direction: int) -> void:
	if _welcome or not _confirm.is_empty() or _reviewing:
		return
	var start := (_page + direction) * NOTES_PER_PAGE
	if start >= 0 and start < _entries.size():
		_page += direction
		_notes_page()


func _notes_page() -> void:
	var start := _page * NOTES_PER_PAGE
	var lines := _entries.slice(start, start + NOTES_PER_PAGE)
	if _welcome:
		_notes.remove_theme_constant_override("line_spacing")
		_notes.text = "\n\n".join(lines)
	else:
		_notes.add_theme_constant_override("line_spacing", 19)
		_notes.text = "\n".join(lines)
	_folio.visible = _entries.size() > NOTES_PER_PAGE and not _welcome
	_folio.text = "%d / %d" % [_page + 1, ceili(float(_entries.size()) / NOTES_PER_PAGE)]
	_previous_page.visible = _folio.visible
	_next_page.visible = _folio.visible
	_previous_page.disabled = _page == 0 or not _confirm.is_empty()
	_next_page.disabled = start + NOTES_PER_PAGE >= _entries.size() or not _confirm.is_empty()


func _describe(record: Dictionary, narrow := false) -> String:
	var source := ""
	if record.has("backup"):
		source = "   备份"
	elif record.has("pending"):
		source = "   临时恢复"
	var at := str(record.time).left(16)
	var hint: String = record.hint if record.hint else "第一章已完"
	if narrow:
		return "%s%s\n%s\n%s" % [Slots.MAPS[record.map], source, at, hint]
	return "%s     %s%s\n%s" % [Slots.MAPS[record.map], at, source, hint]


func _choose(action: String) -> void:
	# The confirmation rebuilds the button column. Remember the row, not the freed node.
	var selected := get_viewport().gui_get_focus_owner()
	if selected and selected.get_parent() == _buttons:
		_return_button = selected.get_index()
	if _welcome and action != "new":
		_resume(action)
		return
	if action == "save" and not Slots.has_files(Slots.MANUAL):
		_write()
		return
	_confirm = action
	_sound_button.hide()
	_notes_page()
	_review_button.hide()
	_clear_buttons()
	var accept := ""
	match action:
		"new":
			_question.text = "从旧车站重新开始？"
			_status.text = "自动记录会被替换。\n手动记录仍会保留。"
			accept = "重新开始"
		"save":
			_question.text = "覆盖手动记录？"
			var previous := Slots.read_slot(Slots.MANUAL)
			if previous.is_empty():
				_status.text = "原来的手动记录无法读取。\n覆盖后将写入当前进度。"
			else:
				_status.text = "当前进度会替换以下记录。\n\n" + _describe(previous, true)
			accept = "覆盖手动记录"
		"title":
			_question.text = "返回书页？"
			_status.text = "未记录的进度会丢失。"
			accept = "返回书页"
		_:
			var saved := Slots.read_slot(action)
			if saved.is_empty():
				_reset()
				_status.text = "暂时无法读取这份记录。"
				return
			accept = "读取自动记录" if action == Slots.AUTO else "读取手动记录"
			_question.text = accept + "？"
			_status.text = "未记录的进度会丢失。\n\n" + _describe(saved, true)
	_place.position.x = 655
	_question.show()
	_status.position.y = 267
	_buttons.position.y = 497
	_button("取消", _reset)
	_button(accept, _accept)
	_buttons.reset_size()
	_status.size.y = 0
	_buttons.get_child(0).grab_focus()


func _accept() -> void:
	match _confirm:
		"save":
			_write()
		"new":
			_close()
			get_tree().current_scene.get_node("OldStation/Atmosphere").start_waking()
			_mark_dirty()
		"title":
			_loading = true
			_close()
			StoryState.reset_progress()
			get_tree().change_scene_to_file("res://scenes/Main.tscn")
			await get_tree().scene_changed
			_loading = false
			_dirty = false
			_start()
		_:
			_resume(_confirm)


func _write() -> void:
	var ok := Slots.write_slot(Slots.MANUAL, _map(), _actor())
	_reset()
	_status.text = "已记录   ·   " + Slots.MAPS[_map()] if ok else "记录失败，请检查磁盘空间。"


func _resume(path: String) -> void:
	var data := Slots.read_slot(path)
	if data.is_empty():
		_status.text = "记录无法读取。"
		return
	_loading = true
	_dirty = false
	_notice = ""
	var scene: String = "res://scenes/" + str(data.map) + ".tscn"
	var previous := Slots.capture(_map(),_actor())
	StoryState.restore_progress(data.flags, data.events)
	InventoryState.restore_slots(data.order)
	if get_tree().change_scene_to_packed(SceneTransitionState.SCENE_CACHE[scene]) != OK:
		StoryState.restore_progress(previous.flags,previous.events)
		InventoryState.restore_slots(previous.order)
		_loading = false
		_status.text = "地图无法加载。"
		return
	await get_tree().scene_changed
	var actor := _actor()
	# An older floor plan can put saved feet inside a wall or beyond the stairs.
	var room := get_tree().current_scene
	if room.get_meta("layout_revision", 0) == data.get("layout", 0):
		actor.global_position = Vector2(data.x, data.y)
	elif room.has_node("SpawnPoints/Entrance"):
		actor.global_position = room.get_node("SpawnPoints/Entrance").global_position
	if RECOVERY_POINTS.has(room.name):
		_restore_clear_feet(actor)
	actor.face_direction(StringName(data.facing))
	actor.get_node("Camera2D").reset_smoothing()
	actor.get_node("Camera2D").force_update_scroll()
	_loading = false
	_close()

# A stopped body often lies inside safe_margin without actually intersecting
# anything. Do not turn that clearance into a 16-unit step on every reload.
func _restore_clear_feet(actor: CharacterBody2D) -> void:
	var probe := actor.global_transform
	var hit := KinematicCollision2D.new()
	if not actor.test_move(probe, Vector2.ZERO, hit, 0.0, true):
		return
	# At exact wall contact test_move can report a tiny depth but no
	# separation vector. Check the actual footprint before nudging it.
	if hit.get_travel().is_zero_approx():
		var feet: CollisionShape2D = actor.get_node("CollisionShape2D")
		var query := PhysicsShapeQueryParameters2D.new()
		query.shape = feet.shape
		query.transform = feet.global_transform
		query.collision_mask = actor.collision_mask
		query.exclude = [actor.get_rid()]
		if actor.get_world_2d().direct_space_state.intersect_shape(query, 1).is_empty():
			return
	var origin := probe.origin
	# A curved edge can leave a subpixel overlap. Try the contact normal first,
	# but keep the nearby-space search for corners and deep obstructions.
	var correction := hit.get_travel() + hit.get_normal() * (hit.get_depth() + actor.safe_margin)
	if correction.length_squared() < 16.0 ** 2:
		probe.origin = origin + correction
		if not actor.test_move(probe, Vector2.ZERO, null, 0.0, true):
			actor.global_position = probe.origin
			return
	for radius in range(16, 257, 16):
		for index in 16:
			probe.origin = origin + Vector2.DOWN.rotated(TAU * index / 16.0) * radius
			if not actor.test_move(probe, Vector2.ZERO, null, 0.08, true):
				actor.global_position = probe.origin
				return
	var room := get_tree().current_scene
	var marker: NodePath = RECOVERY_POINTS[room.name]
	actor.global_position = room.get_node(marker).global_position


func _style(color: Color, border: Color, width := 1) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.border_color = border
	style.set_border_width_all(width)
	style.set_corner_radius_all(4)
	return style


func _label(parent: Control, at: Vector2, width: float, size: int, tint: Color) -> Label:
	var label := Label.new()
	parent.add_child(label)
	label.position = at
	label.size.x = width
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size",size)
	label.add_theme_color_override("font_color",tint)
	return label


func _clear_buttons() -> void:
	for child in _buttons.get_children():
		_buttons.remove_child(child)
		child.queue_free()


func _button(caption: String, action: Callable) -> void:
	_buttons.add_child(_make_button(caption, action))


func _make_button(caption: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size = Vector2(302,64)
	button.add_theme_font_size_override("font_size",24)
	button.add_theme_color_override("font_color",PAPER)
	button.add_theme_color_override("font_focus_color",GOLD)
	button.add_theme_stylebox_override("normal",_style(Color("14292b"), Color("46554d")))
	button.add_theme_stylebox_override("hover",_style(Color("243939"), GOLD))
	button.add_theme_stylebox_override("pressed",_style(Color("31443d"), GOLD))
	button.add_theme_stylebox_override("focus",_style(Color("00000000"), GOLD,2))
	button.pressed.connect(action)
	return button


func _page_button(parent: Control, x: float, direction: int) -> Button:
	var button := _make_button("←" if direction < 0 else "→", _turn_page.bind(direction))
	button.custom_minimum_size = Vector2(54, 54)
	button.position = Vector2(x, 617)
	button.focus_mode = Control.FOCUS_NONE  # Left and right keys already turn pages.
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_stylebox_override("disabled", _style(Color("102326"), Color("2a4140")))
	button.add_theme_color_override("font_disabled_color", Color("586a62"))
	parent.add_child(button)
	return button


func _build() -> void:
	_root = ColorRect.new()
	_root.color = Color("051010b8")
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_root)
	_root.hide()
	_sheet = Panel.new()
	var sheet := _sheet
	_root.add_child(sheet)
	sheet.set_anchors_preset(Control.PRESET_CENTER)
	sheet.size = Vector2(1152,724)
	sheet.position = -sheet.size*.5 + _root.size*.5
	sheet.add_theme_stylebox_override("panel", _style(Color("0c1d20fa"),Color("ad9562"),2))
	for cut in [Rect2(55,153,1042,2),Rect2(738,201,2,453),Rect2(55,310,634,2)]:
		var line := ColorRect.new()
		sheet.add_child(line)
		line.position = cut.position
		line.size = cut.size
		line.color = Color("635d42")
	_title = _label(sheet,Vector2(55,49),390,48,PAPER)
	_place = _label(sheet,Vector2(456,74),442,24,GOLD)
	_place.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_sound_button = _make_button("声音设置", _show_sound)
	_sound_button.custom_minimum_size = Vector2(166, 58)
	_sound_button.position = Vector2(930, 62)
	_sound_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	sheet.add_child(_sound_button)
	_task = _label(sheet, Vector2(58,197),624,29,GOLD)
	_notes = _label(sheet,Vector2(58,347),650,21,MUTED)
	_previous_page = _page_button(sheet, 496, -1)
	_next_page = _page_button(sheet, 642, 1)
	_folio = _label(sheet, Vector2(550,612), 92, 21, MUTED)
	_folio.size.y = 64
	_folio.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_folio.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_review_button = _make_button("R     重温记忆   ·   裂开的铃铛", _review_memory)
	sheet.add_child(_review_button)
	_review_button.position = Vector2(58,612)
	_review_button.size = Vector2(414,64)
	_review_button.add_theme_font_size_override("font_size",22)
	_review_button.add_theme_color_override("font_color",GOLD)
	_buttons = VBoxContainer.new()
	sheet.add_child(_buttons)
	_buttons.position = Vector2(789,199)
	_buttons.add_theme_constant_override("separation",13)
	_question = _label(sheet, Vector2(789,199),313,28,GOLD)
	_question.hide()
	_status = _label(sheet,Vector2(791,602),313,20,MUTED)
	_toast = Label.new()
	add_child(_toast)
	_toast.position = Vector2(1450,40)
	_toast.size.x = 425
	_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_toast.add_theme_font_size_override("font_size",22)
	_toast.add_theme_color_override("font_color",GOLD)
	_toast.add_theme_color_override("font_outline_color",Color("091820"))
	_toast.add_theme_constant_override("outline_size",6)
