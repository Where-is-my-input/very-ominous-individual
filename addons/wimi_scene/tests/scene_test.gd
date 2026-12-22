extends WimiTestCase

const TARGET := "res://addons/wimi_scene/tests/fixtures/loader_target.tscn"
const HOLDER := "res://addons/wimi_scene/tests/fixtures/loader_holder.tscn"
const HOLDER_SCRIPT := "res://addons/wimi_scene/tests/fixtures/loader_holder.gd"


func test_fader_fades_and_flashes() -> void:
	var fader: WimiFader = add_node(WimiFader.new())
	check_eq(fader.cover(), 0.0, "starts clear")
	await fader.fade_out(0.0)
	check_eq(fader.cover(), 1.0, "fade_out(0) covers at once")
	await fader.fade_in(0.05)
	check_eq(fader.cover(), 0.0, "fade_in ends clear")
	fader.set_cover(0.5)
	check_near(fader.cover(), 0.5, 0.001, "set_cover sets the opacity")
	fader.flash(Color.RED, 0.8, 0.05)
	await tree.create_timer(0.15).timeout
	check(true, "a flash decays without errors")


func test_a_flash_is_there_at_once_or_rises() -> void:
	var fader: WimiFader = add_node(WimiFader.new())
	check_eq(fader.flash_strength(), 0.0, "no flash yet")
	fader.flash(Color.RED, 0.8, 0.05)
	check_near(fader.flash_strength(), 0.8, 0.001, "there at once")
	check(await wait_until(func() -> bool: return fader.flash_strength() == 0.0, 2.0), "and gone by itself")
	fader.flash(Color.GOLD, 0.4, 0.2, 0.2)
	check_eq(fader.flash_strength(), 0.0, "with a rise it starts from nothing")
	var seen := {"most": 0.0}
	check(await wait_until(func() -> bool:
		seen["most"] = maxf(float(seen["most"]), fader.flash_strength())
		return float(seen["most"]) > 0.0 and fader.flash_strength() == 0.0, 3.0), "climbs, then goes too")
	check_between(seen["most"], 0.05, 0.4001, "never over the strength asked")
	check_eq(fader.cover(), 0.0, "the cover is not touched")


func test_fader_ease_and_scene_change_fade() -> void:
	var fader: WimiFader = WimiFader.new()
	check_eq(fader.fade_ease, Tween.EASE_IN_OUT, "the easing defaults to in-out")
	fader.fade_ease = Tween.EASE_OUT
	fader.fade_in_on_scene_change = true
	add_node(fader)
	fader.set_cover(1.0)
	fader.fade_in(0.4)
	# The fade's own clock is stepped by hand to a quarter of it, so a slow
	# frame can neither leave it at its start nor run it to its end.
	fader._tween.pause()
	fader._tween.custom_step(0.1)
	check_between(fader.cover(), 0.01, 0.99, "the fade is under way")
	check_near(fader.cover(), 1.0 - sin(0.25 * PI * 0.5), 0.01, "with the ease that was set: quick first (in-out would be at 0.85)")
	fader._tween.play()
	await fader.fade_finished
	check_eq(fader.cover(), 0.0, "it ends clear with an ease set")
	fader._on_scene_changed()
	check_eq(fader.cover(), 1.0, "a scene change starts from the cover")
	await fader.fade_finished
	check_eq(fader.cover(), 0.0, "and fades back in by itself")


func test_teardown_frees_over_frames_and_cuts_signals() -> void:
	var teardown: WimiSceneTeardown = add_node(WimiSceneTeardown.new())
	var world := Node.new()
	for i in 40:
		var branch := Node.new()
		world.add_child(branch)
		for j in 20:
			branch.add_child(Node.new())
	tree.root.add_child(world)
	var listener := world.get_child(0)
	tree.process_frame.connect(listener.get_index)
	teardown.begin(world)
	check(not world.is_inside_tree(), "begin takes the scene out of the tree")
	check(not tree.process_frame.is_connected(listener.get_index), "connections from the tree are cut")
	teardown.set_process(false)
	teardown.free_some(1)
	check(teardown.is_busy(), "a tiny budget leaves work for later frames")
	check(teardown.fraction() < 1.0, "fraction shows it is not done")
	teardown.set_process(true)
	check(await wait_until(func() -> bool: return not teardown.is_busy(), 5.0), "it finishes over the frames")
	check(not is_instance_valid(world), "the scene is freed")
	check_eq(teardown.fraction(), 1.0, "fraction is 1 when done")


