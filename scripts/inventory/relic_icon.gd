extends Control

const KeyIcon := preload("res://assets/inventory/house_key.png")
const BellIcon := preload("res://assets/inventory/cracked_bell.png")
const OilLamp := preload("res://scenes/interiors/OldOilLamp.tscn")
const GOLD := Color("cf9d50")
const LIGHT := Color("ffdf8f")
const SHADE := Color("825333")
var _lamp: Node2D
var item_id := "":
	set(value):
		if item_id == value:
			return
		item_id = value
		if is_node_ready():
			_update_lamp()
		queue_redraw()

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	resized.connect(_place_lamp)
	_update_lamp()


func _update_lamp() -> void:
	if item_id not in ["lamp", "leaking_lamp"]:
		if _lamp:
			_lamp.hide()
			_lamp.queue_free()
			_lamp = null
		return
	if not _lamp:
		_lamp = OilLamp.instantiate()
		_lamp.scale = Vector2(.8, .8)
		# A copper edge keeps the dark handle legible against the bag lining.
		_lamp.show_behind_parent = true
		_lamp.get_node("Bail").color = GOLD
		_lamp.get_node("Glass").color = Color("673820")
		_lamp.get_node("Glass/Copper").color = Color("ba7537")
		_lamp.get_node("Glass/Base").color = GOLD
		_lamp.get_node("Glass/HammerMark").color = LIGHT
		_lamp.get_node("Glass/Cold/Pane").color = Color("63929a")
		_lamp.get_node("Glass/Cold/Reflection").color = Color("96c2c4")
		var tag := _lamp.get_node("Ticket") as Polygon2D
		tag.scale *= .75
		tag.position += Vector2(2.5,2.5)
		tag.color = SHADE
		add_child(_lamp)
	_lamp.lit = item_id == "lamp"
	_place_lamp()


func _center() -> Vector2:
	# The drop adds eight pixels below the base, including in the drag icon.
	return (size * .5).round() + (Vector2.UP * 4.0 if item_id == "leaking_lamp" else Vector2.ZERO)


func _place_lamp() -> void:
	if _lamp:
		_lamp.position = _center() + Vector2(-2, -7.2)


func _draw() -> void:
	draw_set_transform(_center(),0.,Vector2.ONE*2.)
	match item_id:
		"key":
			draw_texture(KeyIcon, Vector2(-16, -16))
		"bell":
			draw_texture(BellIcon, Vector2(-16, -16))
		"lamp", "leaking_lamp":
			draw_rect(Rect2(-5,-14,6,1), LIGHT)
			draw_rect(Rect2(-7,-12,1,5), LIGHT)
			draw_rect(Rect2(-7,-2,1,5), GOLD)
			draw_rect(Rect2(-5,8,7,1), GOLD)
			if item_id == "leaking_lamp":
				draw_rect(Rect2(4,13,1,2), GOLD)
				draw_rect(Rect2(3,15,3,2), GOLD)
				draw_rect(Rect2(4,17,1,1), GOLD)
				draw_rect(Rect2(3,15,1,1), LIGHT)
