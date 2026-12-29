extends CanvasLayer

# A short cutaway within the existing F interaction. No scene transition or
# second active player. The real actor and the town keep their saved positions.
const Pose := preload("res://scripts/story/window_pose.gd")
const Glow := preload("res://scripts/story/single_lamp.gdshader")
const ROOM := "res://scenes/FieldHouseInterior.tscn"
# Positions in the room's floor plan, measured from the lamp.
const GRIP_X := 22.1
const WALK := 71.0
const TO_WALL := 138.0
const TO_WICK := 87.5
const STEP := preload("res://scripts/stride.gd").WALK_STEP
const PORCH := 6
# Each page unlocks more motion. Catch up in order on a quick advance.
# Text always accepts input, even while the character is walking.
const ARRIVE := 3.96
const GLANCE := 5.13
const RETURN := 6.39
const ADJUST := 8.10
const FADE := 9.07
const DIP := .18
const BEATS := [0., ARRIVE, GLANCE, GLANCE, RETURN, ADJUST, FADE + DIP * 2.]
var _motion := 0.0
var _leaving := false
var _page := 0
var _age := 0.0
var _clock := 0.0
var _window: Node2D
var _carried: Node2D
var _view: SubViewport
var _screen := TextureRect.new()
var _veil := ColorRect.new()
var _light := ShaderMaterial.new()
var _actor: CharacterBody2D
var _body := Pose.new()
var _shadow := Pose.new()
var _lamp: Node2D
var _sill: Vector2
var _window_x: float
var _warm: Array[CanvasItem] = []


func begin(actor: CharacterBody2D, window: Node2D) -> void:
	layer = 91
	process_mode = PROCESS_MODE_WHEN_PAUSED
	_window = window
	_carried = actor.get_node("CarriedLamp")
	var latch := AudioStreamPlayer.new()
	latch.bus = &"Foley"
	latch.stream = preload("res://assets/audio/latch.wav")
	latch.pitch_scale = .72
	add_child(latch)
	latch.play()
	_view = SubViewport.new()
	_view.world_2d = World2D.new()
	_view.disable_3d = true
	_view.gui_disable_input = true
	_view.process_mode = PROCESS_MODE_DISABLED
	_view.size = Vector2i(get_viewport().get_visible_rect().size)
	add_child(_view)
	_light.shader = Glow
	_screen.texture = _view.get_texture()
	_screen.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_screen.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_screen.material = _light
	_veil.color = Color("0d101a")
	for part: Control in [_screen, _veil]:
		part.mouse_filter = Control.MOUSE_FILTER_IGNORE
		part.hide()
		add_child(part)
		part.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_prepare_room()
	get_viewport().size_changed.connect(_resize)


func _prepare_room() -> void:
	var room: Node2D = load(ROOM).instantiate()
	# This copy is scenery. It must never register exits, hints, player input
	# or its own story callbacks, even if dialogue closes on the same frame.
	room.set_script(null)
	for node in room.find_children("*", "Node", true, false):
		if node.get_script():
			node.set_script(null)
		if node is Area2D:
			node.monitoring = false
			node.monitorable = false
	_actor = room.get_node("YSortObjects/Player")
	var source := _actor.get_node("AnimatedSprite2D") as AnimatedSprite2D
	source.hide()
	_actor.add_child(_body)
	_body.setup(source)
	var cast := CanvasGroup.new()
	cast.modulate = Color(0.08, 0.04, 0.09, 0.72)
	cast.show_behind_parent = true
	_actor.add_child(cast)
	cast.add_child(_shadow)
	_shadow.setup(source, true)
	var shelf := room.get_node("YSortObjects/LampWindow/Lamp")
	_lamp = shelf.get_node("OldOilLamp")
	_sill = _lamp.global_position
	_window_x = _actor.get_parent().to_local(_sill).x
	_actor.position = Vector2(_window_x + GRIP_X, shelf.get_parent().position.y + 9.0)
	for child in room.get_node("Lanterns").get_children():
		child.visible = child.name == &"Lamp"
	for bracket in room.get_node("Trim").find_children("Bracket*", "", false, false):
		bracket.modulate = Color(0.27, 0.30, 0.40)
	for prop in ["Locker/BedsideChest", "Kettle/IronStove"]:
		room.get_node("YSortObjects/" + prop).modulate = Color(.54,.59,.7)
	for id in ["PaneReflection","SillBounce","FootShadow","WindowGold"]:
		_warm.append(shelf.get_node(id))
	_warm.append(room.get_node("Lanterns/Lamp"))
	_view.add_child(room)
	_resize()


