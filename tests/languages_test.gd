extends "res://tests/pad_case.gd"
## The game in 12 languages (N16): nothing is left in English, every letter is in the
## font, the row in the settings works and is kept, and the first language is the
## player's own. That all of it fits on the screens is in screens_test.gd.

const SETTINGS := "res://settings.gd"
const WORLD := "res://Scenes/world.tscn"
const Languages := preload("res://languages.gd")
const Config := preload("res://tools/l10n_config.gd")

var file := ""

func before_each() -> void:
	file = temp_dir().path_join("settings.cfg")
	WimiStorage.delete(file)

func after_each() -> void:
	Prompts.layout = Prompts.onThisKeyboard
	await super()
	Settings.reset_all()

func catalog(path: String) -> Dictionary:
	return WimiL10nCatalog.parse(FileAccess.get_file_as_string(path))

func translated() -> Array[String]:
	return Languages.NAMES.keys().filter(func(code: String) -> bool: return code != "en")

## All that the game says in `code`, its own name in the list too.
func textsIn(code: String) -> PackedStringArray:
	var said := PackedStringArray([Languages.NAMES[code]])
	var texts := catalog("res://locale/%s.po" % code)
	for text: String in texts:
		if text != "":
			said.append((texts[text] as Dictionary)["str"])
	return said

## Another session's Settings, on the test's own file.
func session(speaks: String) -> Node:
	var node: Node = (load(SETTINGS) as GDScript).new()
	node.set("isolate_script_runs", false)
	node.set("use_profile_arg", false)
	node.set("file_path", file)
	node.set("systemLocale", speaks)
	add_child(node)
	return node

func test_nothing_is_left_in_english() -> void:
	var config := Config.new()
	var scan := WimiL10nScan.new(config)
	scan.scan_all()
	check_eq(scan.untranslated, PackedStringArray(), "every text goes through tr()")
	var template := catalog(config.template_path)
	var changes := WimiL10nCatalog.template_changes(template, scan.entries)
	check_eq(changes, {"added": PackedStringArray(), "gone": PackedStringArray()}, "game.pot is up to date: run tools/texts.gd")
	for text in scan.entries:
		check(Config.WHERE.has(text), "where \"%s\" shows is told to its translators" % text)
	var used: PackedStringArray = ProjectSettings.get_setting("internationalization/locale/translations")
	check_eq(used.size(), 11, "English needs none")
	for code in translated():
		var found := WimiL10nCatalog.check(template, catalog("res://locale/%s.po" % code))
		check_eq(found, {"missing": PackedStringArray(), "bad": PackedStringArray()}, code)
		check(used.has("res://locale/%s.po" % code), "%s is loaded" % code)
		Languages.speak(code)
		check_ne(tr("Start Game"), "Start Game", "%s is spoken" % code)
	Languages.speak("en")
	check_eq(tr("Start Game"), "Start Game")

func test_japanese_reads_like_a_game() -> void:
	var all := " ".join(textsIn("ja"))
	check(all.contains("はじめから"), "as games there say it")
	for never: String in ["あなた", "新しいゲーム", "することができ"]:
		check(!all.contains(never), never)

func test_every_letter_is_in_the_font() -> void:
	for code in Languages.NAMES:
		var font := Languages.font(code)
		var lacking := ""
		for text in textsIn(code) if code != "en" else PackedStringArray(["English"]):
			for i in text.length():
				if !font.has_char(text.unicode_at(i)) && !lacking.contains(text[i]):
					lacking += text[i]
		check_eq(lacking, "", "%s: run tools/fonts.gd" % code)
		for part: Font in [font.base_font] + font.fallbacks.map(func(one: FontVariation) -> Font: return one.base_font):
			check(!(part as FontFile).allow_system_fallback, "%s borrows no letter from this PC, as a browser can't" % code)
	check(!Languages.font("en").has_char("鬱".unicode_at(0)), "one that is missing is noticed")

func test_each_language_writes_in_its_own_shapes() -> void:
	var shapes := PackedStringArray()
	for code: String in ["zh_CN", "zh_TW"]:
		var font := load(Languages.LETTERS[code]) as FontFile
		var glyph := font.get_glyph_index(1000, "返".unicode_at(0), 0)
		check_gt(glyph, 0, "返 in %s" % code)
		shapes.append(str(TextServerManager.get_primary_interface().font_get_glyph_contours(font.get_rids()[0], 1000, glyph)))
	check_ne(shapes[0], shapes[1], "the same letter, drawn otherwise in Traditional Chinese")

func test_the_first_language_is_the_players() -> void:
	var spoken: Dictionary[String, String] = {
		"pt_BR": "pt_BR", "pt-PT": "pt_BR", "pt": "pt_BR", "es_419": "es", "es-MX": "es", "fr_CA": "fr", "de-AT": "de",
		"zh_CN": "zh_CN", "zh": "zh_CN", "zh-Hans-HK": "zh_CN", "zh_SG": "zh_CN",
		"zh_TW": "zh_TW", "zh-HK": "zh_TW", "zh_Hant": "zh_TW", "zh-Hant-TW": "zh_TW", "zh_MO": "zh_TW",
		"ja_JP": "ja", "ko-KR": "ko", "ru_RU": "ru", "pl": "pl", "tr_TR": "tr",
		"en_GB": "en", "it_IT": "en", "eo": "en", "": "en", "C": "en",
	}
	for locale in spoken:
		check_eq(Languages.nearest(locale), spoken[locale], locale)
	var first := session("pl_PL")
	check_eq(TranslationServer.get_locale(), "pl", "the system's, the first time")
	check_eq(first.get("language"), "", "and nothing is chosen for the player")

