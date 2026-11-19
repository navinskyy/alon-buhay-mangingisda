extends Node
## Minimal headless unit-test runner (no external dependencies).
##
## Run from the project root:
##   godot --headless --path . res://tests/run_tests.tscn
##
## It runs as a scene (not with --script) so game scripts that use autoloads
## such as GameManager compile normally.
##
## Convention: each file in tests/unit/ named test_*.gd extends RefCounted.
## Every method named test_* returns "" when it passes, or a failure message.
## Exit code is 0 when all tests pass, 1 otherwise (CI friendly).

const TEST_DIR: String = "res://tests/unit"


func _ready() -> void:
	var total: int = 0
	var failures: int = 0

	var dir: DirAccess = DirAccess.open(TEST_DIR)
	if dir == null:
		printerr("Test directory not found: %s" % TEST_DIR)
		get_tree().quit(1)
		return

	for file_name: String in dir.get_files():
		if not (file_name.begins_with("test_") and file_name.ends_with(".gd")):
			continue
		var script: GDScript = load(TEST_DIR.path_join(file_name))
		var suite: Object = script.new()
		for method: Dictionary in suite.get_method_list():
			var method_name: String = method["name"]
			if not method_name.begins_with("test_"):
				continue
			total += 1
			var message: String = str(suite.call(method_name))
			if message.is_empty():
				print("PASS  %s :: %s" % [file_name, method_name])
			else:
				failures += 1
				printerr("FAIL  %s :: %s -> %s" % [file_name, method_name, message])

	print("\n%d/%d tests passed" % [total - failures, total])
	get_tree().quit(1 if failures > 0 else 0)
