extends Node

signal healthChanged(value)
signal setMaxHealth(v)
signal checkpoint(v)
signal unload(i)
signal load(i)
signal setBoundaries(i)
signal respawn()
signal death()
signal dashCd()
signal jumpCd()
signal dashCollected()
signal jumpCollected()
signal gameOver()
signal grabTutorial()

# What is kept when the game closes: New Game+ and its timer switch.
var savePath := "user://progress.json"
var newGame = 0

var health = 100
var maxHealth = 250

var deaths = 0

var maxCollectibles: float = 6
var collected: float = 0
var flDashCollected = false
var flJumpCollected = false

var light1 = true
var light2 = true
var light3 = true
var light4 = true

var showTimer = false
var timed = false
var time: float = 0.0
var hours: int = 0
var minutes: int = 0
var seconds: int = 0
var msec: int = 0

func _ready() -> void:
	loadProgress()

func saveProgress() -> void:
	WimiStorage.write_json(savePath, {"newGame": newGame, "showTimer": showTimer})

func loadProgress() -> void:
	var saved := WimiStorage.read_json_dict(savePath)
	var finished: Variant = saved.get("newGame")
	var timer: Variant = saved.get("showTimer")
	newGame = maxi(int(finished as float), 0) if finished is float else 0
	showTimer = timer if timer is bool else false

func hasProgress() -> bool:
	return newGame > 0 || showTimer

## As before the first run. The file is written anew once it and its backup are gone, as a
## browser keeps what is written, not what is deleted: without it the old one would be back.
func eraseProgress() -> void:
	newGame = 0
	showTimer = false
	WimiStorage.delete(savePath)
	saveProgress()

func _process(delta):
	time += delta
	msec = int(fmod(time, 1) * 1000)
	seconds = fmod(time, 60)
	minutes = fmod(time, 3600) / 60
	hours = int(time / 3600)
