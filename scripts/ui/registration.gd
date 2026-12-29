extends Control

signal stroke_finished

# Local to the dialogue. Nothing here is an inventory item or a saved signature.
const PAPER := Color("d4bd8a")
const INK := Color("352e26")
const FIELD := Rect2(268, 246, 394, 69)
const ORIGIN := Vector2(302, 239)
const CENTER := Vector2(473, 273)
const LIP := Vector2(-199, 291)
const TAP_1 := .60
const TAP_2 := .86

var _tap := AudioStreamPlayer.new()
var _mark := CENTER
var _time := 0.0
var _stage := ""
var _retry := false
var _page: Control
var _grain := PackedVector2Array()
var _sound := AudioStreamPlayer.new()


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	var veil := ColorRect.new()
	veil.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	veil.mouse_filter = MOUSE_FILTER_IGNORE
	veil.color = Color("050f13a8")
	add_child(veil)
	_page = Control.new()
	_page.mouse_filter = MOUSE_FILTER_IGNORE
	_page.draw.connect(_draw_book)
	add_child(_page)
	resized.connect(_layout)
	_layout()
	var rng := RandomNumberGenerator.new()
	rng.seed = 493
	for i in 540:
		_grain.append(Vector2(rng.randi_range(72,767),rng.randi_range(40,417)))
	_sound.bus = &"Foley"
	_sound.stream = preload("res://assets/audio/paper.wav")
	_sound.volume_db = -13.
	add_child(_sound)
	_tap.bus = &"Foley"
	_tap.stream = preload("res://assets/audio/pen_wood.wav")
	add_child(_tap)
	clear()


func _layout() -> void:
	var zoom := minf(size.x / 1160., size.y * .65 / 478.)
	_page.scale = Vector2.ONE * zoom
	_page.position = (size * Vector2(.5, .381) - ORIGIN * zoom).round()


func clear() -> void:
	_stage = ""
	_tap.stop()
	_sound.stop()
	hide()
	set_process(false)


func present(cue: String, click := Vector2.INF) -> void:
	match cue:
		"offer", "retry":
			_retry = cue == "retry"
			_mark = CENTER
			_sound.pitch_scale = .94
			_sound.play()
			show()
		"fade":
			if click.is_finite():
				var point := _page.get_global_transform_with_canvas().affine_inverse() * click
				if Rect2(64,34,710,393).has_point(point):
					_mark = point.clamp(FIELD.position, FIELD.end)
			_sound.pitch_scale = 1.42
			_sound.play()
		"remain":
			_sound.pitch_scale = 1.23
			_sound.play()
		"compare", "rest":
			pass
		_:
			clear()
			return
	_stage = cue
	_time = 0.
	set_process(cue in ["fade","remain","rest"])
	_page.queue_redraw()


func busy() -> bool:
	return (_stage == "fade" and _time < 1.98) or (_stage == "remain" and _time < .75)


func _process(delta: float) -> void:
	var pending := busy()
	var last := _time
	_time += delta
	if _stage == "rest":
		if last < TAP_1 and _time >= TAP_1:
			_tap.pitch_scale = 1.04
			_tap.volume_db = -10.
			_tap.play()
		if last < TAP_2 and _time >= TAP_2:
			_tap.pitch_scale = .92
			_tap.volume_db = -13.
			_tap.play()
	if pending and not busy():
		stroke_finished.emit()
	_page.queue_redraw()
	if _time >= 2.1 or (_stage == "rest" and _time >= TAP_2+.22):
		set_process(false)


func _box(x: float, y: float, w: float, h: float, color: Color) -> void:
	_page.draw_rect(Rect2(x,y,w,h),color)


func _type(at: Vector2, text: String, height: int, color := INK) -> void:
	_page.draw_string(get_theme_default_font(),at,text,HORIZONTAL_ALIGNMENT_LEFT,-1,height,color)


