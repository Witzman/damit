extends "res://tests/case.gd"


func test_renderer() -> void:
	check(ProjectSettings.get_setting("rendering/renderer/rendering_method") == "gl_compatibility",
		"renderer must be gl_compatibility")


func test_input_actions() -> void:
	for action in ["move_forward", "move_back", "move_left", "move_right", "grab", "restart", "note"]:
		check(InputMap.has_action(action) and not InputMap.action_get_events(action).is_empty(),
			"missing input action " + action)


func test_title_and_user_dir() -> void:
	check(ProjectSettings.get_setting("application/config/name") == "Stick by Stick: A Beaver Dam Cleanup Sim", "title")
	# pinned, so a renamed game does not lose the profile again
	check(OS.get_user_data_dir().get_file() == "Stick by Stick", "user dir: " + OS.get_user_data_dir())


func test_overview_names_every_script() -> void:
	var page := FileAccess.get_file_as_string("res://docs/overview.md")
	for dir: String in ["res://game", "res://logic"]:
		for file in DirAccess.get_files_at(dir):
			if file.ends_with(".gd") or file.ends_with(".gdshader"):
				check(page.contains("`%s/%s`" % [dir.trim_prefix("res://"), file]), "overview misses " + file)