func _resize() -> void:
	_view.size = Vector2i(get_viewport().get_visible_rect().size)
	var camera := _actor.get_node("Camera2D") as Camera2D
	camera.make_current()
	camera.force_update_scroll()


func next_line() -> void:
	if _page >= PORCH:
		return
	_page += 1
	_age = 0.0
	_leaving = _page == PORCH and _motion < RETURN


func _process(delta: float) -> void:
	if _page == 0:
		return
	_age += delta
	_clock += delta
	var pace := 1.75 if _motion < BEATS[_page - 1] - .05 else 1.0
	_motion = minf(BEATS[_page], _motion + delta * pace)
	if _leaving or _motion >= FADE:
		_fade(_age if _leaving else _motion - FADE, false)
	else:
		_fade(_motion, true)
	if _screen.visible:
		_perform(_motion)


func _fade(time: float, entering: bool) -> void:
	_veil.visible = time < DIP * 2.0 and not is_equal_approx(time, DIP * 2.0)
	_veil.modulate.a = 1.0 - smoothstep(0., DIP, absf(time - DIP))
	if time >= DIP:
		_screen.visible = entering
		if not entering:
			_carried.hide()
			_window.show()
			if not _veil.visible:
				set_process(false)


func _perform(t: float) -> void:
	var lift := clampi(floori((t - .34) * 13.), 0, 8)
	var left := lift if t < 1.16 else maxi(0, 8 - floori((t - 1.16) * 17.))
	var right := clampi(floori((t - ARRIVE - .13) * 10.), 0, 9)
	var facing := &"idle_up"
	var travel := clampf((t - 1.93) * WALK, 0.0, TO_WALL)
	var back := clampf((t - RETURN - .23) * WALK, 0.0, TO_WICK)
	var step := 0
	if t >= GLANCE:
		right = maxi(0, 9 - floori((t - GLANCE) * 19.0))
		if t > GLANCE + .92:
			facing = &"idle_down"
		elif t > GLANCE + .51:
			facing = &"idle_right"
	if back >= TO_WICK:
		facing = &"idle_up"
		right = clampi(floori(minf(t - ADJUST, FADE - t) * 24.), 0, 7)
	if (travel > 0.0 and travel < TO_WALL) or (back > 0.0 and back < TO_WICK):
		facing = &"walk_right" if back > 0.0 else &"walk_left"
		var distance := back if back > 0.0 else travel
		step = floori(distance / (_body.scale.x * _actor.scale.x * STEP) * 4.0 + 2.6) % 8
	var offset := GRIP_X - travel + back
	_actor.position.x = _window_x + offset
	_body.pose(left, right, facing, step)
	_shadow.project(clampf(offset * 1.15, -48.0, 26.0))
	_shadow.pose(left, right, facing, step)
	var hand := Vector2(Pose.GRIP[lift]) - Vector2(24, 53)
	_lamp.z_index = 1 if lift < 8 or left > 1 else 0
	_lamp.global_position = _sill if lift == 8 else _body.to_global(hand) + Vector2.DOWN * 26.0 * _lamp.global_scale.y
	_light_window(t)


func _light_window(t: float) -> void:
	var settle := smoothstep(.80, 1.56, t)
	var wick := .96 + .013 * sin(_clock * 4.6) + .009 * sin(_clock * 9.7)
	wick += .16 * smoothstep(ADJUST + .32, ADJUST + .69, t)
	for part in _warm:
		part.modulate.a = settle * wick
	_light.set_shader_parameter("flame", _lamp.get_global_transform_with_canvas().origin / Vector2(_view.size))
	_light.set_shader_parameter("settle", settle)
	_light.set_shader_parameter("wick", wick)


func finish() -> void:
	hide()
	_window.hide()
	_carried.show()
	queue_free()
