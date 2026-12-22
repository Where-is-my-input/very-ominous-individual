extends "res://tests/pad_case.gd"
## Coming back to a checkpoint, by dying or by asking: the area it is in is
## there, with the areas that were loaded with it and no other, the camera is
## kept to it, and the player stands on its floor.

const ENGINE_ARGS := ["--fixed-fps", "60"]
const WORLD := "res://Scenes/world.tscn"
## Where the player touches nothing.
const NOWHERE := Vector2(-20000, -20000)
const AREAS := 8

var world: Node2D
var player: CharacterBody2D
var camera: Camera2D
var errors := WimiErrorLog.new()

func _init() -> void:
	time_limit = 120.0
	errors.include_engine_errors = true

func before_each() -> void:
	OS.add_logger(errors)
	await start(0)

func after_each() -> void:
	await super()
	noErrors("leaving the run")
	OS.remove_logger(errors)

func start(newGame: int) -> void:
	Stats.newGame = newGame
	await open(WORLD)
	world = get_tree().current_scene
	player = world.get_node("Player")
	camera = world.get_node("Camera2D")
	check(await wait_until(player.is_on_floor, 5.0), "stands on the floor")

func test_dying_far_from_the_start() -> void:
	var from: Vector2 = world.get("checkPoint")
	await leaveFor(5)
	player.call("die")
	await checkBack(from, 1, [1], "the start", 80.0)

## The two ways into area 2 that free the area behind with no checkpoint beside:
## from area 6 and from area 5.
func test_dying_after_the_area_of_the_checkpoint_is_freed() -> void:
	var ways: Array[Array] = [[6, "checkpoint", "loadder", "loadder5"], [5, "checkpoint2", "loadder4", "loadder8"]]
	for way: Array in ways:
		for killer: Callable in [burn, bite]:
			var number: int = way[0]
			var label := "from area %d, %s" % [number, killer.get_method()]
			var alone: Array[int] = [number]
			var both: Array[int] = [2, number]
			var spot := await take(number, way[1], alone)
			for time in 2:
				await cross(number, way[2], both)
				await cross(2, way[3], [2])
				check_near(world.get("checkPoint"), spot, 12.0, "%s: still that checkpoint" % label)
				await killer.call()
				await checkBack(spot, number, alone, "%s, time %d" % [label, time + 1])

func test_every_checkpoint() -> void:
	var taken := 0
	for number in range(1, AREAS + 1):
		for spot: String in checkpoints(number):
			var label := "area %d, %s" % [number, spot]
			var next := 1 + number % AREAS
			var place := await take(number, spot, [number])
			# Its triggers have had their say: this is what was there.
			var there := loaded()
			check_has(there, number, "%s: its area is there" % label)
			await leaveFor(1 + next % AREAS)
			player.call("die")
			await checkBack(place, number, there, label, 730.0 if number == 1 && spot == "checkpoint4" else 5.0)
			taken += 1
	check_eq(taken, 23, "every checkpoint was taken")

## Asked for: the same, and nothing left behind burns.
func test_asking_to_go_back() -> void:
	await start(0)
	var spot := await take(1, "checkpoint2", [1])
	for time in 2:
		await leaveFor(6)
		player.set("health", 50.0)
		player.set("isLit", true)
		player.set("luminance", 1.0)
		player.set_physics_process(true)
		world.call("returnToCheckpoint")
		await settle()
		check_ge(player.get("health"), 50.0, "no burn on the way")
		await checkBack(spot, 1, [1], "asked for, time %d" % (time + 1))
	check_eq(world.get("checkpointCount"), 2, "the second within 15 s is the one that puts the boxes back")

## What a trigger asks for in the very tick of a checkpoint, or of a death.
func test_requests_in_the_same_tick() -> void:
	await only([1])
	var spot: Vector2 = world.get("checkPoint")
	Stats.checkpoint.emit(spot, 1)
	Stats.load.emit(2)
	await physics_frames(3)
	await leaveFor(5)
	Stats.load.emit(4)
	player.call("die")
	Stats.load.emit(6)
	Stats.setBoundaries.emit(5)
	await checkBack(spot, 1, [1, 2], "asked for in the same tick", 80.0)

func test_dying_as_the_run_ends() -> void:
	player.call("die")
	Stats.gameOver.emit()
	check(await arrived("res://Scenes/game_over.tscn"), "the ending shows")
	await start(0)
	player.call("die")
	world.free()
	await frames(3)
	noErrors("dying as the run ends")

## A box in hand goes with its area.
func test_dying_with_a_box_of_a_freed_area() -> void:
	Stats.load.emit(2)
	await physics_frames(3)
	var box := area(2).find_children("*", "RigidBody2D", true, false)[0] as RigidBody2D
	player.call("_on_a_2d_grab_body_entered", box)
	await physics_frames(2)
	check(box.get("held"), "in hand")
	player.call("die")
	await physics_frames(5)
	check(!is_instance_valid(box), "gone with area 2")
	check(player.get("grabbedObject") == null, "the hand is free")
	player.call("letGo")
	await physics_frames(2)
	noErrors("a box of a freed area")

## The player is put in a checkpoint, with only `areas` loaded.
func take(number: int, spot: String, areas: Array[int]) -> Vector2:
	await only(areas)
	var shape := area(number).get_node(spot + "/Area2D/CollisionShape2D") as CollisionShape2D
	var place := standing(shape)
	# Taken before, it would be waiting for another to be.
	Stats.checkpoint.emit(NOWHERE, number)
	player.global_position = place
	await physics_frames(4)
	check_eq(world.get("checkPoint"), place, "%d/%s is taken" % [number, spot])
	return place

