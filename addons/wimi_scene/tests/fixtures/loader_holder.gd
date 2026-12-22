extends Node
## A scene that goes on building itself after its _ready(): it keeps the loader's cover.

static var loader: WimiSceneLoader


func _ready() -> void:
	loader.hold_cover()
	loader.set_status("Building")


func built() -> void:
	loader.release_cover()
