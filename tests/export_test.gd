extends WimiTestCase
## What the exported game holds: what it loads, and nothing else (N12).

const PRESETS := "res://export_presets.cfg"
# Godot loads these by itself: no file of the game names them.
const BY_THE_ENGINE: Array[String] = ["res://default_bus_layout.tres"]
const KINDS: Array[String] = ["gd", "tscn", "tres", "png", "svg", "wav", "ogg", "mp3", "otf", "po"]

func test_no_test_code_ships() -> void:
	var shipped := WimiExportPaths.test_code_shipped()
	check(!shipped.is_empty(), "there is a preset to check")
	for preset: String in shipped:
		check((shipped[preset] as PackedStringArray).is_empty(), "%s ships %s" % [preset, shipped[preset]])

func test_nothing_shipped_loads_what_stays_out() -> void:
	var problems := WimiExportPaths.problems()
	for preset: String in problems:
		check((problems[preset] as PackedStringArray).is_empty(), "%s: %s" % [preset, problems[preset]])
	var needed := loadedByTheGame()
	var filters := WimiExportPaths.exclude_patterns(PRESETS)
	for preset: String in filters:
		for path: String in needed:
			check(!WimiExportPaths.leaves_out(path, filters[preset] as PackedStringArray), "%s needs %s" % [preset, path])

func test_the_licence_of_the_letters_ships() -> void:
	var presets := ConfigFile.new()
	presets.load(PRESETS)
	for section in presets.get_sections():
		if presets.has_section_key(section, "include_filter"):
			check((presets.get_value(section, "include_filter") as String).contains("Fonts/OFL.txt"), section)

func test_everything_shipped_is_loaded() -> void:
	var needed := loadedByTheGame()
	check(needed.size() > 40, "the walk found the game (%d files)" % needed.size())
	var filters := WimiExportPaths.exclude_patterns(PRESETS)
	for preset: String in filters:
		for path in gameFiles("res://"):
			if !WimiExportPaths.leaves_out(path, filters[preset] as PackedStringArray):
				check(needed.has(path) || BY_THE_ENGINE.has(path), "%s ships %s, which nothing loads" % [preset, path])

## Every file reached from project.godot, by the paths and uids written in them.
func loadedByTheGame() -> Dictionary:
	var named := RegEx.create_from_string("(res|uid)://[^\"'\\s]+")
	var found := {}
	var ways: Array[String] = ["res://project.godot"]
	while !ways.is_empty():
		var way: String = ways.pop_back()
		for what in named.search_all(FileAccess.get_file_as_string(way)):
			var path := what.get_string()
			if path.begins_with("uid://"):
				path = ResourceUID.uid_to_path(path) if ResourceUID.has_id(ResourceUID.text_to_id(path)) else ""
			if path == "" || found.has(path) || !FileAccess.file_exists(path):
				continue
			found[path] = true
			if path.get_extension() in ["gd", "tscn", "tres"]:
				ways.append(path)
	return found

## The game's own files, not the modules'.
func gameFiles(folder: String) -> PackedStringArray:
	var files := PackedStringArray()
	for file in DirAccess.get_files_at(folder):
		if file.get_extension() in KINDS:
			files.append(folder.path_join(file))
	for inside in DirAccess.get_directories_at(folder):
		if !inside.begins_with(".") && !(inside in ["addons", "build"]):
			files.append_array(gameFiles(folder.path_join(inside)))
	return files

func presets() -> Dictionary[String, Dictionary]:
	var file := ConfigFile.new()
	file.load(PRESETS)
	var found: Dictionary[String, Dictionary] = {}
	for section in file.get_sections():
		if file.has_section_key(section, "name"):
			var all := {}
			for part: String in [section, section + ".options"]:
				for named in file.get_section_keys(part):
					all[named] = file.get_value(part, named)
			found[all["name"] as String] = all
	return found

func test_both_builds_are_the_same_game() -> void:
	var all := presets()
	check_eq(Array(all.keys()), ["Web", "Windows Desktop"], "the builds for itch.io")
	for named in all:
		for filter: String in ["export_filter", "include_filter", "exclude_filter"]:
			check_eq(all[named][filter], all["Web"][filter], "%s: %s" % [named, filter])
		check((all[named]["export_path"] as String).begins_with("build/"), "%s goes into build/" % named)
	check_eq(all["Web"]["variant/thread_support"], false, "one thread: it needs nothing special of the page")
	check_eq(all["Windows Desktop"]["binary_format/embed_pck"], true, "one file")
	check_eq(all["Windows Desktop"]["binary_format/architecture"], "x86_64")

func test_the_version_is_written_once() -> void:
	var windows := presets()["Windows Desktop"]
	# Left empty, Godot takes the project's own; tools/release.sh reads it back from the exe.
	for named: String in ["application/file_version", "application/product_version", "application/icon"]:
		check_eq(windows[named], "", named)
	check_eq(windows["application/modify_resources"], true, "and writes them into the exe")
	check_eq(windows["application/product_name"], ProjectSettings.get_setting("application/config/name"))
	var version: String = ProjectSettings.get_setting("application/config/version")
	check(RegEx.create_from_string("^\\d+\\.\\d+\\.\\d+$").search(version) != null, version)
