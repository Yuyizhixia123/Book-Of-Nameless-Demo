extends Panel

signal closed

const Mix := preload("res://scripts/ui/sound_mix.gd")
const ROWS := [
	["Master", "总音量", "游戏中的全部声音"],
	["Footsteps", "脚步声", "主角与同行者"],
	["Ambient", "环境声", "林道上的雨声"],
	["Foley", "交互声", "纸笔、门闩、敲击与铃声"]
]

var _mix: Mix
var _draft: Dictionary
var _sliders: Array[HSlider] = []
var _numbers: Array[Label] = []
var _help: Label
var _message: Label
var _reset: Button
var _back: Button
var _done: Button
var _listen: Array[Button] = []
var _listening := -1
var _playing_bus := -1
var _sample := AudioStreamPlayer.new()
var _cue: Tween


func build(book, mix: Mix) -> void:
	_mix = mix
	_draft = mix.levels.duplicate()
	_sample.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_sample)
	set_anchors_preset(Control.PRESET_CENTER)
	size = book._sheet.size
	position = book._sheet.position
	add_theme_stylebox_override("panel", book._sheet.get_theme_stylebox("panel"))
	for y in [153, 564]:
		var line := ColorRect.new()
		add_child(line)
		line.position = Vector2(55, y)
		line.size = Vector2(1042, 2)
		line.color = Color("635d42")
	book._label(self, Vector2(55, 49), 320, 48, book.PAPER).text = "声音设置"
	_help = book._label(self, Vector2(362, 74), 735, 22, book.MUTED)
	_help.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var handle := _handle(Color("d1b27c"))
	var bright := _handle(book.GOLD)
	for i in ROWS.size():
		var y := 184 + i * 94
		var name_label: Label = book._label(self, Vector2(58, y), 280, 28, book.PAPER)
		name_label.text = ROWS[i][1]
		var focus_mark := ColorRect.new()
		focus_mark.color = book.GOLD
		focus_mark.position = Vector2(35, y + 7)
		focus_mark.size = Vector2(5, 56)
		focus_mark.hide()
		add_child(focus_mark)
		book._label(self, Vector2(58, y + 40), 280, 20, book.MUTED).text = ROWS[i][2]
		var slider := HSlider.new()
		slider.name = ROWS[i][0]
		add_child(slider)
		_sliders.append(slider)
		slider.min_value = 0
		slider.max_value = 100
		slider.step = 1
		slider.position = Vector2(338, y + 7)
		slider.size = Vector2(463, 58)
		slider.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		slider.add_theme_icon_override("grabber", handle)
		slider.add_theme_icon_override("grabber_highlight", bright)
		slider.add_theme_stylebox_override("slider", _track(Color("33494a")))
		slider.add_theme_stylebox_override("grabber_area", _track(Color("b49563")))
		slider.add_theme_stylebox_override("grabber_area_highlight", _track(book.GOLD))
		slider.focus_entered.connect(_slider_help)
		slider.focus_entered.connect(focus_mark.show)
		slider.focus_exited.connect(focus_mark.hide)
		slider.focus_entered.connect(name_label.add_theme_color_override.bind("font_color", book.GOLD))
		slider.focus_exited.connect(name_label.add_theme_color_override.bind("font_color", book.PAPER))
		slider.value_changed.connect(_changed.bind(i))
		var reading: Label = book._label(self, Vector2(813, y + 13), 107, 27, book.GOLD)
		reading.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_numbers.append(reading)
		var hear := _button(book, "试听", _audition.bind(i), 970, 126, 54)
		hear.position.y = y + 9
		hear.focus_mode = Control.FOCUS_NONE  # Space on the slider plays the same sample.
		hear.add_theme_stylebox_override("disabled", book._style(Color("102326"), Color("2a4140")))
		hear.add_theme_color_override("font_disabled_color", Color("73847c"))
		_listen.append(hear)
	_reset = _button(book, "恢复默认", _defaults, 55, 190)
	_back = _button(book, "取消", _cancel, 689, 168)
	_done = _button(book, "应用并返回", _commit, 879, 218)
	_message = book._label(self, Vector2(270, 604), 390, 20, book.GOLD)
	_message.size.y = 64
	_message.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	for i in _sliders.size():
		var next: Control = _sliders[i+1] if i+1 < _sliders.size() else _done
		_sliders[i].focus_neighbor_bottom = _sliders[i].get_path_to(next)
	# The large gap beside the reset button otherwise leads up to the last slider.
	_reset.focus_neighbor_right = _reset.get_path_to(_back)
	_back.focus_neighbor_left = _back.get_path_to(_reset)
	_back.focus_neighbor_right = _back.get_path_to(_done)
	_done.focus_neighbor_left = _done.get_path_to(_back)
	for button in [_reset, _back, _done]:
		button.focus_entered.connect(_button_help)
		button.focus_neighbor_top = button.get_path_to(_sliders.back())
	_refresh()
	_sliders[0].grab_focus()


func _slider_help() -> void:
	_help.text = "↑ ↓   选择     ← →   调节     空格   试听     回车   应用     Esc   取消"


