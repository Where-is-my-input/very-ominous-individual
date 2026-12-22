extends "res://tests/pad_case.gd"
## What the suites on the game itself share: a run in the real world, played with
## the keys. The way between two places is cut short by putting the player there;
## what they do on arriving is done for real.

## Every frame is one tick, so a run goes the same every time.
const ENGINE_ARGS := ["--fixed-fps", "60"]
const LightMeter := preload("res://Scenes/light_meter.gd")
const WORLD := "res://Scenes/world.tscn"
const ENDING := "res://Scenes/game_over.tscn"
const LEVER := "res://Scenes/switch.tscn"
const SPIDER := "res://Scenes/spider.tscn"
const BOX := "res://Scenes/rb_box.tscn"
const FLOOR_BUTTON := "res://Scenes/button.tscn"
## Where the player touches nothing.
const NOWHERE := Vector2(-20000, -20000)
const OPEN_FLOOR := Vector2(-10000, -10000)
const AREAS := 8
const JUMP := KEY_SPACE
const DASH := KEY_X
const GRAB := KEY_C
const LEFT := KEY_A
const RIGHT := KEY_D
## The area each lever is in, and a place in the middle of the light it turns off, in
## the start corridor.
const LEVERS: Dictionary[int, Vector2] = {
	6: Vector2(-2376, 350), 5: Vector2(-1960, 463), 7: Vector2(-1504, 463), 2: Vector2(-1088, 463),
}

var world: Node2D
var player: CharacterBody2D
var savedIn := ""

func _init() -> void:
	time_limit = 120.0

func before_each() -> void:
	savedIn = Stats.savePath
	Stats.savePath = temp_dir().path_join("progress.json")
	await start()

func after_each() -> void:
	for code: Key in [JUMP, DASH, GRAB, LEFT, RIGHT, KEY_W, KEY_S]:
		key(code, false)
	await super()
	for number in range(1, 5):
		Stats.set("light%d" % number, true)
	Stats.savePath = savedIn

func start(newGame: int = 0) -> void:
	Stats.newGame = newGame
	await open(WORLD)
	await playing()

func playing() -> void:
	world = get_tree().current_scene
	player = world.get_node("Player")
	check(await soon(player.is_on_floor, 300), "stands on the floor")

## Exactly these areas, made anew, with the player out of the way.
func only(areas: Array[int]) -> void:
	await away()
	for number in range(1, AREAS + 1):
		Stats.unload.emit(number)
	await physics_frames(3)
	for number: int in areas:
		Stats.load.emit(number)
	await physics_frames(3)

## Kept still, where nothing is.
func away() -> void:
	player.set_physics_process(false)
	player.velocity = Vector2.ZERO
	player.global_position = NOWHERE
	await physics_frames(3)

## Let go of at that place.
func put(place: Vector2) -> void:
	player.velocity = Vector2.ZERO
	player.global_position = place
	player.set_physics_process(true)
	await physics_frames(2)

func area(number: int) -> Node2D:
	return ((world.get("chunks") as Dictionary)[number]) as Node2D

## The things of an area made from `scene`.
func things(number: int, scene: String) -> Array[Node2D]:
	var found: Array[Node2D] = []
	for node: Node in area(number).find_children("*", "Node2D", true, false):
		if node.scene_file_path == scene && !node.is_queued_for_deletion():
			found.append(node as Node2D)
	return found

func add(scene: String, place: Vector2) -> Node2D:
	var node := (load(scene) as PackedScene).instantiate() as Node2D
	node.position = place
	world.add_child(node)
	return node

func press(code: Key, ticks: int = 4) -> void:
	key(code, true)
	await physics_frames(ticks)
	key(code, false)
	await physics_frames(2)

## Goes to the area of a lever, stands by it and pulls it.
func pull(number: int) -> void:
	await only([number])
	var levers := things(number, LEVER)
	check_eq(levers.size(), 1, "area %d has a lever" % number)
	await put(levers[0].global_position)
	await press(GRAB)

## Goes to the area of a power-up and touches it.
func collect(number: int, scene: String) -> void:
	await only([number])
	var there := things(number, scene)
	check_eq(there.size(), 1, "area %d has %s" % [number, scene.get_file()])
	await put(there[0].global_position)
	await physics_frames(3)

func isLitAt(place: Vector2) -> bool:
	return LightMeter.luminanceAt(get_tree(), place) > 0.5

## Walks left with the key held, jumping at walls and again in the air, and into
## the void where it is, until the run ends, the player dies or it takes too long.
## Gives the least health on the way.
func walkToTheVoid() -> float:
	var least: float = player.get("health")
	var deaths: int = Stats.deaths
	var held := 0
	key(LEFT, true)
	for tick in 900:
		if !is_instance_valid(player) || !player.is_inside_tree() || Stats.deaths > deaths:
			break
		least = minf(least, player.get("health") as float)
		if held > 0:
			held -= 1
			if held == 0:
				key(JUMP, false)
		elif player.is_on_wall() || (player.global_position.x < -2980.0 && player.is_on_floor()):
			key(JUMP, true)
			held = 4
		await physics_frames(1)
	key(JUMP, false)
	key(LEFT, false)
	return least

## Whether `condition` comes true within so many ticks of play: unlike
## wait_until(), the same however fast this PC is.
func soon(condition: Callable, ticks: int = 120) -> bool:
	for tick in ticks:
		if await condition.call():
			return true
		await physics_frames(1)
	return await condition.call()

## On a long bare floor away from every area, dark and with nothing above, for what
## needs room.
func onOpenFloor() -> void:
	if world.get_node_or_null("openFloor") == null:
		var ground := StaticBody2D.new()
		var shape := CollisionShape2D.new()
		var slab := RectangleShape2D.new()
		slab.size = Vector2(6000, 40)
		shape.shape = slab
		ground.add_child(shape)
		ground.name = "openFloor"
		ground.position = OPEN_FLOOR + Vector2(0, 40)
		world.add_child(ground)
		await physics_frames(2)
	await put(OPEN_FLOOR)
	check(await soon(player.is_on_floor, 60), "on the open floor")
