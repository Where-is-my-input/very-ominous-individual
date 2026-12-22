extends "res://tests/pad_case.gd"
## The screens and what shows in play (N13): each one is used with the mouse alone and
## with keys alone, has something focused, and keeps all of its text on screen and
## apart, in languages that take more room too. The bars tell the truth.

const CONTROLS := "res://Scenes/controls.tscn"
const CREDITS := "res://Scenes/credits.tscn"
const LICENCES := "res://Scenes/licences.tscn"
const Sounds := preload("res://tests/sounds_test.gd")
const WORLD := "res://Scenes/world.tscn"
const ENDING := "res://Scenes/game_over.tscn"
const MenuScene := preload("res://Scenes/menu_scene.gd")
const InkGauge := preload("res://Scenes/ink_gauge.gd")
const InkSymbol := preload("res://Scenes/ink_symbol.gd")
const InkSlider := preload("res://Scenes/ink_slider.gd")
const Languages := preload("res://languages.gd")
const LONGER := 0.4 # of each text, on top of it
const LOCALE := "eo" # one the game has no text in

## Every text, and 40% more.
class Longer extends Translation:
	func _get_message(source: StringName, _context: StringName) -> StringName:
		var text := String(source)
		return StringName(text + " " + text.replace("%s", "").replace("%d", "").rpad(200, "m").left(ceili(text.length() * LONGER)))

var savedIn := ""
var locale := ""
var longer: Longer

func before_each() -> void:
	locale = TranslationServer.get_locale()
	savedIn = Stats.savePath
	Stats.savePath = temp_dir().path_join("progress.json")

func after_each() -> void:
	if longer != null:
		TranslationServer.remove_translation(longer)
		longer = null
	TranslationServer.set_locale(locale)
	Stats.savePath = savedIn
	await super()
	Settings.reset_all()
	Settings.onWeb = false

func speakLonger() -> void:
	longer = Longer.new()
	longer.locale = LOCALE
	TranslationServer.add_translation(longer)
	TranslationServer.set_locale(LOCALE)

func scene() -> Node:
	return get_tree().current_scene

func mouse(to: Vector2, pressed: Variant = null) -> void:
	var event: InputEventMouse
	if pressed == null:
		var motion := InputEventMouseMotion.new()
		motion.relative = Vector2(3, 3)
		event = motion
	else:
		var press := InputEventMouseButton.new()
		press.button_index = MOUSE_BUTTON_LEFT
		press.pressed = pressed
		press.button_mask = MOUSE_BUTTON_MASK_LEFT if press.pressed else 0 as MouseButtonMask
		event = press
	event.position = to
	event.global_position = to
	get_viewport().push_input(event, true)

func click(what: Control) -> void:
	var at := what.get_global_rect().get_center()
	mouse(at)
	await settle()
	mouse(at, true)
	await settle()
	mouse(at, false)
	await settle()

func pauseRow(named: String) -> Button:
	return scene().get_node("pauseMenu/%Rows").get_node(named) as Button

func test_the_mouse_alone_goes_everywhere() -> void:
	Stats.newGame = 1
	await open(MENU)
	mouse(scene().get_node("%Credits").get_global_rect().get_center())
	await settle()
	check_eq(focusedText(), "Credits", "the mouse takes the focus along")
	await click(scene().get_node("%Timer"))
	check(Stats.showTimer, "the timer's switch")
	await click(scene().get_node("%Settings"))
	var settings := scene().get_node("%SettingsRows")
	check(settings.is_visible_in_tree(), "the settings open")
	check(!(scene().get_node("%StartGame") as Control).is_visible_in_tree(), "in the menu's place")
	var music := settings.get_node("%Music") as Range
	var before := music.value
	var row := music.get_global_rect()
	mouse(Vector2(row.position.x + row.size.x * 0.6, row.get_center().y), true)
	await settle()
	mouse(row.get_center(), false)
	check_lt(music.value, before, "a volume is set on its line")
	check_near(Settings.get_volume("Music"), music.value / 100.0, 0.01, "and heard")
	await click(settings.get_node("Back"))
	check((scene().get_node("%StartGame") as Control).is_visible_in_tree(), "back to the menu")
	for part: Array in [["%Controls", CONTROLS], ["%Credits", CREDITS]]:
		await click(scene().get_node(part[0] as String))
		check(await arrived(part[1] as String), "a click opens %s" % part[1])
		await click(scene().get_node("%Back"))
		check(await arrived(MENU), "and leaves it")
	await click(scene().get_node("%StartGame"))
	check(await arrived(WORLD), "a click starts the game")
	await tapKey(KEY_ESCAPE)
	await click(pauseRow("Settings"))
	check(scene().get_node("pauseMenu/%SettingsRows").is_visible_in_tree(), "the settings, paused")
	await click(scene().get_node("pauseMenu/%SettingsRows").get_node("Back"))
	await click(pauseRow("Continue"))
	check(!get_tree().paused, "a click goes on")
	await tapKey(KEY_ESCAPE)
	await click(pauseRow("MainMenu"))
	check(await arrived(MENU), "and one leaves")
	await open(ENDING)
	await click(scene().get_node("%Back"))
	check(await arrived(MENU), "the ending too")

