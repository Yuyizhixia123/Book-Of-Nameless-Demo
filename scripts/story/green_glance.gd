extends Node2D

# Time relative to the start of each answer. A full look over the shoulder,
# then a shorter acknowledgement. Nothing here advances the conversation.
const HEADS := preload("res://assets/actors/green_glance.png")
const FIRST := [
	[-0.59, 0], [-0.51, 1], [-0.43, 2], [-0.33, 3],
	[0.17, 4], [0.30, 3], [0.46, 4], [0.56, 3],
	[0.70, 2], [0.80, 1], [0.88, -1],
]
const LATER := [
	[-0.32, 1], [-0.24, 2], [-0.16, 3], [0.15, 4], [0.24, 3],
	[0.32, 5], [0.40, 1], [0.49, -1],
]

var _sprite: AnimatedSprite2D
var _replies := PackedFloat32Array()
var _head := -1


func begin(sprite: AnimatedSprite2D, lines: PackedStringArray, starts: PackedFloat32Array) -> void:
	_sprite = sprite
	for i in range(1, lines.size()):
		if lines[i - 1].begins_with("玩家：") and lines[i].begins_with("格林："):
			_replies.append(starts[i])
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	scale = sprite.scale
	position = sprite.position + (sprite.offset - Vector2(24, 30)) * scale
	sprite.frame_changed.connect(_stride_changed)
	hide()


func follow(x: float, speed: float) -> void:
	var next := -1
	for i in _replies.size():
		var elapsed := (x - _replies[i]) / speed
		var poses := FIRST if i == 0 else LATER
		if elapsed >= poses[-1][0]:
			continue
		for pose in poses:
			if elapsed < pose[0]:
				break
			next = pose[1]
		break
	if next != _head:
		_head = next
		_sprite.visible = _head < 0
		visible = _head >= 0
		queue_redraw()


func _stride_changed() -> void:
	if visible:
		queue_redraw()


func _draw() -> void:
	if _head < 0:
		return
	# The original walk still drives the sleeves, boot contacts and ripples.
	# The collar lifts one sheet pixel on the two passing frames of each step.
	var frame := _sprite.frame
	var walk := _sprite.sprite_frames.get_frame_texture(&"walk_right", frame)
	var bob := int(frame % 4 >= 2)
	var coat := Rect2(0, 26 - bob, 48, 34 + bob)
	draw_texture_rect_region(walk, coat, coat)
	draw_texture_rect_region(HEADS, Rect2(16, 7 - bob, 20, 27), Rect2(20 * _head, 0, 20, 27))
