# wimi_scene

Scene flow: loading, fading, tearing down, splash.

## WimiSceneLoader

Register it as an autoload, e.g. `SceneLoader`.

```gdscript
SceneLoader.change_scene("res://levels/2.tscn", tr("Loading..."))   # fade out, threaded load, swap, fade in
SceneLoader.progressed.connect(func(f: float) -> void: bar.value = f)
var scene: Node = (await SceneLoader.finished)[0]
```

- Exports: `fade_time`, `fade_color`, `show_progress` (built-in bar),
  `use_sub_threads`, `teardown_budget_usec`, `layer`, and those below.
- Signals: `finished(scene, path)`, `failed(path)`, `progressed(fraction)`,
  `prepared(path)`, `uncovered` (the cover starts to lift).
- A newer `change_scene()`, `prepare()` or `cancel()` supersedes one still loading,
  and nothing of the older load is left behind.
- The load runs during the fade out, so the fade costs time only when the load is
  shorter than it.
- `set_status(text)`: a line over the bar, given translated. `status_label` and `bar`
  are there to restyle.
- `warm(path)` starts loading early (the scripts, a part of each frame, on the main thread).
- With `teardown_budget_usec > 0`, the old scene is freed a piece per frame
  (WimiSceneTeardown) instead of in one long frame.
- `leave_at_once`: the old scene leaves the tree in the call that asks for the change,
  under a still of it that fades, rather than when the new one goes in. Then `cancel()`
  and `failed` leave no scene at all: change to another.
- `block_input`: no button, menu or `_unhandled_input()` under the cover gets a press.
  An `_input()` before the loader's still does; make the loader the first autoload for
  the others' to go on hearing them (they are called last to first).
- `min_load_msec`: a load is never done sooner, for testing a slow one.

**A scene that goes on building itself** after its `_ready()` keeps the cover:

```gdscript
func _ready() -> void:
	SceneLoader.hold_cover()          # false when there is no cover (the scene opened alone)
	SceneLoader.set_status(tr("Building the city..."))
	await _build()
	SceneLoader.release_cover()
```

Past `hold_limit` seconds (or `hold_cover(seconds)`) the cover lifts by itself, with a
warning in the log. `is_covering()`, `is_held()` and `is_loading()` tell where it is.
Building over several frames keeps the window answering and the bar moving.

**Peers that change scene together.** What the host spawns or calls in a scene a guest
hasn't got yet is lost, so a guest can't just load at its own pace. In two steps:

```gdscript
@rpc("authority", "call_local", "reliable")
func load_level(path: String) -> void:
	SceneLoader.prepare(path, tr("Loading..."))        # covered, loading

func _on_prepared(path: String) -> void:               # SceneLoader.prepared
	if multiplayer.is_server():
		enter_level.rpc(path)

@rpc("authority", "call_local", "reliable")
func enter_level(path: String) -> void:
	SceneLoader.enter(path)                            # in the tree before this returns
```

The host's calls arrive in order, so everything it sends about the new scene comes after
that scene is in, and no guest is in it before the host. A guest whose own load isn't done
when `enter()` comes waits for the rest inside the call, its window still. `enter()` is
false, and does nothing, once a newer change was made.

## WimiScenePreloader

Loads scenes (or any resource) on a thread ahead of need and hands them back,
for a game that puts them in itself: a stage joining a running world, the next
room. Nothing changes scene and nothing fades.

```gdscript
preloader.request("res://levels/cave.tscn")    # returns at once
if preloader.is_ready(path):                   # never blocks
	add_child((preloader.get_loaded(path) as PackedScene).instantiate())
```

- `state(path)`, `is_loading(path)`, `progress(path)`, `requested()`.
- `wait(path)` blocks until it is loaded.
- Scripts are loaded on the main thread first, one after another for a part of each frame,
  and the thread gets the rest, for WimiSceneLoader too. Godot 4.8 can stop a threaded load for
  good, with no error, when a script compiled on the thread `preload()`s a scene with a script
  of its own (the script's header says how; seen on busy PCs). So one script with all it
  preloads is one frame: a script that preloads much makes a long one. A script built into a
  scene file still compiles on the thread: give one that preloads scenes a file of its own.
- `WimiScenePreloader.scripts_to_load(path)`: the scripts that would be.
- `load_first` (WimiSceneLoader has it too): path -> the scripts or scenes to load before the
  others, each by itself, so that no frame is long: `{"res://levels/city.tscn":
  ["res://cars/car.gd", "res://city/streets.gd"]}`. Only for speed: what isn't named comes
  anyway, with the script that needs it.
- What it loaded is kept (in the resource cache too) until `release(path)` or
  `release_all()`.
- Nothing it let go of stays loaded: every load it started is taken back from
  `ResourceLoader` (a failed one at once, one let go of while running as it
  ends), and loads still running when the preloader is freed are taken as they
  end by a collector on the SceneTree's `process_frame` that outlives it.
- Check a state once and branch on it: each call polls, so `is_ready()` then
  `state()` can see a load finish between them.
- Signals: `loaded(path, resource)`, `failed(path)`.
- Exports: `use_sub_threads` (off: the headless renderer can lose textures
  loaded on sub-threads), `min_load_msec` (a load is never ready sooner: for
  testing what a game does while a load is slow).

## WimiFader (CanvasLayer)

`await fade_out(0.3)`, `fade_in(0.3)`, `set_cover(alpha)`, `flash(color, alpha, s, rise)`.

- `rise` (default 0, there at once): seconds the flash takes to reach `alpha` before it fades. `flash_strength()` is how strong it is now.
- It never blocks input.
- `fade_ease` (default in-out) sets the easing of every fade; a game that wants a fade-in that starts fast sets `Tween.EASE_OUT`.
- With `fade_in_on_scene_change`, every `SceneTree.scene_changed` fades in by
  itself, so existing `change_scene_to_file()` calls get a transition for free.

## WimiSceneTeardown

`begin(scene)` frees a detached scene leaves-first within `budget_usec` per
frame.

- Before freeing, it cuts every connection made from outside the scene (the
  tree, autoloads, the rest of the game, servers, resources) to its nodes. It
  asks the scene's own nodes, so a piece of a running world (a stage) leaves
  without paying for the whole world.
- Nodes may define `release_step() -> bool` to release costly data in pieces.
- Use `is_busy()`, `fraction()` and `finish_now()` to track or force it.

## WimiSplash (Control)

Shows `slides` (textures) one after another: fade in, hold, fade out. Then it
changes to `next_scene`, or just emits `finished`.

- Any key, click or pad button skips the current slide.
- With `skip_all`, a press skips the whole splash.
- For the studio logo, use `addons/wimi_branding/wimi_studio_splash.tscn`.
