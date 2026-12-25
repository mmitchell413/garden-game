extends Node
## Plays the real game from a list of steps, using the same keys, mouse and buttons a
## person would, and saves screenshots. Reviewer agents and people can both use it through
## tools/playtest.sh, which also lists the steps. They are in play_steps.gd.

const Steps := preload("res://tools/play_steps.gd")
const MAIN_SCENE := preload("res://scenes/main.tscn")

var _main: Node
var _steps := Steps.new()


func _notification(what: int) -> void:
	# Long capture runs may lose desktop focus. Never change the real game's
	# focus behavior or resume an intentional pause in a menu test.
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and _steps.unattended and is_instance_valid(_main):
		if Session.is_active() and not _main._hud.menu.visible:
			_resume_capture.call_deferred()


func _resume_capture() -> void:
	if is_instance_valid(_main) and _main._hud.menu.visible:
		_main._hud.menu.close()


func _ready() -> void:
	Controls.simulate_mouse = true
	var steps: Array[String] = []
	for argument in OS.get_cmdline_user_args():
		if argument == "--unattended":
			_steps.unattended = true
		elif argument.begins_with("out="):
			_steps.folder = argument.trim_prefix("out=")
		elif not argument.begins_with("--"):
			# The game itself reads the rest, such as --join=127.0.0.1.
			steps.append(argument)
	_main = MAIN_SCENE.instantiate()
	add_child(_main)
	_steps.main = _main
	add_child(_steps)
	# Drawing is slow without a graphics card, so only draw when a picture is wanted.
	RenderingServer.render_loop_enabled = false
	for i in 5:
		await get_tree().process_frame
	for step in steps:
		if step.strip_edges() != "" and not await _steps.run(step):
			printerr("Unknown or impossible step: ", step)
			get_tree().quit(1)
			return
	get_tree().quit()
