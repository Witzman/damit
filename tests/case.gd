extends RefCounted
## Base class for test files. Methods named test_* are run by tests/run.gd.

var tree: SceneTree
var checks := 0
var failures: Array[String] = []


func check(cond: bool, msg: String) -> void:
	checks += 1
	if not cond:
		failures.append(msg)
