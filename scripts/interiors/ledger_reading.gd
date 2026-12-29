extends "res://scripts/story/norwen_pose.gd"

# The same two drawing planes as the handover. Only the hands cross the desk.
@export var desk: Node2D
@export var visitor: Node2D
@onready var _page := desk.get_node("Ledger/Open") as Sprite2D

const LEFT_REST := Vector2i(-7, -15)
const RIGHT_REST := Vector2i(7, -15)
# Clerk's view: read towards screen left, lift the finger, return one row up.
# Time in twelfths of a second, then the reading hand relative to the page.
const ROWS := [
	Vector3i(0, 7, -3), Vector3i(3, 7, -2),
	Vector3i(6, 4, -2), Vector3i(9, 4, -2),
	Vector3i(14, -2, -2), Vector3i(16, -2, -2),
	Vector3i(18, 1, -6), Vector3i(20, 7, -5),
	Vector3i(22, 7, -4), Vector3i(25, 7, -4),
	Vector3i(30, 2, -4), Vector3i(33, 2, -4),
	Vector3i(36, -1, -4),
]
var _delay := 0.24
var _reach_amount := 0.0
var _time := 0.0
var _leaving := false


func _ready() -> void:
	begin($"../AnimatedSprite2D", desk)
	_front.hide()
	_front.draw.connect(_index_finger)
	$"../Interactable".interacted.connect(_stop)


func _stop(_who: Node = null) -> void:
	if not visible:
		return
	hide()
	_front.hide()
	_sprite.show()
	_reach_amount = 0.0
	_time = 0.0
	_leaving = false
	_delay = 6.4


func _process(delta: float) -> void:
	var offset := to_local(_page.global_position)
	var distance := global_position.distance_squared_to(visitor.global_position)
	# Pull back before the visitor enters talking range. A teleport, a closed
	# book or a direct interaction can skip that approach entirely.
	if distance < 350.0 ** 2 or not _page.is_visible_in_tree() \
			or _sprite.animation != &"idle_down" or offset.length_squared() > 16.0:
		_stop()
		return
	if not visible:
		if distance < 480.0 ** 2 or not _sprite.visible:
			return
		_delay -= delta
		if _delay > 0.0:
			return
		_sprite.hide()
		show()
		_front.show()
		_front.global_transform = global_transform
	if distance < 460.0 ** 2 or _time >= 3.25:
		_leaving = true
	if _leaving:
		_reach_amount = move_toward(_reach_amount, 0.0, delta / 0.28)
		if _reach_amount <= 0.0:
			_stop()
			return
	elif _reach_amount < 1.0:
		_reach_amount = move_toward(_reach_amount, 1.0, delta / 0.56)
	else:
		_time += delta
	_read(Vector2i(offset.round()))


func _read(center: Vector2i) -> void:
	var frame := mini(floori(_time * 12.0), ROWS[-1].x)
	var hand := Vector2i.ZERO
	for i in range(1, ROWS.size()):
		var a: Vector3i = ROWS[i - 1]
		var b: Vector3i = ROWS[i]
		if frame <= b.x:
			var t := float(frame - a.x) / (b.x - a.x)
			hand = Vector2i(Vector2(a.y, a.z).lerp(Vector2(b.y, b.z), t).round())
			break
	var lean := Vector2i((Vector2(hand.x * 0.28 - 0.8, 6.0)
			* smoothstep(0.0, 0.86, _reach_amount)).round())
	var left := Vector2i(Vector2(LEFT_REST).lerp(center + Vector2i(-8, -3),
			smoothstep(0.12, 0.83, _reach_amount)).round())
	var right := Vector2i(Vector2(RIGHT_REST).lerp(center + hand,
			smoothstep(0.32, 1.0, _reach_amount)).round())
	if lean != _lean or left != _left or right != _right:
		pose(lean, left, right, false)


func _draw() -> void:
	super._draw()
	if _lean.y < 3:
		return
	# Tip the face towards the page. Keep the beard and hairline fixed.
	# The breathing frame lifts the brow by a pixel; use the blink from the sheet.
	var face := _sprite.sprite_frames.get_frame_texture(&"idle_down", _sprite.frame)
	var brow := 15 if _sprite.frame == 2 else 16
	var drop := 2 if _lean.y > 4 else 1
	for row in 6:
		var source := maxi(-1, row - drop) if row < 4 else row - 1
		var target := _lean + Vector2i(-6, brow + row - 53)
		draw_texture_rect_region(face, Rect2(target, Vector2(13, 1)),
				Rect2(18, brow + source, 13, 1))


func _index_finger() -> void:
	if _right.y > -8:
		_front._box(_right + Vector2i(-2, 1), 3, 3, INK)
		_front._box(_right + Vector2i(-1, 1), 1, 2, SKIN)
