extends CanvasLayer
## Over a run: the timer, and what the player just learned.

const InkSymbol := preload("res://Scenes/ink_symbol.gd")
const KeyLine := preload("res://Scenes/key_line.gd")
const FADE := 0.4 # seconds

@onready var timer: Label = $timer
@onready var notice: Control = $notice
@onready var symbol: InkSymbol = %Symbol
@onready var line: KeyLine = %Line
@onready var tmr_notice: Timer = $tmrNotice

## What a notice says: a sentence, and the action whose buttons stand in it, if any.
class Notice:
	var sentence: String
	var action: StringName

	func _init(words: String, on: StringName = &"") -> void:
		sentence = words
		action = on

# What is said now, and after it.
var notices: Array[Notice] = []

func _ready() -> void:
	notice.visible = false
	timer.visible = Stats.showTimer
	Stats.jumpCollected.connect(jumpCollected)
	Stats.dashCollected.connect(dashCollected)
	Stats.grabTutorial.connect(grabTutorial)
	# Its buttons are named again when the device changes.
	Prompts.changed.connect(showNotice)
	var cover: ColorRect = $cover
	cover.visible = true
	var fade := create_tween()
	fade.tween_property(cover, "color:a", 0.0, FADE)
	fade.tween_callback(cover.hide)

func _process(_delta: float) -> void:
	updateTimer()

func updateTimer() -> void:
	timer.text = "%02d:%02d:%02d.%03d" % [Stats.hours, Stats.minutes, Stats.seconds, Stats.msec]

func say(what: InkSymbol.Symbol, all: Array[Notice]) -> void:
	symbol.symbol = what
	symbol.queue_redraw()
	notices = all
	notice.visible = true
	showNotice()
	tmr_notice.start(5)

func showNotice() -> void:
	if notices.is_empty():
		return
	var now := notices[0]
	line.say(tr(now.sentence), Prompts.list(now.action) if now.action != &"" else PackedStringArray())
	# As small as what it says now.
	notice.reset_size()

func jumpCollected() -> void:
	say(InkSymbol.Symbol.JUMP, [Notice.new("You got double jump"), Notice.new("Press %s to jump or double jump", &"jump")])

func dashCollected() -> void:
	say(InkSymbol.Symbol.DASH, [Notice.new("You got dash"), Notice.new("Press %s to dash", &"dash")])

func grabTutorial() -> void:
	say(InkSymbol.Symbol.GRAB, [Notice.new("Press %s to grab boxes or interact with levers", &"grab")])

func _on_tmr_notice_timeout() -> void:
	notices.pop_front()
	if notices.is_empty():
		notice.visible = false
		tmr_notice.stop()
	else:
		showNotice()
		tmr_notice.start(5)
