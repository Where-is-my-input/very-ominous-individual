extends WimiTestCase


func _make_pack() -> String:
	var dir := temp_dir()
	var source := dir.path_join("hello.txt")
	var file := FileAccess.open(source, FileAccess.WRITE)
	file.store_string("hello pack")
	file.close()
	var pack_path := dir.path_join("test.pck")
	var packer := PCKPacker.new()
	packer.pck_start(pack_path)
	packer.add_file("res://data/hello.txt", source)
	packer.add_file("res://addons/wimi_x/tests/a_test.gd", source)
	packer.flush()
	return pack_path


func test_reads_a_pack_directory() -> void:
	var pack_path := _make_pack()
	var pack := WimiPackReader.read(pack_path)
	check(not pack.has("error"), "the pack reads: %s" % pack.get("error", ""))
	var paths := WimiPackReader.paths(pack_path)
	check_has(paths, "res://data/hello.txt", "lists the packed file")
	check_eq(paths.size(), 2, "two files")
	for entry: Dictionary in pack.get("files", []):
		if entry["path"] == "res://data/hello.txt":
			check_eq(WimiPackReader.bytes_of(pack_path, entry).get_string_from_utf8(), "hello pack", "reads the file's bytes")


func test_find_and_errors() -> void:
	var pack_path := _make_pack()
	check_eq(WimiPackReader.find(pack_path, PackedStringArray(["*/tests/*"])), PackedStringArray(["res://addons/wimi_x/tests/a_test.gd"]), "find matches wildcards")
	var not_pack := temp_dir().path_join("plain.txt")
	var file := FileAccess.open(not_pack, FileAccess.WRITE)
	file.store_string("this is not a pack, just some text that is long enough")
	file.close()
	check(WimiPackReader.read(not_pack).has("error"), "a non-pack is an error")
	check(WimiPackReader.read(temp_dir().path_join("missing.pck")).has("error"), "a missing file is an error")
