class_name WimiExportPaths
extends RefCounted
## Finds what an export ships that loads from a folder the same export leaves
## out. A script that preloads `res://tools/...`, or a scene whose
## ext_resource points into `res://tests/...`, works in the editor and fails
## in the exported game when the preset's exclude_filter drops that folder.
##
##   var problems := WimiExportPaths.problems()          # this project
##   for preset in problems: print(preset, problems[preset])
##
## Only loads that happen as the file itself loads are counted: a script's
## preload, a scene's or resource's ext_resource, a shader's #include. A path
## a script only names, to load() later, may be guarded (a server skipping
## sounds), so it isn't.
##
## It also finds the test code an export ships (test_code_shipped): the
## game's own tests and the library's (addons/wimi_test, each module's tests/
## and demo/), which every wimi.sh install brings along.

## The files whose text can load another: what the check reads.
const SOURCE_EXTENSIONS := ["gd", "tscn", "tres", "gdshader", "gdshaderinc"]
## Where installed wimi-components modules live: addons/wimi_<name>.
const MODULE_PREFIX := "wimi_"
## The library's test framework: all of it is test code.
const TEST_FRAMEWORK := "addons/wimi_test"


## Each export preset's name -> the folders its exclude_filter leaves out
## whole ("tools/*" -> "tools", "addons/gut/*" -> "addons/gut"). Patterns for
## single files or kinds of file (*.md) aren't folders anything loads from.
## No presets file reads {}.
static func excluded_folders(presets_path: String = "res://export_presets.cfg") -> Dictionary:
	var out := {}
	var patterns_by_preset := exclude_patterns(presets_path)
	for name: String in patterns_by_preset:
		var folders := PackedStringArray()
		var patterns: PackedStringArray = patterns_by_preset[name]
		for pattern in patterns:
			var trimmed := pattern.trim_prefix("res://")
			var folder := trimmed.trim_suffix("/*")
			if trimmed.ends_with("/*") and not folder.contains("*") and not folder.begins_with("."):
				folders.append(folder)
		out[name] = folders
	return out


## Each export preset's name -> its exclude_filter's patterns, as written
## (trimmed, empty ones dropped). No presets file reads {}.
static func exclude_patterns(presets_path: String = "res://export_presets.cfg") -> Dictionary:
	var out := {}
	var config := ConfigFile.new()
	if config.load(presets_path) != OK:
		return out
	for section in config.get_sections():
		if not section.begins_with("preset.") or section.ends_with(".options"):
			continue
		var patterns := PackedStringArray()
		for pattern in String(config.get_value(section, "exclude_filter", "")).split(",", false):
			if not pattern.strip_edges().is_empty():
				patterns.append(pattern.strip_edges())
		out[String(config.get_value(section, "name", section))] = patterns
	return out


## Each preset's name -> the loads it ships from what it leaves out, as
## "res://<file>: <what loads>" (empty when it ships none). `root` is the
## project folder (res:// itself, or a copy of a project elsewhere);
## `presets_path` defaults to its export_presets.cfg.
static func problems(root: String = "res://", presets_path: String = "") -> Dictionary:
	if presets_path.is_empty():
		presets_path = root.path_join("export_presets.cfg")
	var out := {}
	var presets := excluded_folders(presets_path)
	if presets.is_empty():
		return out
	var files := PackedStringArray()
	_collect(root, "", files)
	for preset: String in presets:
		var excluded: PackedStringArray = presets[preset]
		var bad := PackedStringArray()
		for relative in files:
			if _in_any(relative, excluded):
				continue
			var text := FileAccess.get_file_as_string(root.path_join(relative))
			for folder in excluded:
				for needle in hard_loads(relative, folder):
					# Godot matches exclude filters in any case.
					if text.findn(needle) >= 0:
						bad.append("res://%s: %s" % [relative, needle])
		out[preset] = bad
	return out


## The files problems() reads, as res:// paths: every script, scene,
## resource and shader of the project at `root`, but in dot folders and
## folders holding a .gdignore.
static func sources(root: String = "res://") -> PackedStringArray:
	var files := PackedStringArray()
	_collect(root, "", files)
	var out := PackedStringArray()
	for relative in files:
		out.append("res://" + relative)
	return out


## What, in a file of `path`'s kind, loads from `folder` as the file itself
## loads: the text to look for.
static func hard_loads(path: String, folder: String) -> PackedStringArray:
	var target := "res://" + folder + "/"
	match path.get_extension():
		"gd":
			return PackedStringArray(['preload("' + target, "preload('" + target])
		"tscn", "tres":
			return PackedStringArray(['path="' + target])
		_:
			return PackedStringArray(['#include "' + target])