func _draw_book() -> void:
	_inkstand()
	# A stitched spine, several leaves and a ruled signing area.
	_box(16,16,814,474,Color("080c0f61"))
	_box(7,7,806,464,Color("181b19"))
	_box(11,11,798,456,Color("4d3025"))
	_box(15,15,790,448,Color("815637"))
	_box(19,19,782,440,Color("543527"))
	_box(39,32,742,411,Color("231d1c"))
	for i in 4:
		_box(49+i*3,42-i*4,728,396,Color("90724b"))
		_box(49+i*3,42-i*4,728,393,Color("b5a074"))
	_box(58,29,723,394,PAPER)
	for i in 15:
		_box(59+i*5,29,5,394,Color(.27,.14,.07,.34 * pow(1.-i/15.,2)))
	for p in _grain:
		_box(p.x,p.y,2.+fmod(p.x,6.),1.5,Color("6b4e3015"))
	for x in [17,765]:
		for y in [17,419]:
			_box(x,y,38,39,Color("412719"))
			_box(x+3,y+3,32,33,Color("ac7d40"))
			_box(x+6,y+6,26,27,Color("725034"))
			_page.draw_circle(Vector2(x+19,y+19),5,Color("e0b364"))
	for y in range(83,397,67):
		_box(33,y,47,9,Color("39251d"))
		_box(34,y,45,3,Color("bd9457"))
	var rule := Color("795d3d83")
	_page.draw_rect(Rect2(100,50,644,348),rule,false,1.8)
	_page.draw_rect(Rect2(106,56,632,336),rule,false,1.)
	_type(Vector2(133,107),"灰 书 馆",23,Color("70543d"))
	_type(Vector2(321,110),"登记复核单" if _retry else "来客登记簿",32)
	_box(128,131,582,2,rule)
	_box(128,137,582,1,rule)
	_box(216,138,2,235,rule)
	_box(128,366,582,1,rule)
	_type(Vector2(146,179),"日期",20)
	_type(Vector2(146,270),"记号",20)
	_box(128,195,582,1,rule)
	# Norwen's ink is already dry when the player takes the pen.
	for stroke in [
		[Vector2(247,161),Vector2(256,153),Vector2(263,156),Vector2(260,171),Vector2(252,179),Vector2(248,172),Vector2(256,158)],
		[Vector2(267,160),Vector2(278,154),Vector2(285,156),Vector2(284,162),Vector2(268,178),Vector2(288,176)],
		[Vector2(293,183),Vector2(311,149)],
		[Vector2(315,163),Vector2(327,154),Vector2(319,179)],
		[Vector2(336,161),Vector2(344,154),Vector2(352,155),Vector2(350,162),Vector2(341,167),Vector2(349,168),Vector2(349,174),Vector2(342,178),Vector2(333,176)]
	]:
		_page.draw_polyline(PackedVector2Array(stroke),INK,2.6,true)
	_page.draw_line(Vector2(247,185),Vector2(371,179),Color(INK,.72),1.3)
	for r in [24.,20.]:
		_page.draw_arc(Vector2(667,93),r,0,TAU,30,Color("954932bb"),2.0)
	_type(Vector2(657,100),"藏",19,Color("934a33"))
	_box(605,427,29,49,Color("602627"))
	_box(608,426,23,46,Color("913832"))
	_box(613,427,2,44,Color("dc9356"))
	if _stage in ["offer","retry"]:
		for a in 4:
			_page.draw_arc(_mark,46.,a*PI*.5+.38,a*PI*.5+1.19,9,Color("7058368a"),1.8)
		_draw_pen(_mark + Vector2(34,-27))
	elif _stage == "compare":
		_draw_pen(_hover(),_grip())
	elif _stage == "rest":
		_stow()
	elif _stage in ["fade","remain"]:
		_draw_stroke()


func _draw_stroke() -> void:
	var progress := smoothstep(0.,.68,_time)
	var lost := smoothstep(.86,1.98,_time) if _stage == "fade" else 0.
	var previous := Vector2.ZERO
	var tip := _mark
	for i in range(73):
		var t := i / 72.
		if t > progress:
			break
		var a := -1.18 + t * 6.41
		tip = _mark + Vector2(cos(a)*39.+2.*sin(3.*a),sin(a)*44.+1.6*cos(5.*a))
		if i > 0:
			var alpha := smoothstep(lost-.025,lost+.12,t) if lost > 0. else 1.
			if lost >= 1.: alpha = 0.
			var width := (4.4 if _retry and _stage=="fade" else 3.4) + 1.55*sin(a*2.)
			_page.draw_line(previous,tip,Color(INK,alpha),width,true)
		previous = tip
	if progress < 1.:
		_draw_pen(tip,_grip())
	elif _stage == "fade":
		_draw_pen(tip.lerp(_hover(),smoothstep(.68,1.01,_time)),_grip())


