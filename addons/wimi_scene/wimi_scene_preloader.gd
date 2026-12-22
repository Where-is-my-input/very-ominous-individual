class_name WimiScenePreloader
extends Node
## Loads scenes (or any resource) on a background thread ahead of need and hands them back, for
## a game that puts them in itself: a stage joining a running world, the next room, a boss.
##
##   preloader.request("res://levels/cave.tscn")      # starts the load, returns at once
##   if preloader.is_ready(path):                     # never blocks
##       add_child((preloader.get_loaded(path) as PackedScene).instantiate())
##   preloader.loaded.connect(func(path: String, res: Resource) -> void: ...)
##
## Unlike WimiSceneLoader nothing changes scene and nothing fades: the caller decides when what
## was loaded goes in, and what the game does while it waits. A loaded resource is kept (so it
## stays in Godot's resource cache) until release(path).
##
## `min_load_msec` makes every load report ready no sooner than that after it was asked for:
## a test can see what the game does when a load is slow.
##
## Scripts are loaded on the main thread first, a few per frame, and the thread gets the rest. A
## script compiled on the thread can stop the load for good, with no error (Godot 4.8): the
## thread compiles it with GDScript's one lock held, and a scene it preload()s is a task of
## its own. If another worker takes that task first, the thread waits for it without letting go of the
## lock, and the worker waits for the lock to compile that scene's scripts. The game stops too, once it
## needs the lock. It takes a busy PC. (A script built into a scene file is still compiled on the thread: give
## one that preloads scenes a file of its own.)
##
## Every load it starts is taken back from ResourceLoader, so nothing it let go of stays in
## Godot's resource cache: one let go of while its thread still runs is taken (and dropped) as
## it ends, a failed one at once, and those still running when the preloader is freed are
## taken as they end by a collector that outlives it (on the SceneTree's process_frame).

## `path` is loaded and ready (get_loaded(path)).
signal loaded(path: String, resource: Resource)
## Loading `path` failed, or there is nothing there.
signal failed(path: String)

## Load sub-resources on several threads. Off by default: the headless renderer can lose
## textures loaded that way.
@export var use_sub_threads := false
## Each load reports ready no sooner than this many milliseconds after it was asked for, even
## when it is done sooner (0: as soon as it is done). For testing a slow load.
@export var min_load_msec := 0

## How long the main thread loads scripts for in one frame, msec. A single script, with all it
## preloads, may take longer.
const SCRIPTS_FRAME_MSEC := 8
## How much of the progress the scripts are, when there are any to load.
const SCRIPTS_SHARE := 0.5

## What to load first for a path, each by itself: path -> the paths of scripts and scenes. A script
## brings all it preloads and names, in one frame, and that can be most of the game: with the biggest
## of what it brings named here, no frame is long. Only for speed: what isn't here comes anyway.
var load_first: Dictionary = {}

enum State { NONE, LOADING, READY, FAILED }

## path -> {"state": State, "resource": Resource, "since": msec, "progress": float,
##   "hint": the type asked for, "threaded": whether the thread has it,
##   "scripts": the paths still to load before that, "kept": the scripts loaded}
var _entries: Dictionary = {}
## Paths let go of while their thread was still loading: their result is taken and dropped.
var _dropped: Array[String] = []
var _progress: Array = []
## Loads let go of while running, by preloaders already freed: taken as they end.
static var _orphans: PackedStringArray = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_process(_busy())


## Starts loading `path` on a thread, unless it is already loading or loaded. False when there
## is nothing to load there (then `failed` is emitted).
func request(path: String, type_hint: String = "") -> bool:
	var entry: Dictionary = _entries.get(path, {})
	if not entry.is_empty() and entry["state"] != State.FAILED:
		return true
	if not ResourceLoader.exists(path, type_hint):
		push_warning("WimiScenePreloader: nothing to load at %s" % path)
		_entries[path] = _entry(State.FAILED)
		failed.emit(path)
		return false
	if _dropped.has(path):
		# Let go of while it was loading: its thread is still on it.
		_dropped.erase(path)
		_entries[path] = _entry(State.LOADING)
		_entries[path]["threaded"] = true
		set_process(true)
		return true
	entry = _entry(State.LOADING)
	entry["hint"] = type_hint
	entry["scripts"] = scripts_to_load(path)
	if not (entry["scripts"] as Array).is_empty():
		entry["scripts"] = _first_of(path) + (entry["scripts"] as Array[String])
	_entries[path] = entry
	set_process(true)
	return true if not (entry["scripts"] as Array).is_empty() else _start_thread(path, entry)


## The state of `path` (State.NONE when it was never asked for, or let go).
func state(path: String) -> State:
	_poll(path)
	var entry: Dictionary = _entries.get(path, {})
	return State.NONE if entry.is_empty() else entry["state"] as State


