extends WimiMenuScreen
## The languages to choose from, each in its own words and letters, in two columns: a
## child of the same WimiMenuStack as the settings that open it. Choosing one changes
## every text at once and goes back.

const Languages := preload("res://languages.gd")
const InkSymbol := preload("res://Scenes/ink_symbol.gd")
const COLUMNS := 2
const DOT := 22.0 # px, beside the one in use
const GAP := 44 # px between the columns: the stroke under the row in use goes past it
const FIRST_WIDER := 1.25 # the long names are in the first column

@onready var back: Button = %Back

var buttons: Array[Button] = []

func _ready() -> void:
	super()
	var codes := Languages.NAMES.keys()
	var high := ceili(float(codes.size()) / COLUMNS)
	for i in high:
		var row := HBoxContainer.new()
		row.set_meta(WimiMenuNav.ROW_META, true)
		row.add_theme_constant_override("separation", GAP)
		add_child(row)
		move_child(row, i)
		# Down the first column, then down the second.
		for column in COLUMNS:
			if column * high + i < codes.size():
				var button := buttonFor(codes[column * high + i] as String)
				button.size_flags_stretch_ratio = FIRST_WIDER if column == 0 else 1.0
				row.add_child(button)
	for column in COLUMNS:
		for i in high:
			var button: Button = get_child(i).get_child(column)
			buttons.append(button)
	entered.connect(func(_args: Dictionary) -> void: preferred = buttons[codes.find(Settings.spoken())])
	chained.connect(keepToTheColumns.bind(high))

func buttonFor(code: String) -> Button:
	var button := Button.new()
	button.text = Languages.NAMES[code]
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	button.add_theme_font_override(&"font", Languages.font(code))
	button.pressed.connect(choose.bind(code))
	button.draw.connect(mark.bind(button, code))
	return button

func choose(code: String) -> void:
	Settings.set_language(code)
	_on_back_pressed()

func mark(button: Button, code: String) -> void:
	if code == Settings.spoken():
		var place := Rect2(button.size.x - DOT - 12.0, (button.size.y - DOT) / 2.0, DOT, DOT)
		InkSymbol.put(button, InkSymbol.Symbol.DOT, place, 1.0, button.get_theme_color(&"font_color"), Color.TRANSPARENT)

## Up and down stay in the column; the screen's own way goes to the first of each row.
func keepToTheColumns(high: int) -> void:
	for i in buttons.size():
		var isLast := i % high == high - 1 || i == buttons.size() - 1
		buttons[i].focus_neighbor_top = buttons[i].get_path_to(buttons[i] if i % high == 0 else buttons[i - 1])
		buttons[i].focus_neighbor_bottom = buttons[i].get_path_to(back if isLast else buttons[i + 1])

func _on_back_pressed() -> void:
	(get_parent() as WimiMenuStack).back()
