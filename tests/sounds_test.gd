extends WimiTestCase
## Every sound is one of ours (N23): made by tools/sounds.gd, heard, never too loud, and
## going round without a click where it goes on. And nothing by others is left in the game
## but Godot and the letters.

const Sounds := preload("res://tools/sounds.gd")
const Game := preload("res://tests/export_test.gd")
const World := preload("res://Scenes/world.gd")
const AUDIO: Array[String] = ["wav", "ogg", "mp3", "flac", "m4a"]
## The owner's own track, once there is one (world.gd).
const OWNERS := "res://SoundTracks/ominous."
## Files by others that were in the game, and the folders they came in.
const GONE: Array[String] = ["zipclick", "wind.", "wind2.", "wind3.", "short wind sound", "switch_strength_stove", "qubodup", "spider chattering",
	"tailwhip", "sfx_dash", "endless_void", "tiles_spritesheet", "art/tileset", "art/spider/", "art/gwj", "art/box.", "art/platform.", "switchleft",
	"switchright", "dashupgrade", "jumppowerup", "icon.svg", "fall."]
const AUTHORS: Array[String] = ["Kenney", "Redshrike", "Challener", "qubodup", "spookymodem", "dawith", "IgnasD", "TinyWorlds", "Blender Foundation",
	"Tsorthan", "opengameart", "CC BY 3.0"]

func samplesOf(path: String) -> PackedFloat32Array:
	return WimiSynth.decode_wav(AudioStreamWAV.load_from_file(path))

func test_the_game_plays_only_our_sounds() -> void:
	var ours: Array[String] = []
	for named in Sounds.SOUNDS:
		ours.append(Sounds.SOUNDS[named]["file"] as String)
	var loaded: Dictionary = Game.new().loadedByTheGame()
	var played := 0
	for path: String in loaded:
		if path.get_extension() in AUDIO && !path.begins_with(OWNERS):
			played += 1
			check_has(ours, path, "made by tools/sounds.gd")
	for path in ours:
		check(loaded.has(path) || path == Sounds.SOUNDS["drone"]["file"], "%s is used" % path)
	check_ge(played, ours.size() - 1, "all of them")

func test_every_sound_is_heard_and_none_too_loud() -> void:
	for named in Sounds.SOUNDS:
		var sound := Sounds.SOUNDS[named]
		var path := sound["file"] as String
		if named == "drone" && !FileAccess.file_exists(path):
			continue # the owner's track is in
		var stream := AudioStreamWAV.load_from_file(path)
		var samples := samplesOf(path)
		var channels := 2 if stream.stereo else 1
		check_near(stream.get_length(), sound["seconds"] as float, 0.002, "%s: its length" % named)
		check_near(WimiSynth.loudness_db(samples, stream.mix_rate * channels), sound["loud"] as float, 1.0, "%s: how loud" % named)
		check_le(linear_to_db(WimiSynth.peak(samples)), sound["peak"] as float, "%s: its highest" % named)
		check_lt(sound["peak"] as float, -0.9, "%s never clips" % named)
		var sum := 0.0
		for sample in samples:
			sum += sample
		check_near(sum / samples.size(), 0.0, 0.0005, "%s: around nothing" % named)
		if !(sound.get("loops", false) as bool):
			check_near(samples[0], 0.0, 0.0002, "%s starts from silence" % named)
			check_near(samples[-1], 0.0, 0.0002, "%s ends in it" % named)
			check_eq((load(path) as AudioStreamWAV).loop_mode, AudioStreamWAV.LOOP_DISABLED, "%s: once" % named)

