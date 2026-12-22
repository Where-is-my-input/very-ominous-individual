class_name WimiSplash
extends Control
## Logo splash: shows each texture in `slides` in turn (fade in, hold, fade
## out) on a solid background, then changes to `next_scene` (or just emits
## `finished` when none is set). Any key, click or pad button skips the
## current slide; with `skip_all`, it skips the whole splash.
##
## A ready-made studio splash lives in addons/wimi_branding.

signal finished

@export var slides: Array[Texture2D] = []
@export var background := Color.BLACK
@export var fade_time := 0.6
@export var hold_time := 1.4
## Largest share of the screen a slide may take (it is scaled down to fit).
@export_range(0.1, 1.0) var max_screen_fraction := 0.6
## Scene path to change to at the end ("" = stay and only emit finished).
@export_file("*.tscn") var next_scene := ""
@export var skip_all := false

var _rect: TextureRect
var _skip := false
var _done := false


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var back := ColorRect.new()
	back.color = background
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(back)
	_rect = TextureRect.new()
	_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rect.modulate.a = 0.0
	add_child(_rect)
	_play.call_deferred()


func _gui_input(event: InputEvent) -> void:
	_maybe_skip(event)


func _unhandled_input(event: InputEvent) -> void:
	_maybe_skip(event)


func _maybe_skip(event: InputEvent) -> void:
	var pressed := (event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadButton) and event.is_pressed()
	if pressed and not event.is_echo():
		_skip = true
		if skip_all:
			_finish()


## Taken off the screen (another scene replaced it): stop, and change nothing.
func _notification(what: int) -> void:
	if what == NOTIFICATION_EXIT_TREE:
		_done = true


func _play() -> void:
	for slide in slides:
		if _done:
			return
		_skip = false
		_rect.texture = slide
		_fit()
		if not await _step(1.0, fade_time):
			continue
		if not await _step(1.0, hold_time):
			continue
		await _step(0.0, fade_time)
	_finish()


## Tweens the slide to `alpha` over `seconds`; false when skipped meanwhile.
func _step(alpha: float, seconds: float) -> bool:
	var tween := create_tween()
	tween.tween_property(_rect, "modulate:a", alpha, maxf(seconds, 0.01))
	while tween.is_running():
		if _skip or _done:
			tween.kill()
			_rect.modulate.a = 0.0
			return false
		await get_tree().process_frame
	return true


func _fit() -> void:
	var screen := get_viewport_rect().size
	var box := screen * max_screen_fraction
	_rect.size = box
	_rect.position = (screen - box) * 0.5


func _finish() -> void:
	if _done:
		return
	_done = true
	finished.emit()
	if next_scene != "" and is_inside_tree():
		get_tree().change_scene_to_file.call_deferred(next_scene)
