extends Node2D

# Original 48 x 60 sprite grid for short interactions.
const SEAM := Color("50382b")
const COAT := Color("8a664a")
const SUN := Color("b39773")
const INK := Color("1e1618")
const SKIN := Color("ffca88")


func _box(at: Vector2i, w: int, h: int, color: Color) -> void:
	draw_rect(Rect2(at, Vector2i(w, h)), color)


# Integer steps keep the sleeve seams on the same grid as the idle sprite.
func _stroke(a: Vector2i, b: Vector2i, width: int, color: Color) -> void:
	var steps := maxi(1, maxi(absi(a.x-b.x), absi(a.y-b.y)))
	for i in steps + 1:
		var p := Vector2(a).lerp(b, float(i) / steps).round()
		_box(Vector2i(p) - Vector2i.ONE * (width >> 1), width, width, color)


func _sleeve(shoulder: Vector2i, elbow: Vector2i, fist: Vector2i) -> void:
	var cuff := fist + Vector2i((Vector2(elbow - fist).normalized() * 2.0).round())
	_stroke(shoulder, elbow, 6, INK)
	_stroke(elbow, cuff, 5, INK)
	_stroke(shoulder, elbow, 4, COAT)
	_stroke(elbow, cuff, 3, SEAM)
	_stroke(shoulder + Vector2i(-1,-1), elbow + Vector2i.LEFT, 1, SUN)
	_stroke(elbow + Vector2i.UP, cuff + Vector2i.UP, 1, COAT)
	_box(fist - Vector2i(2,2), 5, 4, INK)
	_box(fist - Vector2i(1,1), 3, 2, SKIN)
	_box(fist, 2, 1, Color("e99962"))
