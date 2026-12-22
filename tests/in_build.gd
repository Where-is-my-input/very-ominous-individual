extends Node
## Plays an exported build from its menu to its ending and into New Game+, as
## whole_run_test.gd does in the editor. Only "tools/release.sh --check" puts it in a build,
## as an autoload, and never in one to upload.

const WholeRun := preload("res://tests/whole_run_test.gd")

func _ready() -> void:
	await get_tree().create_timer(1.0).timeout
	print("IN BUILD starts: %s, %s, editor %s" % [OS.get_name(), ProjectSettings.get_setting("application/config/version"), OS.has_feature("editor")])
	var run := WholeRun.new()
	run.tree = get_tree()
	get_tree().root.add_child(run)
	await run.before_each()
	await run.test_from_the_menu_to_the_void_and_into_new_game_plus()
	await run.after_each()
	for failure in run.failures:
		print("IN BUILD failed: " + failure)
	print("IN BUILD %s: %d checks" % ["ok" if run.failures.is_empty() else "NOT OK", run.checks])
	get_tree().quit(int(!run.failures.is_empty()))