func _inkstand() -> void:
	# Same left-hand well, two brass supports and dark groove as the counter.
	_box(-226,227,215,114,Color("06091282"))
	_box(-236,219,216,106,Color("191618"))
	_box(-230,212,204,120,Color("191618"))
	_box(-231,219,206,102,Color("532d21"))
	_box(-225,217,194,109,Color("573122"))
	_box(-230,222,204,87,Color("805036"))
	_box(-229,218,202,5,Color("bf8652"))
	_box(-229,309,202,4,Color("aa7246"))
	_box(-218,226,178,77,Color("663825"))
	_box(-216,229,174,71,Color("8d5835"))
	_box(-117,242,65,2,Color("ad7445"))
	_box(-85,237,23,2,Color("72432e"))
	_box(-216,263,176,32,Color("bc8352"))
	_box(-216,259,176,32,Color("43251b"))
	_box(-211,261,166,23,Color("201818"))
	_box(-210,269,164,16,Color("301e1c"))
	for x in [-178,-72]:
		_box(x-3,255,15,45,Color("351f18"))
		_box(x,257,9,41,Color("a46c33"))
		_box(x,262,9,23,Color("644024"))
		_box(x,287,9,5,Color("deaf68"))
		_box(x,257,9,3,Color("e0b566"))
	# Ink bottle, recessed shoulder, and an open neck with a lit rim.
	_box(-203,227,86,25,Color("2415176e"))
	_box(-207,188,77,55,Color("15151a"))
	_box(-201,181,65,65,Color("15151a"))
	_box(-202,193,67,46,Color("463934"))
	_box(-198,187,59,24,Color("76604a"))
	_box(-196,209,54,29,Color("2f2a2b"))
	_box(-196,209,6,22,Color("967d59"))
	_box(-187,212,3,12,Color("6c5847"))
	_box(-187,164,39,39,Color("281c19"))
	_box(-192,169,49,25,Color("25191c"))
	_box(-189,173,43,18,Color("926335"))
	_box(-184,168,33,11,Color("ddb16f"))
	_box(-182,173,29,12,Color("21191a"))
	_box(-180,179,25,5,Color("10141a"))
	_box(-179,175,9,3,Color("796f56"))


func _grip() -> float:
	# A flatter grip leaves the date clear at the far left of the signing area.
	return lerpf(-.19,-.82,smoothstep(304.,424.,_mark.x))


func _hover() -> Vector2:
	return _mark + Vector2(54,-14)


func _stow() -> void:
	# The nib strikes the wooden lower lip, bounces, then slips into the recess.
	var slide := smoothstep(0.,TAP_1,_time)
	var tip := _hover().lerp(LIP,slide)
	tip.y += sin(PI*slide)*38.
	var angle := lerpf(_grip(),.08,slide)
	if _time >= TAP_1:
		var bounce := clampf((_time-TAP_1)/(TAP_2-TAP_1),0.,1.)
		tip += Vector2(-8.*bounce,17.*sin(bounce*PI))
		angle -= .15*sin(bounce*PI) + .05*bounce
	if _time >= TAP_2:
		var settle := smoothstep(TAP_2,TAP_2+.21,_time)
		tip += Vector2(1.,-17.)*settle
		tip.y += 4.*sin(PI*settle)
		angle = lerpf(.03,0.,settle)
	_draw_pen(tip,angle)


func _draw_pen(tip: Vector2, angle := -.82) -> void:
	var d := Vector2.from_angle(angle)
	var n := d.orthogonal()
	_page.draw_line(tip+Vector2(4,6),tip+d*157.+Vector2(4,6),Color("47261042"),11.)
	_page.draw_line(tip+d*16.,tip+d*162.,Color("221c1a"),14.)
	_page.draw_line(tip+d*18.+n*3.,tip+d*162.+n*3.,Color("64402c"),4.)
	for i in [19,26,145,155]:
		_page.draw_line(tip+d*i-n*7.,tip+d*i+n*7.,Color("c89547"),4.)
	_page.draw_colored_polygon(PackedVector2Array([tip,tip+d*16.-n*7.,tip+d*19.+n*6.]),Color("b07b37"))
	_page.draw_line(tip+d*5.-n*2.,tip+d*15.-n*5.,Color("efbf67"),2.)
	_page.draw_line(tip,tip+d*10.,INK,1.7)
