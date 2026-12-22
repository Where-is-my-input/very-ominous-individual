extends "res://tests/pad_case.gd"
## The run's time, as the ending and the in-game timer show it.

const ENDING := "res://Scenes/game_over.tscn"
const SHOWN: Dictionary[float, String] = {
	0.0: "00:00:00.000",
	0.084: "00:00:00.084",
	59.5: "00:00:59.500",
	3599.25: "00:59:59.250",
	3725.84: "01:02:05.840",
	36000.0: "10:00:00.000",
}

func after_each() -> void:
	await super()
	Stats.set_process(true)
	Stats.time = 0.0

## Stops the clock at `time`.
func stopAt(time: float) -> void:
	Stats.set_process(false)
	Stats.time = time
	Stats._process(0.0)

func test_the_ending_shows_the_time() -> void:
	for time: float in SHOWN:
		stopAt(time)
		await open(ENDING)
		check_eq(get_tree().current_scene.lbl_time.text, SHOWN[time], "%.3f s" % time)

func test_the_in_game_timer_shows_the_same() -> void:
	var hud: Node = load("res://Scenes/hud.tscn").instantiate()
	add_child(hud)
	for time: float in SHOWN:
		stopAt(time)
		hud.updateTimer()
		var shown: String = hud.hours.text + hud.minutes.text + hud.seconds.text + hud.miliseconds.text
		check_eq(shown, SHOWN[time], "%.3f s" % time)
	hud.free()
