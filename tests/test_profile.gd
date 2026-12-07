extends "res://tests/case.gd"

const Profile := preload("res://logic/profile.gd")
const PATH := "user://unit_profile.json"


func _write(text: String) -> void:
	var file := FileAccess.open(PATH, FileAccess.WRITE)
	file.store_string(text)
	file.close()


func _clean() -> void:
	for path: String in [PATH, PATH + ".bad", PATH + ".tmp"]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)


func test_setting_survives_a_reload() -> void:
	_clean()
	check(Profile.new(PATH).get_setting("invert_mouse_y", false) == false, "default")
	Profile.new(PATH).set_setting("invert_mouse_y", true)
	check(Profile.new(PATH).get_setting("invert_mouse_y", false) == true, "not saved")
	_clean()


func test_broken_file_gives_defaults_and_is_kept_aside() -> void:
	for text: String in ["{not json", "[1,2]", "", "{\"settings\": 5}"]:
		_clean()
		_write(text)
		var profile := Profile.new(PATH)
		check(profile.get_setting("invert_mouse_y", false) == false, "no default for " + text)
		check(FileAccess.get_file_as_string(PATH + ".bad") == text, "original lost: " + text)
		profile.set_setting("invert_mouse_y", true)
		check(Profile.new(PATH).get_setting("invert_mouse_y", false) == true, "cannot save after " + text)
	_clean()


func test_wrong_type_gives_the_default() -> void:
	_clean()
	_write("{\"version\": 1, \"settings\": {\"invert_mouse_y\": \"yes\"}}")
	check(Profile.new(PATH).get_setting("invert_mouse_y", false) == false, "accepted a string")
	_clean()


func test_saving_keeps_what_it_does_not_know() -> void:
	_clean()
	_write("{\"version\": 1, \"settings\": {\"other\": 3}, \"progress\": {\"points\": 7}}")
	Profile.new(PATH).set_setting("invert_mouse_y", true)
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	check(data.settings.other == 3 and data.progress.points == 7 and data.version == 1, "dropped: %s" % data)
	_clean()


func test_old_profile_is_taken_over_once() -> void:
	_clean()
	var old := "user://unit_old_profile.json"
	Profile.take_over(old, PATH)
	check(not FileAccess.file_exists(PATH), "made a profile out of nothing")
	var file := FileAccess.open(old, FileAccess.WRITE)
	file.store_string("{\"version\": 1, \"settings\": {\"invert_mouse_y\": true}}")
	file.close()
	Profile.take_over(old, PATH)
	check(Profile.new(PATH).get_setting("invert_mouse_y", false) == true, "settings lost")
	check(FileAccess.file_exists(old), "old profile removed")
	Profile.new(PATH).set_setting("invert_mouse_y", false)
	Profile.take_over(old, PATH)
	check(Profile.new(PATH).get_setting("invert_mouse_y", true) == false, "overwrote the newer profile")
	DirAccess.remove_absolute(old)
	_clean()
