extends SceneTree
## Headless test runner: godot --headless --path . --script tests/run.gd
## Fails on a failed check, a script error, a test without checks, or no tests.


class ErrorCounter extends Logger:
	var count := 0

	func _log_error(_function: String, _file: String, _line: int, _code: String,
			_rationale: String, _editor_notify: bool, error_type: int,
			_backtraces: Array[ScriptBacktrace]) -> void:
		if error_type != ERROR_TYPE_WARNING:
			count += 1


const TEST_PROFILE := "user://test_profile.json"


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var errors := ErrorCounter.new()
	OS.add_logger(errors)
	# tests never touch the real profile, and each one starts without one
	var profile: GDScript = load("res://logic/profile.gd") if ResourceLoader.exists("res://logic/profile.gd") else null
	if profile != null:
		profile.default_path = TEST_PROFILE
		profile.old_path = ""
	var total := 0
	var failed := 0
	var files := Array(DirAccess.get_files_at("res://tests"))
	files.sort()
	for file: String in files:
		if not (file.begins_with("test_") and file.ends_with(".gd")):
			continue
		var script: GDScript = load("res://tests/" + file)
		if script == null or not script.can_instantiate():
			print("FAIL ", file, ": does not load")
			total += 1
			failed += 1
			continue
		for method in script.get_script_method_list():
			var name: String = method.name
			if not name.begins_with("test_"):
				continue
			if FileAccess.file_exists(TEST_PROFILE):
				DirAccess.remove_absolute(TEST_PROFILE)
			var case: RefCounted = script.new()
			case.tree = self
			var errors_before := errors.count
			await case.call(name)
			total += 1
			var problems: Array = case.failures.duplicate()
			if case.checks == 0:
				problems.append("no check ran")
			if errors.count > errors_before:
				problems.append("engine or script error (see above)")
			if problems.is_empty():
				print("ok   ", file, "::", name)
			else:
				failed += 1
				print("FAIL ", file, "::", name, ": ", "; ".join(problems.slice(0, 5)))
	print("%d tests, %d failed" % [total, failed])
	OS.remove_logger(errors)
	quit(1 if failed > 0 or total == 0 else 0)
