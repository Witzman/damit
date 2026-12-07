extends RefCounted
## The player's profile on disk. Holds every setting, later also the save game.
## {"version": 1, "settings": {name: value}}

const VERSION := 1

## Tests point this somewhere else.
static var default_path := "user://profile.json"
## Where the game kept it while it was called "Unclog Simulator".
static var old_path := OS.get_data_dir().path_join("godot/app_userdata/Unclog Simulator/profile.json")

var path: String
var _data := {"version": VERSION, "settings": {}}


func _init(file_path := default_path) -> void:
	path = file_path
	if not FileAccess.file_exists(path):
		return
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) == OK \
			and json.data is Dictionary and json.data.get("settings") is Dictionary:
		_data = json.data
		_data.version = int(_data.get("version", VERSION))
	else:
		# never overwrite something we cannot read
		DirAccess.copy_absolute(path, path + ".bad")


## Copies an earlier profile to target, unless there is one already.
static func take_over(from: String, target: String) -> void:
	if FileAccess.file_exists(from) and not FileAccess.file_exists(target):
		DirAccess.copy_absolute(from, target)


## The stored value, or fallback when missing or of another type.
func get_setting(name: String, fallback: Variant) -> Variant:
	var value: Variant = _data.settings.get(name, fallback)
	return value if typeof(value) == typeof(fallback) else fallback


func set_setting(name: String, value: Variant) -> void:
	_data.settings[name] = value
	# write beside it first, so a crash cannot leave half a profile
	var file := FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if file == null:
		push_warning("Profile not saved: %s" % error_string(FileAccess.get_open_error()))
		return
	file.store_string(JSON.stringify(_data, "\t"))
	file.close()
	DirAccess.rename_absolute(path + ".tmp", path)
