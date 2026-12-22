extends RefCounted
## How bright the player's spot is, worked out from the lamps instead of drawn
## and read back from the graphics card. It gives what the picture shows: the
## same light (Light in light_bulb.tscn), stopped by the same occluders.
## tests/light_picture.tscn compares the two (see CLAUDE.md).

# Groups, set in the scenes. LightWithShadow, next to Light, is hidden there and
# lights nothing.
const LAMPS := &"lamps" # Light, in light_bulb.tscn
const SHADES := &"shades" # the occluders of lamps, boxes and platforms
const WALLS := &"walls" # the tile maps

# What the DirectionalLight2D of world.tscn leaves of the light.
const AMBIENT := 0.25
# How bright the player's middle is, by the game's rule: four tones, those of the 2 x 2 px in
# the middle of their first picture, Art/Player.png. How they are drawn now (figure.gd)
# doesn't count, and these stay: they say which spots burn, and how hard.
# Each goes up to 1 by itself, and the spot is as bright as their average.
const SKIN: Array[float] = [0.243, 0.158, 0.243, 0.179]
# The renderer sees no occluder nearer to a lamp than this part of the diagonal
# of its texture.
const NEAR := 0.001

## 0 to 1.
static func luminanceAt(tree: SceneTree, spot: Vector2) -> float:
	var light := AMBIENT
	for lamp: PointLight2D in tree.get_nodes_in_group(LAMPS):
		if lamp.enabled:
			light += lampLight(lamp, spot)
	var luminance := 0.0
	for tone: float in SKIN:
		luminance += minf(tone * light, 1.0) / SKIN.size()
	return luminance

## What `lamp` adds at `spot`: 0 where it doesn't reach, up to its energy.
static func lampLight(lamp: PointLight2D, spot: Vector2) -> float:
	var texture := lamp.texture as GradientTexture2D
	var size := texture.get_size()
	var way := lamp.global_transform.affine_inverse() * spot
	# As GradientTexture2D paints itself: its first and last pixels are the ends.
	var fromCentre := (way / (size - Vector2.ONE) + Vector2(0.5, 0.5) - texture.fill_from).length()
	var strength := texture.gradient.sample(fromCentre / texture.fill_from.distance_to(texture.fill_to)).r
	if strength <= 0.0:
		return 0.0
	var far := maxf(absf(way.x), absf(way.y))
	var near := size.length() * NEAR
	if far > near && isShaded(lamp, lamp.global_transform * (way * near / far), spot):
		return 0.0
	return strength * lamp.energy

static func isShaded(lamp: PointLight2D, from: Vector2, to: Vector2) -> bool:
	for shade: LightOccluder2D in lamp.get_tree().get_nodes_in_group(SHADES):
		if shade.occluder_light_mask & lamp.shadow_item_cull_mask:
			var inShade := shade.global_transform.affine_inverse()
			if crosses(shade.occluder.polygon, inShade * from, inShade * to):
				return true
	for walls: TileMapLayer in lamp.get_tree().get_nodes_in_group(WALLS):
		if walls.tile_set.get_occlusion_layer_light_mask(0) & lamp.shadow_item_cull_mask:
			var inWalls := walls.global_transform.affine_inverse()
			if isWalled(walls, inWalls * from, inWalls * to):
				return true
	return false

## Whether a tile stands between two points of a tile map: a walk over the
## cells on the way.
static func isWalled(walls: TileMapLayer, from: Vector2, to: Vector2) -> bool:
	var size := Vector2(walls.tile_set.tile_size)
	var way := to - from
	var step := Vector2i(way.sign())
	var cell := walls.local_to_map(from)
	var cells := (walls.local_to_map(to) - cell).abs()
	# How far along the way, 0 to 1, the next column and the next row begin.
	var next := (Vector2(cell + step.maxi(0)) * size - from) / way
	var every := size / way.abs()
	for i in cells.x + cells.y + 1:
		var tile := walls.get_cell_tile_data(cell)
		if tile != null && tile.get_occluder_polygons_count(0) > 0:
			var middle := walls.map_to_local(cell)
			if crosses(tile.get_occluder_polygon(0, 0).polygon, from - middle, to - middle):
				return true
		if step.y == 0 || (step.x != 0 && next.x < next.y):
			cell.x += step.x
			next.x += every.x
		else:
			cell.y += step.y
			next.y += every.y
	return false

## Whether the way from one point to another meets an edge of `polygon`.
static func crosses(polygon: PackedVector2Array, from: Vector2, to: Vector2) -> bool:
	for i in polygon.size():
		if Geometry2D.segment_intersects_segment(from, to, polygon[i - 1], polygon[i]) != null:
			return true
	return false
