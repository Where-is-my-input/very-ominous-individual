extends SceneTree
## Makes Fonts/*.otf: the letters that Open Sans, the font of all the text, lacks: those of the
## texts in Chinese, Japanese and Korean, and no others. Run it after a change to one of them;
## it needs a folder with the whole fonts, NotoSansCJKsc-Regular.otf, -jp- and -kr-:
##   godot --headless --path . --log-file build/fonts.log --script res://tools/fonts.gd -- --from=<folder>
## The fonts are Noto Sans CJK's outlines (SIL Open Font License, Fonts/OFL.txt), each letter in the
## shape its language writes it in. A changed font can't go by the original's name: theirs is NAMED.

const Languages := preload("res://languages.gd")
const FOLDER := "res://Fonts/"
const NAMED := "Ominous CJK"
## Which of the whole fonts has each language's shapes. Traditional Chinese's are the Simplified
## one's, when it is told the language.
const WHOLE: Dictionary[String, String] = {"zh_CN": "sc", "zh_TW": "sc", "ja": "jp", "ko": "kr"}
const UNITS := 1000 # to the height of a letter: as in the whole fonts
# As tall as a line of Open Sans, so a line is as high in every language.
const ASCENT := 1069
const DESCENT := 293

## One letter: its code, how far it moves the pen, its outline.
class Letter:
	var code := 0
	var advance := 0
	var box := Rect2i()
	var drawn := PackedByteArray()

var copyright := ""

func _initialize() -> void:
	var from := ""
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--from="):
			from = argument.trim_prefix("--from=")
	for language in WHOLE:
		var path := from.path_join("NotoSansCJK%s-Regular.otf" % WHOLE[language])
		var whole := FontFile.new()
		if !FileAccess.file_exists(path) || whole.load_dynamic_font(path) != OK:
			printerr("no whole font at %s: --from=<its folder>" % path)
			quit(1)
			return
		make(whole, language)
	quit()

func make(whole: FontFile, language: String) -> void:
	whole.allow_system_fallback = false
	whole.hinting = TextServer.HINTING_NONE
	var names: Dictionary = TextServerManager.get_primary_interface().font_get_ot_name_strings(whole.get_rids()[0])
	copyright = (names["en"] as Dictionary)["copyright"]
	var letters: Array[Letter] = []
	for code in lacking(language):
		var letter := letterOf(whole, language, code)
		if letter == null:
			printerr("%s: not in the whole font: %s" % [language, String.chr(code)])
			quit(1)
			return
		letters.append(letter)
	var file := FileAccess.open(FOLDER + language + ".otf", FileAccess.WRITE)
	file.store_buffer(fontOf(letters, "%s %s" % [NAMED, language.replace("_", "")]))
	print("%s.otf: %d letters, %d bytes" % [language, letters.size(), file.get_length()])

## What Open Sans has no letter for, in all that `language` says.
func lacking(language: String) -> Array[int]:
	var said := Languages.NAMES[language]
	var texts := WimiL10nCatalog.parse(FileAccess.get_file_as_string("res://locale/%s.po" % language))
	for text: String in texts:
		if text != "": # the header
			said += (texts[text] as Dictionary)["str"]
	var codes_: Array[int] = []
	for i in said.length():
		var code := said.unicode_at(i)
		if code >= 32 && !ThemeDB.fallback_font.has_char(code) && !codes_.has(code):
			codes_.append(code)
	codes_.sort()
	return codes_

# --- Out of the whole font ---------------------------------------------------

## `code` as `language` writes it, or null.
func letterOf(whole: FontFile, language: String, code: int) -> Letter:
	var server := TextServerManager.get_primary_interface()
	var shaped := server.create_shaped_text()
	server.shaped_text_add_string(shaped, String.chr(code), whole.get_rids(), UNITS, {}, language)
	var glyph: Dictionary = server.shaped_text_get_glyphs(shaped)[0]
	server.free_rid(shaped)
	var index: int = glyph["index"]
	if index == 0 || !whole.has_char(code):
		return null
	var letter := Letter.new()
	letter.code = code
	letter.advance = roundi(glyph["advance"] as float)
	outline(letter, server.font_get_glyph_contours(whole.get_rids()[0], UNITS, index))
	return letter

