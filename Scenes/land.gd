extends RefCounted
## The shape of the whole world, on one grid: what each cell of every area's tile
## map is. The areas stand a few px off one another; the grid starts at the first
## one's corner, and `shift` tells how far off it a cell really is. Where two
## areas overlap, a cell is what is most solid there.

## OUTSIDE belongs to no area. HOLLOW is a tile one can walk through.
enum { OUTSIDE, AIR, HOLLOW, SLAB, WALL }

const TILE := 69.0
# The atlas columns and rows of tile_map.tscn that are slabs one can jump
# through: 39.5 px high. Every other tile fills its cell.
const SLABS: Array[Vector2i] = [Vector2i(2, 0), Vector2i(2, 1), Vector2i(2, 2), Vector2i(1, 12)]
const HOLLOWS: Array[Vector2i] = [Vector2i(11, 0)]

var corner := Vector2() # px, of cell (0, 0)
var cells := Rect2i()
var kinds := PackedByteArray() # row by row, as all below
var owners := PackedByteArray() # the area it is as in `shifts` and `places`
var shifts := PackedVector2Array()
var places: Array[Rect2i] = [] # the cells of each area

func _init(maps: Array[TileMapLayer]) -> void:
	corner = cornerOf(maps[0])
	for map in maps:
		var at := cornerOf(map) - corner
		var first := Vector2i((at / TILE).round())
		shifts.append(at - first * TILE)
		places.append(Rect2i(first, map.get_used_rect().size))
		cells = places[-1] if places.size() == 1 else cells.merge(places[-1])
	kinds.resize(cells.size.x * cells.size.y)
	owners.resize(kinds.size())
	for i in maps.size():
		read(maps[i], i)

func cornerOf(map: TileMapLayer) -> Vector2:
	return map.to_global(Vector2(map.get_used_rect().position) * TILE)

func read(map: TileMapLayer, number: int) -> void:
	for y in range(places[number].position.y, places[number].end.y):
		for x in range(places[number].position.x, places[number].end.x):
			settle(Vector2i(x, y), AIR, number)
	var from := places[number].position - map.get_used_rect().position
	for cell in map.get_used_cells():
		var tile := map.get_cell_atlas_coords(cell)
		settle(cell + from, SLAB if tile in SLABS else HOLLOW if tile in HOLLOWS else WALL, number)

func settle(cell: Vector2i, what: int, number: int) -> void:
	var i := index(cell.x, cell.y)
	if what > kinds[i]:
		kinds[i] = what
		owners[i] = number

func index(x: int, y: int) -> int:
	return (y - cells.position.y) * cells.size.x + x - cells.position.x

func kind(x: int, y: int) -> int:
	return kinds[index(x, y)] if cells.has_point(Vector2i(x, y)) else OUTSIDE

func shift(x: int, y: int) -> Vector2:
	return shifts[owners[index(x, y)]]

## Whether nothing can be there: in a wall, or beyond the last area.
func isShut(x: int, y: int) -> bool:
	var what := kind(x, y)
	return what == WALL || what == OUTSIDE