func test_the_language_is_kept() -> void:
	var first := session("de_DE")
	first.call("set_language", "zh_TW")
	first.set("save_on_quit", false)
	first.free()
	Languages.speak("en")
	var second := session("de_DE")
	check_eq(second.call("spoken"), "zh_TW", "after a restart")
	check_eq(TranslationServer.get_locale(), "zh_TW", "and spoken from the start")
	check_eq(ThemeDB.get_project_theme().default_font, Languages.font("zh_TW"), "in its letters")

func focused() -> Control:
	return get_viewport().gui_get_focus_owner()

func click(what: Control) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		event.position = what.get_global_rect().get_center()
		event.global_position = event.position
		get_viewport().push_input(event, true)
		await settle()

func test_the_row_works_on_every_device() -> void:
	await open(MENU)
	(get_tree().current_scene.get_node("%Settings") as Button).pressed.emit()
	await settle()
	var row := get_tree().current_scene.get_node("%SettingsRows/%Language") as Button
	var heading := get_tree().current_scene.get_node("%Heading") as Label
	row.grab_focus()
	await tap(JOY_BUTTON_A)
	check_eq(focusedText(), "English", "the list starts on the language in use")
	check_eq(heading.atr(heading.text), "Language", "under its own title")
	for button: Button in get_tree().current_scene.get_node("%Screens/LanguageRows").get("buttons"):
		var name := button.get_theme_font(&"font").get_string_size(button.text, HORIZONTAL_ALIGNMENT_LEFT, -1, button.get_theme_font_size(&"font_size")).x
		check_le(name + 48.0, button.size.x, "%s leaves room for the dot" % button.text)
	await tap(JOY_BUTTON_DPAD_UP)
	check_eq(focusedText(), "Deutsch", "up")
	await tap(JOY_BUTTON_DPAD_UP)
	check_eq(focusedText(), "Deutsch", "no further")
	await tap(JOY_BUTTON_DPAD_RIGHT)
	check_eq(focusedText(), "Türkçe", "across")
	await tap(JOY_BUTTON_DPAD_DOWN)
	check_eq(focusedText(), "Русский", "down the same column")
	await tap(JOY_BUTTON_DPAD_LEFT)
	check_eq(focusedText(), "English", "and back")
	await tap(JOY_BUTTON_DPAD_UP)
	await tap(JOY_BUTTON_A)
	check_eq(Settings.language, "de", "a pad chooses")
	check_eq(focused(), row, "back on the row")
	check_eq(row.get("chosen"), "Deutsch", "which says it")
	check_eq(heading.atr(heading.text), "Einstellungen", "all in it at once")
	await tapKey(KEY_ENTER)
	for i in 9:
		await tapKey(KEY_DOWN)
	check_eq((focused() as Button).name, &"Back", "a held key ends on the way out")
	await tapKey(KEY_UP)
	await tapKey(KEY_ESCAPE)
	check_eq(Settings.language, "de", "leaving changes nothing")
	await tapKey(KEY_ENTER)
	await tapKey(KEY_D)
	await tapKey(KEY_RIGHT)
	for i in 4:
		await tapKey(KEY_DOWN)
	check_eq(focusedText(), "日本語", "keys")
	await tapKey(KEY_ENTER)
	check_eq(heading.atr(heading.text), "設定", "Japanese")
	await click(row)
	var names := get_tree().current_scene.get_node("%Screens/LanguageRows")
	for button: Button in names.find_children("*", "Button", true, false):
		if button.text == "Português (Brasil)":
			await click(button)
			break
	check_eq(Settings.language, "pt_BR", "the mouse")

func test_a_notice_changes_language_as_it_shows() -> void:
	await open(WORLD)
	Stats.dashCollected.emit()
	var line := get_tree().current_scene.get_node("hud/%Line")
	check_eq(line.call("spoken"), "You got dash")
	await tapKey(KEY_ESCAPE)
	var menu := get_tree().current_scene.get_node("pauseMenu")
	(menu.get_node("%Rows/Settings") as Button).pressed.emit()
	await settle()
	(menu.get_node("%SettingsRows/%Language") as Button).pressed.emit()
	await settle()
	check_eq((menu.get_node("%Label") as Label).text, "Language", "the list, in the pause menu")
	await tapKey(KEY_UP)
	await tapKey(KEY_ENTER)
	check_eq(line.call("spoken"), "Dash erhalten", "the notice under it")

func test_keys_have_the_names_of_this_keyboard() -> void:
	# As on a French one.
	var french: Dictionary[Key, Key] = {KEY_W: KEY_Z, KEY_A: KEY_Q, KEY_Z: KEY_W}
	Prompts.layout = func(code: Key) -> Key: return french.get(code, code)
	check_eq(Prompts.movement()[0], "ZQSD", "what moves")
	check_eq(Prompts.list("jump")[2], "W", "and jumps")
	# Dvorak's W is a comma: not four letters.
	Prompts.layout = func(code: Key) -> Key: return KEY_COMMA if code == KEY_W else code
	check_eq(Prompts.movement()[0], "WASD", "what every player knows")
	Settings.set_language("fr")
	check_eq(Prompts.list("dash"), PackedStringArray(["X", "Pavé num. 4", "Maj"]), "in French")
	check_eq(Prompts.names("jump", true, WimiInputEvents.PadStyle.PLAYSTATION), PackedStringArray(["Croix"]), "a pad's too")