## Its outline, as the lines and curves of a Type 2 charstring.
func outline(letter: Letter, contours: Dictionary) -> void:
	if letter.advance != UNITS:
		number(letter.drawn, letter.advance)
	var points: PackedVector3Array = contours["points"]
	var ends: PackedInt32Array = contours["contours"]
	var pen := Vector2i.ZERO
	var from := 0
	for end in ends:
		var ring: Array[Vector2i] = []
		var isOn: Array[bool] = []
		for i in range(from, end + 1):
			# Down is up in a font.
			ring.append(Vector2i(roundi(points[i].x), roundi(-points[i].y)))
			isOn.append(int(points[i].z) == TextServer.CONTOUR_CURVE_TAG_ON)
			letter.box = Rect2i(ring[-1], Vector2i.ZERO) if letter.box == Rect2i() else letter.box.expand(ring[-1])
		from = end + 1
		assert(isOn[0])
		ring.append(ring[0])
		isOn.append(true)
		step(letter.drawn, ring[0] - pen)
		letter.drawn.append(21) # rmoveto
		var i := 1
		while i < ring.size():
			if isOn[i]:
				if i < ring.size() - 1: # the last line closes by itself
					line(letter.drawn, ring[i] - ring[i - 1])
				i += 1
			else:
				for next in 3:
					step(letter.drawn, ring[i + next] - ring[i + next - 1])
				letter.drawn.append(8) # rrcurveto
				i += 3
		# Where the pen is: a line that closes by itself doesn't move it.
		pen = ring[-1] if !isOn[-2] else ring[-2]
	letter.drawn.append(14) # endchar

func line(to: PackedByteArray, by: Vector2i) -> void:
	if by.y == 0:
		number(to, by.x)
		to.append(6) # hlineto
	elif by.x == 0:
		number(to, by.y)
		to.append(7) # vlineto
	else:
		step(to, by)
		to.append(5) # rlineto

func step(to: PackedByteArray, by: Vector2i) -> void:
	number(to, by.x)
	number(to, by.y)

func number(to: PackedByteArray, value: int) -> void:
	if absi(value) <= 107:
		to.append(value + 139)
	elif absi(value) <= 1131:
		var rest := absi(value) - 108
		to.append((247 if value > 0 else 251) + (rest >> 8))
		to.append(rest & 255)
	else:
		to.append(28)
		to.append_array(big(value, 2))

# --- Into a font file --------------------------------------------------------

func big(value: int, bytes: int) -> PackedByteArray:
	var out := PackedByteArray()
	for i in bytes:
		out.append((value >> (8 * (bytes - 1 - i))) & 255)
	return out

## Numbers of two bytes each.
func shorts(values: Array[int]) -> PackedByteArray:
	var out := PackedByteArray()
	for value in values:
		out.append_array(big(value, 2))
	return out

func fontOf(letters: Array[Letter], family: String) -> PackedByteArray:
	# The first one is what stands for a letter that isn't there.
	var none := Letter.new()
	none.advance = UNITS
	none.drawn = PackedByteArray([14])
	letters.push_front(none)
	var box := letters[1].box
	var sides := PackedByteArray()
	for letter in letters:
		if letter != none:
			box = box.merge(letter.box)
		sides.append_array(shorts([letter.advance, letter.box.position.x]))
	var tables: Dictionary[String, PackedByteArray] = {
		"CFF ": outlines(letters, box, family),
		"OS/2": shorts([4, UNITS, 400, 5, 0, 650, 600, 0, 75, 650, 600, 0, 350, 50, 300, 0])
				+ PackedByteArray([2, 11, 5, 0, 0, 0, 0, 0, 0, 0]) + big(0, 16) + "WIMI".to_ascii_buffer()
				+ shorts([64, letters[1].code, letters[-1].code, ASCENT, -DESCENT, 0, ASCENT, DESCENT])
				+ big(0, 8) + shorts([543, 733, 0, 32, 1]),
		"cmap": codes(letters),
		"head": shorts([1, 0, 1, 0, 0, 0, 0x5F0F, 0x3CF5, 3, UNITS]) + big(0, 16)
				+ shorts([box.position.x, box.position.y, box.end.x, box.end.y, 0, 8, 2, 0, 0]),
		"hhea": shorts([1, 0, ASCENT, -DESCENT, 0, UNITS, box.position.x, 0, box.end.x, 1, 0, 0, 0, 0, 0, 0, 0, letters.size()]),
		"hmtx": sides,
		"maxp": big(0x5000, 4) + big(letters.size(), 2),
		"name": namesOf(family),
		"post": big(0x30000, 4) + big(0, 4) + shorts([-75, 50]) + big(1, 4) + big(0, 16),
	}
	var spans := 1
	while spans * 2 <= tables.size():
		spans *= 2
	var file := "OTTO".to_ascii_buffer() + shorts([tables.size(), spans * 16, roundi(log(spans) / log(2.0)), (tables.size() - spans) * 16])
	var at := file.size() + 16 * tables.size()
	var body := PackedByteArray()
	var headAt := 0
	for tag in tables:
		var table := tables[tag]
		file.append_array(tag.to_ascii_buffer() + big(sum(table), 4) + big(at + body.size(), 4) + big(table.size(), 4))
		if tag == "head":
			headAt = at + body.size()
		body.append_array(table)
		while body.size() % 4 != 0:
			body.append(0)
	file.append_array(body)
	var whole := big(0xB1B0AFBA - sum(file), 4)
	for i in 4:
		file[headAt + 8 + i] = whole[i]
	return file

