extends "res://tests/pad_case.gd"
## No wall holds the player up: pushed against every wall of every area, both
## ways, the player comes down to a floor, never left hanging in the air or on
## the pixel by which one area's wall sticks out from under another's.

const ENGINE_ARGS := ["--fixed-fps", "60"]
const WORLD := "res://Scenes/world.tscn"
const AREAS := 8
## How many players fall at once, and for how long: the keys are the same for all.
const SWARM := 400
const PUSH_TICKS := 34
const TICKS := 48
## Not a floor, beside a wall.
const LEDGE := 1.5
const HALF := Vector2(18.5, 20.0) # of the player's shape
const TILE := 69.0

var world: Node2D
var player: CharacterBody2D

func _init() -> void:
	time_limit = 120.0

func before_each() -> void:
	await open(WORLD)
	world = get_tree().current_scene
	player = world.get_node("Player")
	for number in range(1, AREAS + 1):
		Stats.load.emit(number)
	await physics_frames(3)
	# In the dark: the lamps are not what is checked here.
	for lamp: Node in get_tree().get_nodes_in_group("lamps"):
		(lamp as PointLight2D).enabled = false

func after_each() -> void:
	for action: String in ["left", "right", "down", "jump", "dash"]:
		Input.action_release(action)
	await super()

## Down the left wall of the way from area 6 into area 1, which is a pixel
## further out in area 1, at y -552.
func test_the_wall_between_two_areas() -> void:
	for holding: bool in [true, false]:
		player.velocity = Vector2.ZERO
		player.global_position = Vector2(-188.4, -650)
		if holding:
			Input.action_press("left")
		var ticks := 0
		while player.global_position.y < -500.0 && ticks < 120:
			await physics_frames(1)
			ticks += 1
		check_between(player.global_position.y, -500.0, -450.0, "pushing: %s, falls past it" % holding)
		Input.action_release("left")

## Where the player was once thought to hang (3846, 146), in area 1.
func test_jumping_against_a_wall_comes_down() -> void:
	for ticks: int in [1, 8, 20, 35, 50]:
		Input.action_release("right")
		player.velocity = Vector2.ZERO
		player.global_position = Vector2(3846.4, 186.9)
		player.set("jumpCD", 35.0)
		await physics_frames(5)
		Input.action_press("right")
		Input.action_press("jump")
		var top := 999.0
		for i in 70:
			if i == ticks:
				Input.action_release("right")
			await physics_frames(1)
			top = minf(top, player.global_position.y)
		Input.action_release("jump")
		check_lt(top, 100.0, "jumps")
		check(player.is_on_floor(), "let go of after %d ticks: on the floor" % ticks)
		check_near(player.global_position.y, 187.0, 0.2, "let go of after %d ticks: where it jumped from" % ticks)

## Pushed against a wall as what they stand on goes (a platform dropped through
## or gone, a box), the player falls as anywhere else. The wall is that of area 1
## near (3846, 146).
func test_the_floor_goes_while_pushing_against_a_wall() -> void:
	for dropping: bool in [false, true]:
		var label := "dropping through it" if dropping else "it goes away"
		var plank := StaticBody2D.new()
		var shape := CollisionShape2D.new()
		var board := RectangleShape2D.new()
		board.size = Vector2(100, 10)
		shape.shape = board
		shape.one_way_collision = true
		plank.add_child(shape)
		plank.position = Vector2(3800, 131)
		world.add_child(plank)
		player.velocity = Vector2.ZERO
		player.global_position = Vector2(3846.4, 105)
		Input.action_press("right")
		await physics_frames(10)
		check(player.is_on_floor(), "%s: on the plank" % label)
		check_near(player.global_position.y, 106.0, 0.2, "%s: at its height" % label)
		if dropping:
			player.call("fallThrough")
		else:
			plank.free()
		await physics_frames(3)
		check(!player.is_on_floor(), "%s: the wall is no floor" % label)
		await physics_frames(16)
		check_gt(player.global_position.y, 145.0, "%s: falls, and doesn't slide down slowly" % label)
		Input.action_release("right")
		await physics_frames(20)
		check_near(player.global_position.y, 187.0, 0.2, "%s: and lands" % label)
		if dropping:
			plank.free()