## Whether `path` is loaded and ready. Never blocks.
func is_ready(path: String) -> bool:
	return state(path) == State.READY


## Whether `path` was asked for and isn't ready yet.
func is_loading(path: String) -> bool:
	return state(path) == State.LOADING


## The resource loaded from `path`, or null while it isn't ready. Never blocks.
func get_loaded(path: String) -> Resource:
	if not is_ready(path):
		return null
	return _entries[path]["resource"] as Resource


## How much of `path` is loaded, 0..1 (1 once ready).
func progress(path: String) -> float:
	match state(path):
		State.READY:
			return 1.0
		State.LOADING:
			return float(_entries[path]["progress"])
	return 0.0


## Waits for `path` to finish loading, blocking the calling thread, and returns it (null if it
## fails). Asks for it first when nobody did. `min_load_msec` doesn't apply.
func wait(path: String, type_hint: String = "") -> Resource:
	if not request(path, type_hint):
		return null
	var entry: Dictionary = _entries[path]
	if entry["state"] == State.LOADING:
		if not entry["threaded"]:
			_end_threads()
			while not (entry["scripts"] as Array).is_empty():
				_load_next_script(entry)
			if not _start_thread(path, entry):
				return null
		if entry["resource"] == null:
			entry["resource"] = ResourceLoader.load_threaded_get(path)
		_finish(path, entry)
	return get_loaded(path)


## Lets go of `path`: what was loaded is no longer kept, and a load still running is dropped
## when it ends.
func release(path: String) -> void:
	var entry: Dictionary = _entries.get(path, {})
	if entry.is_empty():
		return
	if _on_thread(entry) and not _dropped.has(path):
		_dropped.append(path)
	_entries.erase(path)
	set_process(_busy())


## Lets go of everything.
func release_all() -> void:
	for path: String in _entries.keys():
		release(path)


## The paths asked for and not let go of.
func requested() -> PackedStringArray:
	return PackedStringArray(_entries.keys())


## The scripts `path` and what it is made of bring with them that aren't loaded yet: those a
## load of it would compile. (What the scripts preload comes with them.)
static func scripts_to_load(path: String) -> Array[String]:
	var found: Array[String] = []
	_find_scripts(path, found, {})
	return found


func _first_of(path: String) -> Array[String]:
	var first: Array[String] = []
	first.assign((load_first.get(path, []) as Array).filter(func(piece: String) -> bool: return not ResourceLoader.has_cached(piece)))
	return first


static func _find_scripts(path: String, found: Array[String], seen: Dictionary) -> void:
	if seen.has(path) or ResourceLoader.has_cached(path):
		return
	seen[path] = true
	match path.get_extension().to_lower():
		"gd":
			found.append(path)
		"tscn", "scn", "tres", "res":
			for dependency in ResourceLoader.get_dependencies(path):
				_find_scripts(_path_of(dependency), found, seen)


## A dependency is given as a path, or as "uid::type::path".
static func _path_of(dependency: String) -> String:
	if not dependency.contains("::"):
		return ResourceUID.ensure_path(dependency)
	var uid := ResourceUID.text_to_id(dependency.get_slice("::", 0))
	return ResourceUID.get_id_path(uid) if ResourceUID.has_id(uid) else dependency.get_slice("::", 2)


func _load_next_script(entry: Dictionary) -> void:
	var scripts: Array[String] = entry["scripts"]
	var kept: Array[Resource] = entry["kept"]
	var path: String = scripts.pop_front()
	kept.append(ResourceLoader.load(path))
	entry["progress"] = SCRIPTS_SHARE * kept.size() / (kept.size() + scripts.size())


## The scripts are loaded: the thread does the rest.
func _start_thread(path: String, entry: Dictionary) -> bool:
	if ResourceLoader.load_threaded_request(path, entry["hint"] as String, use_sub_threads) != OK:
		entry["state"] = State.FAILED
		failed.emit(path)
		return false
	entry["threaded"] = true
	return true


## Loads the scripts of the first load that still has some, for a part of the frame. Not while a
## thread is on another load: a script may preload what that one is loading, and the main thread
## would stand still for it.
func _load_scripts() -> void:
	for path: String in _entries.keys():
		var entry: Dictionary = _entries[path]
		if entry["state"] != State.LOADING or entry["threaded"]:
			continue
		if _any_on_thread():
			return
		var until := Time.get_ticks_msec() + SCRIPTS_FRAME_MSEC
		while not (entry["scripts"] as Array).is_empty() and Time.get_ticks_msec() < until:
			_load_next_script(entry)
		if (entry["scripts"] as Array).is_empty():
			_start_thread(path, entry)
		return


