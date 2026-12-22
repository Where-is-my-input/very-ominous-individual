extends SceneTree
## Makes every sound of the game (N23) from nothing, with the shared module's synthesizer
## (addons/wimi_audio, which only this needs: it stays out of the build). Run it after a
## change; it gives the same files every time:
##   godot --headless --path . --log-file build/sounds.log --script res://tools/sounds.gd
## Then `--import`. `-- --only=lever` makes one. Files that loop say so in their .import.
##
## They are the sounds of a world drawn with a pen: nibs, paper, dry wood, breath.

const Synth := preload("res://addons/wimi_audio/wimi_synth.gd")
const RATE := 44100
const LOOPS_FROM := 2 # the sample a loop goes back to, as its .import says (see goesRound)

## Each sound: its file, how long it is (s), the loudest it gets in 50 ms and its highest
## sample (dB, of full).
const SOUNDS: Dictionary[String, Dictionary] = {
	"button": {"file": "res://SFX/button.wav", "seconds": 0.5, "loud": -33.0, "peak": -13.0},
	"wind_long": {"file": "res://SFX/wind_long.wav", "seconds": 6.69, "loud": -29.0, "peak": -18.0, "rate": 22050},
	"wind_twice": {"file": "res://SFX/wind_twice.wav", "seconds": 6.71, "loud": -30.0, "peak": -18.0, "rate": 22050},
	"wind_short": {"file": "res://SFX/wind_short.wav", "seconds": 1.71, "loud": -30.0, "peak": -18.0, "rate": 22050},
	"lever": {"file": "res://SFX/lever.wav", "seconds": 0.205, "loud": -19.0, "peak": -4.0},
	"burning": {"file": "res://SFX/burning.wav", "seconds": 5.02, "loud": -9.5, "peak": -1.0, "loops": true},
	"spider": {"file": "res://SFX/spider.wav", "seconds": 3.672, "loud": -36.0, "peak": -12.0, "rate": 55125},
	"hit": {"file": "res://SFX/hit.wav", "seconds": 0.653, "loud": -25.0, "peak": -6.0},
	"dash": {"file": "res://SFX/dash.wav", "seconds": 0.422, "loud": -33.0, "peak": -15.0},
	"drone": {"file": "res://SoundTracks/drone.wav", "seconds": 72.0, "loud": -22.0, "peak": -9.0, "loops": true, "rate": 22050, "stereo": true},
}

func _initialize() -> void:
	var only := ""
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--only="):
			only = argument.trim_prefix("--only=")
	for named in SOUNDS:
		if only == "" || only == named:
			var sound := SOUNDS[named]
			var samples := made(named)
			var error := wav(named, samples).save_to_wav(sound["file"] as String)
			print("%-8s %s" % [named, error_string(error)])
	quit()

static func wav(named: String, samples: PackedFloat32Array) -> AudioStreamWAV:
	return Synth.to_wav(samples, rateOf(named), false, SOUNDS[named].get("stereo", false) as bool, false)

static func rateOf(named: String) -> int:
	return SOUNDS[named].get("rate", RATE) as int

## The samples of a sound, as its file has them.
static func made(named: String) -> PackedFloat32Array:
	match named:
		"button": return finished(named, button())
		"wind_long": return finished(named, windLong())
		"wind_twice": return finished(named, windTwice())
		"wind_short": return finished(named, windShort())
		"lever": return finished(named, lever())
		"burning": return goesRound(levelled(named, burning()), 1)
		"spider": return finished(named, spider())
		"hit": return finished(named, hit())
		"dash": return finished(named, dash())
		"drone": return goesRound(levelled(named, drone()), 2)
	return PackedFloat32Array()

# --- The ends -----------------------------------------------------------------

## Cut to its length, from silence to silence, at its level.
static func finished(named: String, samples: PackedFloat32Array) -> PackedFloat32Array:
	samples.resize(Synth.samples_for(SOUNDS[named]["seconds"] as float, rateOf(named)))
	centred(samples)
	Synth.apply_fades(samples, 0.0006, 0.012, rateOf(named))
	return levelled(named, samples)

