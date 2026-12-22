extends Node
## Starts the game and moves between the menu and the garden.
##
## Handy when testing co-op on one computer (after "--" on the command line):
##   --solo, --host, or --join=ADDRESS, each with an optional --name=NAME and --port=PORT

@onready var world: World = $World
@onready var _screen: CanvasLayer = $Screen

var _port := Session.DEFAULT_PORT
var _menu := MainMenu.new()
var _hud := Hud.new()
var _pause := PauseMenu.new()


func _ready() -> void:
	_read_options()
	_screen.add_child(_hud)
	_screen.add_child(_pause)
	_screen.add_child(_menu)
	_hud.visible = false
	_menu.solo_chosen.connect(_start_solo)
	_menu.host_chosen.connect(_start_host)
	_menu.join_chosen.connect(_start_join)
	_menu.join_canceled.connect(_return_to_menu)
	_pause.resumed.connect(_capture_mouse)
	_pause.left.connect(_return_to_menu)
	Session.joined.connect(_enter_garden)
	Session.join_failed.connect(_menu.show_status)
	Session.ended.connect(_return_to_menu)
	_menu.focus_first()
	_follow_command_line()


func _unhandled_input(event: InputEvent) -> void:
	if not Session.is_active():
		return
	if event.is_action_pressed("pause"):
		_pause.open()
	elif event.is_action_pressed("wave"):
		Session.send_wave()
	elif event.is_action_pressed("pass_hour"):
		Session.skip_hours(1.0)


func _notification(what: int) -> void:
	# Release the mouse when the player switches to another window.
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and is_node_ready():
		if Session.is_active() and not _pause.visible and DisplayServer.get_name() != "headless":
			_pause.open()


## Runs before the menu is built, because the menu shows the name.
func _read_options() -> void:
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--name="):
			Settings.gnome_name = argument.trim_prefix("--name=")
		elif argument.begins_with("--port="):
			_port = argument.trim_prefix("--port=").to_int()


func _follow_command_line() -> void:
	for argument in OS.get_cmdline_user_args():
		if argument == "--solo":
			_start_solo()
		elif argument == "--host":
			_start_host()
		elif argument.begins_with("--join="):
			_start_join(argument.trim_prefix("--join="))


func _start_solo() -> void:
	Session.start_solo(_menu.take_profile())
	_enter_garden()


func _start_host() -> void:
	var error := Session.start_host(_menu.take_profile(), _port)
	if error != OK:
		_menu.show_status("Could not open the garden to friends. Is it already open in another window?")
		return
	_enter_garden()


func _start_join(address: String) -> void:
	if Session.join(address, _menu.take_profile(), _port) != OK:
		_menu.show_status("That address does not look right. It should look like 192.168.1.20.")
		return
	_menu.show_status("Walking over...", true)


func _enter_garden() -> void:
	_menu.show_status("")
	_menu.visible = false
	_menu.process_mode = Node.PROCESS_MODE_DISABLED
	_hud.visible = true
	_hud.begin()
	world.enter()
	_capture_mouse()


func _return_to_menu(message := "") -> void:
	Session.leave()
	world.leave()
	get_tree().paused = false
	_pause.visible = false
	_hud.visible = false
	_menu.visible = true
	_menu.process_mode = Node.PROCESS_MODE_INHERIT
	_menu.show_status(message)
	_menu.focus_first()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _capture_mouse() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
