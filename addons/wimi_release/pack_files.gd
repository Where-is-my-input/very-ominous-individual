extends SceneTree
## Lists what a Godot pack holds, one path per line starting "PACK ".
##
##   godot --headless --path . --script res://addons/wimi_release/pack_files.gd -- <pack> [--show <path>] [--forbid <pattern>...]
##
## --show prints that file's contents (as text) instead of the list.
## --forbid fails (exit 3) when any path matches a wildcard pattern, listing
## the offenders: a release check, e.g. --forbid "*godotsteam*" "*/tests/*".
## Exits 1 when the pack cannot be read and 2 when --show names a missing file.

const TAG := "PACK "


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		printerr("usage: godot --headless --path . --script res://addons/wimi_release/pack_files.gd -- <pack> [--show <path>] [--forbid <pattern>...]")
		quit(1)
		return
	var pack_path := args[0]
	var listed := WimiPackReader.read(pack_path)
	if listed.has("error"):
		printerr("pack_files: %s" % listed["error"])
		quit(1)
		return
	var show_at := args.find("--show")
	if show_at >= 0 and show_at + 1 < args.size():
		var wanted := args[show_at + 1]
		for entry: Dictionary in listed["files"]:
			if entry["path"] == wanted:
				for line in WimiPackReader.bytes_of(pack_path, entry).get_string_from_utf8().split("\n"):
					print(TAG + line)
				quit(0)
				return
		printerr("pack_files: %s holds no %s" % [pack_path, wanted])
		quit(2)
		return
	var forbid_at := args.find("--forbid")
	if forbid_at >= 0:
		var patterns := PackedStringArray(args.slice(forbid_at + 1))
		var offenders := WimiPackReader.find(pack_path, patterns)
		for item in offenders:
			print(TAG + "FORBIDDEN " + item)
		print(TAG + "%d forbidden file(s)" % offenders.size())
		quit(3 if not offenders.is_empty() else 0)
		return
	for entry: Dictionary in listed["files"]:
		print(TAG + String(entry["path"]))
	quit(0)
