extends "res://tests/run_case.gd"
## The main character as she is drawn (N22): each thing the player does shows its own
## animation, she looks the way she goes, stands still while paused, and dying or
## coming back delays nothing. movement_test.gd has what she must not change.

const Figure := preload("res://Scenes/figure.gd")
const Drawing := preload("res://Scenes/figure_drawing.gd")
const HurtFx := preload("res://Scenes/hurt_fx.gd")
const PICTURE := "res://Art/figureGameOver.png"

var figure: Figure

func playing() -> void:
	await super()
	figure = player.get_node("Figure")
	await soon(func() -> bool: return figure.doing == Figure.Doing.STAND, 60)

func pose(part: int) -> float:
	return figure.drawing.pose[part]

## Whether she comes to be `doing` within so many ticks.
func comes(doing: Figure.Doing, ticks: int = 60) -> bool:
	return await soon(func() -> bool: return figure.doing == doing, ticks)

func test_running_steps_with_both_feet_and_stops() -> void:
	await onOpenFloor()
	check_eq(figure.doing, Figure.Doing.STAND, "standing")
	key(RIGHT, true)
	await physics_frames(2)
	check_eq(figure.doing, Figure.Doing.RUN, "running at once")
	await physics_frames(12)
	var ahead := [0, 0]
	var lifted := [0, 0]
	for tick in 60:
		await physics_frames(1)
		for foot in 2:
			ahead[foot] += int(pose(Drawing.FOOT_AX + 2 * foot) > 6.0)
			lifted[foot] += int(pose(Drawing.FOOT_AY + 2 * foot) < -4.0)
	for foot in 2:
		check_gt(ahead[foot], 5, "foot %d goes ahead" % foot)
		check_gt(lifted[foot], 5, "and off the ground")
	# Blown back: the longest lock ends further behind her than it hangs.
	check_lt(figure.drawing.locks[0].points[-1].x, -18.0, "her hair trails")
	key(RIGHT, false)
	check(await comes(Figure.Doing.STAND, 3), "and stands")

func test_she_looks_the_way_she_goes() -> void:
	await onOpenFloor()
	for way: Key in [RIGHT, LEFT, RIGHT, LEFT]:
		key(way, true)
		await physics_frames(1)
		check_lt(absf(figure.drawing.look), 1.01, "turning")
		await physics_frames(7)
		key(way, false)
		await physics_frames(2)
		var side := 1.0 if way == RIGHT else -1.0
		check_eq(figure.drawing.look, side, "looks where she goes")
		var face := figure.drawing.head * Drawing.EYE_AT
		check_gt(face.x * side, 1.0, "her face on that side")

func test_a_jump_rises_falls_and_lands() -> void:
	await onOpenFloor()
	await press(JUMP, 2)
	check_eq(figure.doing, Figure.Doing.RISE, "rising")
	check(await comes(Figure.Doing.FALL), "falling")
	check_gt(player.velocity.y, -1.0, "as the player does")
	check(await comes(Figure.Doing.LAND), "landing")
	check(player.is_on_floor(), "on the floor")
	await physics_frames(2)
	check_lt(figure.drawing.stretch, -0.03, "squashed")
	check(await comes(Figure.Doing.STAND, 12), "and up again")
	# It holds nothing back: another jump the moment it lands.
	await press(JUMP, 2)
	await soon(player.is_on_floor)
	await press(JUMP, 2)
	check_eq(figure.doing, Figure.Doing.RISE, "jumping out of a landing")

func test_a_dash_lies_along_its_way() -> void:
	await onOpenFloor()
	player.call("dashPowerUp")
	await physics_frames(2)
	key(RIGHT, true)
	key(DASH, true)
	await physics_frames(2)
	check_eq(figure.doing, Figure.Doing.DASH, "dashing")
	await physics_frames(3)
	check_gt(pose(Drawing.ROLL), 0.7, "head first")
	key(DASH, false)
	key(RIGHT, false)
	check(await soon(func() -> bool: return figure.doing != Figure.Doing.DASH, 10), "for as long as the dash")
	check(!(player.get("isDashing") as bool), "and no longer")