func test_keys_alone_go_everywhere() -> void:
	Stats.newGame = 1
	await open(MENU)
	for named: String in ["Start Game", "Controls", "Settings", "In Game Timer", "Credits"]:
		check_eq(focusedText(), named, "the rows, in order")
		await tapKey(KEY_DOWN)
	(scene().get_node("%Settings") as Button).grab_focus()
	await tapKey(KEY_ENTER)
	var music := scene().get_node("%SettingsRows/%Music") as Range
	check(music.has_focus(), "the settings start on the music")
	var before := music.value
	await tapKey(KEY_LEFT)
	check_lt(music.value, before, "left turns it down")
	await tapKey(KEY_ESCAPE)
	check_eq(focusedText(), "Settings", "Esc comes back to its row")
	for part: Array in [["%Controls", CONTROLS], ["%Credits", CREDITS]]:
		(scene().get_node(part[0] as String) as Button).grab_focus()
		await tapKey(KEY_ENTER)
		check(await arrived(part[1] as String), "Enter opens %s" % part[1])
		check_eq(focusedText(), "Main Menu", "with its button focused")
		await tapKey(KEY_ENTER)
		check(await arrived(MENU), "and leaves it")

func test_the_credits_are_read_to_their_end() -> void:
	await open(CREDITS)
	var text := scene().get_node("%Text") as WimiTextScroll
	check(text.can_scroll(1), "there is more below")
	for i in 60:
		await tap(JOY_BUTTON_DPAD_DOWN)
		if !text.can_scroll(1):
			break
	check(!text.can_scroll(1), "a pad reaches the end")
	check_eq(focusedText(), "Main Menu", "and still has the way out")

func test_the_credits_name_everyone() -> void:
	await open(CREDITS)
	var all := ""
	for label: Label in scene().find_children("*", "Label", true, false):
		all += label.text + "\n"
	for named: String in ["Ikkisoad", "Godot Wild Jam #69", "Open Sans", "Noto Sans CJK", "SIL OFL 1.1", "godotengine.org/license", "Juan Linietsky, Ariel Manzur"]:
		check(all.contains(named), named)
	checkNobodyElse(all)

## Whose work went with N23.
func checkNobodyElse(all: String) -> void:
	for named in Sounds.AUTHORS:
		check(!all.contains(named), "%s has nothing in the game any more" % named)