func test_what_goes_on_has_no_click_in_it() -> void:
	for named in Sounds.SOUNDS:
		var path := Sounds.SOUNDS[named]["file"] as String
		if !(Sounds.SOUNDS[named].get("loops", false) as bool) || !FileAccess.file_exists(path):
			continue
		var stream := load(path) as AudioStreamWAV
		check_eq(stream.loop_mode, AudioStreamWAV.LOOP_FORWARD, "%s goes on by itself" % named)
		check_eq(stream.loop_begin, Sounds.LOOPS_FROM, "%s: not to the two silent samples Godot puts first in a browser" % named)
		var samples := samplesOf(path)
		var channels := 2 if stream.stereo else 1
		check_eq(stream.loop_end, samples.size() / channels - 1, "%s: from its last sample" % named)
		for channel in channels:
			check_eq(samples[samples.size() - channels + channel], samples[Sounds.LOOPS_FROM * channels + channel], "%s: which is the one it goes back to" % named)
		smooth(stream, named)

## As the mixer plays it: the step over the end is no bigger than others near.
func smooth(stream: AudioStreamWAV, named: String) -> void:
	var playback := stream.instantiate_playback()
	playback.start(stream.get_length() - 0.1)
	var heard := playback.mix_audio(AudioServer.get_mix_rate() / stream.mix_rate, int(0.2 * stream.mix_rate))
	var steps: Array[float] = []
	for i in range(1, heard.size()):
		steps.append((heard[i] - heard[i - 1]).length())
	var middle := steps.size() / 2
	var before: float = steps.slice(0, middle - 200).max()
	check_gt(before, 0.0, "%s: there is sound" % named)
	check_le(steps.slice(middle - 40, middle + 40).max(), before, "%s: going round is no click" % named)

func test_the_tool_makes_the_same_sounds_again() -> void:
	for named: String in ["button", "lever", "hit", "dash"]:
		var again := Sounds.wav(named, Sounds.made(named))
		var kept := AudioStreamWAV.load_from_file(Sounds.SOUNDS[named]["file"] as String)
		check(again.data == kept.data, "%s: run tools/sounds.gd" % named)

func test_a_new_track_only_has_to_be_put_there() -> void:
	for kind: String in ["mp3", "ogg", "wav"]:
		check_has(World.MUSIC, OWNERS + kind)
	check_eq(World.MUSIC[-1], Sounds.SOUNDS["drone"]["file"], "until then, the drone")
	check(World.song() != null, "something plays")
	for track: AudioStream in [AudioStreamMP3.new(), AudioStreamOggVorbis.new()]:
		check_eq(World.goingRound(track).get("loop"), true, "%s goes round, whatever its import says" % track.get_class())
	var track := WimiSynth.to_wav(WimiSynth.oscillator(0.5, 220.0), WimiSynth.DEFAULT_RATE)
	World.goingRound(track)
	check_eq([track.loop_mode, track.loop_begin, track.loop_end], [AudioStreamWAV.LOOP_FORWARD, 2, 15999], "so does a .wav")

func test_the_music_and_the_sounds_are_small() -> void:
	var drone := load(Sounds.SOUNDS["drone"]["file"] as String) as AudioStreamWAV
	if drone != null:
		check_eq(drone.format, AudioStreamWAV.FORMAT_QOA)
		check_lt(drone.data.size() / 1e6, 1.5, "MB")
	var all := 0
	for named in Sounds.SOUNDS:
		if named != "drone":
			all += (load(Sounds.SOUNDS[named]["file"] as String) as AudioStreamWAV).data.size()
	check_lt(all / 1e6, 0.7, "MB, all the sounds")

func test_nothing_by_others_is_left() -> void:
	var files := Game.new().gameFiles("res://")
	check_gt(files.size(), 100, "found the game")
	for path in files:
		for named in GONE:
			check(!path.to_lower().contains("/" + named) && !path.to_lower().contains(" " + named), "%s went" % path)

func test_credits_md_lists_what_there_is() -> void:
	var credits := FileAccess.get_file_as_string("res://CREDITS.md")
	for path: String in Game.new().loadedByTheGame():
		if path.get_extension() in AUDIO + ["png", "exr", "otf"] && !path.begins_with("res://addons/"):
			check(credits.contains(path.get_file()), "%s is in CREDITS.md" % path)
	for named in AUTHORS:
		check(!credits.contains(named), "%s has nothing in the game any more" % named)