func _on_thread(entry: Dictionary) -> bool:
	return entry["state"] == State.LOADING and entry["threaded"] and entry["resource"] == null


func _any_on_thread() -> bool:
	return not _dropped.is_empty() or not _orphans.is_empty() or _entries.values().any(_on_thread)


## Waits for every load a thread is on, blocking.
func _end_threads() -> void:
	for path: String in _entries.keys():
		var entry: Dictionary = _entries[path]
		if _on_thread(entry):
			entry["resource"] = ResourceLoader.load_threaded_get(path)
			if entry["resource"] == null:
				entry["state"] = State.FAILED
				failed.emit(path)
	for path: String in _dropped + Array(_orphans):
		ResourceLoader.load_threaded_get(path)
	_dropped.clear()
	_orphans.clear()


func _process(_delta: float) -> void:
	_load_scripts()
	for path: String in _entries.keys():
		_poll(path)
	for path: String in _dropped.duplicate():
		if _take(path):
			_dropped.erase(path)
	set_process(_busy())


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		_hand_off()


## Freed: the loads still running (let go of or not) are handed to the collector that outlives it.
func _hand_off() -> void:
	for path: String in _entries.keys():
		var entry: Dictionary = _entries[path]
		if _on_thread(entry) and not _dropped.has(path):
			_dropped.append(path)
	_entries.clear()
	for path: String in _dropped:
		if not _take(path):
			_orphans.append(path)
	_dropped.clear()
	var tree := Engine.get_main_loop() as SceneTree
	var collect := Callable(WimiScenePreloader, &"_collect_orphans")
	if not _orphans.is_empty() and tree != null and not tree.process_frame.is_connected(collect):
		tree.process_frame.connect(collect)


## Takes each orphaned load that has ended; stops once none is left.
static func _collect_orphans() -> void:
	var left := PackedStringArray()
	for path: String in _orphans:
		if not _take(path):
			left.append(path)
	_orphans = left
	var tree := Engine.get_main_loop() as SceneTree
	var collect := Callable(WimiScenePreloader, &"_collect_orphans")
	if _orphans.is_empty() and tree != null and tree.process_frame.is_connected(collect):
		tree.process_frame.disconnect(collect)


## Takes the load of `path` back from ResourceLoader once its thread is done, and drops it: true
## when there is nothing left to take (done, failed or unknown), false while it still runs.
static func _take(path: String, status: int = -1) -> bool:
	if status < 0:
		status = ResourceLoader.load_threaded_get_status(path)
	match status:
		ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			return false
		ResourceLoader.THREAD_LOAD_LOADED, ResourceLoader.THREAD_LOAD_FAILED:
			ResourceLoader.load_threaded_get(path)
	return true


func _poll(path: String) -> void:
	var entry: Dictionary = _entries.get(path, {})
	if entry.is_empty() or entry["state"] != State.LOADING:
		return
	if not entry["threaded"]:
		return
	if entry["resource"] == null:
		var status := ResourceLoader.load_threaded_get_status(path, _progress)
		match status:
			ResourceLoader.THREAD_LOAD_IN_PROGRESS:
				var before := SCRIPTS_SHARE if not (entry["kept"] as Array).is_empty() else 0.0
				entry["progress"] = before + (1.0 - before) * (float(_progress[0]) if not _progress.is_empty() else 0.0)
				return
			ResourceLoader.THREAD_LOAD_LOADED:
				entry["resource"] = ResourceLoader.load_threaded_get(path)
			_:
				# A failed load is taken back too, so ResourceLoader lets go of it.
				_take(path, status)
				entry["state"] = State.FAILED
				failed.emit(path)
				return
	if entry["resource"] == null:
		entry["state"] = State.FAILED
		failed.emit(path)
		return
	entry["progress"] = 1.0
	if Time.get_ticks_msec() - int(entry["since"]) < min_load_msec:
		return
	_finish(path, entry)


func _finish(path: String, entry: Dictionary) -> void:
	if entry["resource"] == null:
		entry["state"] = State.FAILED
		failed.emit(path)
		return
	entry["state"] = State.READY
	entry["progress"] = 1.0
	(entry["kept"] as Array).clear() # what was loaded has them
	loaded.emit(path, entry["resource"])


func _entry(state_now: State) -> Dictionary:
	var scripts: Array[String] = []
	var kept: Array[Resource] = []
	return {"state": state_now, "resource": null, "since": Time.get_ticks_msec(), "progress": 0.0,
			"hint": "", "threaded": false, "scripts": scripts, "kept": kept}


func _busy() -> bool:
	if not _dropped.is_empty():
		return true
	for entry: Dictionary in _entries.values():
		if entry["state"] == State.LOADING:
			return true
	return false