## Dashing down and left into the gap in a floor of area 7, against its far wall.
func test_dashing_into_a_gap_against_its_wall() -> void:
	player.call("dashPowerUp")
	player.velocity = Vector2.ZERO
	player.global_position = Vector2(9560, 324.9)
	await physics_frames(10)
	check(player.is_on_floor(), "on the ledge")
	Input.action_press("left")
	Input.action_press("down")
	Input.action_press("dash")
	await physics_frames(12)
	Input.action_release("dash")
	check_near(player.global_position.x, 9471.5, 1.0, "against the wall")
	check(!player.is_on_floor(), "which is no floor")
	var from := player.global_position.y
	await physics_frames(15)
	check_gt(player.global_position.y - from, 30.0, "falls, and doesn't slide down slowly")

func test_every_wall_of_every_area() -> void:
	player.set_physics_process(false)
	# What moves by itself is not a wall.
	for number in range(1, AREAS + 1):
		for type: String in ["RigidBody2D", "CharacterBody2D", "AnimatableBody2D"]:
			for body: Node in area(number).find_children("*", type, true, false):
				body.free()
	await physics_frames(2)
	var swarm := makeSwarm()
	for push: int in [-1, 1]:
		var starts := besideWalls(push)
		check_gt(starts.size(), 900, "walls to push against, way %d" % push)
		for from in range(0, starts.size(), SWARM):
			await fall(swarm, starts.slice(from, from + SWARM), "left" if push < 0 else "right")

## Two places against that side of each tile, wherever the player fits.
func besideWalls(push: int) -> Array[Vector2]:
	var found: Array[Vector2] = []
	var query := PhysicsShapeQueryParameters2D.new()
	var shape := RectangleShape2D.new()
	shape.size = (HALF + Vector2(0.05, 0.05)) * 2.0
	query.shape = shape
	for number in range(1, AREAS + 1):
		var map := area(number).get_node("TileMap") as TileMapLayer
		for cell: Vector2i in map.get_used_cells():
			if map.get_cell_tile_data(cell).get_collision_polygons_count(0) == 0:
				continue
			var middle := map.to_global(map.map_to_local(cell))
			for height: float in [-20.0, 20.0]:
				var place := middle + Vector2(-push * (TILE / 2.0 + HALF.x + 0.1), height)
				query.transform = Transform2D(0.0, place)
				if space().intersect_shape(query, 1).is_empty():
					found.append(place)
	return found

func makeSwarm() -> Array[CharacterBody2D]:
	var swarm: Array[CharacterBody2D] = []
	for i in SWARM:
		var one := (load("res://Scenes/player.tscn") as PackedScene).instantiate() as CharacterBody2D
		one.set_script(load("res://tests/lit_player.gd"))
		# Neither each other's walls nor seen by any trigger.
		one.collision_layer = 0
		one.get_node("CanvasLayer").free()
		world.add_child(one)
		swarm.append(one)
	return swarm

func fall(swarm: Array[CharacterBody2D], places: Array[Vector2], key: String) -> void:
	for i in SWARM:
		swarm[i].set_physics_process(i < places.size())
		if i < places.size():
			swarm[i].velocity = Vector2.ZERO
			swarm[i].global_position = places[i]
	var last := places.duplicate()
	var still: Array[int] = []
	still.resize(places.size())
	Input.action_press(key)
	for tick in TICKS:
		if tick == PUSH_TICKS:
			Input.action_release(key)
		await physics_frames(1)
		for i in places.size():
			var one := swarm[i]
			still[i] = still[i] + 1 if one.global_position == last[i] && !one.is_on_floor() else 0
			last[i] = one.global_position
			if still[i] == 5:
				fail("hangs in the air at %s, from %s, %s held" % [one.global_position, places[i], key])
	for i in places.size():
		if swarm[i].is_on_floor() && isOnLedge(swarm[i]):
			fail("stands on a ledge of a wall at %s, from %s, %s held" % [swarm[i].global_position, places[i], key])

## A wall right beside, and only that thin strip of floor next to it.
func isOnLedge(one: CharacterBody2D) -> bool:
	for side: float in [-1.0, 1.0]:
		var past := one.global_position + Vector2(side * (HALF.x + LEDGE), 0.0)
		if !meets(one.global_position, past):
			continue
		var bare := true
		var x := LEDGE - HALF.x
		while x <= HALF.x:
			var foot := one.global_position + Vector2(-side * x, HALF.y - 5.0)
			bare = bare && !meets(foot, foot + Vector2(0.0, 7.0))
			x += 1.0
		if bare:
			return true
	return false

func meets(from: Vector2, to: Vector2) -> bool:
	return !space().intersect_ray(PhysicsRayQueryParameters2D.create(from, to, 1)).is_empty()

func space() -> PhysicsDirectSpaceState2D:
	return world.get_world_2d().direct_space_state

func area(number: int) -> Node2D:
	return ((world.get("chunks") as Dictionary)[number]) as Node2D
