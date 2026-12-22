extends Node2D
## The hand-drawn look of an area (N18, tried in area 1): put look.tscn into it,
## name its tile map, and make the tiles themselves invisible (layer_0/modulate).
## It draws the walls over the same cells, a lamp at every lamp, what is behind
## the level, and the liquid fog, which opens around whatever walks through it.
## It only looks: collisions, shadows and the light that burns stay the tile
## map's, the lamps' and light_meter.gd's. The pictures are tools/ink_art.gd's.

const FogField := preload("res://Scenes/fog_field.gd")

@export var walls: TileMap

## How far (px) from its right edge it gives way to the plain dark of an area that
## has no look yet; 0 where none follows.
@export var seam := 420.0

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

@export_group("Walls")
## How bright the pen lines are, and the scribbles inside the walls.
@export var chalk := 0.85
@export var scribbles := 0.28

@export_group("Pictures")
@export var edges: Texture2D
@export var hatch: Texture2D
@export var lampPicture: Texture2D
@export var unlit: Material # lamps shine by themselves

const TILE := 69.0
const PLACES := 2 # places of the fog field to a tile's side
# The atlas columns and rows of tile_map.tscn that are slabs one can jump
# through: 39.5 px high. Every other tile fills its cell.
const SLAB := 39.5
const SLABS: Array[Vector2i] = [Vector2i(2, 0), Vector2i(2, 1), Vector2i(2, 2), Vector2i(1, 12)]
const CHUNK := 6 # columns of tiles drawn together
const AHEAD := 0.07 # seconds
const IN_SIGHT := 800.0 # px from the player: further off nothing stirs the fog
# In Art/ink/edges.png.
const STRIP := Vector2(85, 40)
const STRIPS := Vector2(6, 3)
enum { AIR, WALL, PLATFORM }

var area := Rect2()
var field: FogField
var clock := 0.0
var fieldImage: Image
var fieldTexture: ImageTexture
var cells := Rect2i()
# What each cell of `cells` is, row by row.
var kinds := PackedByteArray()
# How scribbled the walls are at each corner of the grid.
var corners := PackedFloat32Array()
# The first columns of the pieces of wall still to be drawn, nearest first.
var undrawn: Array[int] = []
# How fast each body fell a tick ago, to know a landing.
var fell: Dictionary[Node2D, float] = {}

@onready var backdrop: ColorRect = $Backdrop
@onready var ink: Node2D = $Ink
@onready var lampPictures: Node2D = $Lamps

func _ready() -> void:
	cells = walls.get_used_rect()
	area = Rect2(walls.to_global(Vector2(cells.position) * TILE), Vector2(cells.size) * TILE)
	readWalls()
	backdrop.global_position = area.position
	backdrop.size = area.size
	drawWalls()
	hangLamps()
	field = FogField.new(cells.size * PLACES, TILE / PLACES)
	fieldImage = Image.create_empty(field.size.x, field.size.y, false, Image.FORMAT_RH)
	fieldTexture = ImageTexture.create_from_image(fieldImage)
	tell("pool", stillFog())
	tell("pushed", fieldTexture)
	tell("seam", seam)
	tell("area", Vector4(area.position.x, area.position.y, area.size.x, area.size.y))

func tell(what: StringName, value: Variant) -> void:
	(backdrop.material as ShaderMaterial).set_shader_parameter(what, value)

# --- The fog -----------------------------------------------------------------

# Only while the game is not paused.
func _physics_process(delta: float) -> void:
	clock += delta
	var player := get_tree().get_first_node_in_group("player") as Node2D
	for body: Node2D in get_tree().get_nodes_in_group("switch"): # the player, boxes and spiders
		if player != null && body.global_position.distance_to(player.global_position) < IN_SIGHT:
			stir(body, delta)
	var wasStirred := field.stirred.has_area()
	# Every other tick: enough for how slowly it flows, at half the work.
	if Engine.get_physics_frames() % 2 == 0:
		field.step(2.0 * delta)
	if wasStirred:
		fieldImage.set_data(field.size.x, field.size.y, false, Image.FORMAT_RF, field.pushed.to_byte_array())
		fieldImage.convert(Image.FORMAT_RH)
		fieldTexture.update(fieldImage)
	tell("clock", clock)