func _button_help() -> void:
	_help.text = "↑   返回音量     ← →   选择     回车   确认     Esc   取消"


func _button(book, caption: String, callback: Callable, x: int, width: int, height := 64) -> Button:
	var button: Button = book._make_button(caption, callback)
	button.custom_minimum_size = Vector2(width, height)
	button.position = Vector2(x, 605)
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	add_child(button)
	return button


func _track(color: Color) -> StyleBoxFlat:
	var track := StyleBoxFlat.new()
	track.bg_color = color
	track.content_margin_top = 5
	track.content_margin_bottom = 5
	track.set_corner_radius_all(2)
	return track


func _handle(tint: Color) -> Texture2D:
	var image := Image.create_empty(24, 34, false, Image.FORMAT_RGBA8)
	image.fill_rect(Rect2i(2, 0, 20, 34), Color("071219"))
	image.fill_rect(Rect2i(4, 2, 16, 30), tint)
	image.fill_rect(Rect2i(10, 10, 4, 14), Color("765734"))
	return ImageTexture.create_from_image(image)


func handle(event: InputEvent) -> bool:
	if not event is InputEventKey or not event.pressed:
		return false
	if event.keycode in [KEY_ESCAPE, KEY_J]:
		if not event.echo:
			_cancel()
		return true
	var focus := get_viewport().gui_get_focus_owner()
	if focus is HSlider:
		match event.keycode:
			KEY_LEFT, KEY_RIGHT:
				focus.value += 5 if event.keycode == KEY_RIGHT else -5
				return true
			KEY_SPACE:
				if not event.echo:
					_audition(_sliders.find(focus))
				return true
			KEY_ENTER, KEY_KP_ENTER:
				if not event.echo:
					_commit()
				return true
	return event.keycode in [KEY_R, KEY_B, KEY_P, KEY_F]


func _changed(value: float, i: int) -> void:
	_draft[ROWS[i][0]] = roundi(value)
	_show_value(i)
	_listen_states()
	Mix.apply(_draft)


func _show_value(i: int) -> void:
	var level: int = _draft[ROWS[i][0]]
	_numbers[i].text = str(level) + "%" if level else "静音"


func _refresh() -> void:
	for i in _sliders.size():
		_sliders[i].set_value_no_signal(_draft[ROWS[i][0]])
		_show_value(i)
	_listen_states()


func _defaults() -> void:
	_stop()
	_draft = Mix.DEFAULTS.duplicate()
	Mix.apply(_draft)
	_refresh()
	_sliders[0].grab_focus()


func _cancel() -> void:
	_stop()
	Mix.apply(_mix.levels)
	closed.emit()


func _commit() -> void:
	_stop()
	if _mix.commit(_draft):
		closed.emit()
	else:
		_message.text = "音量未保存。请重试，或取消恢复原音量。"


# Only play on request. A total-volume sample follows an audible story bus too.
func _source(i: int) -> int:
	if _draft.Master == 0:
		return -1
	if i > 0:
		return i if _draft[ROWS[i][0]] > 0 else -1
	for option in [3, 1, 2]:
		if _draft[ROWS[option][0]] > 0:
			return option
	return -1


func _listen_states() -> void:
	if _listening >= 0 and _source(_listening) != _playing_bus:
		_stop()
	for i in ROWS.size():
		_listen[i].disabled = _source(i) < 0


func _audition(i: int) -> void:
	_sliders[i].grab_focus()
	var same := i == _listening
	_stop()
	var source := _source(i)
	if source < 0 or same:
		return
	_listening = i
	_playing_bus = source
	_listen[i].text = "停止"
	_sample.bus = ROWS[source][0]
	_cue = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	if i == 0 and source == 3:
		_play(preload("res://assets/audio/paper.wav"), 0.0)
		_cue.tween_interval(1.30)
	elif source == 1:
		var step := preload("res://assets/audio/footfall.wav")
		_play(step, -8.0, 0.97)
		_cue.tween_interval(0.32)
		_cue.tween_callback(_play.bind(step, -8.0, 1.03))
		_cue.tween_interval(0.28)
	elif source == 2:
		_play(preload("res://assets/audio/drizzle.wav"), -2.3)
		_cue.tween_interval(1.95)
		_cue.tween_property(_sample, "volume_db", -64.0, 0.28)
	else:
		var pen := preload("res://assets/audio/pen_wood.wav")
		_play(pen, -10.0, 1.04)
		_cue.tween_interval(0.26)
		_cue.tween_callback(_play.bind(pen, -13.0, 0.92))
		_cue.tween_interval(0.22)
	_cue.tween_callback(_stop)


func _play(clip: AudioStream, db: float, pitch := 1.0) -> void:
	_sample.stream = clip
	_sample.pitch_scale = pitch
	_sample.volume_db = db
	_sample.play()


func _stop() -> void:
	if _cue:
		_cue.kill()
		_cue = null
	_sample.stop()
	if _listening >= 0:
		_listen[_listening].text = "试听"
	_listening = -1
	_playing_bus = -1