func test_the_licences_are_all_there() -> void:
	await open(CREDITS)
	await tap(JOY_BUTTON_DPAD_RIGHT)
	check_eq(focusedText(), "Licences", "beside the way out")
	await tap(JOY_BUTTON_A)
	check(await arrived(LICENCES), "a pad opens them")
	var page := scene()
	var all := ""
	var font := (page.get_node("%Text") as Control).get_theme_font(&"font", &"Quiet")
	var lacking := ""
	for label: Label in page.get_node("%Text").find_children("*", "Label", true, false):
		all += label.text + "\n"
	for i in all.length():
		if all[i] != "\n" && !font.has_char(all.unicode_at(i)) && !lacking.contains(all[i]):
			lacking += all[i]
	check_eq(lacking, "", "every letter can be drawn")
	# Word for word: the licences ask for their whole text.
	var whole := {"Godot's own": Engine.get_license_text(), "the letters'": FileAccess.get_file_as_string("res://Fonts/OFL.txt")}
	whole.merge(Engine.get_license_info())
	check_gt(whole.size(), 10, "there are many")
	var said := words(all)
	for named: String in whole:
		check_gt((whole[named] as String).length(), 100, named)
		check(said.contains(words(whole[named] as String)), "%s, whole" % named)
	for component: Dictionary in Engine.get_copyright_info():
		check(all.contains(component["name"] as String), component["name"] as String)
		for part: Dictionary in component["parts"]:
			for who: String in part["copyright"]:
				check(all.contains(who), who)
	checkNobodyElse(all)
	var text := page.get_node("%Text") as WimiTextScroll
	await tapKey(KEY_DOWN)
	check_gt(text.scroll_vertical, 0, "keys go through them")
	await tapKey(KEY_END)
	check(!text.can_scroll(1), "to their end")
	await tapKey(KEY_ESCAPE)
	check(await arrived(CREDITS), "and Esc goes back")
	await click(scene().get_node("Page/Column/Rows/Licences") as Control)
	check(await arrived(LICENCES), "the mouse too")
	await click(scene().get_node("%Back") as Control)
	check(await arrived(CREDITS), "both ways")

func words(text: String) -> String:
	return " ".join(text.replace("\r", "").replace("\n", " ").replace("\t", " ").split(" ", false))

func test_every_window_shows_the_whole_picture() -> void:
	# Wide, 4:3 or small, the game is always laid out on this size, with bars beside
	# it where the window has another shape. So one size stands for all.
	check_eq(get_tree().root.content_scale_mode, Window.CONTENT_SCALE_MODE_CANVAS_ITEMS, "scaled as a whole")
	check_eq(get_tree().root.content_scale_aspect, Window.CONTENT_SCALE_ASPECT_KEEP, "and never cut")
	check_eq(get_tree().root.content_scale_size, Vector2i(1152, 648), "from this size")

func test_nothing_is_cut_off_or_on_top_of_something() -> void:
	await everyScreen("as it is")
	speakLonger()
	check_gt(tr("Controls").length(), "Controls".length() + 2, "longer texts")
	await everyScreen("with longer text")

# In three tests, as each may take a minute at most, also on a busy PC.
const THIRDS := 3

func test_nothing_is_cut_off_in_any_language_1() -> void:
	await inLanguages(0)

func test_nothing_is_cut_off_in_any_language_2() -> void:
	await inLanguages(1)

func test_nothing_is_cut_off_in_any_language_3() -> void:
	await inLanguages(2)

## Every third language, from this one on: all of them in the three.
func inLanguages(from: int) -> void:
	var codes := Languages.NAMES.keys()
	for i in range(from, codes.size(), THIRDS):
		var code: String = codes[i]
		Settings.set_language(code)
		await everyScreen("in " + code)
		await open(MENU)
		(scene().get_node("%Settings") as Button).pressed.emit()
		await settle()
		fitsItsRow(code)

