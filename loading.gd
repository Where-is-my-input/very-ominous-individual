extends WimiFader
## Autoload "Loading": gets ready what a run needs, so that starting one doesn't freeze a
## browser, and the black between the menu and the run.
## The shaders and the music are made before the menu is first seen, behind the page's own
## loading bar: each keeps a browser busy too long for any other moment. The rest loads
## while the menu is up, a little in every frame. (The game has one thread in a browser:
## what loads "in the background" there stops it just the same.)
## It is the first autoload, so that the others still hear what it keeps from the game.

const Music := preload("res://Scenes/music.gd")
const WORLD := "res://Scenes/world.tscn"
const SHADERS := "res://Scenes/shaders.tscn"
const OUT := 0.2 # seconds
const IN := 0.35
const SETTLES := 3 # frames drawn behind the black: the first ones are long
const AT_ONCE := 4000 # usec of a frame of the menu: past it, the rest waits for the next

## From the press on Start Game until the run is seen and goes on.
var isCovering := false
## What a run needs and isn't loaded yet, each after what it needs itself.
var waiting: Array[String] = []
# All of it, from here on: the next runs need it too.
var kept: Array[Resource] = []

func _ready() -> void:
	super()
	set_process(false)

## The main menu asks for it every time; it is done once.
func prepare() -> void:
	if !kept.is_empty():
		return
	drawShaders()
	var song := Music.song()
	if song != null:
		kept.append(song)
		# A browser takes in a whole sound before it plays any of it.
		AudioServer.register_stream_as_sample(song)
	waiting = neededBy(WORLD)
	set_process(true)

## Each shader once, where no one sees it: it is made when it is first drawn.
func drawShaders() -> void:
	var scene := load(SHADERS) as PackedScene
	kept.append(scene)
	var view := scene.instantiate()
	add_child(view)
	for i in 2: # one is drawn between them
		await get_tree().process_frame
	view.queue_free()

## The files a scene is made of, itself the last. Its scripts come after the rest: they
## load by themselves what they name, all at once.
static func neededBy(path: String, found: Array[String] = []) -> Array[String]:
	var scripts: Array[String] = []
	for needed in ResourceLoader.get_dependencies(path):
		# As "uid::type::path", or only the path.
		var its := needed.get_slice("::", 2) if needed.contains("::") else needed
		if its.get_extension() == "gd":
			scripts.append(its)
		elif !found.has(its):
			neededBy(its, found)
	for its in scripts:
		if !found.has(its):
			found.append(its)
	found.append(path)
	return found

func _process(_delta: float) -> void:
	var from := Time.get_ticks_usec()
	while !waiting.is_empty() && Time.get_ticks_usec() - from < AT_ONCE:
		loadNext()
	set_process(!waiting.is_empty())

func loadNext() -> void:
	kept.append(load(waiting.pop_front() as String))

## A new run. It stands still until it is seen: no press reaches it, and its time is 0.
func start() -> void:
	if isCovering:
		return
	isCovering = true
	var tree := get_tree()
	await fade_out(OUT)
	await tree.process_frame # so that the black is drawn
	while !waiting.is_empty():
		loadNext()
	tree.paused = true
	if tree.change_scene_to_file(WORLD) == OK:
		await tree.scene_changed
	for i in SETTLES:
		await tree.process_frame
	await fade_in(IN)
	isCovering = false
	if tree.current_scene != null && tree.current_scene.has_method("begin"):
		tree.current_scene.call("begin")
	else:
		tree.paused = false

func _input(_event: InputEvent) -> void:
	if isCovering:
		get_viewport().set_input_as_handled()
