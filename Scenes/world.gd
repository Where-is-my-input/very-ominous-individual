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
# What plays in a run: the first of these that is there. To change the music, put a track in
# SoundTracks/ as ominous.mp3, .ogg or .wav: nothing else is needed. Until then it is the
# drone that tools/sounds.gd makes, which can go once there is one.
const MUSIC: Array[String] = ["res://SoundTracks/ominous.mp3", "res://SoundTracks/ominous.ogg",
	"res://SoundTracks/ominous.wav", "res://SoundTracks/drone.wav"]
var checkPoint: Vector2 = Vector2(0,0)
# The area the checkpoint is in, and every area that was loaded there.
var checkPointArea := 1
var checkPointLoaded: Array[int] = [1]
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

# Before the areas in it are ready: they read these (the corridor's lamps, the
# levers, the power-ups).
func _enter_tree() -> void:
	Stats.time = 0
	Stats.deaths = 0
	Stats.collected = 0
	Stats.flDashCollected = false
	Stats.flJumpCollected = false
	Stats.light1 = true
	Stats.light2 = true
	Stats.light3 = true
	Stats.light4 = true

func _ready():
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
	playST(song())
	setCameraBoundaries(1)
	unloadWorlds()

func gameOver():
	if !is_inside_tree():
		return
	Stats.newGame += 1
	Stats.saveProgress()
	get_tree().change_scene_to_file("res://Scenes/game_over.tscn")

func unloadWorlds():
	for i: int in chunks:
		if i != 1:
			unloadWorld(i)

func _on_btn_reset_pressed():
	get_tree().change_scene_to_file("res://Scenes/main_menu.tscn")

func setCheckPoint(v: Vector2, w: int) -> void:
	checkPoint = v
	checkPointArea = w
	afterRequests(noteLoaded)

# What the triggers here ask for in this same tick counts too.
func noteLoaded() -> void:
	checkPointLoaded.assign(chunks.keys().filter(isLoaded))

# Puts the player back as things were at the checkpoint: the same areas loaded,
# its own among them, and the camera kept to it.
func backToCheckpoint() -> void:
	# At once, out of the light left behind.
	player.respawn(checkPoint)
	afterRequests(restoreAreas)

func restoreAreas() -> void:
	if !is_inside_tree():
		return
	for i: int in CHUNKS:
		if i == checkPointArea || i in checkPointLoaded:
			loadWorld(i)
		else:
			unloadWorld(i)
	setCameraBoundaries(checkPointArea)
	# Again: a tick may have passed with no floor there.
	player.respawn(checkPoint)

# Once every load, unload and camera limit asked for so far is done, and out of
# any physics callback (see _ready).
func afterRequests(what: Callable) -> void:
	callLater.call_deferred(what)

func callLater(what: Callable) -> void:
	what.call_deferred()

# By the pause menu. Asked for again within 15 s of play, it also puts the boxes
# back.
func returnToCheckpoint() -> void:
	tmr_checkpoint.start(15)
	checkpointCount += 1
	if checkpointCount > 1:
		Stats.respawn.emit()
	backToCheckpoint()

func death():
	Stats.deaths += 1
	backToCheckpoint()

static func song() -> AudioStream:
	for path in MUSIC:
		if ResourceLoader.exists(path):
			return goingRound(load(path) as AudioStream)
	return null

## Whatever its import says, it loops. A .wav goes back to its third sample: in a browser
## Godot puts two silent ones before the first, which would be heard as a tick.
static func goingRound(track: AudioStream) -> AudioStream:
	var wav := track as AudioStreamWAV
	if wav == null:
		track.set("loop", true)
	elif wav.loop_mode == AudioStreamWAV.LOOP_DISABLED:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 2
		wav.loop_end = roundi(wav.get_length() * wav.mix_rate) - 1
	return track

func playST(st):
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
