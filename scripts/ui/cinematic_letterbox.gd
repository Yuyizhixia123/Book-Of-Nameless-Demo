extends CanvasLayer

var letterbox_ratio: float = 0.10
var transition_duration: float = 0.35

var _memory := TextureRect.new()
const BELL_LEVEL_DB := -6.0
var _bell := AudioStreamPlayer.new()
var _dim_overlay: ColorRect
var _flash_overlay: ColorRect
var _top_bar: ColorRect
var _bottom_bar: ColorRect


func _ready() -> void:
	layer = 92
	process_mode = Node.PROCESS_MODE_ALWAYS

	var root := Control.new()
	root.name = "Overlay"
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(root)

	_memory.texture = preload("res://assets/forest/formal/bell_memory.png")
	_memory.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_memory.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_memory.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_memory.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(_memory)
	_bell.bus = &"Foley"
	_bell.stream = preload("res://assets/audio/handbell.wav")
	add_child(_bell)

	_dim_overlay = _make_full_rect("DimOverlay", Color(0.08, 0.10, 0.13, 0.0))
	root.add_child(_dim_overlay)
	_flash_overlay = _make_full_rect("FlashOverlay", Color(0.86, 0.89, 0.94, 0.0))
	root.add_child(_flash_overlay)

	_top_bar = ColorRect.new()
	_top_bar.name = "TopLetterbox"
	_top_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top_bar.color = Color.BLACK
	root.add_child(_top_bar)

	_bottom_bar = ColorRect.new()
	_bottom_bar.name = "BottomLetterbox"
	_bottom_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bottom_bar.color = Color.BLACK
	root.add_child(_bottom_bar)

	hide()


func play_in(use_flash: bool = false) -> void:
	_layout_letterbox(false)
	_dim_overlay.color.a = 0.0
	_flash_overlay.color.a = 0.0
	_memory.modulate.a = 0.
	_bell.volume_db = BELL_LEVEL_DB
	_bell.play()
	show()

	var viewport_height := get_viewport().get_visible_rect().size.y
	var bar_height := maxf(1.0, roundf(viewport_height * letterbox_ratio))
	var tween := create_tween().set_parallel(true).set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(_top_bar, "position:y", 0.0, transition_duration)
	tween.tween_property(_bottom_bar, "position:y", viewport_height - bar_height, transition_duration)
	tween.tween_property(_memory, "modulate:a", 1., transition_duration)
	tween.tween_property(_dim_overlay, "color:a", 0.06, transition_duration)
	if use_flash:
		tween.tween_property(_flash_overlay, "color:a", 0.18, transition_duration * 0.45)
	await tween.finished

	if use_flash:
		var flash_tween := create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		flash_tween.tween_property(_flash_overlay, "color:a", 0.0, transition_duration * 0.55)
		await flash_tween.finished


func play_out() -> void:
	if not visible:
		return

	var viewport_height := get_viewport().get_visible_rect().size.y
	var tween := create_tween().set_parallel(true).set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_property(_top_bar, "position:y", -_top_bar.size.y, transition_duration)
	tween.tween_property(_bottom_bar, "position:y", viewport_height, transition_duration)
	tween.tween_property(_memory, "modulate:a", 0., transition_duration)
	tween.tween_property(_dim_overlay, "color:a", 0.0, transition_duration)
	# Early journal exits can still be in the loud part of the ring.
	if _bell.playing:
		tween.tween_property(_bell, "volume_db", -68.0, transition_duration)
	await tween.finished
	_bell.stop()
	hide()


func reset_overlay() -> void:
	if _dim_overlay == null:
		return
	_dim_overlay.color.a = 0.0
	_flash_overlay.color.a = 0.0
	_layout_letterbox(false)
	hide()


func _make_full_rect(node_name: String, color: Color) -> ColorRect:
	var rect := ColorRect.new()
	rect.name = node_name
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.color = color
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	return rect


func _layout_letterbox(visible_layout: bool) -> void:
	var viewport_size := get_viewport().get_visible_rect().size
	var bar_height := maxf(1.0, roundf(viewport_size.y * letterbox_ratio))
	_top_bar.position = Vector2(0.0, 0.0 if visible_layout else -bar_height)
	_top_bar.size = Vector2(viewport_size.x, bar_height)
	_bottom_bar.position = Vector2(0.0, viewport_size.y - bar_height if visible_layout else viewport_size.y)
	_bottom_bar.size = Vector2(viewport_size.x, bar_height)
