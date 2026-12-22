extends Node2D
## The hand-drawn look of the whole world (N18), one for all areas: their walls,
## what is behind them, and the liquid fog, which opens around whatever walks
## through it. So nothing of it stops, starts or jumps where areas meet, or where
## one is loaded or freed. What is an area's own is in look.tscn. The pictures are
## tools/ink_art.gd's.
## It only looks: collisions, shadows and the light that burns stay the tile
## maps', the lamps' and light_meter.gd's.

const Land := preload("res://Scenes/land.gd")
const FogField := preload("res://Scenes/fog_field.gd")
const Look := preload("res://Scenes/look.gd")
const InkWalls := preload("res://Scenes/ink_walls.gd")

@export_group("Fog")
## How high (px) the fog lies on the ground.
@export var fogDepth := 150.0
## How wide it opens around someone who stands still, and how much wider in a dash.
@export var opening := Vector2(74, 66)
@export var openingInADash := 1.5
## px a second: as fast as fog cares about. A run is 300, a dash 1500.
@export var fastest := 1100.0
## A fall from high up opens it this much wider on landing.
@export var landing := 1.9

@export_group("Far off")
## The trees stand in storeys, this far apart: the one whose ground is nearest
## below the screen shows, and gives way to the next in this many seconds.
@export var storey := 560.0
@export var changing := 0.9
## From how near (px) a watcher is gone, and from how far it stands there.
@export var shy := Vector2(300, 460)

const TILE := Land.TILE
const PLACES := 2 # places of the fog field to a tile's side
const WINDOW := Vector2i(96, 64) # places the fog's memory covers: over two screens
const STRIDE := 8 # places it moves on at a time
const AHEAD := 0.07 # seconds
const IN_SIGHT := 800.0 # px from the player: further off nothing stirs the fog
const CUT := 500.0 # px the picture goes in a tick: not a move
# How far (px) the ground of what stands far off may be below the middle of the
# screen: as in the first area. More than a storey apart: it isn't back and forth.
const GROUND := Vector2(340, 1040)
const FIRST_GROUND := 640.0
const MARGIN := 96.0 # px of the backdrop beyond the screen

var land: Land
var field: FogField
var clock := 0.0
var fieldImage: Image
var fieldTexture: ImageTexture
# How fast each body fell a tick ago, to know a landing.
var fell: Dictionary[int, float] = {}
var watchers := PackedVector2Array()
var ground := FIRST_GROUND
var standing := 1.0 # how much of what stands far off shows
var watching := 0.0 # and of the watcher
var eye := Vector2.INF # the middle of the screen

@onready var backdrop: ColorRect = $Backdrop
@onready var walls: InkWalls = $Walls

# Every area is in the world here, before world.gd frees all but the first.
func _ready() -> void:
	var looks: Array[Look] = []
	var maps: Array[TileMapLayer] = []
	for area in get_parent().get_children():
		var look := area.get_node_or_null("Look") as Look
		if look != null:
			looks.append(look)
			maps.append(look.walls)
			for spot in look.watchers:
				watchers.append(look.to_global(spot))
	land = Land.new(maps)
	var player := get_tree().get_first_node_in_group("player") as Node2D
	walls.drawAll(land, player.global_position if player != null else Vector2.ZERO)
	field = FogField.new(WINDOW, TILE / PLACES)
	fieldImage = Image.create_empty(WINDOW.x, WINDOW.y, false, Image.FORMAT_RH)
	fieldTexture = ImageTexture.create_from_image(fieldImage)
	tell("pushed", fieldTexture)
	tell("pool", stillFog(looks))
	tell("land", rect(Vector2(land.cells.position) * TILE, Vector2(land.cells.size) * TILE))
	lookOn(0.0)
	follow()

func tell(what: StringName, value: Variant) -> void:
	(backdrop.material as ShaderMaterial).set_shader_parameter(what, value)

func rect(from: Vector2, size: Vector2) -> Vector4:
	return Vector4(land.corner.x + from.x, land.corner.y + from.y, size.x, size.y)

# After the camera (process_priority): the backdrop is only as large as the screen,
# so only the lamps near it are worked out for each of its pixels.
func _process(_delta: float) -> void:
	follow()

func follow() -> void:
	var seen := get_viewport().get_canvas_transform().affine_inverse() * get_viewport_rect()
	backdrop.global_position = seen.position - Vector2(MARGIN, MARGIN)
	backdrop.size = seen.size + 2.0 * Vector2(MARGIN, MARGIN)

# Only while the game is not paused.
func _physics_process(delta: float) -> void:
	clock += delta
	lookOn(delta)
	var player := get_tree().get_first_node_in_group("player") as Node2D
	var falls: Dictionary[int, float] = {}
	for body: Node2D in get_tree().get_nodes_in_group("switch"): # the player, boxes and spiders
		if player != null && body.global_position.distance_to(player.global_position) < IN_SIGHT:
			falls[body.get_instance_id()] = stir(body, delta)
	fell = falls
	var wasStirred := field.stirred.has_area()
	# Every other tick: enough for how slowly it flows, at half the work.
	if Engine.get_physics_frames() % 2 == 0:
		field.step(2.0 * delta)
	if wasStirred:
		fieldImage.set_data(field.size.x, field.size.y, false, Image.FORMAT_RF, field.pushed.to_byte_array())
		fieldImage.convert(Image.FORMAT_RH)
		fieldTexture.update(fieldImage)
	tell("clock", clock)

