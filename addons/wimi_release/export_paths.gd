extends SceneTree
## Fails when an export preset ships a file that loads from a folder the same
## preset leaves out (see WimiExportPaths): run it before exporting, or in CI.
##
##   godot --headless --path . --script res://addons/wimi_release/export_paths.gd
##
## Prints one line per preset ("EXPORT ok <preset>" or "EXPORT FAIL <preset>"
## and the offending loads). Exits 3 when any preset ships such a load, 0
## otherwise (also when the project has no export_presets.cfg yet).


func _initialize() -> void:
	var problems := WimiExportPaths.problems()
	if problems.is_empty():
		print("EXPORT no export presets with excluded folders: nothing to check")
		quit(0)
		return
	var failed := false
	for preset: String in problems:
		var bad: PackedStringArray = problems[preset]
		if bad.is_empty():
			print("EXPORT ok %s" % preset)
			continue
		failed = true
		print("EXPORT FAIL %s loads from folders it leaves out:" % preset)
		for line in bad:
			print("EXPORT   " + line)
	quit(3 if failed else 0)
