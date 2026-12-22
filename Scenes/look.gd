extends Node2D
## An area's own part in the hand-drawn look (N18): put look.tscn into it, name
## its tile map, and make the tiles themselves invisible (its modulate). The walls,
## what is behind them and the fog are drawn by stage.tscn, for all areas in one;
## the lamps here, so they come and go with their area.
## It only looks: collisions, shadows and the light that burns stay the tile
## map's, the lamps' and light_meter.gd's.

@export var walls: TileMapLayer

@export_group("Character")
## How plainly the trees and the watchers far off show, 0 to 1.
@export_range(0.0, 1.0) var trees := 1.0
## Where one more watcher stands, its feet on the ground, px in the area. It is
## gone when one comes near.
@export var watchers := PackedVector2Array()

@export_group("Pictures")
@export var lampPicture: Texture2D
@export var unlit: Material # lamps shine by themselves

@onready var lampPictures: Node2D = $Lamps

func _ready() -> void:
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
		# Not its rotation: some are turned over by a scale below 0.
		picture.global_rotation = lamp.global_transform.basis_xform(Vector2.DOWN).angle() - PI / 2.0
		picture.set_meta("lamp", lamp)

func _process(_delta: float) -> void:
	for picture: Sprite2D in lampPictures.get_children():
		var isOn: bool = (picture.get_meta("lamp") as PointLight2D).enabled
		picture.frame = 0 if isOn else 1
		picture.self_modulate = Color.WHITE if isOn else Color(0.4, 0.4, 0.4)
