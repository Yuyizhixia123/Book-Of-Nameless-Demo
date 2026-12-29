@tool
extends Node2D

@export var plan_size := Vector2.ZERO

## 仅调节编辑器内的碰撞辅助色。0 看原画，1 看完整的碰撞区域。
@export_range(0.0, 1.0, 0.01) var preview_collision_alpha := 0.14:
	set(value):
		preview_collision_alpha = value
		if Engine.is_editor_hint() and is_node_ready():
			_preview_collisions()

@onready var _player: CharacterBody2D = $YSortObjects/Player
@onready var _overview: Camera2D = $Overview
@onready var _lights := get_node_or_null("Lanterns")
var _time := 0.0


func _ready() -> void:
	if Engine.is_editor_hint():
		set_process(false)
		set_process_unhandled_key_input(false)
		_preview_collisions()
		return
	_player.face_direction(&"up")
	set_process(_lights != null)
	get_viewport().size_changed.connect(_fit_plan)
	_fit_plan()


func _preview_collisions() -> void:
	# 只影响编辑器画布，不写入子场景的颜色或物理属性。
	for kind in ["CollisionShape2D", "CollisionPolygon2D"]:
		for shape: CanvasItem in find_children("*", kind, true, false):
			var tint := shape.self_modulate
			tint.a *= preview_collision_alpha
			RenderingServer.canvas_item_set_self_modulate(shape.get_canvas_item(), tint)


func _fit_plan() -> void:
	var size := get_viewport_rect().size
	var extent := plan_size if plan_size != Vector2.ZERO else _overview.position * 2.0 + Vector2(88, 88)
	_overview.zoom = Vector2.ONE * minf(size.x / extent.x, size.y / extent.y)


func _unhandled_key_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.keycode == KEY_M and event.is_pressed() and not event.is_echo()):
		return
	if not _player.movement_enabled or get_tree().paused:
		return
	_overview.enabled = not _overview.enabled
	var camera: Camera2D = _overview if _overview.enabled else _player.get_node("Camera2D")
	camera.make_current()
	camera.force_update_scroll()
	get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	_time += delta
	for i in _lights.get_child_count():
		var flame := _lights.get_child(i) as Sprite2D
		var t := _time + i * 1.7
		flame.self_modulate.a = 0.19 + 0.027 * sin(t * 3.4) + 0.016 * sin(t * 7.3)