func test_teardown_cuts_only_what_reaches_in_from_outside() -> void:
	var teardown: WimiSceneTeardown = add_node(WimiSceneTeardown.new())
	var outside: Node = add_node(Node.new())
	var resource := Resource.new()
	var world := Node.new()
	var inner := Node.new()
	world.add_child(inner)
	tree.root.add_child(world)
	outside.renamed.connect(inner.get_index)
	resource.changed.connect(inner.get_index)
	inner.renamed.connect(world.get_index)
	teardown.set_process(false)
	teardown.begin(world)
	check(not outside.renamed.is_connected(inner.get_index), "a connection from a node elsewhere in the game is cut")
	check(not resource.changed.is_connected(inner.get_index), "a connection from a resource is cut")
	check(inner.renamed.is_connected(world.get_index), "a connection inside the scene stays")
	teardown.finish_now()
	check(not is_instance_valid(world), "finish_now frees it")


func test_loader_changes_scene() -> void:
	var loader := WimiSceneLoader.new()
	loader.fade_time = 0.0
	add_node(loader)
	var progress := {"seen": false}
	loader.progressed.connect(func(_f: float) -> void: progress["seen"] = true)
	var result := {"scene": null}
	loader.finished.connect(func(scene: Node, _path: String) -> void: result["scene"] = scene)
	loader.change_scene(TARGET)
	check(await wait_until(func() -> bool: return result["scene"] != null, 10.0), "finished arrives")
	var scene: Node = result["scene"]
	check(scene != null and scene.name == "LoaderTarget", "the new scene is the one asked for")
	check(tree.current_scene == scene, "it is the current scene")
	check(progress["seen"], "progress was reported")
	if scene != null:
		tree.current_scene = null
		scene.queue_free()


func test_loader_reports_missing_scene() -> void:
	var loader := WimiSceneLoader.new()
	loader.fade_time = 0.0
	add_node(loader)
	var failed := {"path": ""}
	loader.failed.connect(func(path: String) -> void: failed["path"] = path)
	loader.change_scene("res://does/not/exist.tscn")
	check(await wait_until(func() -> bool: return failed["path"] != "", 2.0), "failed is emitted for a missing scene")


## A loader without a fade, and its signals as they come.
func _loader(heard: Array) -> WimiSceneLoader:
	var loader := WimiSceneLoader.new()
	loader.fade_time = 0.0
	add_node(loader)
	loader.prepared.connect(func(path: String) -> void: heard.append("prepared " + path.get_file()))
	loader.finished.connect(func(scene: Node, _path: String) -> void: heard.append("finished " + scene.name))
	loader.uncovered.connect(func() -> void: heard.append("uncovered"))
	return loader


func _current() -> String:
	return "" if tree.current_scene == null else String(tree.current_scene.name)


func _leave_no_scene() -> void:
	if tree.current_scene != null:
		tree.current_scene.free()


func test_a_scene_holds_the_cover_until_it_is_ready() -> void:
	var heard: Array = []
	var loader := _loader(heard)
	(load(HOLDER_SCRIPT) as GDScript).set("loader", loader)
	check(not loader.hold_cover(), "with no cover there is nothing to hold")
	loader.release_cover()
	check_eq(heard, [], "nor to let go of")
	loader.change_scene(HOLDER, "Loading")
	check(loader.is_covering(), "covered from the start")
	check(loader.status_label.is_visible_in_tree() and loader.status_label.text == "Loading", "with the text")
	check(loader.bar.is_visible_in_tree(), "and the bar")
	check(await wait_until(func() -> bool: return _current() == "LoaderHolder", 10.0), "the scene is in")
	await frames(10)
	check_eq(heard, ["finished LoaderHolder"], "but not on show")
	check(loader.is_covering() and loader.is_held() and not loader.is_loading(), "it holds the cover")
	check_eq(loader.status_label.text, "Building", "and says what for")
	tree.current_scene.call("built")
	check_eq(heard, ["finished LoaderHolder", "uncovered"], "until it is ready")
	check(not loader.is_covering() and not loader.status_label.is_visible_in_tree() and not loader.bar.is_visible_in_tree(), "all of it gone")
	_leave_no_scene()


