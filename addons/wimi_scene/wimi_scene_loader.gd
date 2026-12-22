class_name WimiSceneLoader
extends Node
## Changes scenes through a background-thread load, behind a cover (a fade) with
## a progress bar and a line of status text. Register it as an autoload (suggested
## name: SceneLoader), or add it anywhere that outlives the scenes it swaps.
##
##   loader.progressed.connect(func(f: float) -> void: bar.value = f)
##   loader.change_scene("res://levels/level_2.tscn", tr("Loading..."))
##   var scene: Node = (await loader.finished)[0]   # (scene, path)
##
## A newer change_scene(), prepare() or cancel() supersedes one in flight, so a level
## never pops in after the player already left for the menu. The old scene is
## swapped out with SceneTree.change_scene_to_node(); with `teardown_budget_usec`
## > 0 it is instead freed a piece per frame (WimiSceneTeardown), which keeps
## huge worlds from freezing the game for a second on the way out.
##
## A scene that goes on building itself after its _ready() keeps the cover:
##
##   func _ready() -> void:
##       SceneLoader.hold_cover()
##       SceneLoader.set_status(tr("Building the city..."))
##       await _build()
##       SceneLoader.release_cover()
##
## Online, a peer has to have the new scene by the time the host's next packets
## arrive, or what the host spawns there is lost. So the change is in two steps:
## every peer calls prepare(path) when the host announces the change, and enter()
## when the host, whose own load is done (`prepared`), says so. enter() has the
## scene in the tree before it returns, in the very call that brought the word.

## The new scene is in the tree and has run _ready.
signal finished(scene: Node, path: String)
## Loading or instancing `path` failed; the current scene was left alone (with
## `leave_at_once` there is none left: change to another).
signal failed(path: String)
## Load progress, 0..1.
signal progressed(fraction: float)
## What prepare() asked for is loaded: enter() won't have to wait.
signal prepared(path: String)
## The cover starts to lift: the new scene is the player's.
signal uncovered

## Seconds to fade to `fade_color` before the swap and back after it (0 = cut).
@export var fade_time := 0.25
@export var fade_color := Color.BLACK
## Show a progress bar over the fade while loading.
@export var show_progress := true
## Load sub-resources on several threads.
@export var use_sub_threads := true
## Free the old scene over several frames, this many microseconds per frame
## (0 = let the engine free it at once).
@export var teardown_budget_usec := 0
## Take the old scene out of the tree as soon as a change is asked for, rather than
## when the new one goes in: nothing in it runs, hears a call or takes an input
## while the next one loads. A still of it stays under the fade.
@export var leave_at_once := false
## Nothing under the cover gets a press: no button, no _unhandled_input(). (Every
## _input() before this node's still hears it, and Input still has the state.)
@export var block_input := false
## Seconds hold_cover() keeps the cover when it isn't told how long: past it the
## cover lifts by itself, with a warning in the log, so nobody is left behind it.
@export var hold_limit := 60.0
## The canvas layer of the cover.
@export var layer := 128
## A load is never done sooner than this (msec): for testing a slow one.
@export var min_load_msec := 0
## What to load first for a scene, so that no frame is long: see WimiScenePreloader.load_first.
var load_first: Dictionary = {}

enum Step {
	IDLE, ## no cover
	LOADING, ## covered, the scene is loading
	PREPARED, ## covered, loaded, waiting for enter()
	SWAPPING, ## the new scene is going in
	COVERED, ## it is in, and the cover lifts once nothing holds it
}

## The line of text and the bar, for a game to restyle (after this node's _ready).
var status_label: Label
var bar: ProgressBar

