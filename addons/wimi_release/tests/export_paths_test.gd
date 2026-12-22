extends WimiTestCase

const PRESETS := """[preset.0]

name="Windows Desktop"
platform="Windows Desktop"
exclude_filter="tools/*, tests/*, *.md, addons/gut/*"

[preset.0.options]

custom_template/debug=""

[preset.1]

name="Dedicated Server"
platform="Linux"
exclude_filter="res://tools/*"

[preset.2]

name="Everything"
platform="Linux"
exclude_filter=""
"""


func test_reads_each_presets_excluded_folders() -> void:
	var root := _project()
	var folders := WimiExportPaths.excluded_folders(root.path_join("export_presets.cfg"))
	check_eq(folders.size(), 3, "every preset, none of the .options sections")
	check_eq(folders.get("Windows Desktop"), PackedStringArray(["tools", "tests", "addons/gut"]),
		"whole folders only: *.md is a kind of file")
	check_eq(folders.get("Dedicated Server"), PackedStringArray(["tools"]), "a res:// prefix is dropped")
	check_eq(folders.get("Everything"), PackedStringArray(), "no exclude filter, no folders")


func test_finds_loads_from_left_out_folders() -> void:
	var problems := WimiExportPaths.problems(_project())
	var desktop: PackedStringArray = problems.get("Windows Desktop", PackedStringArray())
	check_eq(desktop.size(), 3, "the desktop build: a preload, an ext_resource and an include (%s)" % [desktop])
	check(_mentions(desktop, "res://scripts/hud.gd"), "a script preloading from tools/")
	check(_mentions(desktop, "res://scenes/main.tscn"), "a scene whose ext_resource is in tests/")
	check(_mentions(desktop, "res://shaders/water.gdshader"), "a shader including from tools/")
	var server: PackedStringArray = problems.get("Dedicated Server", PackedStringArray())
	check_eq(server.size(), 2, "the server ships tests/, so only the tools/ loads count (%s)" % [server])
	check(not _mentions(server, "res://scenes/main.tscn"), "the scene's tests/ load is fine where tests/ ships")
	check_eq((problems.get("Everything") as PackedStringArray).size(), 0, "a preset leaving nothing out has nothing to find")


func test_ignores_what_is_not_a_hard_load() -> void:
	var problems := WimiExportPaths.problems(_project())
	for preset: String in problems:
		var bad: PackedStringArray = problems[preset]
		check(not _mentions(bad, "res://scripts/guarded.gd"), "%s: a path only named, for load() later, isn't counted" % preset)
		check(not _starts(bad, "res://tools/"), "%s: files in a left-out folder aren't checked themselves" % preset)
		check(not _starts(bad, "res://.godot"), "%s: dot folders are skipped" % preset)
		check(not _starts(bad, "res://build/"), "%s: folders with a .gdignore are skipped" % preset)


func test_filters_match_in_any_case() -> void:
	var root := temp_dir().path_join("cased")
	_write(root, "export_presets.cfg", "[preset.0]\n\nname=\"Cased\"\nexclude_filter=\"TOOLS/*\"\n")
	_write(root, "scripts/hud.gd", "extends Node\nconst G := preload(\"res://tools/glyphs.gd\")\n")
	_write(root, "tools/glyphs.gd", "extends Node\nconst H := preload(\"res://TOOLS/other.gd\")\n")
	var bad: PackedStringArray = WimiExportPaths.problems(root).get("Cased", PackedStringArray())
	check_eq(bad.size(), 1, "TOOLS/* leaves out tools/, as Godot matches it (%s)" % [bad])
	check(_mentions(bad, "res://scripts/hud.gd"), "...so the load from it is found")


func test_no_presets_file_has_nothing_to_check() -> void:
	var root := temp_dir().path_join("bare")
	_write(root, "scripts/a.gd", "extends Node\n")
	_write(root, "tests/a_test.gd", "extends Node\n")
	check(WimiExportPaths.problems(root).is_empty(), "no export_presets.cfg reads {}")
	check(WimiExportPaths.test_code_shipped(root).is_empty(), "...and has no test code shipped")
	check(WimiExportPaths.exclude_patterns(root.path_join("export_presets.cfg")).is_empty(), "...and no patterns")


func test_sources_are_what_problems_reads() -> void:
	var root := _project()
	var found := _sorted(WimiExportPaths.sources(root))
	check_eq(found, PackedStringArray(["res://scenes/main.tscn", "res://scripts/guarded.gd", "res://scripts/hud.gd",
		"res://shaders/water.gdshader", "res://tools/art/glyphs.gd"]),
		"every script, scene and shader, none in .godot or a .gdignore'd folder, no README")


func test_finds_the_test_code() -> void:
	var root := _test_code_project()
	check_eq(_sorted(WimiExportPaths.test_code_folders(root)), PackedStringArray(["addons/wimi_foo/demo",
		"addons/wimi_foo/tests", "addons/wimi_test", "tests"]),
		"the game's tests/, wimi_test whole, each module's tests/ and demo/; not a third-party addon's")
	check_eq(_sorted(WimiExportPaths.test_code_folders(root, PackedStringArray(["tests", "spec"]))),
		PackedStringArray(["addons/wimi_foo/demo", "addons/wimi_foo/tests", "addons/wimi_test", "tests"]),
		"an own folder that doesn't exist is left out")
	var files := WimiExportPaths.files_under(WimiExportPaths.test_code_folders(root), root)
	check_eq(files.size(), 6, "every file of any kind, however deep, none in a dot folder (%s)" % [files])
	check_has(files, "res://tests/deep/er/b_test.gd", "deep files are found")
	check_has(files, "res://addons/wimi_test/tests/runner_test.gd", "wimi_test's own suites, once")
	check(not files.has("res://addons/wimi_foo/wimi_foo.gd"), "a module's own code isn't test code")


