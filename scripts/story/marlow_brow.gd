extends "res://scripts/story/hand_pose.gd"

# Milliseconds, chin drop, elbow and knuckles. The back of the hand travels
# out towards the temple. The apron, boots and far sleeve stay on their marks.
const POSES := [
	[   0, 0], [100, 1],
	[ 190, 1, Vector2i(14,32), Vector2i(16,36)],
	[ 270, 1, Vector2i(12,31), Vector2i(19,32)],
	[ 345, 2, Vector2i(11,30), Vector2i(19,27)],
	[ 430, 2, Vector2i(12,27), Vector2i(20,23)],
	[ 510, 2, Vector2i(14,24), Vector2i(22,20)],
	[ 610, 2, Vector2i(17,23), Vector2i(25,19)],
	[ 740, 2, Vector2i(18,23), Vector2i(26,18)],
	[ 860, 2, Vector2i(16,22), Vector2i(24,18)],
	[ 975, 2, Vector2i(14,22), Vector2i(21,18)],
	[1090, 2, Vector2i(12,23), Vector2i(19,19)],
	[1210, 1, Vector2i(11,25), Vector2i(17,21)],
	[1310, 1, Vector2i(11,29), Vector2i(18,26)],
	[1400, 1, Vector2i(12,31), Vector2i(18,31)],
	[1490, 1, Vector2i(14,32), Vector2i(16,36)],
	[1580, 1], [1740, 0]
]
@onready var _smith: CharacterBody2D = get_parent()
@onready var _sprite: AnimatedSprite2D = $"../AnimatedSprite2D"
@onready var _player: Node2D = $"../../Player"
var _delay := 0.65
var _time := 0.0
var _index := 0
var _returning := false


func _ready() -> void:
	texture_filter = TEXTURE_FILTER_NEAREST
	scale = _sprite.scale
	position = _sprite.position + (_sprite.offset - Vector2(24, 30)) * scale
	hide()
	$"../Interactable".interacted.connect(_finish)


func _finish(_visitor: Node = null) -> void:
	_delay = 13.0
	if visible:
		hide()
		_sprite.show()


func _process(delta: float) -> void:
	var d := _smith.global_position.distance_squared_to(_player.global_position)
	if not visible:
		if d > 1160.0 ** 2:
			return
		_delay = maxf(0.0, _delay - delta)
		if _delay > 0.0 or d < 368.0 ** 2 or _smith._wait_remaining < 1.9 \
				or not _sprite.visible or _sprite.animation != &"idle_down":
			return
		_index = 0
		_returning = false
		_time = 0.0
		_sprite.hide()
		show()
		queue_redraw()
	elif d < 193.0 ** 2 or _sprite.animation != &"idle_down" or _smith._wait_remaining <= 0.0:
		_finish()
		return

	var previous := _index
	if not _returning and d < 344.0 ** 2:
		_returning = true
		_time = 0.0
	_time += delta * 1000.0
	if _returning:
		# Lower from the current pose. Skip only the hold at the brow.
		# A 46 ms cadence keeps each elbow position even at 24 FPS.
		while _time >= 46.0:
			_time -= 46.0
			if _index < 7:
				_index -= 1
			else:
				_index = maxi(9, _index + 1)
			if _index <= 1 or _index >= 16:
				_finish()
				return
	else:
		while _index + 1 < POSES.size() and _time >= POSES[_index+1][0]:
			_index += 1
		if _index == POSES.size() - 1:
			_finish()
			return
	if _index != previous:
		queue_redraw()


func _draw() -> void:
	var frame: Array = POSES[_index]
	var wiping := frame.size() == 4
	var idle := _sprite.sprite_frames.get_frame_texture(&"idle_down", 0)
	var head := idle
	if _index in [7, 8, 9]:
		head = _sprite.sprite_frames.get_frame_texture(&"idle_down", 3)
	var face := Rect2(0, 0, 48, 25)
	if wiping:
		for part in [Rect2(19,25,29,14), Rect2(0,39,48,21)]:
			draw_texture_rect_region(idle, part, part)
		_box(Vector2i(17,28), 2, 11, INK)
		_box(Vector2i(18,30), 1, 9, Color("663625"))
	else:
		var apron := Rect2(0,25,48,35)
		draw_texture_rect_region(idle, apron, apron)
	draw_texture_rect_region(head, Rect2(0,frame[1],48,25), face)
	if wiping:
		_wipe(frame[2], frame[3])


func _wipe(elbow: Vector2i, fist: Vector2i) -> void:
	var shoulder := Vector2i(16,28)
	var cuff := fist + Vector2i((Vector2(elbow - fist).normalized() * 2.0).round())
	_stroke(shoulder, elbow, 7, INK)
	_stroke(shoulder, elbow, 5, Color("896643"))
	_stroke(shoulder + Vector2i(-1,-1), elbow + Vector2i.LEFT, 3, Color("c1986a"))
	_stroke(elbow, cuff, 6, INK)
	_stroke(elbow, cuff, 4, Color("896643"))
	_stroke(elbow + Vector2i.UP, cuff + Vector2i.UP, 2, Color("dabe96"))
	_box(cuff - Vector2i(2,2), 4, 4, Color("8b4931"))
	_box(fist - Vector2i(2,2), 5, 4, INK)
	_box(fist - Vector2i(1,1), 3, 2, SKIN)
	_box(fist, 2, 1, Color("e99962"))