# --- The fog -----------------------------------------------------------------

## Gives how fast it falls.
func stir(body: Node2D, delta: float) -> float:
	var spot := body.global_position - land.corner
	var velocity: Vector2 = (body as CharacterBody2D).velocity if body is CharacterBody2D else (body as RigidBody2D).linear_velocity
	var hurry := minf(velocity.length() / fastest, 1.0)
	var reach := opening * lerpf(1.0, openingInADash, hurry) * (1.0 if body.is_in_group("player") else 0.5)
	var falls := maxf(velocity.y, 0.0)
	var stopped: float = fell.get(body.get_instance_id(), 0.0) - falls
	if stopped > 250.0:
		var hard := minf(stopped / fastest, 1.0)
		# All at once, along the ground.
		field.push(spot, reach * Vector2(lerpf(1.0, landing, hard), 1.0), 4.0 * hard, delta)
	# A little ahead of it: the fog gives way before it is touched.
	field.push(spot + velocity.limit_length(fastest) * AHEAD, reach, hurry, delta)
	return falls

## Red: where the fog lies when nothing stirs it, 0 to 1: thick on the ground,
## thinner higher up, over the edge of a ledge and down. Green: how plainly the
## trees show. Blue: 0 in a hollow, which is black.
func stillFog(looks: Array[Look]) -> ImageTexture:
	var cells := land.cells
	var trees := treesOf(looks)
	var image := Image.create_empty(cells.size.x, cells.size.y, false, Image.FORMAT_RGBF)
	for x in cells.size.x:
		var height := INF
		for y in range(cells.size.y - 1, -1, -1):
			var at := Vector2i(x, y) + cells.position
			var much := 0.0
			if land.isShut(at.x, at.y):
				height = 0.0
				# The ground is as foggy as it gets; a wall, as the air beside it.
				much = 1.1 if y > 0 && !land.isShut(at.x, at.y - 1) else -1.0
			else:
				much = exp(-(height + TILE / 2.0) / fogDepth)
				height += TILE
			image.set_pixel(x, y, Color(much, trees.get_pixel(x, y).r, 0.0 if land.kind(at.x, at.y) == Land.HOLLOW else 1.0))
	for y in cells.size.y:
		for x in cells.size.x:
			var here := image.get_pixel(x, y)
			if here.r < 0.0:
				here.r = 0.0
				for side: int in [-1, 1]:
					if x + side >= 0 && x + side < cells.size.x && !land.isShut(cells.position.x + x + side, cells.position.y + y):
						here.r = maxf(here.r, image.get_pixel(x + side, y).r)
				image.set_pixel(x, y, here)
	image.resize(cells.size.x * PLACES, cells.size.y * PLACES, Image.INTERPOLATE_CUBIC)
	image.convert(Image.FORMAT_RGBH)
	return ImageTexture.create_from_image(image)

## Each area's `trees`, going slowly over into the next one's.
func treesOf(looks: Array[Look]) -> Image:
	var size := land.cells.size
	var image := Image.create_empty(size.x, size.y, false, Image.FORMAT_RF)
	image.fill(Color.WHITE)
	for i in looks.size():
		image.fill_rect(Rect2i(land.places[i].position - land.cells.position, land.places[i].size), Color(looks[i].trees, 0.0, 0.0))
	image.resize(ceili(size.x / 6.0), ceili(size.y / 6.0), Image.INTERPOLATE_TRILINEAR)
	image.resize(size.x, size.y, Image.INTERPOLATE_CUBIC)
	return image

# --- Where one looks ---------------------------------------------------------

func lookOn(delta: float) -> void:
	var before := eye
	eye = get_viewport().get_canvas_transform().affine_inverse() * get_viewport_rect().get_center()
	var isCut := before.distance_to(eye) > CUT
	var place := (eye - land.corner) / field.cell - Vector2(WINDOW) / 2.0
	field.moveTo(Vector2i((place / STRIDE).round()) * STRIDE)
	tell("window", rect(Vector2(field.from) * field.cell, Vector2(WINDOW) * field.cell))
	changeStorey(delta, isCut)
	watch(delta, isCut)

func changeStorey(delta: float, isCut: bool) -> void:
	var wanted := ground
	while wanted - eye.y < GROUND.x:
		wanted += storey
	while wanted - eye.y > GROUND.y:
		wanted -= storey
	standing = move_toward(standing, 1.0 if wanted == ground else 0.0, 2.0 * delta / changing)
	if isCut:
		standing = 1.0
	if isCut || standing <= 0.0:
		ground = wanted
	tell("ground", ground)
	tell("storey", (ground - FIRST_GROUND) / storey)
	tell("standing", smoothstep(0.0, 1.0, standing))

## Shows the watcher nearest to the eye, while no one is near it.
func watch(delta: float, isCut: bool) -> void:
	if watchers.is_empty():
		return
	var nearest := watchers[0]
	for spot in watchers:
		if spot.distance_squared_to(eye) < nearest.distance_squared_to(eye):
			nearest = spot
	var player := get_tree().get_first_node_in_group("player") as Node2D
	var away := nearest.distance_to(player.global_position) if player != null else INF
	var there := smoothstep(shy.x, shy.y, away)
	watching = there if isCut else move_toward(watching, there, 1.5 * delta)
	tell("watcher", nearest)
	tell("watching", watching)
