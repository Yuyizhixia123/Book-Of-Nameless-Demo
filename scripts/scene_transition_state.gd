extends Node

signal debug_jumped

var _changing := false

const PLAYER_PATHS: Array[NodePath] = [
	NodePath("YSortObjects/Player"),
	NodePath("OldStation/YSortObjects/Player"),
]

const SPAWN_POINT_ROOTS: Array[NodePath] = [
	NodePath("SpawnPoints"),
	NodePath("OldStation/SpawnPoints"),
]

const SCENE_CACHE: Dictionary[String, PackedScene] = {
	"res://scenes/ClinicInterior.tscn": preload("res://scenes/ClinicInterior.tscn"),
	"res://scenes/GroceryInterior.tscn": preload("res://scenes/GroceryInterior.tscn"),
	"res://scenes/ForgeInterior.tscn": preload("res://scenes/ForgeInterior.tscn"),
	"res://scenes/WeaverInterior.tscn": preload("res://scenes/WeaverInterior.tscn"),
	"res://scenes/InnInterior.tscn": preload("res://scenes/InnInterior.tscn"),
	"res://scenes/InnGuestRoom.tscn": preload("res://scenes/InnGuestRoom.tscn"),
	"res://scenes/PostOfficeInterior.tscn": preload("res://scenes/PostOfficeInterior.tscn"),
	"res://scenes/WatchHouseInterior.tscn": preload("res://scenes/WatchHouseInterior.tscn"),
	"res://scenes/FieldHouseLoft.tscn": preload("res://scenes/FieldHouseLoft.tscn"),
	"res://scenes/MemoryArchive.tscn": preload("res://scenes/MemoryArchive.tscn"),
	"res://scenes/TicketOffice.tscn": preload("res://scenes/TicketOffice.tscn"),
	"res://scenes/OldStation.tscn": preload("res://scenes/OldStation.tscn"),
	"res://scenes/RoadToTown.tscn": preload("res://scenes/RoadToTown.tscn"),
	"res://scenes/GrayBookTown.tscn": preload("res://scenes/GrayBookTown.tscn"),
	"res://scenes/FieldHouseInterior.tscn": preload("res://scenes/FieldHouseInterior.tscn"),
	"res://scenes/GrayBookLibraryInterior.tscn": preload("res://scenes/GrayBookLibraryInterior.tscn"),
	"res://scenes/NamelessForestShallow.tscn": preload("res://scenes/NamelessForestShallow.tscn"),
}

var pending_spawn_point: StringName = &""
var transition_locked_until_msec: int = 0


func transition_to(scene_path: String, spawn_point: StringName) -> void:
	if is_transition_locked():
		return

	_changing = true
	pending_spawn_point = spawn_point
	var error := _change_scene(scene_path)
	if error != OK:
		_changing = false
		push_error("Scene transition failed: %s (%d)" % [scene_path, error])
		pending_spawn_point = &""
		return

	await get_tree().scene_changed
	_apply_pending_spawn()
	_changing = false
	transition_locked_until_msec = Time.get_ticks_msec() + 200


func debug_jump_to(scene_path: String, spawn_point: StringName = &"") -> void:
	debug_jumped.emit()
	pending_spawn_point = spawn_point
	transition_locked_until_msec = Time.get_ticks_msec() + 200

	var error := _change_scene(scene_path)
	if error != OK:
		_changing = false
		push_error("Debug scene jump failed: %s (%d)" % [scene_path, error])
		pending_spawn_point = &""
		return

	await get_tree().scene_changed
	_apply_pending_spawn()
	_changing = false
	transition_locked_until_msec = Time.get_ticks_msec() + 200


func is_transition_locked() -> bool:
	return _changing or Time.get_ticks_msec() < transition_locked_until_msec


func _change_scene(scene_path: String) -> Error:
	var cached_scene := SCENE_CACHE.get(scene_path) as PackedScene
	if cached_scene != null:
		return get_tree().change_scene_to_packed(cached_scene)

	return get_tree().change_scene_to_file(scene_path)


func _apply_pending_spawn() -> void:
	if pending_spawn_point == &"":
		return

	var current_scene := get_tree().current_scene
	if current_scene == null:
		return

	var player := _find_player(current_scene)
	var spawn_point := _find_spawn_point(current_scene, pending_spawn_point)
	if player == null or spawn_point == null:
		push_warning("Missing player or spawn point: %s" % String(pending_spawn_point))
		pending_spawn_point = &""
		return

	player.global_position = spawn_point.global_position
	var camera := player.get_node_or_null("Camera2D") as Camera2D
	if camera:
		camera.reset_smoothing()
		camera.force_update_scroll()
	pending_spawn_point = &""


func _find_player(scene_root: Node) -> Node2D:
	for path in PLAYER_PATHS:
		var player := scene_root.get_node_or_null(path)
		if player is Node2D:
			return player
	return null


func _find_spawn_point(scene_root: Node, spawn_point_name: StringName) -> Marker2D:
	for root_path in SPAWN_POINT_ROOTS:
		var root := scene_root.get_node_or_null(root_path)
		if root == null:
			continue

		var spawn_point := root.get_node_or_null(NodePath(String(spawn_point_name)))
		if spawn_point is Marker2D:
			return spawn_point
	return null