func test_a_cover_held_too_long_lifts() -> void:
	var heard: Array = []
	var loader := _loader(heard)
	loader.hold_limit = 0.3
	(load(HOLDER_SCRIPT) as GDScript).set("loader", loader)
	loader.change_scene(HOLDER)
	check(await wait_until(func() -> bool: return _current() == "LoaderHolder", 10.0), "the scene is in")
	var began := Time.get_ticks_msec()
	check(loader.is_covering(), "covered")
	check(await wait_until(func() -> bool: return heard.has("uncovered"), 3.0), "nobody is left behind it")
	check_ge(Time.get_ticks_msec() - began, 200, "but not before the limit")
	_leave_no_scene()


func test_two_steps_put_the_scene_in_within_the_call() -> void:
	var heard: Array = []
	var loader := _loader(heard)
	check(not loader.enter(), "nothing to enter yet")
	loader.prepare(TARGET, "Loading")
	check(await wait_until(func() -> bool: return heard.has("prepared loader_target.tscn"), 10.0), "it is loaded")
	await frames(5)
	check_eq(_current(), "", "and waits")
	check(loader.is_covering() and loader.is_loading(), "covered")
	check(not loader.enter("res://another.tscn"), "another scene's word is not for it")
	check(loader.enter(TARGET), "told to enter")
	check_eq(_current(), "LoaderTarget", "it is in before the call returns")
	check(tree.current_scene != null and tree.current_scene.is_node_ready(), "and ready")
	check_eq(heard, ["prepared loader_target.tscn", "uncovered", "finished LoaderTarget"], "and on show")
	check(not loader.enter(TARGET), "once")
	# Told before it is loaded: it waits for the rest.
	_leave_no_scene()
	loader.min_load_msec = 60000
	loader.prepare(TARGET)
	check(loader.enter(TARGET) and _current() == "LoaderTarget", "in before the call returns all the same")
	_leave_no_scene()


func test_a_newer_change_wins() -> void:
	var heard: Array = []
	var loader := _loader(heard)
	(load(HOLDER_SCRIPT) as GDScript).set("loader", loader)
	loader.min_load_msec = 200
	loader.change_scene(HOLDER)
	await frames(2)
	loader.prepare(HOLDER)
	await frames(2)
	loader.change_scene(TARGET)
	check(not loader.enter(HOLDER), "the older one can't go in any more")
	check(not loader.enter(), "nor the newer one early")
	check(await wait_until(func() -> bool: return heard.has("uncovered"), 10.0), "the newer one is in")
	check_eq([_current(), heard], ["LoaderTarget", ["uncovered", "finished LoaderTarget"]], "alone")
	await tree.create_timer(0.4).timeout
	check_eq([_current(), heard.size()], ["LoaderTarget", 2], "and stays")
	check_eq(ResourceLoader.load_threaded_get_status(HOLDER), ResourceLoader.THREAD_LOAD_INVALID_RESOURCE, "nothing is left of the other load")
	# While the scene in holds the cover, too.
	loader.min_load_msec = 0
	loader.change_scene(HOLDER)
	check(await wait_until(func() -> bool: return loader.is_held(), 10.0), "one that holds the cover")
	loader.change_scene(TARGET)
	check(not loader.is_held(), "holds it no longer")
	check(await wait_until(func() -> bool: return _current() == "LoaderTarget" and not loader.is_covering(), 10.0), "the newer one is in and on show")
	_leave_no_scene()


func test_the_old_scene_can_leave_at_once() -> void:
	var old := Node.new()
	tree.root.add_child(old)
	tree.current_scene = old
	var loader := _loader([])
	loader.min_load_msec = 200
	loader.change_scene(TARGET)
	check(old.is_inside_tree(), "by default it stays until the next one is in")
	loader.cancel()
	check(tree.current_scene == old and not loader.is_covering(), "and after a change called off")
	loader.leave_at_once = true
	loader.change_scene(TARGET)
	check(not old.is_inside_tree() and tree.current_scene == null, "or leaves in the call")
	check(await wait_until(func() -> bool: return _current() == "LoaderTarget", 10.0), "the next one comes when it is loaded")
	check(not is_instance_valid(old), "the old one is freed")
	_leave_no_scene()


