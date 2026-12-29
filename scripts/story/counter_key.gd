extends Node

const Pose := preload("res://scripts/story/norwen_pose.gd")

# Frames on Norwen's 48 x 60 sheet. First tuck the extra paper, if any.
# Shift the weight from the binding to the drawer, lift the key by its bow
# and let it slide the last few centimetres onto the clear side of the desk.
const LEAN := [
	Vector2i(0,0), Vector2i(2,2), Vector2i(3,4), Vector2i(4,6),
	Vector2i(4,6), Vector2i(3,6), Vector2i(2,6), Vector2i(1,6),
	Vector2i(0,5), Vector2i(-1,5), Vector2i(-2,6), Vector2i(-2,6),
	Vector2i(-1,6), Vector2i(0,6), Vector2i(1,6), Vector2i(1,6),
	Vector2i(1,5), Vector2i(2,4), Vector2i(3,4), Vector2i(4,5),
	Vector2i(4,6), Vector2i(4,6), Vector2i(4,5), Vector2i(3,3),
	Vector2i(3,2), Vector2i(3,2), Vector2i(4,3), Vector2i(4,4),
	Vector2i(5,6), Vector2i(5,7), Vector2i(5,7), Vector2i(4,5),
	Vector2i(3,3), Vector2i(2,1), Vector2i(0,0)
]
const LEFT := [
	Vector2i(-7,-15), Vector2i(-6,-14), Vector2i(-5,-12), Vector2i(-4,-11),
	Vector2i(-4,-10), Vector2i(-5,-9), Vector2i(-6,-8), Vector2i(-7,-7),
	Vector2i(-7,-6), Vector2i(-8,-4), Vector2i(-9,-3), Vector2i(-7,-4),
	Vector2i(-5,-6), Vector2i(-2,-6), Vector2i(2,-4), Vector2i(4,-3),
	Vector2i(3,-4), Vector2i(0,-6), Vector2i(-4,-7), Vector2i(-6,-8),
	Vector2i(-6,-8), Vector2i(-6,-8), Vector2i(-6,-8), Vector2i(-7,-9),
	Vector2i(-7,-10), Vector2i(-7,-10), Vector2i(-7,-9), Vector2i(-7,-7),
	Vector2i(-6,-6), Vector2i(-6,-6), Vector2i(-6,-6), Vector2i(-6,-7),
	Vector2i(-7,-9), Vector2i(-7,-12), Vector2i(-7,-15)
]
const RIGHT := [
	Vector2i(7,-15), Vector2i(10,-11), Vector2i(12,-7), Vector2i(15,-4),
	Vector2i(16,-3), Vector2i(13,-3), Vector2i(9,-3), Vector2i(6,-3),
	Vector2i(4,-3), Vector2i(5,-3), Vector2i(7,-3), Vector2i(8,-4),
	Vector2i(9,-5), Vector2i(10,-7), Vector2i(10,-9), Vector2i(10,-10),
	Vector2i(11,-11), Vector2i(11,-12), Vector2i(12,-10), Vector2i(13,-7),
	Vector2i(13,-5), Vector2i(13,-5), Vector2i(13,-8), Vector2i(13,-11),
	Vector2i(13,-13), Vector2i(13,-13), Vector2i(14,-11), Vector2i(14,-9),
	Vector2i(14,-6), Vector2i(14,-3), Vector2i(14,0), Vector2i(13,-3),
	Vector2i(11,-7), Vector2i(9,-11), Vector2i(7,-15)
]

@onready var _desk: Node2D = get_parent()
@onready var _sheet: Node2D = $"../Reserved"
@onready var _cover: Sprite2D = $"../Ledger/Cover"
@onready var _key: Node2D = $"../HouseKey"
@onready var _slot := _key.position
@onready var _paper := _sheet.position

var _pose: Pose
var _clerk: CharacterBody2D
var _visitor: CharacterBody2D
var _sprite: AnimatedSprite2D
var _cue: int
var _line := 0
var _age := 0.
var _frame := -1
var _insert := false


func begin(clerk: CharacterBody2D, visitor: CharacterBody2D, cue: int) -> void:
	_clerk = clerk
	_visitor = visitor
	_cue = cue
	_sprite = clerk.get_node("AnimatedSprite2D")
	_insert = _sheet.visible
	process_mode = PROCESS_MODE_WHEN_PAUSED
	set_process(false)


func next_line() -> void:
	_line += 1
	if _line != _cue:
		return
	_clerk.face_direction(&"down")
	_sprite.hide()
	_pose = Pose.new()
	_clerk.add_child(_pose)
	_pose.begin(_sprite, _desk)
	set_process(true)
	_show_frame(0 if _insert else 3)


func _process(delta: float) -> void:
	_age += delta * (1.65 if _line > _cue else 1.)
	var i := floori(_age * 16.)
	if not _insert:
		i += 3
	if i >= LEAN.size():
		if _frame != LEAN.size() - 1:
			_show_frame(LEAN.size() - 1)
		_stand()
	elif i != _frame:
		_show_frame(i)


func _between(points: Array, t: float) -> Vector2i:
	return Vector2i(Vector2(points[0]).lerp(points[8],t).round())


func _show_frame(i: int) -> void:
	_frame = i
	if not _insert and i < 8:
		# With no loose sheet, go straight to the binding. Do not reach
		# sideways for an empty space or skip from standing to a full lean.
		var t := smoothstep(3.,8.,i)
		_pose.pose(_between(LEAN,t),_between(LEFT,t),_between(RIGHT,t),false)
	else:
		_pose.pose(LEAN[i], LEFT[i], RIGHT[i], i >= 18 and i <= 22)
	if _insert:
		_sheet.position = _paper.lerp($"../Ledger".position,smoothstep(4.,8.,i))
		_sheet.visible = i < 11
	# The left edge of the cover stays on the spine as it swings down.
	if i >= 11:
		var t := smoothstep(10.,15.,i)
		_cover.show()
		_cover.scale.x = t
		_cover.position = Vector2(-16.*(1.-t),roundf(-4.*sin(t*PI)))
		$"../Ledger/Open".visible = i < 15
	if i >= 23:
		_key.show()
		$"../HouseKey/Shade".visible = i >= 28
		# Derive release from the authored contact even if a slow frame
		# crosses the whole gripping interval.
		var grip := _pose.to_global(RIGHT[mini(i,30)])
		var offset: Vector2 = $"../HouseKey/Bow".global_position - _key.global_position
		var start := _desk.to_local(grip - offset)
		var glide := ease(clampf((i-30.)/4.,0.,1.),.38)
		_key.position = start.lerp(_slot,glide)


func _stand() -> void:
	set_process(false)
	if is_instance_valid(_pose):
		_pose.finish()
		_pose = null
		_sprite.show()
		_clerk.face_visitor(_visitor)
	_key.position = _slot


func finish() -> void:
	_stand()
	_key.hide()
	_sheet.position = _paper
	_cover.position = Vector2.ZERO
	_cover.scale = Vector2.ONE
	_desk.refresh()
	queue_free()
