extends RefCounted
## The languages of the game: what each is called, which one a player starts in, and
## the font it is written in. The player's choice is kept by settings.gd.
## The texts are in locale/<code>.po; how to add or change one is in CLAUDE.md.

## Each in its own words, in the order of the list.
# l10n-skip-begin: the same in every language
const NAMES: Dictionary[String, String] = {
	"de": "Deutsch",
	"en": "English",
	"es": "Español",
	"fr": "Français",
	"pl": "Polski",
	"pt_BR": "Português (Brasil)",
	"tr": "Türkçe",
	"ru": "Русский",
	"zh_CN": "简体中文",
	"zh_TW": "繁體中文",
	"ja": "日本語",
	"ko": "한국어",
}
# l10n-skip-end
## What Open Sans, the font of all the text, lacks. Made by tools/fonts.gd, with only
## the letters the texts use, each in the shape its language writes it in.
const LETTERS: Dictionary[String, String] = {
	"zh_CN": "res://Fonts/zh_CN.otf",
	"zh_TW": "res://Fonts/zh_TW.otf",
	"ja": "res://Fonts/ja.otf",
	"ko": "res://Fonts/ko.otf",
}
## They are drawn thinner than Open Sans here, which is a semibold.
const BOLDER := 0.45

static var fonts: Dictionary[String, FontVariation] = {}

## The language of the game for a system or a browser in `locale` (pt-PT, zh_Hant_HK).
static func nearest(locale: String) -> String:
	var parts := locale.replace("-", "_").to_lower().split("_")
	if parts[0] == "zh":
		var isTraditional := parts.has("hant") || !parts.has("hans") && (parts.has("tw") || parts.has("hk") || parts.has("mo"))
		return "zh_TW" if isTraditional else "zh_CN"
	for code in NAMES:
		if code.get_slice("_", 0) == parts[0]:
			return code
	return "en"

## Everything is in `code` from now on, what is already on screen too.
static func speak(code: String) -> void:
	ThemeDB.get_project_theme().default_font = font(code)
	TranslationServer.set_locale(code)

static func font(code: String) -> FontVariation:
	if !fonts.has(code):
		var openSans := ThemeDB.fallback_font as FontFile
		# A browser has no font of the system's to borrow a letter from. Nor has the game
		# anywhere else, so that one that is missing is seen here.
		openSans.allow_system_fallback = false
		var written := FontVariation.new()
		written.base_font = openSans
		if LETTERS.has(code):
			var letters := FontVariation.new()
			letters.base_font = load(LETTERS[code]) as FontFile
			letters.variation_embolden = BOLDER
			written.fallbacks = [letters]
		fonts[code] = written
	return fonts[code]