func test_a_box_is_held_with_both_hands() -> void:
	await onOpenFloor()
	var box := add(BOX, player.position + Vector2(40, 0))
	await physics_frames(5)
	key(GRAB, true)
	check(await soon(func() -> bool: return figure.holding == Figure.Holding.BOX, 60), "in hand")
	await physics_frames(15)
	check(pose(Drawing.HAND_AX) > 9.0 && pose(Drawing.HAND_BX) > 9.0, "both hands ahead")
	key(LEFT, true)
	await physics_frames(12)
	check_eq(figure.doing, Figure.Doing.RUN, "and running")
	check(pose(Drawing.HAND_AX) > 9.0 && pose(Drawing.HAND_BX) > 9.0, "with it")
	check_lt((figure.drawing.body * Vector2(14, 2)).x, -8.0, "on the side the box is")
	key(LEFT, false)
	key(GRAB, false)
	await physics_frames(3)
	check_eq(figure.holding, Figure.Holding.NOTHING, "let go")
	box.free()

func test_pulling_a_lever_shows_and_delays_nothing() -> void:
	await only([2])
	await put(things(2, LEVER)[0].global_position)
	key(GRAB, true)
	check(await comes(Figure.Doing.PULL, 5), "pulling")
	check(!Stats.light1 || !Stats.light2 || !Stats.light3 || !Stats.light4, "the lamp is already out")
	key(GRAB, false)
	key(RIGHT, true)
	await physics_frames(2)
	check_eq(player.velocity.x, 300.0, "and she can go")
	key(RIGHT, false)
	check(await soon(func() -> bool: return figure.doing != Figure.Doing.PULL, Figure.PULL_TICKS), "short")

func test_a_bite_a_death_and_the_way_back() -> void:
	await put(LEVERS[2])
	await physics_frames(3)
	check_eq(figure.brightness(), 1.0, "white where it burns")
	player.call("playerGetHit", 1, player.global_position + Vector2(10, 0))
	await physics_frames(1)
	check_eq(figure.doing, Figure.Doing.BITTEN, "bitten")
	var diedAt: Array[Vector2] = []
	player.connect("died", func() -> void: diedAt.append(player.global_position))
	player.set("health", 1.0)
	check(await soon(func() -> bool: return Stats.deaths > 0, 30), "dead")
	check_eq(figure.get_child_count(), 1, "she is left there")
	var remains: Node2D = figure.get_child(0)
	check_eq(remains.global_position, diedAt[0], "where she died")
	check_eq(figure.doing, Figure.Doing.APPEAR, "and appears at the checkpoint")
	check_eq(figure.drawing.light, 0.0, "dark")
	key(RIGHT, true)
	await physics_frames(3)
	check_eq(player.velocity.x, 300.0, "free to go")
	key(RIGHT, false)
	check(await soon(func() -> bool: return figure.get_child_count() == 0, Figure.FALLEN_TICKS + 2), "nothing is left")
	check(await soon(func() -> bool: return figure.doing != Figure.Doing.APPEAR, Figure.APPEAR_TICKS), "up")

func test_standing_she_breathes_blinks_and_stares() -> void:
	await onOpenFloor()
	var shut := 0
	var low := INF
	var high := -INF
	for tick in Figure.STARE:
		await physics_frames(1)
		shut += int(pose(Drawing.EYE) < 0.25)
		low = minf(low, pose(Drawing.HEAD_Y))
		high = maxf(high, pose(Drawing.HEAD_Y))
	check_between(shut, 2, 60, "ticks with her eye shut")
	check_between(high - low, 0.6, 3.0, "breathing")
	var tilt := pose(Drawing.HEAD_TILT)
	await physics_frames(120)
	check_lt(pose(Drawing.HEAD_TILT), tilt - 0.2, "left alone, she tilts her head")
	await press(JUMP, 1)
	check_eq(figure.stood, 0, "until something happens")