func stir(body: Node2D, delta: float) -> void:
	var spot := body.global_position - area.position
	if !area.has_point(body.global_position):
		fell.erase(body)
		return
	var isPlayer := body.is_in_group("player")
	var velocity: Vector2 = (body as CharacterBody2D).velocity if body is CharacterBody2D else (body as RigidBody2D).linear_velocity
	var hurry := minf(velocity.length() / fastest, 1.0)
	var reach := opening * lerpf(1.0, openingInADash, hurry) * (1.0 if isPlayer else 0.5)
	var stopped: float = fell.get(body, 0.0) - maxf(velocity.y, 0.0)
	fell[body] = maxf(velocity.y, 0.0)
	if stopped > 250.0:
		var hard := minf(stopped / fastest, 1.0)
		# All at once, along the ground.
		field.push(spot, reach * Vector2(lerpf(1.0, landing, hard), 1.0), 4.0 * hard, delta)
	# A little ahead of it: the fog gives way before it is touched.
	field.push(spot + velocity.limit_length(fastest) * AHEAD, reach, hurry, delta)

## Where the fog lies when nothing stirs it, 0 to 1: thick on the ground, thinner
## higher up, over the edge of a ledge and down.
func stillFog() -> ImageTexture:
	var image := Image.create_empty(cells.size.x, cells.size.y, false, Image.FORMAT_RF)
	for x in cells.size.x:
		var height := INF
		for y in range(cells.size.y - 1, -1, -1):
			var much := 0.0
			match kind(x, y):
				WALL:
					height = 0.0
					# The ground is as foggy as it gets; a wall, as the air beside it.
					much = 1.1 if y > 0 && kind(x, y - 1) != WALL else -1.0
				_:
					much = exp(-(height + TILE / 2.0) / fogDepth)
					height += TILE
			image.set_pixel(x, y, Color(much, 0.0, 0.0))
	for y in cells.size.y:
		for x in cells.size.x:
			if image.get_pixel(x, y).r < 0.0:
				var beside := 0.0
				for side: int in [-1, 1]:
					if x + side >= 0 && x + side < cells.size.x && kind(x + side, y) != WALL:
						beside = maxf(beside, image.get_pixel(x + side, y).r)
				image.set_pixel(x, y, Color(beside, 0.0, 0.0))
	image.resize(field.size.x, field.size.y, Image.INTERPOLATE_CUBIC)
	image.convert(Image.FORMAT_RH)
	return ImageTexture.create_from_image(image)

# --- The walls ---------------------------------------------------------------

func readWalls() -> void:
	kinds.resize(cells.size.x * cells.size.y)
	corners.resize((cells.size.x + 1) * (cells.size.y + 1))
	for cell in walls.get_used_cells(0):
		var at := cell - cells.position
		kinds[at.y * cells.size.x + at.x] = PLATFORM if walls.get_cell_atlas_coords(0, cell) in SLABS else WALL

## Beyond the area it goes on as at its border.
func kind(x: int, y: int) -> int:
	return kinds[clampi(y, 0, cells.size.y - 1) * cells.size.x + clampi(x, 0, cells.size.x - 1)]

## Triangles for one canvas item, all with the same picture.
class Sheet:
	var points := PackedVector2Array()
	var uvs := PackedVector2Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()

	## Corners go round: top left, top right, bottom right, bottom left.
	func quad(corners: Array[Vector2], on: Rect2, tones: Array[float]) -> void:
		var first := points.size()
		points.append_array(PackedVector2Array(corners))
		uvs.append_array(PackedVector2Array([on.position, Vector2(on.end.x, on.position.y), on.end, Vector2(on.position.x, on.end.y)]))
		for tone in tones:
			colors.append(Color(tone, tone, tone))
		indices.append_array(PackedInt32Array([first, first + 1, first + 2, first, first + 2, first + 3]))

	func drawOn(item: Node2D, picture: Texture2D) -> void:
		if !indices.is_empty():
			RenderingServer.canvas_item_add_triangle_array(item.get_canvas_item(), indices, points, colors, uvs, PackedInt32Array(), PackedFloat32Array(), picture.get_rid())

## The walls near the player at once, the rest a piece a frame: together they take
## long enough to be felt when an area is loaded in the middle of play.
func drawWalls() -> void:
	var player := get_tree().get_first_node_in_group("player") as Node2D
	var from := player.global_position.x - area.position.x if player != null else 0.0
	var away := func(column: int) -> float: return absf((column + CHUNK / 2.0) * TILE - from)
	undrawn.assign(range(0, cells.size.x, CHUNK))
	undrawn.sort_custom(func(a: int, b: int) -> bool: return away.call(a) < away.call(b))
	while !undrawn.is_empty() && away.call(undrawn[0]) < IN_SIGHT:
		drawColumns(undrawn.pop_front())

