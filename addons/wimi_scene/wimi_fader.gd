class_name WimiFader
extends CanvasLayer
## Full-screen colour fades and flashes that never block input.
##
##   await fader.fade_out(0.3)        # to black
##   get_tree().change_scene_to_file(path)
##   fader.fade_in(0.3)
##   fader.flash(Color.RED, 0.4, 0.2) # damage flash that decays by itself
##
## With `fade_in_on_scene_change`, every SceneTree.scene_changed starts from
## the fade colour and fades in, so plain change_scene_to_file() calls get a
## transition without touching each caller (handy as an autoload).

## Emitted when a fade_out()/fade_in() reaches its end.
signal fade_finished(opaque: bool)

## Fade in automatically after every scene change.
@export var fade_in_on_scene_change := false
@export var scene_change_fade_time := 0.22
@export var color := Color.BLACK
## The easing of every fade (the engine's own default is in-out).
@export var fade_ease: Tween.EaseType = Tween.EASE_IN_OUT

var _rect: ColorRect
var _flash: ColorRect
var _tween: Tween
var _flash_tween: Tween


func _init() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	_ensure_ready()
	if fade_in_on_scene_change:
		get_tree().scene_changed.connect(_on_scene_changed)


## Fades to `fade_color` over `duration` seconds. Awaitable.
func fade_out(duration: float = 0.25, fade_color: Color = color) -> void:
	_ensure_ready()
	_rect.color = fade_color
	await _fade_to(1.0, duration)


## Fades back to clear over `duration` seconds. Awaitable.
func fade_in(duration: float = 0.25) -> void:
	_ensure_ready()
	await _fade_to(0.0, duration)


## Sets the cover's opacity at once (0 clear, 1 opaque).
func set_cover(alpha: float, fade_color: Color = color) -> void:
	_ensure_ready()
	if _tween != null:
		_tween.kill()
	_rect.color = fade_color
	_rect.modulate.a = clampf(alpha, 0.0, 1.0)


## The cover's current opacity, 0..1.
func cover() -> float:
	return _rect.modulate.a if _rect != null else 0.0


## A brief flash of `flash_color` at `alpha` that fades away over `duration`. It is
## there at once, or climbs to `alpha` over `rise` seconds first, for a softer hit.
func flash(flash_color: Color, alpha: float = 0.5, duration: float = 0.2, rise: float = 0.0) -> void:
	_ensure_ready()
	if _flash_tween != null:
		_flash_tween.kill()
	_flash.color = flash_color
	var peak := clampf(alpha, 0.0, 1.0)
	_flash.modulate.a = peak if rise <= 0.0 else 0.0
	_flash_tween = create_tween()
	if rise > 0.0:
		_flash_tween.tween_property(_flash, "modulate:a", peak, rise)
	_flash_tween.tween_property(_flash, "modulate:a", 0.0, maxf(duration, 0.01))


## How strong the flash is right now, 0..1.
func flash_strength() -> float:
	return _flash.modulate.a if _flash != null else 0.0


func _fade_to(alpha: float, duration: float) -> void:
	if _tween != null:
		_tween.kill()
	if duration <= 0.0 or not is_inside_tree():
		_rect.modulate.a = alpha
	else:
		_tween = create_tween()
		_tween.tween_property(_rect, "modulate:a", alpha, duration).set_trans(Tween.TRANS_SINE).set_ease(fade_ease)
		await _tween.finished
	fade_finished.emit(alpha >= 1.0)


func _on_scene_changed() -> void:
	set_cover(1.0)
	fade_in(scene_change_fade_time)


func _ensure_ready() -> void:
	if _rect != null:
		return
	_rect = _make_rect()
	_flash = _make_rect()
	_rect.color = color


func _make_rect() -> ColorRect:
	var rect := ColorRect.new()
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.modulate.a = 0.0
	add_child(rect)
	return rect