static func levelled(named: String, samples: PackedFloat32Array) -> PackedFloat32Array:
	var sound := SOUNDS[named]
	var channels := 2 if (sound.get("stereo", false) as bool) else 1
	centred(samples)
	var top := db_to_linear(sound["peak"] as float)
	# Rounding off the highest takes from its loudness: again, until it is there.
	for i in 3:
		Synth.normalize_loudness(samples, sound["loud"] as float, 100.0, rateOf(named) * channels)
		Synth.soft_limit(samples, top * 0.6, top)
	return samples

static func centred(samples: PackedFloat32Array) -> void:
	var sum := 0.0
	for sample in samples:
		sum += sample
	var off := sum / maxi(samples.size(), 1)
	for i in samples.size():
		samples[i] -= off

## A loop that ends where it begins, as a file: Godot goes from the last sample but one
## back to LOOPS_FROM (its .import says where), and reads the last on the way there.
static func goesRound(circle: PackedFloat32Array, channels: int) -> PackedFloat32Array:
	# From a quiet spot, near nothing, so that starting it is no click either.
	var frames := circle.size() / channels
	var from := 0
	var least := INF
	for frame in frames / 40:
		var level := 0.0
		for channel in channels:
			level += absf(circle[frame * channels + channel])
		if level < least:
			least = level
			from = frame
	var samples := PackedFloat32Array()
	for frame in range(-LOOPS_FROM, frames + 1):
		for channel in channels:
			samples.append(circle[posmod(from + frame, frames) * channels + channel])
	return samples

# --- What they are made of ----------------------------------------------------

## Something struck: each part (Hz, how fast it dies, how loud) rings by itself.
static func struck(seconds: float, parts: Array[Vector3], rate := RATE, attack := 0.0003) -> PackedFloat32Array:
	var rings: Array[PackedFloat32Array] = []
	for part in parts:
		rings.append(Synth.scale(Synth.apply_attack_decay(Synth.oscillator(seconds, part.x, part.x * 0.985, Synth.Wave.SINE, rate), attack, part.y, rate), part.z))
	return Synth.mix(rings)

## A short scratch or tick of noise between two pitches.
static func tick(seconds: float, low: float, high: float, dies: float, level: float, from: int) -> PackedFloat32Array:
	return Synth.scale(Synth.apply_attack_decay(Synth.noise(seconds, from, high, -1.0, low, RATE), 0.0003, dies, RATE), level)

static func after(seconds: float, samples: PackedFloat32Array, rate := RATE) -> PackedFloat32Array:
	return Synth.delay(samples, seconds, rate)

## The level goes through these points (s, level), smoothly.
static func shaped(samples: PackedFloat32Array, points: Array[Vector2], rate := RATE) -> PackedFloat32Array:
	var part := 0
	for i in samples.size():
		var t := float(i) / rate
		while part < points.size() - 2 && t > points[part + 1].x:
			part += 1
		samples[i] *= lerpf(points[part].y, points[part + 1].y, smoothstep(points[part].x, points[part + 1].x, t))
	return samples

## Wanders between -1 and 1, and is back after `every` s. Each `which` goes its own way.
static func drift(t: float, every: float, which: int) -> float:
	var turn := TAU * t / every
	return (sin(turn + which * 1.7) + 0.7 * sin(2.0 * turn + which * 2.9 + 1.0) + 0.5 * sin(3.0 * turn + which * 4.1 + 2.0)) / 1.9

