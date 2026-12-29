extends "res://scripts/story/hand_pose.gd"

# Sheet pixels from the standing footprint. Times share the opening fade clock.
# Each row carries: time, hips, coat tilt, head tilt, elbow, planted hand,
# near knee/boot/angle, far knee/boot/angle, reach of far hand.
# The torso, head and boots pivot independently. Angles in degrees.
const POSES := [
	[0.00, Vector2i(-1, -9), -84, -82, Vector2i(-9, -4), Vector2i(-3, -8),
		Vector2i(6, -7), Vector2i(13, -5), -62, Vector2i(4, -12), Vector2i(10, -8), -36, 0],
	[1.24, Vector2i(-1, -9), -84, -80, Vector2i(-9, -4), Vector2i(-3, -8),
		Vector2i(6, -7), Vector2i(13, -5), -62, Vector2i(4, -12), Vector2i(10, -8), -36, 0],
	[1.32, Vector2i(-1, -9), -80, -68, Vector2i(-10, -4), Vector2i(-3, -6),
		Vector2i(6, -7), Vector2i(12, -5), -60, Vector2i(4, -12), Vector2i(10, -8), -36, 0],
	[1.39, Vector2i(-1, -8), -71, -52, Vector2i(-11, -4), Vector2i(-4, -4),
		Vector2i(6, -8), Vector2i(12, -4), -56, Vector2i(4, -12), Vector2i(9, -8), -28, 1],
	[1.45, Vector2i(-1, -7), -62, -36, Vector2i(-12, -4), Vector2i(-6, -2),
		Vector2i(6, -8), Vector2i(11, -4), -51, Vector2i(4, -12), Vector2i(9, -7), -20, 2],
	[1.50, Vector2i(-1, -6), -52, -23, Vector2i(-12, -6), Vector2i(-7, -2),
		Vector2i(5, -9), Vector2i(11, -4), -43, Vector2i(3, -12), Vector2i(9, -6), -15, 3],
	[1.56, Vector2i(-1, -5), -40, -13, Vector2i(-11, -8), Vector2i(-7, -2),
		Vector2i(5, -9), Vector2i(10, -3), -34, Vector2i(3, -12), Vector2i(8, -6), -14, 4],
	[1.62, Vector2i(-1, -5), -26, -6, Vector2i(-10, -9), Vector2i(-7, -2),
		Vector2i(4, -10), Vector2i(9, -3), -27, Vector2i(3, -12), Vector2i(8, -6), -11, 5],
	[1.68, Vector2i(-1, -5), -16, 1, Vector2i(-8, -9), Vector2i(-7, -2),
		Vector2i(4, -10), Vector2i(8, -3), -20, Vector2i(3, -12), Vector2i(8, -6), -8, 6],
	[1.75, Vector2i(-1, -5), -12, 5, Vector2i(-8, -9), Vector2i(-7, -2),
		Vector2i(4, -10), Vector2i(8, -3), -18, Vector2i(3, -12), Vector2i(8, -6), -8, 6],
	[1.84, Vector2i(-1, -5), -14, 2, Vector2i(-8, -9), Vector2i(-7, -2),
		Vector2i(4, -10), Vector2i(8, -3), -18, Vector2i(3, -12), Vector2i(8, -6), -8, 6],
	[1.95, Vector2i(-1, -5), -10, 5, Vector2i(-7, -9), Vector2i(-7, -2),
		Vector2i(4, -10), Vector2i(7, -3), -12, Vector2i(3, -12), Vector2i(7, -6), -4, 6],
	[2.01, Vector2i(-1, -5), -1, 12, Vector2i(-5, -9), Vector2i(-7, -2),
		Vector2i(5, -10), Vector2i(5, -3), -7, Vector2i(4, -11), Vector2i(6, -6), 0, 6],
	[2.06, Vector2i(-1, -6), 9, 16, Vector2i(-4, -10), Vector2i(-7, -3),
		Vector2i(5, -10), Vector2i(3, -3), 0, Vector2i(5, -10), Vector2i(5, -5), 0, 7],
	[2.11, Vector2i(-1, -7), 20, 23, Vector2i(-3, -11), Vector2i(-5, -4),
		Vector2i(5, -10), Vector2i(1, -3), 0, Vector2i(5, -10), Vector2i(5, -5), 0, 9],
	[2.16, Vector2i(-1, -8), 30, 27, Vector2i(-2, -12), Vector2i(-3, -6),
		Vector2i(6, -9), Vector2i(1, -3), 0, Vector2i(6, -10), Vector2i(5, -5), 0, 11],
	[2.21, Vector2i(-1, -9), 34, 28, Vector2i(-1, -14), Vector2i(0, -8),
		Vector2i(5, -9), Vector2i(1, -3), 0, Vector2i(6, -10), Vector2i(5, -5), 0, 12],
	[2.26, Vector2i(-1, -10), 30, 25, Vector2i(0, -15), Vector2i(2, -10),
		Vector2i(5, -9), Vector2i(1, -3), 0, Vector2i(5, -10), Vector2i(4, -5), 0, 12],
	[2.31, Vector2i(-1, -11), 23, 20, Vector2i(0, -16), Vector2i(3, -11),
		Vector2i(4, -9), Vector2i(1, -3), 0, Vector2i(5, -10), Vector2i(3, -5), 0, 11],
	[2.36, Vector2i(0, -12), 15, 12, Vector2i(-1, -17), Vector2i(2, -12),
		Vector2i(2, -10), Vector2i(0, -3), 0, Vector2i(4, -10), Vector2i(3, -5), 0, 9],
	[2.41, Vector2i(0, -13), 8, 7, Vector2i(-2, -18), Vector2i(1, -13),
		Vector2i(1, -9), Vector2i(0, -3), 0, Vector2i(3, -10), Vector2i(3, -5), 0, 7],
	[2.47, Vector2i(0, -14), 2, 1, Vector2i(-2, -20), Vector2i(-1, -14),
		Vector2i(0, -9), Vector2i(0, -3), 0, Vector2i(3, -9), Vector2i(3, -5), 0, 6],
	[2.53, Vector2i(0, -13), 0, 0, Vector2i(-1, -19), Vector2i(-1, -14),
		Vector2i(0, -9), Vector2i(0, -3), 0, Vector2i(3, -9), Vector2i(3, -5), 0, 5],
]
const PANTS := Color("363738")
const BOOT := Color("734b32")
const ANKLE := Color("301c18")

