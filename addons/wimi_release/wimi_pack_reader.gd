class_name WimiPackReader
extends RefCounted
## Reads the directory of a Godot pack: an exported .pck, or a pack embedded
## at the end of an exported executable. Release checks use it to prove what
## a build ships (e.g. "the dedicated server holds no Steam plugin", "no test
## or tool scripts leaked into the export").
##
##   var pack := WimiPackReader.read("build/game.pck")
##   if pack.has("error"): ...
##   for entry: Dictionary in pack["files"]: print(entry["path"])
##
## Format (core/io/file_access_pack.cpp): "GDPC", format version 2..4 (Godot
## 4.8 writes 4), engine version, flags, file base; from version 3 the
## directory offset. The directory is never compressed, so this is the real
## list. Encrypted directories are reported as an error.

const MAGIC := 0x43504447
const DIR_ENCRYPTED := 1
const REL_FILEBASE := 2
const FILE_ENCRYPTED := 1
const FILE_REMOVAL := 2


## {files: [{path, offset, size, encrypted}]} or {error}.
static func read(path: String) -> Dictionary:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {"error": "can't open %s (%s)" % [path, error_string(FileAccess.get_open_error())]}
	var start := 0
	if file.get_length() < 4 or file.get_32() != MAGIC:
		# Embedded at the end of an executable: the pack's size and the
		# magic close the file.
		if file.get_length() < 16:
			return {"error": "%s is not a pack" % path}
		file.seek_end(-4)
		if file.get_32() != MAGIC:
			return {"error": "%s is not a pack and has none at its end" % path}
		file.seek_end(-12)
		var size := file.get_64()
		start = file.get_length() - 12 - size
		if start < 0:
			return {"error": "%s has a broken pack at its end" % path}
		file.seek(start)
		if file.get_32() != MAGIC:
			return {"error": "%s has a broken pack at its end" % path}
	var version := file.get_32()
	if version < 2 or version > 4:
		return {"error": "%s is a pack of format %d, which this does not read" % [path, version]}
	for i in 3:
		file.get_32()
	var flags := file.get_32()
	var base := file.get_64()
	if version >= 3 or flags & REL_FILEBASE:
		base += start
	if version >= 3:
		file.seek(start + file.get_64())
	else:
		for i in 16:
			file.get_32()
	if flags & DIR_ENCRYPTED:
		return {"error": "%s's directory is encrypted" % path}
	var files: Array[Dictionary] = []
	var count := file.get_32()
	for i in count:
		if file.eof_reached():
			return {"error": "%s's directory is cut short" % path}
		var raw := file.get_buffer(file.get_32())
		var end := raw.find(0)
		var name := (raw.slice(0, end) if end >= 0 else raw).get_string_from_utf8()
		# Newer packs store paths without "res://"; report them with it.
		if not name.contains("://"):
			name = "res://" + name
		var offset := file.get_64()
		var size := file.get_64()
		file.get_buffer(16)
		var file_flags := file.get_32()
		if file_flags & FILE_REMOVAL:
			continue
		files.append({"path": name, "offset": base + offset, "size": size, "encrypted": file_flags & FILE_ENCRYPTED != 0})
	return {"files": files}


## Just the paths in the pack (empty on error).
static func paths(path: String) -> PackedStringArray:
	var out := PackedStringArray()
	var pack := read(path)
	for entry: Dictionary in pack.get("files", []):
		out.append(String(entry["path"]))
	return out


## The bytes of `entry` (one of read()'s files) from the pack at `path`.
static func bytes_of(path: String, entry: Dictionary) -> PackedByteArray:
	if bool(entry["encrypted"]):
		return PackedByteArray()
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return PackedByteArray()
	file.seek(int(entry["offset"]))
	return file.get_buffer(int(entry["size"]))


## Paths in the pack matching any of `patterns` (String.match wildcards),
## e.g. ["*/tests/*", "res://tools/*", "*godotsteam*"].
static func find(path: String, patterns: PackedStringArray) -> PackedStringArray:
	var out := PackedStringArray()
	for item in paths(path):
		for pattern in patterns:
			if item.match(pattern):
				out.append(item)
				break
	return out