## What resonates at `hz` (called with the time), as air in a hollow. With `isRound` its end
## goes on into its start.
static func resonant(samples: PackedFloat32Array, hz: Callable, q: float, isRound := false, rate := RATE) -> PackedFloat32Array:
	var heard := PackedFloat32Array()
	heard.resize(samples.size())
	var k := 1.0 / q
	var low := 0.0
	var band := 0.0
	var g := 0.0
	for lap in (2 if isRound else 1):
		for i in samples.size():
			if i & 31 == 0:
				g = tan(PI * clampf(hz.call(float(i) / rate) as float, 20.0, rate * 0.4) / rate)
			var over := samples[i] - low
			var now := (band + g * over) / (1.0 + g * (g + k))
			var under := low + g * now
			band = 2.0 * now - band
			low = 2.0 * under - low
			heard[i] = now * k
	return heard

static func noise(seconds: float, from: int, rate := RATE) -> PackedFloat32Array:
	return Synth.noise(seconds, from, 0.0, -1.0, 0.0, rate)

## Its level times `level` (called with the time).
static func moved(samples: PackedFloat32Array, level: Callable, rate := RATE) -> PackedFloat32Array:
	for start in range(0, samples.size(), 32):
		var from := level.call(float(start) / rate) as float
		var to := level.call(float(start + 32) / rate) as float
		for i in range(start, mini(start + 32, samples.size())):
			samples[i] *= lerpf(from, to, (i - start) / 32.0)
	return samples

# --- The sounds ---------------------------------------------------------------

## A plate of dry wood gives way under a foot, and something under it catches.
static func button() -> PackedFloat32Array:
	return Synth.echo(Synth.mix([
		tick(0.012, 1800.0, 12000.0, 420.0, 1.5, 11),
		struck(0.12, [Vector3(172, 48, 0.5), Vector3(418, 62, 0.42), Vector3(873, 90, 0.3), Vector3(1610, 140, 0.24)]),
		after(0.027, Synth.mix([
			tick(0.008, 2500.0, 14000.0, 600.0, 1.4, 12),
			struck(0.09, [Vector3(1240, 95, 0.22), Vector3(2310, 130, 0.34), Vector3(3870, 170, 0.24), Vector3(6120, 260, 0.12)]),
		])),
		after(0.04, Synth.scale(shaped(noise(0.14, 13), [Vector2(0, 0), Vector2(0.02, 1), Vector2(0.14, 0)]), 0.025)),
	]), 0.043, 0.22, 4, 0.22, RATE)

## Air through a long hollow: a low howl that wanders, breath over it, a thin whistle.
static func wind(seconds: float, from: int, howl: float, reach: float, gust: Array[Vector2]) -> PackedFloat32Array:
	const WINDS := 22050 # their rate: nothing in them is higher, and they take half the room
	var every := seconds * 1.3
	var parts: Array[PackedFloat32Array] = [
		Synth.scale(resonant(noise(seconds, from, WINDS), func(t: float) -> float: return howl * (1.0 + reach * drift(t, every, from)), 9.0, false, WINDS), 1.0),
		Synth.scale(resonant(noise(seconds, from + 1, WINDS), func(t: float) -> float: return howl * 1.93 * (1.0 + reach * 0.8 * drift(t, every, from + 1)), 13.0, false, WINDS), 0.62),
		Synth.scale(resonant(noise(seconds, from + 2, WINDS), func(t: float) -> float: return howl * 2.9 * (1.0 + reach * drift(t, every, from)), 1.6, false, WINDS), 0.22),
		Synth.scale(resonant(noise(seconds, from + 3, WINDS), func(_t: float) -> float: return howl * 0.45, 1.2, false, WINDS), 0.3),
		Synth.scale(Synth.highpass(Synth.noise(seconds, from + 4, 5200.0, -1.0, 1600.0, WINDS), 1600.0, WINDS), 0.05),
		Synth.scale(resonant(noise(seconds, from + 5, WINDS), func(t: float) -> float: return howl * 4.3 * (1.0 + 0.07 * drift(t, seconds * 0.7, from + 2)), 55.0, false, WINDS), 0.42),
	]
	# Each blows by itself; the whistle only where it blows hardest.
	for i in parts.size():
		moved(parts[i], func(t: float) -> float: return 0.72 + 0.28 * drift(t, seconds * 0.43 + i * 0.11, from + i * 3), WINDS)
	shaped(parts[5], [Vector2(0, 0), Vector2(gust[1].x, 0.1), Vector2(gust[2].x, 1), Vector2(gust[3].x, 0.2), Vector2(seconds, 0)], WINDS)
	return shaped(Synth.lowpass(Synth.mix(parts), 900.0, WINDS, 2), gust, WINDS)