func test_nothing_under_the_cover_can_be_pressed() -> void:
	var loader := _loader([])
	loader.block_input = true
	loader.min_load_msec = 60000
	var pressed: Array = []
	var button := Button.new()
	button.size = Vector2(200, 100)
	button.pressed.connect(func() -> void: pressed.append(true))
	add_node(button)
	button.grab_focus()
	loader.prepare(TARGET)
	await _press_all(button)
	check_eq(pressed.size(), 0, "neither by its key nor by the mouse")
	loader.cancel()
	await _press_all(button)
	check_eq(pressed.size(), 2, "both again once it is lifted")


func _press_all(button: Button) -> void:
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.position = button.get_global_rect().get_center()
	click.global_position = click.position
	var key := InputEventKey.new()
	key.keycode = KEY_ENTER
	key.physical_keycode = KEY_ENTER
	for event: InputEvent in [click, key]:
		for down: bool in [true, false]:
			event.set("pressed", down)
			tree.root.push_input(event.duplicate(), true)
			await frames(2)


func test_preloader_loads_on_a_thread_and_hands_it_back() -> void:
	var preloader: WimiScenePreloader = add_node(WimiScenePreloader.new())
	var seen := {"path": ""}
	preloader.loaded.connect(func(path: String, _resource: Resource) -> void: seen["path"] = path)
	check_eq(preloader.state(TARGET), WimiScenePreloader.State.NONE, "nothing is asked for at first")
	check(preloader.get_loaded(TARGET) == null, "nothing is handed back before it is asked for")
	check(preloader.request(TARGET), "request starts the load")
	check(await wait_until(func() -> bool: return preloader.is_ready(TARGET), 10.0), "it gets ready")
	var packed := preloader.get_loaded(TARGET) as PackedScene
	check(packed != null, "get_loaded hands back the scene")
	if packed != null:
		var node := packed.instantiate()
		check_eq(String(node.name), "LoaderTarget", "the scene handed back is the one asked for")
		node.free()
	check_eq(seen["path"], TARGET, "loaded is emitted")
	check_eq(preloader.progress(TARGET), 1.0, "progress is 1 once ready")
	check(preloader.request(TARGET) and preloader.is_ready(TARGET), "asking again keeps what is loaded")
	check_has(preloader.requested(), TARGET, "requested() lists it")
	preloader.release(TARGET)
	check_eq(preloader.state(TARGET), WimiScenePreloader.State.NONE, "release lets go of it")
	check(preloader.get_loaded(TARGET) == null, "nothing is handed back once let go")


func test_preloader_slow_load_and_wait() -> void:
	var preloader: WimiScenePreloader = add_node(WimiScenePreloader.new())
	preloader.min_load_msec = 300
	var started := Time.get_ticks_msec()
	preloader.request(TARGET)
	await frames(2)
	check(not preloader.is_ready(TARGET) and preloader.is_loading(TARGET),
			"with min_load_msec, a load isn't ready at once")
	check(await wait_until(func() -> bool: return preloader.is_ready(TARGET), 5.0), "it gets ready")
	check_ge(Time.get_ticks_msec() - started, 290, "no sooner than min_load_msec")
	preloader.release(TARGET)
	var waited := preloader.wait(TARGET) as PackedScene
	check(waited != null and preloader.is_ready(TARGET), "wait blocks until it is loaded, whatever min_load_msec")
	preloader.release_all()
	check(preloader.requested().is_empty(), "release_all lets go of everything")


func test_preloader_reports_missing() -> void:
	var preloader: WimiScenePreloader = add_node(WimiScenePreloader.new())
	var failed := {"path": ""}
	preloader.failed.connect(func(path: String) -> void: failed["path"] = path)
	check(not preloader.request("res://does/not/exist.tscn"), "request is false for nothing there")
	check_eq(failed["path"], "res://does/not/exist.tscn", "failed is emitted")
	check_eq(preloader.state("res://does/not/exist.tscn"), WimiScenePreloader.State.FAILED, "its state is FAILED")
	check(preloader.wait("res://does/not/exist.tscn") == null, "wait hands back nothing")


