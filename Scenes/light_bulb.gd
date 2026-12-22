extends Node2D
@onready var light = $Light

var lightEnabled = true

func _ready():
	setLightState(lightEnabled)

func switch():
	lightEnabled = !lightEnabled
	setLightState(lightEnabled)

func setLightState(v):
	lightEnabled = v
	light.enabled = v