static func windLong() -> PackedFloat32Array:
	return wind(6.69, 100, 318.0, 0.24, [Vector2(0, 0), Vector2(1.3, 0.3), Vector2(2.7, 1), Vector2(3.9, 0.36), Vector2(4.8, 0.3), Vector2(6.69, 0)])

## Two gusts, the second one answering lower.
static func windTwice() -> PackedFloat32Array:
	return wind(6.71, 217, 372.0, 0.3, [Vector2(0, 0), Vector2(1.0, 0.42), Vector2(1.9, 0.8), Vector2(3.1, 0.24), Vector2(4.4, 1), Vector2(6.71, 0)])

## A short one, gone by.
static func windShort() -> PackedFloat32Array:
	return wind(1.71, 331, 402.0, 0.34, [Vector2(0, 0), Vector2(0.35, 0.4), Vector2(0.66, 1), Vector2(1.05, 0.3), Vector2(1.71, 0)])

## Teeth slip by, and an old iron bar falls into its place.
static func lever() -> PackedFloat32Array:
	var parts: Array[PackedFloat32Array] = []
	for i in 3:
		var at := [0.0, 0.017, 0.031][i] as float
		parts.append(after(at, Synth.scale(tick(0.006, 2200.0, 14000.0, 700.0, 1.0, 21 + i), 0.9)))
		parts.append(after(at, Synth.scale(struck(0.03, [Vector3(2140.0 + i * 170.0, 190, 0.5), Vector3(4480.0 + i * 260.0, 240, 0.35)]), 0.4)))
	parts.append(after(0.044, Synth.mix([
		tick(0.05, 900.0, 11000.0, 95.0, 2.2, 27),
		struck(0.16, [Vector3(92, 30, 0.45), Vector3(187, 38, 0.36), Vector3(463, 40, 0.32), Vector3(1130, 42, 0.3),
			Vector3(1874, 36, 0.36), Vector3(2933, 32, 0.4), Vector3(4391, 35, 0.34), Vector3(6240, 45, 0.24)]),
	])))
	parts.append(after(0.092, Synth.scale(struck(0.1, [Vector3(1874, 60, 0.3), Vector3(2933, 70, 0.25), Vector3(5210, 90, 0.2)]), 0.35))) # it bounces
	return Synth.mix(parts)

## Fire that eats paper: a low roar that never holds still, the hiss of what it burns, sparks.
static func burning() -> PackedFloat32Array:
	const SECONDS := 5.02
	var roar := Synth.lowpass(Synth.noise_bed(SECONDS, 41, 90.0, 420.0, RATE), 380.0, RATE, 2, true)
	moved(roar, func(t: float) -> float: return 1.0 + 0.3 * drift(t, SECONDS / 9.0, 1) + 0.3 * drift(t, SECONDS / 4.0, 2))
	var lick := resonant(Synth.noise_bed(SECONDS, 42, 100.0, 3000.0, RATE), func(t: float) -> float: return 460.0 + 210.0 * drift(t, SECONDS / 6.0, 3), 2.2, true)
	Synth.lowpass(lick, 1300.0, RATE, 1, true)
	moved(lick, func(t: float) -> float: return 0.7 + 0.5 * drift(t, SECONDS / 11.0, 4))
	var hiss := Synth.noise_bed(SECONDS, 43, 2600.0, 7800.0, RATE)
	moved(hiss, func(t: float) -> float: return 0.6 + 0.45 * drift(t, SECONDS / 7.0, 5))
	var sparks := Synth.silence(SECONDS + 0.2, RATE)
	var random := RandomNumberGenerator.new()
	random.seed = 44
	for i in 150:
		var at := int(random.randf() * SECONDS * RATE)
		var hz := 900.0 * pow(7.0, random.randf())
		var level := 0.12 + 0.88 * pow(random.randf(), 3.5) # few are loud
		var long := random.randf_range(0.004, 0.022)
		var spark := Synth.mix([tick(long, hz * 0.6, hz * 2.0, 3.5 / long, 1.4, 500 + i), struck(long, [Vector3(hz, 4.0 / long, 0.5)])])
		for k in spark.size():
			sparks[at + k] += spark[k] * level
	return Synth.mix([Synth.scale(roar, 4.2), Synth.scale(lick, 0.7), Synth.scale(hiss, 0.05), Synth.scale(Synth.wrap_tail(sparks, roar.size()), 1.1)])