var _step := Step.IDLE
var _path := ""
var _token := 0
var _waits_for_enter := false
var _faded := false
var _held := false
var _hold_until := 0
var _fader: WimiFader
var _still: TextureRect
var _box: VBoxContainer
var _loads: WimiScenePreloader
var _teardown: WimiSceneTeardown


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_fader = WimiFader.new()
	_fader.layer = layer
	add_child(_fader)
	_still = TextureRect.new()
	_still.set_anchors_preset(Control.PRESET_FULL_RECT)
	_still.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_still.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_still.visible = false
	_fader.add_child(_still)
	_fader.move_child(_still, 0)
	_box = VBoxContainer.new()
	_box.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_box.offset_top = -64.0
	_box.offset_bottom = -64.0
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.visible = false
	_fader.add_child(_box)
	status_label = Label.new()
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED # it is given its text translated
	status_label.visible = false
	_box.add_child(status_label)
	bar = ProgressBar.new()
	bar.custom_minimum_size = Vector2(360, 12)
	bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	bar.show_percentage = false
	bar.max_value = 1.0
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.add_child(bar)
	_loads = WimiScenePreloader.new()
	add_child(_loads)
	_teardown = WimiSceneTeardown.new()
	add_child(_teardown)
	set_process(false)


## Starts loading `path` and swaps it in when ready, with `status` over the bar.
## Supersedes any change still in flight.
func change_scene(path: String, status: String = "") -> void:
	_begin(path, status, false)


## The first of the two steps of a change every peer makes together: covers the
## screen and loads `path`, and leaves it there. `prepared` tells it is loaded;
## enter() puts it in. Supersedes any change still in flight.
func prepare(path: String, status: String = "") -> void:
	_begin(path, status, true)


## The second step: the prepared scene is in the tree, its _ready() run, before this
## returns. A load that isn't done by then is waited for, with the window still.
## False when nothing is prepared, or (with `path`) something else is: a newer change
## was made meanwhile.
func enter(path: String = "") -> bool:
	if not _waits_for_enter or not (_step == Step.LOADING or _step == Step.PREPARED):
		return false
	if not path.is_empty() and path != _path:
		return false
	_swap(_loads.wait(_path) as PackedScene, true)
	return true


## Abandons a change still loading; the current scene stays.
func cancel() -> void:
	_token += 1
	_loads.release(_path)
	_path = ""
	_lift()


## Whether a change is in flight (its scene isn't in yet).
func is_loading() -> bool:
	return _step != Step.IDLE and _step != Step.COVERED


## Whether the screen is covered: from the moment a change is asked for until the
## cover starts to lift.
func is_covering() -> bool:
	return _step != Step.IDLE


## Whether the new scene is in and keeps the cover.
func is_held() -> bool:
	return _held


## For the new scene, from its _ready(): the cover stays until release_cover(), or for
## `limit` seconds (below 0: `hold_limit`). False when there is no cover to hold (the
## scene was opened some other way).
func hold_cover(limit: float = -1.0) -> bool:
	if _step != Step.SWAPPING and _step != Step.COVERED:
		return false
	_held = true
	_hold_until = Time.get_ticks_msec() + int((hold_limit if limit < 0.0 else limit) * 1000.0)
	bar.indeterminate = true # how far along the scene is, only the scene knows
	return true


## The scene is ready to be seen.
func release_cover() -> void:
	_held = false
	if _step == Step.COVERED and _faded:
		_lift()


## The line of text over the bar, already translated ("" for none). It goes with the
## cover.
func set_status(text: String) -> void:
	status_label.text = text
	status_label.visible = not text.is_empty()


## Starts loading `path` in the background without changing to it (a later
## change_scene() of the same path finishes sooner).
func warm(path: String) -> void:
	_set_up_loads()
	if ResourceLoader.exists(path):
		_loads.request(path, "PackedScene")


func _set_up_loads() -> void:
	_loads.use_sub_threads = use_sub_threads
	_loads.min_load_msec = min_load_msec
	_loads.load_first = load_first