func test_she_stands_still_while_paused() -> void:
	await onOpenFloor()
	key(RIGHT, true)
	await physics_frames(10)
	get_tree().paused = true
	await frames(2)
	var was := figure.drawing.pose.duplicate()
	var hair := figure.drawing.locks[0].points.duplicate()
	await frames(20)
	check_eq(figure.drawing.pose, was, "no step")
	check_eq(figure.drawing.locks[0].points, hair, "no hair moves")
	get_tree().paused = false
	await physics_frames(5)
	check_ne(figure.drawing.pose, was, "and goes on")
	key(RIGHT, false)

func test_her_hair_stays_with_her() -> void:
	await onOpenFloor()
	player.call("dashPowerUp")
	for tick in 240:
		if tick % 40 == 0:
			key(RIGHT if tick % 80 == 0 else LEFT, true)
			key(DASH, true)
			key(JUMP, true)
		elif tick % 40 == 20:
			for code: Key in [RIGHT, LEFT, DASH, JUMP]:
				key(code, false)
		await physics_frames(1)
		for lock in figure.drawing.locks:
			for point in lock.points:
				check(point.is_finite() && point.length() < 75.0, "a lock at %s" % point)

func isGrey(color: Color) -> bool:
	return color.r == color.g && color.g == color.b

## The colours of what `drawing` last put on the screen that are no grey.
func hues(drawing: Drawing) -> Array[Color]:
	var found: Array[Color] = []
	for color in drawing.strokes.plan.colors:
		if !isGrey(color) && !found.has(color):
			found.append(color)
	return found

func test_she_is_pure_grey_in_every_pose() -> void:
	var poses: Array[Dictionary] = [Figure.PULLED, Figure.FALLEN]
	for each: Dictionary in Figure.POSES.values():
		poses.append(each)
	var drawing := Drawing.new()
	var paper := Node2D.new()
	add_child(paper)
	var found: Array[Color] = []
	for changes in poses:
		drawing.pose = Figure.posed(changes)
		for side: float in [-1.0, 0.0, 1.0]:
			for light: float in [0.0, Figure.DIM, 1.0]:
				drawing.look = side
				drawing.light = light
				drawing.place()
				drawing.drawOn(paper)
				check(!drawing.strokes.plan.colors.is_empty(), "drawn")
				found.append_array(hues(drawing).filter(func(color: Color) -> bool: return !found.has(color)))
	check_eq(found, [] as Array[Color], "colours with a hue")
	paper.free()

## Nothing tints her on the way to the screen either.
func test_she_stays_grey_burning_bitten_dead_and_back() -> void:
	check(isGrey(HurtFx.PALE), "what is scribbled over her")
	await put(LEVERS[2])
	await physics_frames(3)
	check_eq(figure.brightness(), 1.0, "burning")
	for tick in 90:
		if tick == 5:
			player.call("playerGetHit", 1, player.global_position + Vector2(10, 0))
		elif tick == 30:
			player.set("health", 1.0)
		await physics_frames(1)
		var seen: Array[Node] = [figure]
		seen.append_array(figure.get_children())
		for each in seen:
			check_eq(hues(each.get("drawing") as Drawing), [] as Array[Color], "colours with a hue, tick %d" % tick)
			var item := each as CanvasItem
			while item != null:
				check(isGrey(item.modulate) && isGrey(item.self_modulate), "%s tints her, tick %d" % [item.name, tick])
				item = item.get_parent() as CanvasItem
	check_gt(Stats.deaths, 0, "she died of it")

func test_her_picture_is_pure_grey() -> void:
	var picture := (load(PICTURE) as Texture2D).get_image()
	picture.convert(Image.FORMAT_RGBA8)
	var bytes := picture.get_data()
	var tinted := 0
	for i in range(0, bytes.size(), 4):
		var most := maxi(bytes[i], maxi(bytes[i + 1], bytes[i + 2]))
		var least := mini(bytes[i], mini(bytes[i + 1], bytes[i + 2]))
		tinted += int(bytes[i + 3] > 0 && most - least > 1)
	check_eq(tinted, 0, "pixels with a hue")