## It talks to itself: runs of dry clicks, needles tapping, and a breath through its teeth.
## The game plays it five times as fast when it has seen someone: from 0.8 to 4, the fastest a
## browser can (spider.gd). So its file is as much too fast, by its rate: 4.59 s in 3.672.
static func spider() -> PackedFloat32Array:
	const SECONDS := 4.59
	var random := RandomNumberGenerator.new()
	random.seed = 61
	var clicks := Synth.silence(SECONDS + 0.2, RATE)
	var breath := noise(SECONDS, 62)
	var level := PackedFloat32Array()
	level.resize(SECONDS * 100 as int + 40)
	# Where each run starts, how many clicks, the time between two at first and at last.
	for run: Array in [[0.10, 7, 0.095, 0.034], [0.86, 4, 0.05, 0.075], [1.42, 13, 0.07, 0.024], [2.44, 3, 0.12, 0.1],
			[2.96, 9, 0.032, 0.07], [3.78, 6, 0.075, 0.03]]:
		var at := run[0] as float
		var count := run[1] as int
		for i in count:
			var along := float(i) / (count - 1)
			var pitch := random.randf_range(0.86, 1.16) * (1.0 + 0.2 * along)
			var strong := random.randf_range(0.45, 1.0) * (0.55 + 0.45 * sin(PI * along))
			var click := Synth.mix([tick(0.004, 1500.0, 9000.0, 1100.0, 1.0, 700 + i),
				struck(0.03, [Vector3(1180.0 * pitch, 260, 0.5), Vector3(2240.0 * pitch, 300, 0.6), Vector3(3710.0 * pitch, 360, 0.4)])])
			for k in click.size():
				clicks[int(at * RATE) + k] += click[k] * strong
			at += lerpf(run[2] as float, run[3] as float, along) * random.randf_range(0.85, 1.15)
		for k in level.size():
			var t := k / 100.0
			level[k] = maxf(level[k], smoothstep((run[0] as float) - 0.1, (run[0] as float) + 0.05, t) * (1.0 - smoothstep(at - 0.05, at + 0.3, t)))
	# Its feet, between the runs.
	for i in 26:
		var at := random.randf_range(0.05, SECONDS - 0.1)
		var tap := struck(0.018, [Vector3(random.randf_range(2600.0, 3900.0), 420, 0.12), Vector3(640, 380, 0.08)])
		for k in tap.size():
			clicks[int(at * RATE) + k] += tap[k] * random.randf_range(0.3, 1.0)
	breath = resonant(breath, func(t: float) -> float: return 2300.0 + 500.0 * drift(t, SECONDS, 7), 2.5)
	moved(breath, func(t: float) -> float: return (0.12 + 0.88 * level[int(t * 100.0)]) * (0.55 + 0.45 * sin(TAU * 31.0 * t)))
	return shaped(Synth.mix([clicks, Synth.scale(breath, 0.045)]), [Vector2(0, 0), Vector2(0.06, 1), Vector2(SECONDS - 0.25, 1), Vector2(SECONDS, 0)])