var _art: Texture2D
var _frame := 0


func setup(sprite: AnimatedSprite2D) -> void:
	_art = sprite.sprite_frames.get_frame_texture(&"idle_right", 0)
	scale = sprite.scale
	position = sprite.position + (sprite.offset + Vector2(0, 23)) * scale
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func advance(seconds: float) -> void:
	var next := 0
	while next + 1 < POSES.size() and POSES[next + 1][0] <= seconds:
		next += 1
	if _frame != next:
		_frame = next
		queue_redraw()


func _part(x: int, y: int, width: int, height: int, origin: Vector2) -> void:
	var src := Rect2(x, y, width, height)
	draw_texture_rect_region(_art, Rect2(src.position - origin, src.size), src)


func _leg(hip: Vector2i, knee: Vector2i, ankle: Vector2i, angle: int, near: bool) -> void:
	_stroke(hip, knee, 7, INK)
	_stroke(knee, ankle, 6, INK)
	_stroke(hip, knee, 5, PANTS if near else Color("282429"))
	_stroke(knee, ankle, 4, PANTS if near else Color("282429"))
	if near:
		_stroke(hip + Vector2i(-1,-1), knee + Vector2i(0,-2), 1, Color("494948"))
	draw_set_transform(ankle, deg_to_rad(angle))
	_box(Vector2i(-3,-2), 8, 5, INK)
	_box(Vector2i(-2,-1), 5, 3, ANKLE)
	_box(Vector2i(-2,-1), 4, 1, BOOT)
	_box(Vector2i(2,0), 4, 3, INK)
	_box(Vector2i(1,0), 4, 2, Color("533629"))
	draw_set_transform(Vector2.ZERO)


func _draw() -> void:
	if not _art:
		return
	if _frame == POSES.size() - 1:
		# Land on the exact frame of the playable sprite.
		draw_texture(_art, Vector2(-24, -53))
		return
	var row: Array = POSES[_frame]
	var hip: Vector2i = row[1]
	var lean := deg_to_rad(float(row[2]))
	var tilt := deg_to_rad(float(row[3]))
	var neck := hip + Vector2i(Vector2(0,-14).rotated(lean).round())
	var arm := hip + Vector2i(Vector2(-1,-11).rotated(lean).round())
	if row[0] < 2.11:
		var left := mini(-5, neck.x - (13 if _frame < 4 else 5))
		var right := 14 - (_frame >> 1)
		draw_set_transform(Vector2((left + right) * .5, -1), 0.0, Vector2(1, .18))
		draw_circle(Vector2.ZERO, (right - left) * .5, Color(.045,.029,.023,.23))
		draw_set_transform(Vector2.ZERO)
	# Far hand steadies the front knee, near hand bears the weight on the soil.
	var far := hip + Vector2i(Vector2(3,-10).rotated(lean).round())
	var reach: int = row[12]
	var knuckle := Vector2i(reach, -13 if row[0] < 2.11 else -14)
	var elbow := Vector2i((Vector2(far + knuckle) * .5).round()) + Vector2i(2, 0)
	_sleeve(far, elbow, knuckle)
	if row[0] < 2.41:
		_leg(hip, row[9], row[10], row[11], false)
		_leg(hip, row[6], row[7], row[8], true)
	else:
		_part(14, 41, 20, 12, Vector2(24,53))
	# The satchel rides on the coat. Hair and face lift before the shoulders.
	draw_set_transform(hip, lean)
	# Keep the backpack and the front fastening. The sleeve and original
	# hand between them are replaced by the moving arm.
	_part(11, 24, 10, 19, Vector2(24,40))
	_part(26, 24, 7, 19, Vector2(24,40))
	_part(21, 24, 5, 3, Vector2(24,40))
	_box(Vector2i(-3,-13), 5, 16, INK)
	_box(Vector2i(-3,-12), 5, 12, SEAM)
	_box(Vector2i(-3,-12), 5, 6, COAT)
	_box(Vector2i(-3,-3), 5, 4, Color("613f28"))
	_box(Vector2i(-3,-4), 5, 2, INK)
	_box(Vector2i(-2,-4), 2, 1, BOOT)
	draw_set_transform(Vector2.ZERO)
	_sleeve(arm, row[4], row[5])
	draw_set_transform(neck, tilt)
	_part(12, 6, 25, 20, Vector2(24,26))
	if _frame == 0:
		_box(Vector2i(4,-7), 1, 2, SKIN)
		_box(Vector2i(3,-6), 3, 1, INK)
	draw_set_transform(Vector2.ZERO)