func drawColumns(from: int) -> void:
	var to := mini(from + CHUNK, cells.size.x)
	shadeCorners(from, to)
	var item := Node2D.new()
	item.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	ink.add_child(item)
	item.global_position = area.position
	var fill := Sheet.new()
	var lines := Sheet.new()
	for x in range(from, to):
		for y in cells.size.y:
			if kind(x, y) != AIR:
				drawCell(fill, lines, x, y)
	item.draw.connect(func() -> void:
		fill.drawOn(item, hatch)
		lines.drawOn(item, edges))

func drawCell(fill: Sheet, lines: Sheet, x: int, y: int) -> void:
	var isSlab := kind(x, y) == PLATFORM
	var box := Rect2(Vector2(x, y) * TILE, Vector2(TILE, SLAB if isSlab else TILE))
	var ends: Array[Vector2] = [box.position, Vector2(box.end.x, box.position.y), box.end, Vector2(box.position.x, box.end.y)]
	var tones: Array[float] = []
	for i in 4:
		var corner := (y + int(i > 1)) * (cells.size.x + 1) + x + int(i in [1, 2])
		tones.append(scribbles * (1.0 if isSlab else corners[corner]))
	fill.quad(ends, Rect2(box.position / hatch.get_size(), box.size / hatch.get_size()), tones)
	var sides: Array[Vector2i] = [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]
	for i in 4:
		var beside := kind(x + sides[i].x, y + sides[i].y)
		if beside == WALL || (isSlab && beside == PLATFORM):
			continue
		var middle := (ends[i] + ends[(i + 1) % 4]) / 2.0
		drawEdge(lines, middle, i, ends[i].distance_to(ends[(i + 1) % 4]) / TILE, hash(Vector3i(x, y, i)))

## Scribbled at the surface, black further in: for each corner of the grid, 1 if
## it touches air, less one tile in, 0 deeper. Of the columns from `from` to `to`.
func shadeCorners(from: int, to: int) -> void:
	for y in cells.size.y:
		for x in range(maxi(from - 2, 0), mini(to + 2, cells.size.x)):
			if kinds[y * cells.size.x + x] == WALL:
				continue
			for down in range(maxi(y - 1, 0), mini(y + 2, cells.size.y) + 1):
				for along in range(maxi(x - 1, 0), mini(x + 2, cells.size.x) + 1):
					var at := down * (cells.size.x + 1) + along
					var touches := (down == y || down == y + 1) && (along == x || along == x + 1)
					corners[at] = maxf(corners[at], 1.0 if touches else 0.3)

## One stroke, `side` quarter turns from the top, the wall under it.
func drawEdge(lines: Sheet, middle: Vector2, side: int, long: float, pick: int) -> void:
	var half := STRIP / 2.0 * Vector2(long, 1.0)
	var turn := side * PI / 2.0
	var ends: Array[Vector2] = []
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		ends.append(middle + (corner * half).rotated(turn))
	var row := 0 if side == 0 else 2 if side == 2 else 1
	var on := Rect2(Vector2(pick % int(STRIPS.x), row) / STRIPS, Vector2.ONE / STRIPS)
	if (pick >> 8) % 2 == 0: # mirrored
		on = Rect2(Vector2(on.end.x, on.position.y), Vector2(-on.size.x, on.size.y))
	lines.quad(ends, on, [chalk, chalk, chalk, chalk])

# --- The lamps ---------------------------------------------------------------

func hangLamps() -> void:
	for lamp: PointLight2D in get_tree().get_nodes_in_group("lamps"):
		if !walls.get_parent().is_ancestor_of(lamp):
			continue
		var picture := Sprite2D.new()
		picture.texture = lampPicture
		picture.hframes = 2
		picture.scale = Vector2(0.5, 0.5)
		picture.material = unlit
		lampPictures.add_child(picture)
		picture.global_position = lamp.global_position
		picture.global_rotation = lamp.global_rotation
		picture.set_meta("lamp", lamp)

func _process(_delta: float) -> void:
	if !undrawn.is_empty():
		drawColumns(undrawn.pop_front())
	for picture: Sprite2D in lampPictures.get_children():
		var isOn: bool = (picture.get_meta("lamp") as PointLight2D).enabled
		picture.frame = 0 if isOn else 1
		picture.self_modulate = Color.WHITE if isOn else Color(0.4, 0.4, 0.4)