func test_preloader_leaves_nothing_cached_once_gone() -> void:
	check(await wait_until(_target_gone, 5.0),
			"the scene isn't loading nor cached to start with")
	# Let go of while its thread runs, then the preloader is freed at once.
	var dropping := WimiScenePreloader.new()
	tree.root.add_child(dropping)
	check(dropping.request(TARGET), "a load starts")
	dropping.release(TARGET)
	dropping.free()
	check(await wait_until(_target_gone, 5.0),
			"a load let go of and left running by a freed preloader leaves nothing loading or cached")
	# Still asked for (not let go of) when the preloader is freed.
	var leaving := WimiScenePreloader.new()
	tree.root.add_child(leaving)
	leaving.request(TARGET)
	leaving.free()
	check(await wait_until(_target_gone, 5.0),
			"a load still asked for when the preloader is freed leaves nothing loading or cached")
	# Let go of while running, with the preloader still there.
	var kept: WimiScenePreloader = add_node(WimiScenePreloader.new())
	kept.request(TARGET)
	kept.release(TARGET)
	check(await wait_until(_target_gone, 5.0),
			"a load let go of while running is dropped as it ends, nothing left cached")


## ResourceLoader holds no load of the scene and doesn't have it cached.
func _target_gone() -> bool:
	return (ResourceLoader.load_threaded_get_status(TARGET) == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE
			and not ResourceLoader.has_cached(TARGET))


func test_preloader_takes_back_a_failed_load() -> void:
	var broken := temp_dir().path_join("broken.tscn")
	var file := FileAccess.open(broken, FileAccess.WRITE)
	file.store_string("[gd_scene format=3]\n\n[node name=\"Broken\" type=\"Node\" parent=\"nowhere\"\n")
	file.close()
	var preloader: WimiScenePreloader = add_node(WimiScenePreloader.new())
	preloader.request(broken)
	check(await wait_until(func() -> bool: return preloader.state(broken) == WimiScenePreloader.State.FAILED, 5.0),
			"a scene that can't be read fails")
	check_eq(ResourceLoader.load_threaded_get_status(broken), ResourceLoader.THREAD_LOAD_INVALID_RESOURCE,
			"the failed load is taken back from ResourceLoader")


## A script compiled on the thread can stop the load for good, so none is: by the time the thread
## has the scene, its scripts are loaded, those of the scenes in it too, and what they preload.
func test_preloader_loads_the_scripts_before_the_thread_starts() -> void:
	var made := _scene_with_scripts("made")
	check_eq(WimiScenePreloader.scripts_to_load(made["nest"]), [made["script"]] as Array[String], "the script of a scene in the scene is found")
	var preloader: WimiScenePreloader = add_node(WimiScenePreloader.new())
	check(preloader.request(made["nest"]), "request starts the load")
	check(not _is_on_thread(made["nest"]) and preloader.is_loading(made["nest"]), "the thread waits for the scripts")
	check(await wait_until(func() -> bool: return _is_on_thread(made["nest"]) or preloader.is_ready(made["nest"]), 5.0), "then it has the scene")
	for piece: String in ["script", "part", "part_script"]:
		check(ResourceLoader.has_cached(made[piece]), "the %s was loaded before that" % piece)
	check(await wait_until(func() -> bool: return preloader.is_ready(made["nest"]), 5.0), "it gets ready")
	var packed := preloader.get_loaded(made["nest"]) as PackedScene
	var nest: Node = add_node(packed.instantiate())
	check(nest.has_node("Scripted/Part"), "whole, and its script runs")
	check_eq(WimiScenePreloader.scripts_to_load(made["nest"]), [] as Array[String], "with nothing left to load")
	# As an exported game has its scenes: binary.
	var binary := temp_dir().path_join("binary.scn")
	check_eq(ResourceSaver.save(load(made["scene"]) as PackedScene, binary), OK, "a scene saved as binary")
	check_eq(WimiScenePreloader._path_of(ResourceLoader.get_dependencies(binary)[0]), made["script"], "names its script too")


func test_preloader_let_go_of_or_waited_for_before_the_thread_starts() -> void:
	var made := _scene_with_scripts("waited")
	var preloader: WimiScenePreloader = add_node(WimiScenePreloader.new())
	preloader.request(made["nest"])
	preloader.release(made["nest"])
	await frames(3)
	check(not _is_on_thread(made["nest"]) and not ResourceLoader.has_cached(made["script"]), "let go of before its scripts are loaded: nothing starts")
	# Another load is still on the thread when a script has to be loaded at once.
	preloader.request(TARGET)
	preloader.release(TARGET)
	preloader.request(made["nest"])
	var packed := preloader.wait(made["nest"]) as PackedScene
	check(packed != null and preloader.is_ready(made["nest"]), "wait() loads scripts and all")
	check(await wait_until(_target_gone, 5.0), "and leaves nothing of the load let go of")


