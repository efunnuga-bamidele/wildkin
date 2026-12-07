## Headless test runner. Discovers res://tests/test_*.gd, runs every test_*
## method and exits 0 only when at least one test ran and none failed.
## A script error raised during a test also counts as a failure.
extends SceneTree

const TEST_DIR := "res://tests/"


class ErrorWatcher extends Logger:
	var count := 0

	func _log_error(_function: String, _file: String, _line: int, _code: String, _rationale: String,
			_editor_notify: bool, _error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
		count += 1


func _initialize() -> void:
	# Wait until root is inside the tree so tests can add nodes that need a
	# physics space (movement tests).
	await process_frame
	var watcher := ErrorWatcher.new()
	OS.add_logger(watcher)
	var passed := 0
	var failed := 0
	var files := Array(DirAccess.get_files_at(TEST_DIR)).filter(
		func(f): return f.begins_with("test_") and f.ends_with(".gd"))
	files.sort()
	for file in files:
		var script: GDScript = load(TEST_DIR + file)
		if script == null or not script.can_instantiate():
			print("FAIL %s (could not load)" % file)
			failed += 1
			continue
		for method in script.get_script_method_list():
			var name: String = method["name"]
			if not name.begins_with("test_"):
				continue
			var tc: Object = script.new()
			var errors_before := watcher.count
			tc.call(name)
			var problems: Array = tc.failures.duplicate()
			if watcher.count > errors_before:
				problems.append("script error raised")
			if problems.is_empty():
				passed += 1
				print("PASS %s.%s" % [file.get_basename(), name])
			else:
				failed += 1
				print("FAIL %s.%s: %s" % [file.get_basename(), name, "; ".join(problems)])
	OS.remove_logger(watcher)
	print("TESTS: %d passed, %d failed" % [passed, failed])
	quit(0 if failed == 0 and passed > 0 else 1)