## Fangs close, something gives, and the air goes out.
static func hit() -> PackedFloat32Array:
	var crunch: Array[PackedFloat32Array] = []
	var random := RandomNumberGenerator.new()
	random.seed = 81
	for i in 9:
		var hz := random.randf_range(700.0, 2600.0)
		crunch.append(after(0.02 + 0.011 * i + random.randf_range(0.0, 0.006), tick(0.012, hz * 0.6, hz * 1.8, 330.0, random.randf_range(0.5, 1.2) * (1.0 - i * 0.08), 820 + i)))
	var gasp := Synth.svf(noise(0.5, 83), Synth.Filter.BANDPASS, 1500.0, 380.0, 2.4, RATE)
	return Synth.mix([
		tick(0.005, 1500.0, 12000.0, 700.0, 1.8, 84),
		after(0.013, struck(0.06, [Vector3(1420, 120, 0.4), Vector3(2650, 150, 0.35), Vector3(4180, 190, 0.2)])),
		after(0.013, tick(0.005, 1200.0, 10000.0, 700.0, 0.9, 85)),
		after(0.016, Synth.scale(Synth.apply_attack_decay(Synth.oscillator(0.34, 128.0, 44.0, Synth.Wave.SINE, RATE, [0.3, 0.12]), 0.003, 15.0, RATE), 1.1)),
		Synth.scale(Synth.mix(crunch), 1.7),
		after(0.09, Synth.scale(shaped(gasp, [Vector2(0, 0), Vector2(0.07, 1), Vector2(0.2, 0.45), Vector2(0.5, 0)]), 0.42)),
	])

## A pen thrown across paper, with the air it moves.
static func dash() -> PackedFloat32Array:
	const SECONDS := 0.422
	var gust: Array[Vector2] = [Vector2(0, 0), Vector2(0.05, 0.75), Vector2(0.11, 1), Vector2(0.24, 0.32), Vector2(SECONDS, 0)]
	var air := resonant(noise(SECONDS, 91), func(t: float) -> float: return lerpf(420.0, 1500.0, sin(PI * pow(t / SECONDS, 0.55))), 1.8)
	var hollow := resonant(noise(SECONDS, 92), func(t: float) -> float: return lerpf(700.0, 290.0, t / SECONDS), 6.0)
	var scratch := Synth.biquad(noise(SECONDS, 93), Synth.Filter.BANDPASS, 5200.0, 1.1, RATE)
	# The nib catches in the grain of the paper, less and less often.
	var grain := Synth.lowpass(noise(SECONDS, 94), 260.0, RATE, 2)
	for i in scratch.size():
		scratch[i] *= clampf(absf(grain[i]) * 14.0, 0.0, 1.0)
	var push := Synth.apply_attack_decay(Synth.oscillator(0.2, 150.0, 62.0, Synth.Wave.SINE, RATE), 0.008, 22.0, RATE)
	return Synth.mix([shaped(air, gust), Synth.scale(shaped(hollow, gust), 0.8), Synth.scale(push, 0.22),
		Synth.scale(shaped(scratch, [Vector2(0, 0), Vector2(0.03, 1), Vector2(0.15, 0.7), Vector2(0.3, 0)]), 0.36)])

# --- What plays until there is a song -----------------------------------------

