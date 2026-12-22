extends "res://tests/rate_case.gd"
## At 144 frames a second. The tests themselves are in rate_case.gd.

const ENGINE_ARGS := ["--fixed-fps", "144"]

func _init() -> void:
	fps = 144.0

func test_the_jump_cooldown() -> void:
	await jumpCooldown()

func test_the_dash_cooldown() -> void:
	await dashCooldown()

func test_the_bars_fill() -> void:
	await barsFill()

func test_a_dash_reaches_as_far() -> void:
	await dashReach()

func test_the_light_kills() -> void:
	await lightKills()

func test_the_dark_heals() -> void:
	await darkHeals()

func test_a_death_fills_the_bar_and_stops_the_fire() -> void:
	await deathResets()

func test_a_press_counts_once() -> void:
	await pressesCount()
