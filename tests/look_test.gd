extends "res://tests/pad_case.gd"
## The liquid fog of the new look (N18): it opens around the player and closes
## behind them, only in area 1, and stands still while the game is paused.

const WORLD := "res://Scenes/world.tscn"
const FogField := preload("res://Scenes/fog_field.gd")
const LOOK := "res://Scenes/look.gd"
const TICK := 1.0 / 60.0
const HALL := Vector2(-704, 325) # where a run starts, on its feet

func looks(within: Node) -> Array[Node]:
	return within.find_children("*", "Node2D", true, false).filter(func(node: Node) -> bool:
		var its := node.get_script() as Script
		return its != null && its.resource_path == LOOK)

func test_it_opens_and_flows_back() -> void:
	var field := FogField.new(Vector2i(40, 20), 34.5)
	var spot := Vector2(690, 345)
	check_eq(field.at(spot), 0.0, "at rest")
	for i in 30:
		field.push(spot, Vector2(74, 66), 0.0, TICK)
		field.step(TICK)
	check(field.at(spot) > 0.9, "open where someone stands (%.2f)" % field.at(spot))
	check_near(field.at(spot + Vector2(400, 0)), 0.0, 0.1, "as it was far from there")
	for i in 20:
		field.step(TICK)
	check_between(field.at(spot), 0.1, 0.95, "a third of a second later it is still coming back")
	var least := 1.0
	for i in 240:
		field.step(TICK)
		least = minf(least, field.at(spot))
	check(least < 0.0, "it comes back a little too far, as a liquid (%.2f)" % least)
	check_near(field.at(spot), 0.0, 0.05, "and settles")
	for i in 600:
		field.step(TICK)
	check(!field.stirred.has_area(), "then there is nothing left to work out")

func test_faster_stirs_it_more() -> void:
	var step := highestPile(0.1)
	var dash := highestPile(1.0)
	check(dash > 2.0 * step && dash > 0.05, "a dash piles it up (%.2f) more than a step (%.2f)" % [dash, step])

## How high the fog stands around a thing that has just pushed it.
func highestPile(hurry: float) -> float:
	var field := FogField.new(Vector2i(40, 20), 34.5)
	for i in 12:
		field.push(Vector2(690, 345), Vector2(74, 66), hurry, TICK)
		field.step(TICK)
	var least := 0.0
	for each in field.pushed:
		least = minf(least, each)
	return -least

func test_it_opens_around_the_player_and_closes_behind() -> void:
	await open(WORLD)
	var world := get_tree().current_scene
	var player: CharacterBody2D = world.get_node("Player")
	var look: Node2D = world.get_node("World1/Look")
	var field: FogField = look.get("field")
	var corner: Vector2 = (look.get("area") as Rect2).position
	player.set_physics_process(false)
	player.velocity = Vector2.ZERO
	player.global_position = HALL
	await physics_frames(40)
	check(field.at(HALL - corner) > 0.9, "open around the player")
	for i in 40: # a run to the right
		player.velocity = Vector2(300, 0)
		player.global_position.x += 5.0
		await physics_frames(2)
		if i % 10 == 9:
			check(field.at(player.global_position - corner) > 0.8, "never over the player on the run")
	player.velocity = Vector2.ZERO
	check(await wait_until(func() -> bool: return absf(field.at(HALL - corner)) < 0.2, 5.0), "closed where the player was")
	check(field.at(player.global_position - corner) > 0.9, "and open where they are")
	get_tree().paused = true
	await frames(2)
	var before := field.pushed.duplicate()
	var clock: float = look.get("clock")
	player.global_position = HALL
	await wait_until(func() -> bool: return false, 0.3)
	check(field.pushed == before && look.get("clock") == clock, "it stands still while the game is paused")
	get_tree().paused = false
	check(await wait_until(func() -> bool: return field.at(HALL - corner) > 0.9, 2.0), "and goes on after")

func test_only_in_the_first_area() -> void:
	for number in range(1, 9):
		var area: Node = (load("res://Scenes/world_%d.tscn" % number) as PackedScene).instantiate()
		check_eq(looks(area).size(), 1 if number == 1 else 0, "area %d" % number)
		area.free()

## The pictures cover the tiles, which are still what stops the light and the player.
func test_every_wall_is_drawn() -> void:
	await open(WORLD)
	var look: Node2D = get_tree().current_scene.get_node("World1/Look")
	var walls: TileMap = look.get("walls")
	check(await wait_until(func() -> bool: return (look.get("undrawn") as Array).is_empty(), 5.0), "all of it, in the end")
	check_eq(look.get_node("Ink").get_child_count(), ceili(walls.get_used_rect().size.x / 6.0), "every column")
	check(walls.visible, "a hidden tile map would stop no light")
	check_eq(walls.get_layer_modulate(0).a, 0.0, "its own tiles are not seen under the drawn ones")
