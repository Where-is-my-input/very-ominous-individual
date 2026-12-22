extends RefCounted
## What plays in a run, for world.gd. Alone here, so that it can be asked for before the world is loaded
## (loading.gd).

# The first of these that is there. To change the music, put a track in
# SoundTracks/ as ominous.mp3, .ogg or .wav: nothing else is needed. Until then it is the
# drone that tools/sounds.gd makes, which can go once there is one.
const MUSIC: Array[String] = ["res://SoundTracks/ominous.mp3", "res://SoundTracks/ominous.ogg",
	"res://SoundTracks/ominous.wav", "res://SoundTracks/drone.wav"]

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
