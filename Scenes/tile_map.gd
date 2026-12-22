extends TileMapLayer
## An area's tiles. They give the lamps' shadows as whole outlines: every lamp on the
## screen draws every occluder near one, four times, in every frame, and one for each tile
## kept a browser busy with thousands of them (N28). So the tiles' own are off
## (occlusion_enabled, in the scene), and these cast the very same shade.
## light_meter.gd still asks the tiles themselves.

# Of each area's tiles, by what they are: an area comes and goes, its outlines stay.
static var known: Dictionary[int, Array] = {}

func _ready() -> void:
	var tiles := hash(tile_map_data)
	if !known.has(tiles):
		known[tiles] = outlines()
	for outline: OccluderPolygon2D in known[tiles]:
		var shade := LightOccluder2D.new()
		shade.occluder = outline
		shade.occluder_light_mask = tile_set.get_occlusion_layer_light_mask(0)
		add_child(shade)

## The edges of the tiles that give shade, joined end to end into lines: one for all the
## tiles that touch, there and back between its rooms through the walls.
func outlines() -> Array[OccluderPolygon2D]:
	# Where each edge goes, from where it starts. All tiles go round the same way.
	var edges: Dictionary[Vector2, PackedVector2Array] = {}
	var inner := PackedVector2Array()
	for cell in get_used_cells():
		var tile := get_cell_tile_data(cell)
		if tile.get_occluder_polygons_count(0) == 0:
			continue
		var corners := Transform2D(0.0, map_to_local(cell)) * tile.get_occluder_polygon(0, 0).polygon
		for i in corners.size():
			var from := corners[i - 1]
			var to := corners[i]
			if !edges.has(from):
				edges[from] = PackedVector2Array()
			# The tile beside it has it the other way round: neither is an edge.
			if edges.has(to) && edges[to].has(from):
				edges[to].remove_at(edges[to].find(from))
				inner.append(from)
				inner.append(to)
			else:
				edges[from].append(to)
	join(edges, inner)
	var found: Array[OccluderPolygon2D] = []
	for start in edges:
		if !edges[start].is_empty():
			var outline := OccluderPolygon2D.new()
			outline.closed = false # it ends where it starts
			outline.polygon = follow(edges, start)
			found.append(outline)
	return found

## Puts back, both ways, the edges between two tiles that lead from one line to another.
func join(edges: Dictionary[Vector2, PackedVector2Array], inner: PackedVector2Array) -> void:
	# Another corner of the same line, on and on until its first one.
	var next: Dictionary[Vector2, Vector2] = {}
	for corner in edges:
		next[corner] = corner
	var first := func(corner: Vector2) -> Vector2:
		while next[corner] != corner:
			next[corner] = next[next[corner]]
			corner = next[corner]
		return corner
	for from in edges:
		for to in edges[from]:
			next[first.call(from) as Vector2] = first.call(to) as Vector2
	for i in range(0, inner.size(), 2):
		var one := first.call(inner[i]) as Vector2
		var other := first.call(inner[i + 1]) as Vector2
		if one != other:
			next[one] = other
			edges[inner[i]].append(inner[i + 1])
			edges[inner[i + 1]].append(inner[i])

## Takes out every edge there is a way to from `start`: the corners of one line along
## them all, back to `start`.
func follow(edges: Dictionary[Vector2, PackedVector2Array], start: Vector2) -> PackedVector2Array:
	var line := PackedVector2Array()
	var way := PackedVector2Array([start])
	while !way.is_empty():
		var here := way[-1]
		var ends := edges[here]
		if !ends.is_empty():
			way.append(ends[-1])
			edges[here].remove_at(ends.size() - 1)
			continue
		way.remove_at(way.size() - 1)
		var last := line.size() - 1
		# Straight on is one edge.
		if last > 0 && (line[last] - line[last - 1]).normalized().dot((here - line[last]).normalized()) > 0.9999:
			line[last] = here
		else:
			line.append(here)
	return line