## Each preset's name -> the test code it ships, as res:// paths: every file
## under test_code_folders(root, own) its exclude_filter leaves in (empty
## when it ships none). No presets file reads {}.
##
##   tests/*, addons/wimi_test/*, addons/wimi_*/tests/*, addons/wimi_*/demo/*
##
## in a preset's exclude_filter leaves all of it out.
static func test_code_shipped(root: String = "res://", presets_path: String = "",
		own: PackedStringArray = PackedStringArray(["tests"])) -> Dictionary:
	if presets_path.is_empty():
		presets_path = root.path_join("export_presets.cfg")
	var out := {}
	var patterns_by_preset := exclude_patterns(presets_path)
	if patterns_by_preset.is_empty():
		return out
	var files := files_under(test_code_folders(root, own), root)
	for preset: String in patterns_by_preset:
		var patterns: PackedStringArray = patterns_by_preset[preset]
		out[preset] = kept(files, patterns)
	return out


## The folders of test code in the project at `root`, relative to it: those
## of `own` (the game's own tests) that exist, addons/wimi_test (the library's
## test framework, all of it) and each installed module's tests/ and demo/.
static func test_code_folders(root: String = "res://",
		own: PackedStringArray = PackedStringArray(["tests"])) -> PackedStringArray:
	var out := PackedStringArray()
	for folder in own:
		if DirAccess.dir_exists_absolute(root.path_join(folder)):
			out.append(folder)
	if DirAccess.dir_exists_absolute(root.path_join(TEST_FRAMEWORK)):
		out.append(TEST_FRAMEWORK)
	if not DirAccess.dir_exists_absolute(root.path_join("addons")):
		return out
	for module in DirAccess.get_directories_at(root.path_join("addons")):
		if not module.begins_with(MODULE_PREFIX) or "addons/" + module == TEST_FRAMEWORK:
			continue
		for sub in ["tests", "demo"]:
			var folder := "addons/%s/%s" % [module, sub]
			if DirAccess.dir_exists_absolute(root.path_join(folder)):
				out.append(folder)
	return out


## Every file under `folders` (relative to `root`), of any kind, however
## deep, but in dot folders: res:// paths, as an export's filters see them.
static func files_under(folders: PackedStringArray, root: String = "res://") -> PackedStringArray:
	var out := PackedStringArray()
	for folder in folders:
		if DirAccess.dir_exists_absolute(root.path_join(folder)):
			_collect_all(root, folder, out)
	return out


## Those of `files` (res:// paths) an export whose exclude_filter is
## `patterns` ships: the ones no pattern leaves out (see leaves_out).
static func kept(files: PackedStringArray, patterns: PackedStringArray) -> PackedStringArray:
	var out := PackedStringArray()
	for path in files:
		if not leaves_out(path, patterns):
			out.append(path)
	return out


## Whether an exclude_filter of `patterns` leaves `path` (a res:// path) out,
## as Godot's export matches one: the pattern against the path with and
## without res://, in any case, a * crossing folders ("tests/*" leaves out
## res://tests/a/b.gd, "*.md" every .md, "res://tools/*" all of tools/).
static func leaves_out(path: String, patterns: PackedStringArray) -> bool:
	var under := path.trim_prefix("res://")
	for pattern in patterns:
		if under.matchn(pattern) or path.matchn(pattern):
			return true
	return false


static func _collect(root: String, relative: String, out: PackedStringArray) -> void:
	var dir := DirAccess.open(root.path_join(relative))
	if dir == null:
		return
	for file_name in dir.get_files():
		if file_name.get_extension() in SOURCE_EXTENSIONS:
			out.append(relative.path_join(file_name))
	for sub in dir.get_directories():
		var folder := relative.path_join(sub)
		# Dot folders (.godot) and folders Godot ignores (a .gdignore in
		# them: build output, scratch copies) are never exported.
		if sub.begins_with(".") or FileAccess.file_exists(root.path_join(folder).path_join(".gdignore")):
			continue
		_collect(root, folder, out)


static func _collect_all(root: String, relative: String, out: PackedStringArray) -> void:
	var path := root.path_join(relative)
	for file_name in DirAccess.get_files_at(path):
		out.append("res://" + relative.path_join(file_name))
	for sub in DirAccess.get_directories_at(path):
		if not sub.begins_with("."):
			_collect_all(root, relative.path_join(sub), out)


static func _in_any(relative: String, folders: PackedStringArray) -> bool:
	for folder in folders:
		if relative.to_lower().begins_with(folder.to_lower() + "/"):
			return true
	return false
