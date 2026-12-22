extends CanvasLayer
@onready var hours = $Control/hours
@onready var minutes = $Control/minutes
@onready var seconds = $Control/seconds
@onready var miliseconds = $Control/miliseconds
@onready var notices = $notices
@onready var tmr_notice = $notices/tmrNotice
@onready var lbl_notice = $notices/ColorRect/lblNotice

var noticeBox = 0
# What the notice says, now and after it: asked again when the device changes.
var noticeText: Callable
var noticeExplanation: Callable

func _ready():
	notices.visible = false
	Stats.connect("jumpCollected", jumpCollected)
	Stats.connect("dashCollected", dashCollected)
	Stats.connect("grabTutorial", grabTutorial)
	Prompts.changed.connect(showNotice)
	hours.visible = Stats.showTimer
	minutes.visible = Stats.showTimer
	seconds.visible = Stats.showTimer
	miliseconds.visible = Stats.showTimer

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta):
	updateTimer()

func updateTimer():
	hours.text = "%02d:" % Stats.hours
	minutes.text = "%02d:" % Stats.minutes
	seconds.text = "%02d." % Stats.seconds
	miliseconds.text = "%03d" % Stats.msec

func showNotice() -> void:
	if noticeText.is_valid():
		lbl_notice.text = noticeText.call()

func jumpHelp() -> String:
	return tr("Press %s to jump or double jump") % Prompts.spoken("jump")

func dashHelp() -> String:
	return tr("Press %s to dash") % Prompts.spoken("dash")

func grabHelp() -> String:
	return tr("Press %s to grab boxes or interact with levers") % Prompts.spoken("grab")

func jumpCollected():
	noticeText = func() -> String: return tr("You got double jump")
	noticeExplanation = jumpHelp
	showNotice()
	notices.visible = true
	noticeBox = 0
	tmr_notice.start(5)
#you got double jump

func dashCollected():
	noticeText = func() -> String: return tr("You got dash")
	noticeExplanation = dashHelp
	showNotice()
	notices.visible = true
	noticeBox = 0
	tmr_notice.start(5)
	
func grabTutorial():
	noticeText = grabHelp
	showNotice()
	notices.visible = true
	noticeBox = 1
	tmr_notice.start(5)

func _on_tmr_notice_timeout():
	if noticeBox == 0:
		noticeText = noticeExplanation
		showNotice()
		noticeBox += 1
		tmr_notice.start(5)
	else:
		notices.visible = false
		noticeBox = 0
