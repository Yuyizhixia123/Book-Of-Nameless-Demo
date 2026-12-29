extends CanvasLayer

@export var screen_dust := true

const WakingPose := preload("res://scripts/story/waking_pose.gd")
const WAKE_TIME := 2.7

var _rain := false
var _player: CharacterBody2D
var _waking: Node2D

func _ready() -> void:
	layer = 5
	_player = $"../YSortObjects/Player"
	if get_parent().name == &"GrayBookTown":
		StoryState.chapter_milestone.connect(_on_chapter_event)
	elif get_parent().name == &"GrayBookLibraryInterior":
		StoryState.flag_changed.connect(_on_item_change)
	_rain = get_parent().name == &"RoadToTown"
	if not _rain and not screen_dust:
		return

	var field := CPUParticles2D.new()
	add_child(field)
	field.position = Vector2(960, -38 if _rain else 545)
	field.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	field.emission_rect_extents = Vector2(1270,10 if _rain else 720)
	field.direction = Vector2(-.22,1) if _rain else Vector2(.85,-.45)
	field.spread = 2 if _rain else 34
	field.gravity = Vector2.ZERO
	field.initial_velocity_min = 1060 if _rain else 12
	field.initial_velocity_max = 1580 if _rain else 34
	field.lifetime = 1.2 if _rain else 6.0
	field.preprocess = field.lifetime
	field.amount = 390 if _rain else 95
	field.scale_amount_min = 1
	field.scale_amount_max = 2
	field.color = Color(.78,.89,.99,.35) if _rain else Color(1,.87,.56,.58)
	if _rain:
		var drop := GradientTexture2D.new()
		drop.width = 2
		drop.height = 14
		drop.gradient = Gradient.new()
		drop.gradient.colors = PackedColorArray([Color(1,1,1,0), Color.WHITE])
		drop.fill_to = Vector2.DOWN
		field.texture = drop
		field.angle_min = -12
		field.angle_max = -12
		# The rain file is also used outside the story. Loop only this instance,
		# between matching zero crossings past the two fades (32 kHz mono).
		var rain := preload("res://assets/audio/drizzle.wav").duplicate() as AudioStreamWAV
		rain.loop_begin = 7348
		rain.loop_end = 312521
		rain.loop_mode = AudioStreamWAV.LOOP_FORWARD
		_sound(rain, -2.3, &"Ambient")

func _sound(stream: AudioStream, level_db := 0.0, bus := &"Foley") -> AudioStreamPlayer:
	var audio := AudioStreamPlayer.new()
	audio.bus = bus
	audio.stream = stream
	audio.volume_db = level_db
	add_child(audio)
	audio.play()
	return audio

func start_waking() -> void:
	if _waking:
		return
	_player.set_movement_enabled(false)
	var sprite := _player.get_node("AnimatedSprite2D") as AnimatedSprite2D
	var pose := WakingPose.new()
	pose.name = "WakingPose"
	_player.add_child(pose)
	pose.setup(sprite)
	_waking = pose
	sprite.hide()
	var veil := ColorRect.new()
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	veil.color = Color("070e12")
	veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(veil)
	var caption := Label.new()
	caption.set_anchors_preset(Control.PRESET_FULL_RECT)
	caption.anchor_bottom = 0.82
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	caption.add_theme_font_size_override("font_size",34)
	caption.add_theme_color_override("font_color",Color("e2d4ad"))
	caption.text = "念到我的名字时，那人停了下来。"
	caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caption.add_theme_constant_override("outline_size", 5)
	caption.add_theme_color_override("font_outline_color", Color("070e12"))
	add_child(caption)
	var sound := _sound(preload("res://assets/audio/paper.wav"))
	sound.finished.connect(sound.queue_free)
	var fade := create_tween().set_pause_mode(Tween.TWEEN_PAUSE_STOP)
	fade.tween_method(pose.advance, 0.0, WAKE_TIME, WAKE_TIME)
	var light := fade.parallel().tween_property(veil, "modulate:a", 0.0, 1.28)
	light.set_delay(0.65).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	fade.parallel().tween_property(caption, "modulate:a", 0.0, 0.60).set_delay(1.85)
	fade.tween_callback(_finish_waking.bind(veil, caption))


func _finish_waking(veil: ColorRect, caption: Label) -> void:
	veil.queue_free()
	caption.queue_free()
	_waking.hide()
	_waking.queue_free()
	_waking = null
	_player.face_direction(&"right")
	_player.get_node("AnimatedSprite2D").show()
	_player.set_movement_enabled(true)
	ObjectiveHintUI.show_first_steps()


func _on_item_change(flag: StringName, value: bool) -> void:
	if value and flag == &"chapter1_lodging_granted" and StoryState.get_debug_story_mode() == &"story":
		var sound := _sound(preload("res://assets/audio/latch.wav"))
		sound.volume_db = -6.
		sound.finished.connect(sound.queue_free)


func _on_chapter_event(flag: StringName) -> void:
	if flag != &"chapter1_started" and flag != &"chapter1_complete":
		return
	if not _player.is_inside_tree():
		return
	var title := Label.new()
	title.text = "第一章    ·    没有名字的人" if flag == &"chapter1_started" else "第一章    ·    完"
	title.add_theme_font_size_override("font_size",36)
	title.add_theme_constant_override("outline_size",8)
	title.add_theme_color_override("font_outline_color",Color("0c171acc"))
	title.add_theme_color_override("font_color",Color("f6e4ba"))
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.size.x = 1920
	title.position.y = 161
	title.modulate.a = 0.
	add_child(title)
	var fade := create_tween()
	fade.tween_property(title,"modulate:a",1.,.55)
	fade.tween_interval(2.1)
	fade.tween_property(title,"modulate:a",0.,.7)
	fade.tween_callback(title.queue_free)
