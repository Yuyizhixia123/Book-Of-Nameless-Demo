extends RefCounted
# Local preferences only. No chapter data and no writes until the player applies a change.
const FILE := "user://sound_levels.json"
const DEFAULTS := {"Master": 100, "Footsteps": 100, "Ambient": 100, "Foley": 100}
var levels := DEFAULTS.duplicate()


func restore() -> void:
	levels = DEFAULTS.duplicate()
	if FileAccess.file_exists(FILE):
		var file := FileAccess.open(FILE, FileAccess.READ)
		if file and file.get_length() <= 1024:
			var data := JSON.new()
			if data.parse(file.get_as_text()) == OK and data.data is Dictionary:
				for bus in DEFAULTS:
					var value: Variant = data.data.get(bus)
					if typeof(value) in [TYPE_FLOAT, TYPE_INT] and is_finite(value) and value >= 0 and value <= 100:
						levels[bus] = roundi(value)
	apply(levels)


# Preserve all source volumes at 100. The lower half has finer steps near silence.
static func apply(values: Dictionary) -> void:
	for bus in DEFAULTS:
		var channel := AudioServer.get_bus_index(bus)
		if channel < 0:
			continue
		var amount := clampi(values[bus], 0, 100)
		AudioServer.set_bus_volume_linear(channel, pow(maxi(1, amount) / 100.0, 2))
		AudioServer.set_bus_mute(channel, amount == 0)


func commit(values: Dictionary) -> bool:
	if values != levels:
		var temp := FILE + ".tmp"
		var text := JSON.stringify(values)
		var file := FileAccess.open(temp, FileAccess.WRITE)
		if not file:
			return false
		file.store_string(text)
		file.close()
		if FileAccess.get_file_as_string(temp) != text or DirAccess.rename_absolute(temp, FILE) != OK:
			return false
		levels = values.duplicate()
	apply(levels)
	return true
