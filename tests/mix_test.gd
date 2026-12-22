extends "res://tests/run_case.gd"
## How loud it all is together (N24): never past what can be played, also in a browser, where
## the sounds go by the limiter; and the winds are heard in every area, as loud as in any other.

const PLAYER := "res://Scenes/player.tscn"
const WINDS := "res://Scenes/sfx_background.tscn"
const Music := preload("res://Scenes/music.gd")
## What a sound in the world is played at on each side, in the middle of the screen; anywhere else
## it is less, as Godot 4.8 has it (measured).
const IN_THE_WORLD := 0.5
## The most spiders there are in one area.
const SPIDERS := 3
## Its highest, when it isn't one of ours: the owner's song.
const FULL_SCALE := 1.0

## The highest a sound of `scene` gets on its way out, at 100%.
func highest(scene: String, named: String) -> float:
	var root := (load(scene) as PackedScene).instantiate()
	var player := root.get_node(named)
	var bus := AudioServer.get_bus_index(player.get("bus") as StringName)
	var level := db_to_linear(AudioServer.get_bus_volume_db(bus) + (player.get("volume_db") as float))
	if player is AudioStreamPlayer2D:
		level *= IN_THE_WORLD
	var stream := player.get("stream") as AudioStream
	if scene == WORLD:
		stream = Music.song()
	var most := 0.0
	if stream is AudioStreamRandomizer:
		for i in (stream as AudioStreamRandomizer).streams_count:
			most = maxf(most, peakOf((stream as AudioStreamRandomizer).get_stream(i)))
	else:
		most = peakOf(stream)
	root.free()
	return level * most

func peakOf(stream: AudioStream) -> float:
	if stream is AudioStreamWAV && stream.resource_path.begins_with("res://"):
		return WimiSynth.peak(WimiSynth.decode_wav(AudioStreamWAV.load_from_file(stream.resource_path)))
	return FULL_SCALE

func test_the_loudest_moment_never_clips() -> void:
	Settings.reset_all()
	# Were all of them at their highest in the same instant.
	var parts: Dictionary[String, float] = {
		"the winds": highest(WINDS, "Winds"),
		"burning": highest(PLAYER, "sfxBurning"),
		"a bite": highest(PLAYER, "sfxHit"),
		"a dash": highest(PLAYER, "sfxDash"),
		"a floor button": highest(FLOOR_BUTTON, "AudioStreamPlayer2D"),
		"a lever": highest(LEVER, "AudioStreamPlayer2D"),
		"the spiders": highest(SPIDER, "AudioStreamPlayer2D") * SPIDERS,
	}
	var music := highest(WORLD, "background/AudioStreamPlayer")
	var all := music
	for named in parts:
		check_gt(parts[named], 0.0, named)
		all += parts[named]
	print("The loudest moment: %.1f dB of full" % linear_to_db(all))
	check_le(all, 1.0, "all at once, with what plays now")
	# A song's highest is as high as a file can be.
	var song := db_to_linear(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Music")) + (world.get_node("background/AudioStreamPlayer") as AudioStreamPlayer).volume_db)
	check_le(all - music + song, 1.0, "and with the loudest song there can be")

func test_the_limiter_is_there_for_what_nobody_thought_of() -> void:
	check_eq(AudioServer.get_bus_effect_count(0), 1)
	check(AudioServer.is_bus_effect_enabled(0, 0), "on")
	var limiter := AudioServer.get_bus_effect(0, 0) as AudioEffectHardLimiter
	check(limiter != null, "on everything")
	check_between(limiter.ceiling_db, -1.0, -0.1, "just under full")

## How loud the winds are now, for real: the mixer runs by the clock.
func windsHeard() -> float:
	var winds := world.get_node("sfxBackground").get_children().filter(func(node: Node) -> bool: return "volume_db" in node)[0] as Node
	var bus := AudioServer.get_bus_index(winds.get("bus") as StringName)
	# The same one everywhere: loud from its first second on.
	winds.set("stream", preload("res://SFX/wind_long.wav"))
	winds.call("play", 2.6)
	await physics_frames(2)
	var most := -200.0
	for i in 8:
		OS.delay_msec(30)
		await physics_frames(1)
		most = maxf(most, AudioServer.get_bus_peak_volume_left_db(bus, 0))
	winds.call("stop")
	OS.delay_msec(60)
	await physics_frames(1)
	return most

func test_the_winds_blow_in_every_area() -> void:
	# Nothing else is on their bus then, whichever it is.
	for sound: AudioStreamPlayer2D in area(1).find_children("*", "AudioStreamPlayer2D", true, false):
		sound.volume_db = -200.0
	var atTheStart := await windsHeard()
	check_between(atTheStart, -45.0, -25.0, "heard at the start")
	for number in range(1, AREAS + 1):
		await only([number])
		for sound: AudioStreamPlayer2D in area(number).find_children("*", "AudioStreamPlayer2D", true, false):
			sound.volume_db = -200.0
		# In the middle of it.
		var camera := world.get_node("Camera2D") as Camera2D
		world.call("setCameraBoundaries", number)
		player.global_position = Vector2((camera.limit_left + camera.limit_right) / 2.0, (camera.limit_top + camera.limit_bottom) / 2.0)
		await physics_frames(2)
		camera.reset_smoothing()
		await physics_frames(2)
		check_near(await windsHeard(), atTheStart, 3.0, "area %d" % number)