func test_what_to_load_first_comes_a_piece_at_a_time() -> void:
	var made := _scene_with_scripts("pieces")
	var loader := _loader([])
	loader.fade_time = 0.0
	loader.load_first = {made["nest"]: [made["part_script"], made["part"]]}
	loader.warm(made["nest"])
	check_eq(loader._loads._entries[made["nest"]]["scripts"], [made["part_script"], made["part"], made["script"]] as Array[String], "what the game names first, then the rest")
	check(await wait_until(func() -> bool: return loader._loads.is_ready(made["nest"]), 5.0), "and it gets ready")
	loader._loads.release_all()


## Files of a scene ("nest") in which there is another ("scene") with a "script" that preloads a
## third, the "part", with a "part_script". New ones for each test: Godot keeps a script it has loaded.
func _scene_with_scripts(called: String) -> Dictionary:
	var at := temp_dir().path_join(called)
	var made := {"nest": at + "_nest.tscn", "scene": at + ".tscn", "script": at + ".gd", "part": at + "_part.tscn", "part_script": at + "_part.gd"}
	_write(made["part_script"], "extends Node\n")
	_write(made["part"], '[gd_scene load_steps=2 format=3]\n\n[ext_resource type="Script" path="%s" id="1"]\n\n[node name="Part" type="Node"]\nscript = ExtResource("1")\n' % made["part_script"])
	_write(made["script"], 'extends Node\nconst PART := preload("%s")\nfunc _ready() -> void:\n\tadd_child(PART.instantiate())\n' % made["part"])
	_write(made["scene"], '[gd_scene load_steps=2 format=3]\n\n[ext_resource type="Script" path="%s" id="1"]\n\n[node name="Scripted" type="Node"]\nscript = ExtResource("1")\n' % made["script"])
	_write(made["nest"], '[gd_scene load_steps=2 format=3]\n\n[ext_resource type="PackedScene" path="%s" id="1"]\n\n[node name="Nest" type="Node"]\n\n[node name="Scripted" parent="." instance=ExtResource("1")]\n' % made["scene"])
	return made


func _write(path: String, text: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()


func _is_on_thread(path: String) -> bool:
	return ResourceLoader.load_threaded_get_status(path) != ResourceLoader.THREAD_LOAD_INVALID_RESOURCE


func test_splash_runs_through_and_skips() -> void:
	var image := Image.create(8, 8, false, Image.FORMAT_RGBA8)
	image.fill(Color.WHITE)
	var splash := WimiSplash.new()
	splash.slides = [ImageTexture.create_from_image(image), ImageTexture.create_from_image(image)]
	splash.fade_time = 0.02
	splash.hold_time = 0.02
	var done := {"yes": false}
	splash.finished.connect(func() -> void: done["yes"] = true)
	add_node(splash)
	check(await wait_until(func() -> bool: return done["yes"], 3.0), "a splash with no next scene emits finished")
	var long := WimiSplash.new()
	long.slides = [ImageTexture.create_from_image(image)]
	long.hold_time = 30.0
	long.skip_all = true
	var skipped := {"yes": false}
	long.finished.connect(func() -> void: skipped["yes"] = true)
	add_node(long)
	await frames(2)
	var key := InputEventKey.new()
	key.keycode = KEY_SPACE
	key.pressed = true
	long._unhandled_input(key)
	check(await wait_until(func() -> bool: return skipped["yes"], 1.0), "a key press skips the whole splash")


func test_splash_taken_off_screen_stops_quietly() -> void:
	var image := Image.create(8, 8, false, Image.FORMAT_RGBA8)
	image.fill(Color.WHITE)
	var splash := WimiSplash.new()
	splash.slides = [ImageTexture.create_from_image(image)]
	splash.fade_time = 0.2
	splash.hold_time = 0.2
	splash.next_scene = "res://does/not/exist.tscn"
	var done := {"yes": false}
	splash.finished.connect(func() -> void: done["yes"] = true)
	add_node(splash)
	await frames(3)
	tree.root.remove_child(splash)
	await frames(40)
	check(not done["yes"], "a splash another scene replaced never finishes (nor changes scene)")
	splash.free()
