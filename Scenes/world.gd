extends Node2D

@onready var player = $Player

@onready var camera_2d = $Camera2D
@onready var audio_stream_player = $background/AudioStreamPlayer
@onready var tmr_checkpoint = $tmrCheckpoint

# The areas, by number: what each is made from and where it goes.
const CHUNKS: Dictionary[int, Dictionary] = {
	1: {"scene": preload("res://Scenes/world_1.tscn"), "position": Vector2(-896, 0)},
	2: {"scene": preload("res://Scenes/world_2.tscn"), "position": Vector2(4692, 414)},
	3: {"scene": preload("res://Scenes/world_3.tscn"), "position": Vector2(7798, -828)},
	4: {"scene": preload("res://Scenes/world_4.tscn"), "position": Vector2(9112, -2001)},
	5: {"scene": preload("res://Scenes/world_5.tscn"), "position": Vector2(7798, -1725)},
	6: {"scene": preload("res://Scenes/world_6.tscn"), "position": Vector2(3933, -690)},
	7: {"scene": preload("res://Scenes/world_7.tscn"), "position": Vector2(7797, 345)},
	8: {"scene": preload("res://Scenes/world_8.tscn"), "position": Vector2(7797, 0)},
}
const ENDLESS_VOID_LOOP = preload("res://SoundTracks/endless_void_loop.wav")
var checkPoint: Vector2 = Vector2(0,0)
var checkpointCount = 0
# The areas made so far, by number. A freed one stays here: ask isLoaded().
@onready var chunks: Dictionary[int, Variant] = {
	1: $World1,
	2: $world2,
	3: $world3,
	4: $world4,
	5: $world5,
	6: $world6,
	7: $World7,
	8: $world8,
}

# Called when the node enters the scene tree for the first time.
func _ready():
	Stats.time = 0
	Stats.deaths = 0
	Stats.collected = 0
	Stats.flDashCollected = false
	Stats.flJumpCollected = false
	Stats.light1 = true
	Stats.light2 = true
	Stats.light3 = true
	Stats.light4 = true
	checkPoint = player.global_position
	Stats.connect("checkpoint", setCheckPoint)
	# These come from inside a physics callback, where nothing may be added to the
	# world or taken out of it: they wait for its end, and run in the order asked.
	Stats.connect("load", loadWorld, CONNECT_DEFERRED)
	Stats.connect("unload", unloadWorld, CONNECT_DEFERRED)
	Stats.connect("setBoundaries", setCameraBoundaries, CONNECT_DEFERRED)
	Stats.connect("death", death)
	# Once: a second one in the same frame is not another New Game+.
	Stats.connect("gameOver", gameOver, CONNECT_DEFERRED | CONNECT_ONE_SHOT)
	$pauseMenu.checkpointAsked.connect(returnToCheckpoint)
	playST(ENDLESS_VOID_LOOP)
	setCameraBoundaries(1)
	unloadWorlds()

func gameOver():
	if !is_inside_tree():
		return
	Stats.newGame += 1
	get_tree().change_scene_to_file("res://Scenes/game_over.tscn")

func unloadWorlds():
	for i: int in chunks:
		if i != 1:
			unloadWorld(i)

func _on_btn_reset_pressed():
	get_tree().change_scene_to_file("res://Scenes/main_menu.tscn")

func setCheckPoint(v, w):
	checkPoint = v

func _input(event):
	if event.is_action_pressed("respawn"):
		returnToCheckpoint()

# By the key or the pause menu, in New Game+ only. Asked for again within 15 s
# of play, it also puts the boxes back.
func returnToCheckpoint() -> void:
	if Stats.newGame <= 0:
		return
	tmr_checkpoint.start(15)
	checkpointCount += 1
	if checkpointCount > 1:
		Stats.respawn.emit()
	player.respawn(checkPoint)

func death():
	Stats.deaths += 1
	player.respawn(checkPoint)

func playST(st):
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Master"), -15)
	audio_stream_player.stream = st
	audio_stream_player.play()

func loadWorld(i: int) -> void:
	if !is_inside_tree() || isLoaded(i):
		return
	var chunk: Node2D = CHUNKS[i]["scene"].instantiate()
	chunk.position = CHUNKS[i]["position"]
	add_child(chunk)
	chunks[i] = chunk

func unloadWorld(i: int) -> void:
	if isLoaded(i):
		chunks[i].queue_free()

# An area freed this frame is still there until the frame ends, but no longer
# counts: asked for again, it is made anew.
func isLoaded(i: int) -> bool:
	return is_instance_valid(chunks.get(i)) && !chunks[i].is_queued_for_deletion()

func setCameraBoundaries(i: int) -> void:
	if is_inside_tree() && is_instance_valid(chunks.get(i)):
		player.set_camera_limits(chunks[i].returnTileMap(), camera_2d, chunks[i].global_position)


func _on_tmr_checkpoint_timeout():
	checkpointCount = 0


func _on_audio_stream_player_finished():
	playST(ENDLESS_VOID_LOOP)
