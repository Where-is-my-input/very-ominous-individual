extends WimiSettings
## Autoload "Settings": music and effects volume, and fullscreen. A change is
## applied and saved at once (user://settings.cfg), and the file is read before
## the first scene, so before the first sound.
## 100% is the level default_bus_layout.tres gives the bus.

## A press as short as this may still be answered by the browser: say nothing.
const HINT_DELAY_MSEC := 500

## A browser goes fullscreen only right after a key or a click, never by itself
## or for a pad: there it waits for the next one, see _input().
var onWeb := OS.has_feature("web")
## Whether the window was fullscreen when last looked at.
var wasFullscreen := false
var waitingSince := 0

func _init() -> void:
	audio_buses = ["Music", "Sfx"]
	# No rebinding: the Input Map stays as the project has it.
	bindable_groups = [{"title": "", "actions": []}]
	save_on_change = true
	isolate_script_runs = true
	process_mode = Node.PROCESS_MODE_ALWAYS

func _ready() -> void:
	super()
	if DisplayServer.get_name() != "headless":
		get_tree().process_frame.connect(func() -> void: followWindow(get_window().mode))

func isFullscreen() -> bool:
	return window_mode != WindowMode.WINDOWED

func setFullscreen(on: bool) -> void:
	waitingSince = Time.get_ticks_msec()
	set_window_mode(WindowMode.BORDERLESS if on else WindowMode.WINDOWED)

## Whether fullscreen is on but the browser is still to be asked for it.
func needsPress() -> bool:
	return onWeb && isFullscreen() && !wasFullscreen

## The same, once it is worth telling the player.
func showsHint() -> bool:
	return needsPress() && Time.get_ticks_msec() - waitingSince > HINT_DELAY_MSEC

## The window went in or out of fullscreen, by the setting or by other means
## (a browser's Esc, the system's own shortcut): the setting follows.
func followWindow(mode: Window.Mode) -> void:
	if mode == Window.MODE_MINIMIZED:
		return
	var now := mode == Window.MODE_FULLSCREEN || mode == Window.MODE_EXCLUSIVE_FULLSCREEN
	if now == wasFullscreen:
		return
	wasFullscreen = now
	if now != isFullscreen():
		setFullscreen(now)

func apply_display() -> void:
	if !needsPress():
		super()

# On the way up, and after the menu has had the press: one that switches
# fullscreen off must not ask for it first.
func _input(event: InputEvent) -> void:
	if onWeb && allowsFullscreen(event):
		askBrowser.call_deferred()

## Whether a browser takes `event` as the player's leave. Esc never is.
static func allowsFullscreen(event: InputEvent) -> bool:
	if event is InputEventKey:
		return event.is_released() && (event as InputEventKey).keycode != KEY_ESCAPE
	return event is InputEventMouseButton && event.is_released()

func askBrowser() -> void:
	if needsPress():
		super.apply_display()
