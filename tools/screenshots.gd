extends "res://tests/run_case.gd"
## Takes the screenshots of the itch.io page (N27) at 1920x1080, from the game itself: the
## player is put in a place and what she does there is played with the keys. It opens a
## window for a few seconds:
##   godot --path . --fixed-fps 60 --audio-driver Dummy --log-file build/screenshots.log res://tools/screenshots.tscn -- --profile=screenshots --out=<dir>
## `--only=<part of a name>` takes just those. `--strip` saves, instead of each, a sheet of
## what goes on there every 6 ticks, to choose the moment from.

const SIZE := Vector2i(1920, 1080)
const PLATFORM := "res://Scenes/moving_platform.tscn"
const JUMP_UP := "res://Scenes/jump_power_up.tscn"
const STRIP_EVERY := 6
const STRIP := 24 # pictures

## One each. `by`: a scene and which of those in the area she is put by, `off` px from it;
## nothing for where a run starts. `keys`: the tick, the key, and whether it goes down.
## `at`: the tick of the picture.
const SHOTS: Array[Dictionary] = [
	{"named": "01-the-first-lamp", "area": 1, "keys": [[0, LEFT, true]], "at": 50},
	{"named": "02-burning", "area": 2, "by": PLATFORM, "which": 0, "off": Vector2(-400, 60), "keys": [[10, RIGHT, true], [66, JUMP, true], [80, JUMP, false]], "at": 126},
	{"named": "03-the-eye-between-lamps", "area": 4, "by": FLOOR_BUTTON, "which": 0, "off": Vector2(-70, -30), "keys": [[10, RIGHT, true], [30, JUMP, true], [40, JUMP, false], [54, JUMP, true], [60, JUMP, false]], "at": 42},
	{"named": "04-double-jump", "area": 4, "by": JUMP_UP, "which": 0, "off": Vector2(-150, -40), "keys": [[20, RIGHT, true], [24, JUMP, true], [30, JUMP, false]], "at": 24},
	{"named": "05-carrying-a-box", "area": 5, "by": BOX, "which": 1, "off": Vector2(-70, -30), "keys": [[8, GRAB, true], [8, RIGHT, true], [24, RIGHT, false], [30, LEFT, true], [44, JUMP, true], [54, JUMP, false]], "at": 96},
	{"named": "06-spider", "area": 6, "by": SPIDER, "which": 1, "off": Vector2(-250, -40), "keys": [[30, RIGHT, true], [38, RIGHT, false], [38, LEFT, true]], "at": 47},
	{"named": "07-over-the-light", "area": 7, "by": BOX, "which": 0, "off": Vector2(-70, -30), "keys": [[10, RIGHT, true], [20, JUMP, true], [30, JUMP, false], [44, DASH, true]], "at": 47},
]

var asked := ""
var isStrip := false

func _ready() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--only="):
			asked = argument.trim_prefix("--only=")
		isStrip = isStrip || argument == "--strip"
	tree = get_tree()
	tree.current_scene = null # this goes on when the game's scene is the one on screen
	Stats.savePath = "user://screenshots.json" # not the player's
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, true)
	DisplayServer.window_set_position(Vector2i.ZERO)
	DisplayServer.window_set_size(SIZE)
	take.call_deferred()

func take() -> void:
	var folder := WimiShot.out_dir("")
	if folder == "":
		printerr("Say where they go: -- --out=<dir>")
		tree.quit(1)
		return
	var wrong := 0
	for shot in SHOTS:
		if asked != "" && !(shot["named"] as String).contains(asked):
			continue
		await start()
		# It would pause the game when another window is used meanwhile.
		(world.get_node("pauseMenu") as Node).free()
		check(await soon(func() -> bool: return (world.get_node("Stage/Walls").get("undrawn") as Array).is_empty(), 900), "every wall is drawn")
		await goTo(shot)
		var pictures := await play(shot)
		var picture := WimiShot.grid(pictures, 4, 480) if isStrip else pictures[0]
		wrong += int(!isStrip && picture.get_size() != SIZE)
		wrong += int(WimiShot.save_image(picture, folder.path_join((shot["named"] as String) + ".png")) != OK)
		print("%s: %s, health %d" % [shot["named"], picture.get_size(), roundi(player.get("health") as float)])
	tree.unload_current_scene()
	await frames(2)
	tree.quit(0 if wrong == 0 else 1)

func goTo(shot: Dictionary) -> void:
	if !shot.has("by"):
		return
	var number: int = shot["area"]
	await only([1, 2, 3, 4, 5, 6, 7, 8])
	player.call("jumpPowerUp")
	player.call("dashPowerUp")
	var there := things(number, shot["by"] as String)
	Stats.setBoundaries.emit(number)
	await put(there[shot["which"] as int].global_position + (shot["off"] as Vector2))
	player.set("health", 100)
	(world.get_node("Camera2D") as Camera2D).reset_smoothing()

## Each frame is a tick (--fixed-fps).
func play(shot: Dictionary) -> Array[Image]:
	var pictures: Array[Image] = []
	var keys: Array = shot["keys"]
	var last: int = STRIP * STRIP_EVERY if isStrip else shot["at"]
	for tick in last + 1:
		for press_: Array in keys:
			if press_[0] == tick:
				key(press_[1] as Key, press_[2] as bool)
		await physics_frames(1)
		if tick % STRIP_EVERY == 0 if isStrip else tick == last:
			await RenderingServer.frame_post_draw
			pictures.append(tree.root.get_texture().get_image())
	for press_: Array in keys:
		key(press_[1] as Key, false)
	return pictures