## The names of the settings are drawn as large as the others, and in Chinese, Japanese
## and Korean what may take two lines takes one: a browser build can't tell where to cut it.
func fitsItsRow(code: String) -> void:
	var rows := scene().get_node("%SettingsRows")
	var font := rows.get_node("%Music").get_theme_font(&"font", &"Button") as Font
	for row: InkSlider in [rows.get_node("%Music"), rows.get_node("%Effects"), rows.get_node("%Ambience")]:
		var wide := font.get_string_size(tr(row.title), HORIZONTAL_ALIGNMENT_LEFT, -1, 27).x
		check_le(wide, row.size.x * InkSlider.NAME_PART - 8.0, "%s: %s" % [code, tr(row.title)])
		check_le(font.get_string_size(tr("%s%%") % 100, HORIZONTAL_ALIGNMENT_LEFT, -1, 27).x, InkSlider.VALUE_ROOM, code)
	check_eq((rows.get_node("%Fullscreen") as Control).get_theme_font_size(&"font_size"), 27, "%s: the switch" % code)
	if Languages.LETTERS.has(code):
		var hint := rows.get_node("%Hint") as Label
		check_le(font.get_string_size(tr(hint.text), HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x, 580.0, "%s: the hint" % code)

func everyScreen(how: String) -> void:
	Stats.newGame = 1
	Stats.showTimer = true
	await open(MENU)
	laidOut("the menu " + how)
	(scene().get_node("%Settings") as Button).pressed.emit()
	await settle()
	laidOut("the settings " + how)
	check((scene().get_node("%SettingsRows/%Erase") as Control).is_visible_in_tree(), "with all its rows")
	(scene().get_node("%SettingsRows/%Erase") as Button).pressed.emit()
	await settle()
	questionFits("the question " + how)
	(scene().get_node("%SettingsRows/%Language") as Button).pressed.emit()
	await settle()
	laidOut("the languages " + how)
	for path: String in [CONTROLS, CREDITS, LICENCES, ENDING]:
		await open(path)
		laidOut("%s on keys %s" % [path, how])
		if path in [CREDITS, LICENCES]:
			creditsFit(how)
		if path == CONTROLS:
			await tap(JOY_BUTTON_X)
			laidOut("%s on a pad %s" % [path, how])
			await tapKey(KEY_SHIFT)
	await open(WORLD)
	var hud := scene().get_node("hud")
	for collected: Signal in [Stats.grabTutorial, Stats.dashCollected, Stats.jumpCollected]:
		collected.emit()
		await settle()
		laidOut("a notice " + how)
		hud.call("_on_tmr_notice_timeout")
		await settle()
		laidOut("what comes after it " + how)
	hud.get_node("notice").set("visible", false)
	await tapKey(KEY_ESCAPE)
	laidOut("the pause menu " + how, scene().get_node("pauseMenu"))
	pauseRow("Settings").pressed.emit()
	await settle()
	laidOut("its settings " + how, scene().get_node("pauseMenu"))
	(scene().get_node("pauseMenu/%SettingsRows/%Language") as Button).pressed.emit()
	await settle()
	laidOut("its languages " + how, scene().get_node("pauseMenu"))
	get_tree().paused = false

## The question of Erase progress: its answers in letters as large as any row, and what a
## browser could not cut into lines in one.
func questionFits(where: String) -> void:
	var question := scene().get_node("%SettingsPage/WimiMenuConfirm") as WimiMenuConfirm
	laidOut(where, question)
	for answer: Button in [question.safe_button, question.act_button]:
		check_eq(answer.get_theme_font_size(&"font_size"), 27, "%s: %s" % [where, answer.text])
	for text: Label in question.find_children("*", "Label", true, false):
		if Languages.LETTERS.has(Settings.spoken()):
			check_eq(text.get_line_count(), 1, "%s: %s" % [where, text.text])
	question.choose(false)

func test_the_settings_have_room_for_the_browsers_hint() -> void:
	speakLonger()
	Stats.newGame = 1
	Settings.onWeb = true
	Settings.setFullscreen(true)
	await wait_until(Settings.showsHint, 2.0)
	await open(MENU)
	(scene().get_node("%Settings") as Button).pressed.emit()
	await settle()
	check((scene().get_node("%SettingsRows/%Hint") as Control).is_visible_in_tree(), "it shows")
	laidOut("the settings")
	await open(WORLD)
	await tapKey(KEY_ESCAPE)
	pauseRow("Settings").pressed.emit()
	await settle()
	laidOut("the settings, paused", scene().get_node("pauseMenu"))
	get_tree().paused = false

## All that says or shows something is on the screen, as large as it needs to be, and
## touches nothing else that does.
func laidOut(where: String, root: Node = scene()) -> void:
	var page := Rect2(0, 0, 1152, 648)
	var parts: Array[Control] = []
	for kind: String in ["Label", "BaseButton", "Range"]:
		for part: Control in root.find_children("*", kind, true, false):
			if part.is_visible_in_tree() && !(part is ScrollBar) && !inScroll(part):
				parts.append(part)
	check_gt(parts.size(), 1, "%s has parts" % where)
	for i in parts.size():
		var rect := parts[i].get_global_rect()
		check(page.encloses(rect), "%s: %s is on screen (%s)" % [where, named(parts[i]), rect])
		var needs := parts[i].get_combined_minimum_size()
		check(rect.size.x >= needs.x - 0.5 && rect.size.y >= needs.y - 0.5, "%s: %s has its room" % [where, named(parts[i])])
		for j in range(i + 1, parts.size()):
			check(!rect.grow(-1.0).intersects(parts[j].get_global_rect()), "%s: %s is clear of %s" % [where, named(parts[i]), named(parts[j])])

## Each line of the credits is no wider than their room.
func creditsFit(how: String) -> void:
	var room := (scene().get_node("%Text") as Control).get_global_rect()
	for label: Label in scene().get_node("%Text").find_children("*", "Label", true, false):
		if label.is_visible_in_tree():
			check_le(label.get_global_rect().end.x, room.end.x + 0.5, "the credits %s: %s" % [how, label.text])
			if Languages.LETTERS.has(Settings.spoken()) && label.get_theme_font_size(&"font_size") == 27:
				check_eq(label.get_line_count(), 1, "%s: %s" % [how, label.text])

func inScroll(part: Node) -> bool:
	return part.find_parent("Text") is ScrollContainer

func named(part: Control) -> String:
	return "%s \"%s\"" % [part.name, part.get("text")] if "text" in part else String(part.name)

func test_a_switch_is_read_on_and_off() -> void:
	Stats.newGame = 1
	Stats.showTimer = true
	await open(MENU)
	var timer := scene().get_node("%Timer") as Button
	check(timer.button_pressed, "it is on")
	check_gt(nameTone(timer), 0.6, "light on the dark, in another row")
	timer.grab_focus()
	await settle()
	check_lt(nameTone(timer), 0.2, "black on the chalk, in use")

func nameTone(row: Button) -> float:
	var tones: Array[StringName] = [&"font_color", &"font_pressed_color", &"font_hover_color", &"font_hover_pressed_color", &"font_focus_color"]
	var all := tones.map(func(tone: StringName) -> float: return row.get_theme_color(tone).get_luminance())
	check_near(all.min(), all.max(), 0.25, "however it is used")
	return all[0]

func test_the_bars_tell_the_truth() -> void:
	await open(WORLD)
	var player := scene().get_node("Player")
	var bars := player.find_child("pbHealth").get_parent()
	var health := bars.get_node("pbHealth") as InkGauge
	var jump := bars.get_node("pbJumpCD") as InkSymbol
	var dash := bars.get_node("pbDashCD") as InkSymbol
	player.set_physics_process(false)
	await settle()
	check_eq(health.ratio, 1.0, "whole at the start")
	check(!health.isLow() && jump.isReady(), "nothing to worry about, and a jump ready")
	check(!dash.visible, "no dash yet")
	player.call("getHurt", 40)
	check_near(health.ratio, 0.6, 0.01, "as much as is left")
	check(!health.isLow(), "not low yet")
	player.call("getHurt", 35)
	check_near(health.ratio, 0.25, 0.01, "less")
	check(health.isLow(), "now it is")
	player.call("heal", 75)
	check(!health.isLow() && health.ratio == 1.0, "healed")
	player.call("dashPowerUp")
	player.call("jumpPowerUp")
	player.set("dashes", 1)
	player.set("jumps", 1)
	await settle()
	check(dash.visible && dash.isReady(), "the dash, once it is had")
	check_eq([jump.left, jump.most], [1, 2], "one jump of two left")
	player.set("dashCD", 0.0)
	player.call("coolDown", 0.5)
	check_near(dash.ratio, 0.3, 0.01, "the dash gets ready")
	check(!dash.isReady(), "and is not yet")
	player.call("coolDown", 2.0)
	check(dash.isReady(), "ready again")
	player.set("dashes", 0)
	await settle()
	check(!dash.isReady(), "none left before landing")

## Opened first, the menu has nothing to fade from: the character isn't there for a moment
## before the game was ever finished, and is there at once after.
func test_the_first_menu_shows_the_character_only_after_an_ending() -> void:
	for runs: int in [0, 1]:
		Stats.newGame = runs
		MenuScene.before = Vector3(-1, -1, -1)
		var shown: Array[float] = []
		var look := func() -> void:
			var behind := scene().get_node_or_null("MenuScene") as MenuScene if scene() != null else null
			if behind != null:
				shown.append(behind.how.get_shader_parameter("shown") as float)
		# At its start each frame still has what the last one drew.
		get_tree().process_frame.connect(look)
		get_tree().change_scene_to_file(MENU)
		await frames(10)
		get_tree().process_frame.disconnect(look)
		check_gt(shown.size(), 5, "frames looked at")
		check_eq(shown.min(), float(runs), "%d endings, the least" % runs)
		check_eq(shown.max(), float(runs), "%d endings, the most" % runs)