func _begin(path: String, status: String, waits_for_enter: bool) -> void:
	if not ResourceLoader.exists(path):
		push_warning("WimiSceneLoader: no scene at %s" % path)
		failed.emit(path)
		return
	_token += 1
	if path != _path:
		_loads.release(_path)
	_path = path
	_waits_for_enter = waits_for_enter
	_held = false
	_set_up_loads()
	_loads.request(path, "PackedScene")
	_step = Step.LOADING
	set_status(status)
	bar.value = 0.0
	bar.indeterminate = false
	bar.visible = show_progress
	_box.visible = true
	if leave_at_once:
		_keep_a_still()
		_drop_old()
	_cover(_token)
	set_process(true)


## Fades out from however covered the screen is already. With the old scene gone and no
## still of it there is nothing to fade from.
func _cover(token: int) -> void:
	var left := 1.0 - _fader.cover()
	_faded = left <= 0.0
	if fade_time <= 0.0 or _faded or (leave_at_once and not _still.visible):
		_fader.set_cover(1.0, fade_color)
		_faded = true
		return
	await _fader.fade_out(fade_time * left, fade_color)
	if token == _token:
		_faded = true


func _process(_delta: float) -> void:
	match _step:
		Step.LOADING:
			_poll()
		Step.COVERED:
			if _held and Time.get_ticks_msec() > _hold_until:
				push_warning("WimiSceneLoader: %s never said it was ready; its cover lifts anyway" % _path)
				_held = false
			if _faded and not _held:
				_lift()


func _poll() -> void:
	var state := _loads.state(_path)
	if state == WimiScenePreloader.State.FAILED:
		_fail()
		return
	var fraction := _loads.progress(_path)
	bar.value = fraction
	progressed.emit(fraction)
	if state != WimiScenePreloader.State.READY or _step != Step.LOADING:
		return
	if _waits_for_enter:
		_step = Step.PREPARED
		prepared.emit(_path)
	elif _faded or leave_at_once:
		_swap(_loads.get_loaded(_path) as PackedScene, leave_at_once)


## Puts the loaded scene in; `now`, before this returns.
func _swap(packed: PackedScene, now: bool) -> void:
	var token := _token
	var path := _path
	if packed == null or not packed.can_instantiate():
		_fail()
		return
	_step = Step.SWAPPING
	_waits_for_enter = false
	var scene := packed.instantiate()
	_loads.release(path)
	var tree := get_tree()
	if now or teardown_budget_usec > 0:
		_drop_old()
		tree.root.add_child(scene)
		tree.current_scene = scene
		if token != _token: # its _ready() asked for another
			if leave_at_once:
				_drop_old()
			return
	else:
		tree.change_scene_to_node(scene)
		await tree.scene_changed
		if token != _token:
			return
	_step = Step.COVERED
	if _faded and not _held:
		_lift()
	finished.emit(scene, path)


## Takes the scene there is out of the tree, and frees it.
func _drop_old() -> void:
	var tree := get_tree()
	var old := tree.current_scene
	if old == null:
		return
	tree.current_scene = null
	old.get_parent().remove_child(old)
	if teardown_budget_usec > 0:
		_teardown.budget_usec = teardown_budget_usec
		_teardown.begin(old)
	else:
		old.queue_free()


## What was last on the screen, under the fade while it darkens.
func _keep_a_still() -> void:
	if fade_time <= 0.0 or _fader.cover() > 0.0 or DisplayServer.get_name() == "headless":
		return
	var image := get_viewport().get_texture().get_image()
	if image == null or image.is_empty():
		return
	_still.texture = ImageTexture.create_from_image(image)
	_still.visible = true


func _fail() -> void:
	var path := _path
	_token += 1
	_loads.release(path)
	_path = ""
	_lift()
	failed.emit(path)


func _lift() -> void:
	set_process(false)
	var covered := _step != Step.IDLE
	_step = Step.IDLE
	_held = false
	_waits_for_enter = false
	_box.visible = false
	_still.visible = false
	_still.texture = null
	if fade_time > 0.0:
		_fader.fade_in(fade_time)
	else:
		_fader.set_cover(0.0, fade_color)
	if covered:
		uncovered.emit()


func _input(_event: InputEvent) -> void:
	if block_input and is_covering():
		get_viewport().set_input_as_handled()
