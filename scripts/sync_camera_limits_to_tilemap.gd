extends Node

# Camera limits are derived from the painted map bounds at runtime.
# Do not hand-edit Camera2D limit_* values in the scene; expand or shrink
# Ground/GrassTileMap and this script will sync the camera on load.
@export var tile_map_path: NodePath = ^"Ground/GrassTileMap"
@export var camera_path: NodePath = ^"YSortObjects/Player/Camera2D"
@export var padding: int = 0

func _ready() -> void:
	sync_camera_limits()


func sync_camera_limits() -> void:
	var tile_map := get_node_or_null(tile_map_path) as TileMapLayer
	var camera := get_node_or_null(camera_path) as Camera2D
	if tile_map == null or camera == null or tile_map.tile_set == null:
		return

	var used_rect := tile_map.get_used_rect()
	if used_rect.size == Vector2i.ZERO:
		return

	var tile_size := Vector2(tile_map.tile_set.tile_size)
	var local_top_left := Vector2(used_rect.position) * tile_size
	var local_bottom_right := Vector2(used_rect.position + used_rect.size) * tile_size
	var global_top_left := tile_map.to_global(local_top_left)
	var global_bottom_right := tile_map.to_global(local_bottom_right)

	camera.limit_left = floori(min(global_top_left.x, global_bottom_right.x)) - padding
	camera.limit_top = floori(min(global_top_left.y, global_bottom_right.y)) - padding
	camera.limit_right = ceili(max(global_top_left.x, global_bottom_right.x)) + padding
	camera.limit_bottom = ceili(max(global_top_left.y, global_bottom_right.y)) + padding