## Low tones a hair apart that beat against each other, air in a far corridor, and now and
## then something that sounds as if it were a voice. Each part goes round in the whole of it.
static func drone() -> PackedFloat32Array:
	const SECONDS := 72.0
	var rate := rateOf("drone")
	var count := Synth.samples_for(SECONDS, rate)
	var sides: Array[PackedFloat32Array] = []
	for side in 2:
		var parts: Array[PackedFloat32Array] = []
		# Hz, how loud, how many times it comes and goes. The half step (58.3, 116.5) is what is uneasy.
		var tones: Array[Vector3] = [Vector3(55.0, 0.42, 1), Vector3(55.14, 0.3, 2), Vector3(82.4, 0.3, 3), Vector3(110.1, 0.45, 2), Vector3(110.3, 0.34, 5),
			Vector3(116.5, 0.2, 1), Vector3(164.8, 0.32, 4), Vector3(220.4, 0.3, 3), Vector3(233.1, 0.14, 2), Vector3(329.5, 0.15, 5), Vector3(440.9, 0.09, 4)]
		for i in tones.size():
			var hz := roundf((tones[i].x + side * 0.03) * SECONDS) / SECONDS # whole waves in the loop
			var tone := Synth.oscillator(SECONDS, hz, -1.0, Synth.Wave.SINE, rate)
			parts.append(moved(tone, func(t: float) -> float: return tones[i].y * (0.55 + 0.45 * drift(t, SECONDS / tones[i].z, i + side * 2)), rate))
		var corridor := resonant(noise(SECONDS, 120 + side, rate), func(t: float) -> float: return 262.0 + 60.0 * drift(t, SECONDS / 2.0, 3), 5.0, true, rate)
		parts.append(moved(corridor, func(t: float) -> float: return 2.4 * (0.5 + 0.5 * drift(t, SECONDS / 3.0, 4 + side)), rate))
		var far := resonant(noise(SECONDS, 130 + side, rate), func(t: float) -> float: return 720.0 + 160.0 * drift(t, SECONDS / 4.0, 6), 9.0, true, rate)
		parts.append(moved(far, func(t: float) -> float: return 0.8 * (0.5 + 0.5 * drift(t, SECONDS / 5.0, 7 + side)), rate))
		# Far off, sinking: at (s), Hz, how loud on each side.
		for call: Array in [[13.0, 146.8, 0.3, 0.12], [35.5, 138.6, 0.12, 0.28], [52.0, 155.6, 0.2, 0.16]]:
			parts.append(after(call[0] as float, farVoice(call[1] as float, call[2 + side] as float, rate), rate))
		# Bowed iron, once from each side.
		parts.append(after(24.0 + side * 0.05, bowed(rate, 0.05 if side == 0 else 0.02), rate))
		parts.append(after(61.0 + side * 0.04, bowed(rate, 0.018 if side == 0 else 0.045), rate))
		var whole := Synth.wrap_tail(Synth.mix(parts), count)
		# Quietest where it goes round.
		sides.append(moved(whole, func(t: float) -> float: return 0.72 - 0.28 * cos(TAU * t / SECONDS), rate))
	var both := PackedFloat32Array()
	both.resize(count * 2)
	for i in count:
		both[i * 2] = sides[0][i]
		both[i * 2 + 1] = sides[1][i]
	return both

static func farVoice(hz: float, level: float, rate: int) -> PackedFloat32Array:
	var voice := Synth.oscillator(7.0, hz, hz * 0.917, Synth.Wave.SAW, rate)
	var mouth := Synth.mix([Synth.biquad(voice.duplicate(), Synth.Filter.BANDPASS, 310.0, 5.0, rate), Synth.scale(Synth.biquad(voice.duplicate(), Synth.Filter.BANDPASS, 790.0, 8.0, rate), 0.4)])
	for i in mouth.size(): # it trembles
		mouth[i] *= 1.0 + 0.16 * sin(TAU * 4.3 * i / rate)
	shaped(mouth, [Vector2(0, 0), Vector2(2.6, 1), Vector2(4.2, 0.7), Vector2(7.0, 0)], rate)
	return Synth.scale(Synth.echo(mouth, 0.41, 0.5, 5, 0.12, rate), level * 3.0)

static func bowed(rate: int, level: float) -> PackedFloat32Array:
	var parts: Array[PackedFloat32Array] = []
	for part: Vector2 in [Vector2(523.0, 1.0), Vector2(741.0, 0.6), Vector2(1187.0, 0.42), Vector2(1663.0, 0.2)]:
		parts.append(Synth.scale(Synth.oscillator(9.0, part.x, part.x * 0.996, Synth.Wave.SINE, rate), part.y))
	return Synth.scale(shaped(Synth.mix(parts), [Vector2(0, 0), Vector2(4.0, 1), Vector2(5.0, 0.6), Vector2(9.0, 0)], rate), level)