## Where a player walking into it has the feet: the lowest place of its middle
## with a floor underneath, or its middle when there is none.
func standing(shape: CollisionShape2D) -> Vector2:
	var half := (shape.shape as RectangleShape2D).size.y * shape.global_scale.y / 2.0
	var query := PhysicsShapeQueryParameters2D.new()
	var body := RectangleShape2D.new()
	body.size = Vector2(37, 40)
	query.shape = body
	var y := half
	while y >= -half:
		var place := shape.global_position + Vector2(0, y)
		query.transform = Transform2D(0.0, place)
		if meets(query):
			y -= 2.0
			continue
		query.transform = Transform2D(0.0, place + Vector2(0, 4))
		if meets(query):
			return place
		y -= 2.0
	return shape.global_position

func meets(query: PhysicsShapeQueryParameters2D) -> bool:
	return !world.get_world_2d().direct_space_state.intersect_shape(query, 1).is_empty()

## Exactly these areas, and the player away from all of them and kept still.
func only(areas: Array[int]) -> void:
	player.set_physics_process(false)
	player.velocity = Vector2.ZERO
	player.global_position = NOWHERE
	await physics_frames(3)
	for number in range(1, AREAS + 1):
		if number in areas:
			Stats.load.emit(number)
		else:
			Stats.unload.emit(number)
	await physics_frames(3)
	check_eq(loaded(), areas, "set up")

## Far away: only that area is there, and the camera is kept to it.
func leaveFor(number: int) -> void:
	await only([number])
	Stats.setBoundaries.emit(number)
	await physics_frames(2)

func cross(number: int, trigger: String, areas: Array[int]) -> void:
	player.set_physics_process(false)
	player.velocity = Vector2.ZERO
	player.global_position = (area(number).get_node(trigger + "/Area2D/CollisionShape2D") as Node2D).global_position
	await physics_frames(4)
	check_eq(loaded(), areas, "after %d/%s" % [number, trigger])

## Killed by the light of a lamp, in the player's own tick.
func burn() -> void:
	await land()
	var lamp := (load("res://Scenes/light_bulb.tscn") as PackedScene).instantiate() as Node2D
	lamp.position = player.position - Vector2(0, 30)
	world.add_child(lamp)
	lamp.call("setLightState", true)
	await killed("the light")
	lamp.queue_free()

## By a spider, which says so from inside a physics callback.
func bite() -> void:
	await land()
	var spider := (load("res://Scenes/spider.tscn") as PackedScene).instantiate() as CharacterBody2D
	spider.position = player.position
	world.add_child(spider)
	await killed("the spider")
	spider.queue_free()

func land() -> void:
	player.set_physics_process(true)
	# What it says at first is from the last floor it stood on.
	await physics_frames(3)
	check(await wait_until(player.is_on_floor, 3.0), "lands")
	player.set("health", 1.0)

func killed(by: String) -> void:
	var deaths: int = Stats.deaths
	check(await wait_until(func() -> bool: return Stats.deaths > deaths, 2.0), "%s kills" % by)

## Let go of there, the player comes to stand on the floor by the checkpoint, or up
## to `drop` below: the start and one checkpoint of area 1 are up in the air.
func checkBack(place: Vector2, number: int, areas: Array[int], label: String, drop: float = 5.0) -> void:
	player.set_physics_process(true)
	await physics_frames(3)
	check_near(player.global_position, place, 12.0, "%s: back at the checkpoint" % label)
	check_eq(loaded(), areas, "%s: what is loaded" % label)
	if number in loaded():
		checkLimits(number, label)
	check(await wait_until(player.is_on_floor, 3.0), "%s: on a floor" % label)
	check_near(player.global_position.x, place.x, 12.0, "%s: straight below" % label)
	check_between(player.global_position.y, place.y - 1.0, place.y + drop, "%s: the floor there" % label)
	await physics_frames(10)
	check_eq(loaded(), areas, "%s: what stays loaded" % label)
	noErrors(label)

func checkLimits(number: int, label: String) -> void:
	var map := area(number).get_node("TileMap") as TileMapLayer
	var used := map.get_used_rect()
	var from := Vector2i(map.global_position) + used.position * map.tile_set.tile_size
	var to := Vector2i(map.global_position) + used.end * map.tile_set.tile_size
	check_eq(Vector2i(camera.limit_left, camera.limit_top), from, "%s: camera's top left" % label)
	check_eq(Vector2i(camera.limit_right, camera.limit_bottom), to, "%s: camera's bottom right" % label)

func checkpoints(number: int) -> Array[String]:
	var found: Array[String] = []
	var made := (load("res://Scenes/world_%d.tscn" % number) as PackedScene).instantiate()
	for child: Node in made.get_children():
		if child.scene_file_path == "res://Scenes/checkpoint.tscn":
			found.append(String(child.name))
	made.free()
	return found

## The numbers of the areas in the world.
func loaded() -> Array[int]:
	var numbers: Array[int] = []
	for number in range(1, AREAS + 1):
		if area(number) != null:
			numbers.append(number)
	return numbers

func area(number: int) -> Node2D:
	for child: Node in world.get_children():
		if child.scene_file_path == "res://Scenes/world_%d.tscn" % number:
			return child as Node2D
	return null

func noErrors(label: String) -> void:
	var logged := errors.take()
	check_eq(logged.size(), 0, "%s logs no error%s" % [label, "" if logged.is_empty() else ", first: " + logged[0]])