func sum(bytes: PackedByteArray) -> int:
	var total := 0
	for i in bytes.size():
		total += bytes[i] << (8 * (3 - i % 4))
	return total & 0xFFFFFFFF

func namesOf(family: String) -> PackedByteArray:
	var said: Dictionary[int, String] = {
		0: copyright, 1: family, 2: "Regular", 3: family + " 1.0", 4: family, 5: "Version 1.0", 6: family.replace(" ", ""),
		13: "This Font Software is licensed under the SIL Open Font License, Version 1.1.", 14: "https://openfontlicense.org",
	}
	var out := shorts([0, said.size(), 6 + 12 * said.size()])
	var words := PackedByteArray()
	for id in said:
		var wide := PackedByteArray()
		for i in said[id].length():
			wide.append_array(big(said[id].unicode_at(i), 2))
		out.append_array(shorts([3, 1, 0x409, id, wide.size(), words.size()]))
		words.append_array(wide)
	return out + words

## Which letter each code is: a run of codes for each run of letters.
func codes(letters: Array[Letter]) -> PackedByteArray:
	var starts: Array[int] = []
	var ends: Array[int] = []
	var moves: Array[int] = []
	for i in range(1, letters.size()):
		if i == 1 || letters[i].code != letters[i - 1].code + 1:
			starts.append(letters[i].code)
			ends.append(letters[i].code)
			moves.append(i - letters[i].code)
		else:
			ends[-1] = letters[i].code
	starts.append(0xFFFF)
	ends.append(0xFFFF)
	moves.append(1)
	var runs := starts.size()
	var spans := 1
	while spans * 2 <= runs:
		spans *= 2
	var none: Array[int] = []
	none.resize(runs)
	none.fill(0)
	var table := shorts([runs * 2, spans * 2, roundi(log(spans) / log(2.0)), (runs - spans) * 2]) + shorts(ends) + shorts([0]) \
			+ shorts(starts) + shorts(moves) + shorts(none)
	return shorts([0, 1, 3, 1, 0, 12, 4, table.size() + 6, 0]) + table

# --- The outlines: a Compact Font Format table -------------------------------

func outlines(letters: Array[Letter], box: Rect2i, family: String) -> PackedByteArray:
	var drawings: Array[PackedByteArray] = []
	var words: Array[PackedByteArray] = []
	for letter in letters:
		drawings.append(letter.drawn)
		if letter.code > 0:
			words.append(("uni%04X" % letter.code).to_ascii_buffer())
	words.append(family.to_ascii_buffer())
	words.append(copyright.replace("\u00A9", "(c)").to_ascii_buffer())
	var own := 391 # the first name of a font's own
	var private := operand(UNITS) + PackedByteArray([20]) # defaultWidthX
	var start := PackedByteArray([1, 0, 4, 4]) + index([family.replace(" ", "").to_ascii_buffer()])
	var after := index(words) + big(0, 2)
	var charset := PackedByteArray([2]) + shorts([own, letters.size() - 2])
	var top := PackedByteArray()
	# Twice: where the parts are is as long as they are told to be the first time.
	for pass_ in 2:
		var at := start.size() + index([top]).size() + after.size()
		top = operand(own + letters.size()) + PackedByteArray([1]) # Notice
		top += operand(own + letters.size() - 1) + PackedByteArray([2]) + operand(own + letters.size() - 1) + PackedByteArray([3])
		top += operand(box.position.x) + operand(box.position.y) + operand(box.end.x) + operand(box.end.y) + PackedByteArray([5])
		top += operand(at) + PackedByteArray([15]) # charset
		top += operand(private.size()) + operand(at + charset.size()) + PackedByteArray([18]) # Private
		top += operand(at + charset.size() + private.size()) + PackedByteArray([17]) # CharStrings
	return start + index([top]) + after + charset + private + index(drawings)

func operand(value: int) -> PackedByteArray:
	return PackedByteArray([29]) + big(value, 4)

func index(items: Array[PackedByteArray]) -> PackedByteArray:
	var out := big(items.size(), 2) + PackedByteArray([4])
	var body := PackedByteArray()
	out.append_array(big(1, 4))
	for item in items:
		body.append_array(item)
		out.append_array(big(body.size() + 1, 4))
	return out + body
