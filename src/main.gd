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
var _photos := preload("res://src/ui/photo_mode.gd").new()
var _pause := PauseMenu.new()


func _ready() -> void:
	_read_options()
	Settings.changed.connect(_match_settings)
	_match_settings()
	_screen.add_child(_photos)
	_photos.setup(world, _hud)
	_screen.add_child(_hud)
	_screen.add_child(_pause)
	_screen.add_child(_menu)
	_hud.visible = false
	_menu.solo_chosen.connect(_start_solo)
	_menu.host_chosen.connect(_start_host)
	_menu.join_chosen.connect(_start_join)
	_menu.join_canceled.connect(_return_to_menu)
	_menu.start_over_chosen.connect(_start_over)
	_pause.resumed.connect(func() -> void:
		if _hud.is_card_open() or _hud.is_calendar_open():
			_hud.focus_card()
		else:
			_capture_mouse())
	_pause.left.connect(_return_to_menu)
	_pause.port = _port
	_hud.card_opened.connect(func() -> void: Controls.mouse_mode = Input.MOUSE_MODE_VISIBLE)
	_hud.card_closed.connect(func() -> void:
		if Session.is_active() and not _pause.visible:
			_capture_mouse())
	Session.joined.connect(_enter_garden)
	Session.join_failed.connect(_menu.show_status)
	Session.ended.connect(_return_to_menu)
	_refresh_saved_garden()
	_menu.focus_first()
	_follow_command_line()


## The expanding canvas keeps at least 1280 × 720 logical pixels at Largest.
func _fit_text() -> void:
	get_window().content_scale_factor = Settings.text_size


func _match_settings() -> void:
	_fit_text()
	var window := get_window()
	var is_full := window.mode in [Window.MODE_FULLSCREEN, Window.MODE_EXCLUSIVE_FULLSCREEN]
	if is_full != Settings.full_screen and DisplayServer.get_name() != "headless":
		window.mode = Window.MODE_FULLSCREEN if Settings.full_screen else Window.MODE_WINDOWED


func _unhandled_input(event: InputEvent) -> void:
	if not Session.is_active() or _pause.visible:
		return
	if _photos.visible:
		_photos.handle(event)
		return
	if event.is_action_pressed("camera") and not _hud.is_building() and Controls.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_photos.start()
	elif event.is_action_pressed("calendar") or ((event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel")) and _hud.is_calendar_open()):
		_hud.toggle_calendar()
	elif event.is_action_pressed("journal"):
		_hud.open_journal()
	elif event.is_action_pressed("inventory"):
		_hud.open_inventory()
	elif event.is_action_pressed("pause") and _hud.is_building():
		_hud.step_back_from_building()
	elif event.is_action_pressed("pause"):
		_pause.open()
	elif Controls.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return
	elif event.is_action_pressed("wave"):
		Session.send_wave()
	elif event.is_action_pressed("pass_hour"):
		Session.skip_hours(1.0)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		Session.save_garden()
	# Release the mouse when the player switches to another window.
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and is_node_ready():
		if Session.is_active() and not _pause.visible and DisplayServer.get_name() != "headless":
			_photos.close()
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
	_open_saved_garden()
	_enter_garden()


func _start_host() -> void:
	var error := Session.start_host(_menu.take_profile(), _port)
	if error != OK:
		_menu.show_status("Could not open the garden to friends. Is it already open in another window?")
		return
	_open_saved_garden()
	_enter_garden()


func _open_saved_garden() -> void:
	if not Session.keep_garden_at(GardenStore.DEFAULT_PATH):
		Session.told.emit.call_deferred("The saved garden could not be read, so it was set aside and a new one started.")


func _start_over() -> void:
	GardenStore.set_aside()
	_refresh_saved_garden()
	_menu.show_status("Your new garden is ready. The old one is kept in the save folder.")
	_menu.focus_first()


func _refresh_saved_garden() -> void:
	var saved := GardenStore.open()
	# The garden you left shows behind the menu.
	if saved.is_empty():
		Session.leave()
		Session.garden_replaced.emit()
	else:
		Session.show_saved(saved)
	_menu.set_saved_garden("" if saved.is_empty() else "%s, %s" % [Place.here.title, GardenCalendar.label(saved["day"])])


func _start_join(address: String) -> void:
	var port := _port
	var key := 0
	if Invite.looks_like_code(address):
		var invite := Invite.read(address)
		if invite == null:
			_menu.show_status("There is a slip in that code. It has three groups of four, like 7KQ2-M9XD-4TPB.")
			return
		address = invite.address
		port = invite.port
		key = invite.key
	if Session.join(address, _menu.take_profile(), port, key) != OK:
		_menu.show_status("That does not look right. Type an invite code, or an address such as 192.168.1.20.")
		return
	_menu.show_status("Walking over...", true)


func _enter_garden() -> void:
	_menu.show_status("")
	_menu.visible = false
	_menu.process_mode = Node.PROCESS_MODE_DISABLED
	_hud.visible = true
	world.enter()
	_hud.begin(world.own_gnome())
	_capture_mouse()


func _return_to_menu(message := "") -> void:
	_photos.close()
	_hud.close_cards()
	Session.leave()
	world.leave()
	get_tree().paused = false
	_pause.visible = false
	_hud.visible = false
	_menu.visible = true
	_menu.process_mode = Node.PROCESS_MODE_INHERIT
	_refresh_saved_garden()
	_menu.show_status(message)
	_menu.focus_first()
	Controls.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _capture_mouse() -> void:
	Controls.mouse_mode = Input.MOUSE_MODE_CAPTURED
