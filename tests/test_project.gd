extends "res://tests/case.gd"


func test_renderer() -> void:
	check(ProjectSettings.get_setting("rendering/renderer/rendering_method") == "gl_compatibility",
		"renderer must be gl_compatibility")


func test_input_actions() -> void:
	for action in ["move_forward", "move_back", "move_left", "move_right", "grab", "restart"]:
		check(InputMap.has_action(action) and not InputMap.action_get_events(action).is_empty(),
			"missing input action " + action)
