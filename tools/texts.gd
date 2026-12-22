extends SceneTree
## Run it after a text of the game changes: it brings locale/game.pot and each language's
## .po in line with the scripts and scenes, says what is left to translate, and writes
## beside each text where it shows (tools/l10n_config.gd):
##   godot --headless --path . --log-file build/texts.log --script res://tools/texts.gd
## With -- --table=<file.md> it writes every text in every language into one table instead.

const Extract := preload("res://addons/wimi_l10n/extract.gd")
const Config := preload("res://tools/l10n_config.gd")
const Languages := preload("res://languages.gd")

var config := Config.new()

func _initialize() -> void:
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--table="):
			table(argument.trim_prefix("--table="))
			quit()
			return
	var problem := Extract.run(["--update"])
	for path: String in Extract.catalogs(config) + PackedStringArray([config.template_path]):
		explain(path)
	quit(problem)

## Puts where each text shows before it.
func explain(path: String) -> void:
	var lines := PackedStringArray()
	for line in FileAccess.get_file_as_string(path).split("\n"):
		if line.begins_with("msgid \""):
			var where: String = Config.WHERE.get(line.trim_prefix("msgid \"").trim_suffix("\"").c_unescape(), "")
			if where != "":
				# Before the files it is in, as gettext has it.
				lines.insert(lines.size() - int(lines[-1].begins_with("#:")), "#. " + where)
		lines.append(line)
	FileAccess.open(path, FileAccess.WRITE).store_string("\n".join(lines))

func table(path: String) -> void:
	var rows := PackedStringArray(["# Every text of the game in every language", ""])
	var catalogs := {}
	for code in Languages.NAMES:
		catalogs[code] = WimiL10nCatalog.parse(FileAccess.get_file_as_string("res://locale/%s.po" % code)) if code != "en" else {}
	for text: String in WimiL10nCatalog.parse(FileAccess.get_file_as_string(config.template_path)):
		if text == "": # the header
			continue
		rows.append_array(["## %s" % text, "", Config.WHERE.get(text, ""), "", "| | |", "|---|---|"])
		for code in Languages.NAMES:
			if code != "en":
				rows.append("| %s | %s |" % [Languages.NAMES[code], ((catalogs[code] as Dictionary).get(text, {}) as Dictionary).get("str", "")])
		rows.append("")
	FileAccess.open(path, FileAccess.WRITE).store_string("\n".join(rows))
