extends RefCounted

# Each slot has an independent, last-known-good backup. Never deserialize objects.
const MAPS := {
	"ClinicInterior": "药店诊室",
	"GroceryInterior": "杂货铺",
	"ForgeInterior": "铁匠铺",
	"WeaverInterior": "南街织坊",
	"InnInterior": "旅馆前厅",
	"InnGuestRoom": "旅馆二楼",
	"PostOfficeInterior": "镇邮务所",
	"WatchHouseInterior": "林缘值房",
	"FieldHouseLoft": "旧居二楼",
	"MemoryArchive": "记忆档案室",
	"TicketOffice": "旧车站售票室",
	"OldStation": "旧车站", "RoadToTown": "雨中林道", "GrayBookTown": "灰书镇",
	"FieldHouseInterior": "外勤记录员旧居",
	"GrayBookLibraryInterior": "灰书馆", "NamelessForestShallow": "无名森林浅层"
}
const AUTO := "user://chapter_auto.json"
const MANUAL := "user://chapter_manual.json"


static func capture(map: String, player: CharacterBody2D) -> Dictionary:
	var flags := []
	for key in StoryState.get_flags():
		if StoryState.is_complete(key):
			flags.append(str(key))
	return {
		"version": 1, "map": map, "x": player.global_position.x, "y": player.global_position.y,
		"layout": player.get_tree().current_scene.get_meta("layout_revision", 0),
		"facing": str(player.last_direction_name), "time": Time.get_datetime_string_from_system(false, true),
		"hint": StoryState.get_current_objective_hint(), "flags": flags,
		"events": StoryState.remembered_events(), "order": InventoryState.slot_order()
	}


static func _read(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var file := FileAccess.open(path, FileAccess.READ)
	if not file or file.get_length() > 65536:
		return {}
	var parser := JSON.new()
	if parser.parse(file.get_as_text()) != OK:
		return {}
	var wrapper = parser.data
	if not wrapper is Dictionary or not wrapper.get("data") is String:
		return {}
	var data: String = wrapper.data
	if data.sha256_text() != wrapper.get("check", ""):
		return {}
	if parser.parse(data) != OK:
		return {}
	var saved = parser.data
	if not saved is Dictionary or saved.get("version") != 1 or not MAPS.has(saved.get("map")):
		return {}
	for key in ["x", "y"]:
		if typeof(saved.get(key)) not in [TYPE_INT, TYPE_FLOAT] or absf(saved[key]) > 12000.:
			return {}
	for key in ["time", "hint", "facing"]:
		if not saved.get(key) is String:
			return {}
	for key in ["flags", "events", "order"]:
		if not saved.get(key) is Array:
			return {}
		for item in saved[key]:
			if not item is String:
				return {}
	for flag in saved.flags:
		if not StoryState.has_flag(StringName(flag)):
			return {}
	return saved


# An unreadable slot still belongs to the player. Don't treat it as empty.
static func has_files(path: String) -> bool:
	return FileAccess.file_exists(path) or FileAccess.file_exists(path + ".bak") or FileAccess.file_exists(path + ".tmp")


static func read_slot(path: String) -> Dictionary:
	var saved := _read(path)
	if not saved.is_empty():
		return saved
	saved = _read(path + ".bak")
	if not saved.is_empty():
		saved["backup"] = true
		return saved
	# A first save can finish writing just before the process is interrupted.
	# Only offer it if both committed copies are unreadable. Never promote on read.
	saved = _read(path + ".tmp")
	if not saved.is_empty():
		saved["pending"] = true
	return saved


static func write_slot(path: String, map: String, player: CharacterBody2D) -> bool:
	var data := JSON.stringify(capture(map, player))
	var temp := path + ".tmp"
	# Never truncate the only readable copy, even if this save fails part-way.
	if FileAccess.file_exists(temp) and read_slot(path).has("pending"):
		if DirAccess.rename_absolute(temp, path + ".bak") != OK:
			return false
	var file := FileAccess.open(temp, FileAccess.WRITE)
	if not file:
		return false
	file.store_string(JSON.stringify({"data": data, "check": data.sha256_text()}))
	file.close()
	if _read(temp).is_empty():
		return false
	if not _read(path).is_empty():
		if DirAccess.rename_absolute(path, path + ".bak") != OK:
			return false
	return DirAccess.rename_absolute(temp, path) == OK