func test_finds_test_code_an_export_ships() -> void:
	var shipped := WimiExportPaths.test_code_shipped(_test_code_project())
	check_eq(shipped.size(), 4, "every preset")
	check_eq(shipped.get("Clean"), PackedStringArray(), "the four patterns leave all the test code out")
	check_eq(_sorted(shipped.get("Old") as PackedStringArray), PackedStringArray(["res://addons/wimi_foo/demo/demo.tscn",
		"res://addons/wimi_foo/tests/foo_test.gd", "res://addons/wimi_test/tests/runner_test.gd",
		"res://addons/wimi_test/wimi_test_case.gd"]), "tests/* alone ships the library's test code")
	check_eq(shipped.get("Cased"), PackedStringArray(), "filters match in any case, res:// or not, as Godot's do")
	check_eq((shipped.get("Nothing") as PackedStringArray).size(), 6, "no exclude filter ships it all")


func test_leaves_out_matches_as_godot_does() -> void:
	var patterns := PackedStringArray(["tests/*", "*.md", "res://Tools/*"])
	check(WimiExportPaths.leaves_out("res://tests/a/b.gd", patterns), "a * crosses folders")
	check(WimiExportPaths.leaves_out("res://docs/README.md", patterns), "*.md: every .md")
	check(WimiExportPaths.leaves_out("res://tools/x.gd", patterns), "res:// and any case")
	check(not WimiExportPaths.leaves_out("res://scripts/tests.gd", patterns), "a file that isn't in one stays")
	check_eq(WimiExportPaths.kept(PackedStringArray(["res://tests/a.gd", "res://main.gd"]), patterns),
		PackedStringArray(["res://main.gd"]), "kept: what ships")


func _test_code_project() -> String:
	var root := temp_dir().path_join("tested")
	_write(root, "export_presets.cfg", """[preset.0]

name="Clean"
exclude_filter="tests/*, addons/wimi_test/*, addons/wimi_*/tests/*, addons/wimi_*/demo/*"

[preset.0.options]

custom_template/debug=""

[preset.1]

name="Old"
exclude_filter="tests/*, tools/*, *.md"

[preset.2]

name="Cased"
exclude_filter="TESTS/*, res://addons/WIMI_TEST/*, Addons/wimi_*/Tests/*, addons/wimi_*/demo/*"

[preset.3]

name="Nothing"
exclude_filter=""
""")
	_write(root, "tests/a_test.gd", "extends Node\n")
	_write(root, "tests/deep/er/b_test.gd", "extends Node\n")
	_write(root, "tests/.cache/c.gd", "extends Node\n")
	_write(root, "addons/wimi_test/wimi_test_case.gd", "extends Node\n")
	_write(root, "addons/wimi_test/tests/runner_test.gd", "extends Node\n")
	_write(root, "addons/wimi_foo/wimi_foo.gd", "extends Node\n")
	_write(root, "addons/wimi_foo/tests/foo_test.gd", "extends Node\n")
	_write(root, "addons/wimi_foo/demo/demo.tscn", "[gd_scene format=3]\n")
	_write(root, "addons/gut/tests/gut_test.gd", "extends Node\n")
	return root


func _sorted(items: PackedStringArray) -> PackedStringArray:
	var out := items.duplicate()
	out.sort()
	return out


func _project() -> String:
	var root := temp_dir().path_join("game")
	_write(root, "export_presets.cfg", PRESETS)
	_write(root, "scripts/hud.gd", "extends Node\nconst Glyphs := preload(\"res://tools/art/glyphs.gd\")\n")
	_write(root, "scripts/guarded.gd", "extends Node\nconst PATH := \"res://tools/art/glyphs.gd\"\nconst Hud := preload(\"res://scripts/hud.gd\")\n")
	_write(root, "scenes/main.tscn", "[gd_scene format=3]\n\n[ext_resource type=\"Script\" path=\"res://tests/fixture.gd\" id=\"1\"]\n")
	_write(root, "shaders/water.gdshader", "shader_type spatial;\n#include \"res://tools/noise.gdshaderinc\"\n")
	_write(root, "tools/art/glyphs.gd", "extends Node\nconst T := preload(\"res://tests/fixture.gd\")\n")
	_write(root, ".godot/cache.gd", "const X := preload(\"res://tools/art/glyphs.gd\")\n")
	_write(root, "README.md", "preload(\"res://tools/x.gd\")\n")
	_write(root, "build/.gdignore", "")
	_write(root, "build/copy/scripts/hud.gd", "const G := preload(\"res://tools/art/glyphs.gd\")\n")
	return root


func _write(root: String, relative: String, text: String) -> void:
	var path := root.path_join(relative)
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()


func _mentions(lines: PackedStringArray, text: String) -> bool:
	for line in lines:
		if line.contains(text):
			return true
	return false


func _starts(lines: PackedStringArray, prefix: String) -> bool:
	for line in lines:
		if line.begins_with(prefix):
			return true
	return false
