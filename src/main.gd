extends Node
## Starts the game and moves between the menu and the garden.
##
## Handy when testing co-op on one computer (after "--" on the command line):
##   --solo, --host, or --join=ADDRESS, each with an optional --name=NAME and --port=PORT

## Every model, movement, effect and icon in one place. It is only in the project, never in a release.
const GALLERY := "res://tools/gallery/gallery.tscn"
## Notes to the developers with F1. Only in the project as well. See docs/DEV_NOTES.md.
const DEV_NOTES := "res://tools/devnotes/devnotes.gd"
## Cheats for testing, with the ` key. Only in the project too. See docs/DEV_CONSOLE.md.
const DEV_CONSOLE := "res://tools/devconsole/devconsole.gd"

@onready var world: World = $World
@onready var _screen: CanvasLayer = $Screen

enum Exit { STAY, TITLE, QUIT }

## Returning from the developer gallery creates a new Main in the same run.
static var _started := false

var _recovery := preload("res://src/ui/paper_dialog.gd").new()
var _destination := Exit.STAY
var _opened_for_save := false
var _last_error := OK
var _auto_quit := true
var _port := Session.DEFAULT_PORT
var _slot := 0
var _menu := MainMenu.new()
var _hud := Hud.new()
var _photos := preload("res://src/ui/photo_mode.gd").new()


func _ready() -> void:
	_auto_quit = get_tree().auto_accept_quit
	get_tree().auto_accept_quit = false
	_read_options()
	Settings.changed.connect(_match_settings)
	_match_settings()
	_screen.add_child(_photos)
	_photos.setup(world, _hud)
	_screen.add_child(_hud)
	_screen.add_child(_menu)
	_screen.add_child(_recovery)
	_recovery.canceled.connect(_stay)
	Session.save_failed.connect(_save_failed)
	_hud.visible = false
	if OS.is_debug_build() and ResourceLoader.exists(GALLERY):
		_add_gallery_button()
	# Not when a test or a playtest runs the game inside a scene of its own.
	if get_parent() == get_tree().root:
		for tool: String in [DEV_NOTES, DEV_CONSOLE]:
			if ResourceLoader.exists(tool):
				load(tool).attach(get_tree())
	_menu.solo_chosen.connect(_start_solo)
	_menu.host_chosen.connect(_start_host)
	_menu.join_chosen.connect(_start_join)
	_menu.join_canceled.connect(_return_to_menu)
	_menu.garden_chosen.connect(_select_garden)
	_hud.menu.left.connect(_try_save.bind(Exit.TITLE))
	_hud.menu.camera_requested.connect(_open_camera)
	_hud.menu.friends.port = _port
	_hud.menu.photos.use(_photos.album, world)
	_hud.card_opened.connect(func() -> void: Controls.mouse_mode = Input.MOUSE_MODE_VISIBLE)
	_hud.card_closed.connect(func() -> void:
		if Session.is_active():
			_capture_mouse())
	Session.joined.connect(_enter_garden)
	Session.join_failed.connect(_menu.show_status)
	Session.ended.connect(_return_to_menu)
	_refresh_saved_garden()
	_menu.focus_first()
	if _follow_command_line() or get_parent() != get_tree().root or _started:
		return
	_started = true
	if not Settings.less_motion and DisplayServer.get_name() != "headless":
		_play_intro()


func _play_intro() -> void:
	# The backdrop starts the garden sounds and title music on its first frame.
	world.set_process(false)
	_menu.hide()
	var intro := preload("res://src/ui/studio_intro.gd").new()
	intro.finished.connect(func() -> void:
		world.set_process(true)
		_menu.show()
		_menu.focus_first())
	_screen.add_child(intro)


## Tucked in a corner of the main menu, behind everything a player would use.
func _add_gallery_button() -> void:
	var button := CozyTheme.secondary(CozyTheme.button("Developer gallery", func() -> void: get_tree().change_scene_to_file(GALLERY)))
	_menu.add_child(button)
	_menu.move_child(button, 0)
	button.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	button.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	button.grow_vertical = Control.GROW_DIRECTION_BEGIN
	button.position -= Vector2(24.0, 24.0)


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
	if _recovery.visible or not Session.is_active():
		return
	if _photos.visible:
		_photos.handle(event)
		return
	if event.is_action_pressed("camera") and not _hud.is_building() and Controls.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_photos.start()
	elif event.is_action_pressed("pause") and _hud.is_building():
		_hud.step_back_from_building()
	elif _open_menu(event):
		return
	elif Controls.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return
	elif event.is_action_pressed("wave"):
		Session.send_wave()
	elif event.is_action_pressed("pass_hour") and not (Controls.is_pad and _hud.is_building()):
		_pass_hour()


## Waiting for an evening visitor is handy. A single press should never
## finish the day or take away a friend's time in the garden.
func _pass_hour() -> void:
	if not Session.is_host() or Session.roster.size() > 1:
		Session.told.emit("You can let an hour pass when you're gardening alone.")
	elif Session.clock.hour + 1.0 >= DayClock.DAY_END_HOUR:
		Session.told.emit("It's nearly midnight. Sleep at your cottage to start tomorrow.")
	else:
		Session.skip_hours(1.0)


## From the album in the menu, which can be read while building or in bed.
func _open_camera() -> void:
	_hud.stop_building()
	if not _photos.start():
		Session.told.emit("The camera is for when you are up and about, with no trip to answer.")


## Every key that leads into the menu.
func _open_menu(event: InputEvent) -> bool:
	if event.is_action_pressed("menu"):
		_hud.open_menu()
		return true
	for action: String in GardenMenu.SHORTCUTS:
		# Left and right step through shelves. Down opens the decoration browser.
		if not event.is_action_pressed(action):
			continue
		if event is InputEventJoypadButton and action != "pause" and _hud.is_building():
			if action != "inventory" or not _hud.can_browse_build():
				continue
		_hud.open_menu(GardenMenu.SHORTCUTS[action])
		return true
	return false


func _exit_tree() -> void:
	get_tree().auto_accept_quit = _auto_quit


func _notification(what: int) -> void:
	if what not in [NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_APPLICATION_FOCUS_OUT] or not is_node_ready() or _recovery.visible:
		return
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		_try_save(Exit.QUIT)
	# Release the mouse when the player switches to another window.
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		if Session.is_active() and DisplayServer.get_name() != "headless" and not Controls.ignores_focus:
			_photos.close()
			_hud.open_menu("game")


## Runs before the menu is built, because the menu shows the name.
func _read_options() -> void:
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--name="):
			Settings.gnome_name = argument.trim_prefix("--name=")
		elif argument.begins_with("--port="):
			_port = argument.trim_prefix("--port=").to_int()


## Direct starts go straight to the requested garden or connection status.
func _follow_command_line() -> bool:
	for argument in OS.get_cmdline_user_args():
		if argument == "--solo":
			_start_solo()
		elif argument == "--host":
			_start_host()
		elif argument.begins_with("--join="):
			_start_join(argument.trim_prefix("--join="))
		else:
			continue
		return true
	return false


func _start_solo() -> void:
	Session.start_solo(_menu.take_profile())
	_open_saved_garden()


func _start_host() -> void:
	var error := Session.start_host(_menu.take_profile(), _port)
	if error != OK:
		_menu.show_status("Could not open the garden to friends. Is it already open in another window?")
		return
	_open_saved_garden()


func _open_saved_garden() -> void:
	if Session.keep_garden_at(GardenStore.slot_path(_slot)):
		_enter_garden()
		return
	# Give up any hosting port without saving a fresh garden over this one.
	var reason := _slot_warning(Session.garden_status)
	Session.leave(false)
	_refresh_saved_garden()
	_menu.focus_first()
	_menu.show_status(reason + " Your files are untouched. Choose another garden to play.")


func _slot_warning(status: GardenStore.SlotStatus) -> String:
	match status:
		GardenStore.SlotStatus.NEWER:
			return "This garden needs a newer version of Gnomegrown."
		GardenStore.SlotStatus.UNREADABLE:
			return "We couldn't read this garden or its backup."
	return ""


func _select_garden(slot: int) -> void:
	_slot = slot
	_refresh_saved_garden()


func _refresh_saved_garden() -> void:
	var slots := GardenStore.slots()
	if _slot == 0:
		_slot = 1
		var latest := -1
		for slot in slots:
			var path := GardenStore.slot_path(slot)
			if not FileAccess.file_exists(path):
				path += ".old" if GardenStore.exists(path) else ".name"
			var modified := FileAccess.get_modified_time(path)
			if modified >= latest:
				latest = modified
				_slot = slot
	if not slots.has(_slot):
		slots.append(_slot)
	var slot_info := GardenStore.load_slot(GardenStore.slot_path(_slot))
	var saved: Dictionary = slot_info.saved
	var description := _slot_warning(slot_info.status)
	# The garden you left shows behind the menu.
	if saved.is_empty():
		Session.leave(false)
		Session.garden_replaced.emit()
	else:
		Session.show_saved(saved)
		description = "%s · %s" % [Place.here.title, GardenCalendar.label(saved["day"])]
		if slot_info.status == GardenStore.SlotStatus.RECOVERED:
			description = "Backup · " + description
	_menu.set_saved_garden(slots, _slot, description)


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


## Saving is synchronous. Never unload a live garden while recovery is on screen.
func _try_save(destination: Exit) -> void:
	_destination = destination
	if Session.save_garden() == OK:
		_finish_exit()


func _save_failed(error: Error) -> void:
	# The viewfinder and the photo album replace the HUD while playing.
	if not _hud.visible and not _photos.visible:
		return
	_last_error = error
	if not _recovery.visible:
		_photos.close()
		_opened_for_save = not _hud.is_card_open()
		if _opened_for_save:
			_hud.open_menu("game")
		Controls.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_show_recovery()


func _show_recovery(discard := false) -> void:
	MenuParts.clear(_recovery.body)
	MenuParts.clear(_recovery.actions)
	if discard:
		_recovery.body.add_child(CozyTheme.note("You’ll lose everything since the last successful save. This can’t be undone."))
		var back := CozyTheme.secondary(CozyTheme.button("Go back", _show_recovery))
		_recovery.actions.add_child(back)
		_recovery.actions.add_child(CozyTheme.secondary(CozyTheme.button("Discard changes and leave", _finish_exit)))
		_recovery.present(_hud, "Leave without saving?", back)
		return
	var conflict := _last_error == ERR_ALREADY_IN_USE
	if conflict:
		_recovery.body.add_child(CozyTheme.note("This garden changed in another window. Save your progress in a new garden to keep both copies."))
	elif _last_error == ERR_BUSY:
		_recovery.body.add_child(CozyTheme.note("Another copy is saving this garden. Wait a moment and try again."))
	else:
		_recovery.body.add_child(CozyTheme.note("Your garden is still open. Check the save folder and free space, then try again."))
		_recovery.body.add_child(CozyTheme.note("Save error · " + error_string(_last_error)))
	if _destination != Exit.STAY:
		_recovery.actions.add_child(CozyTheme.secondary(CozyTheme.button("Leave without saving…", _show_recovery.bind(true))))
	_recovery.actions.add_child(CozyTheme.secondary(CozyTheme.button("Stay here", _stay)))
	var retry := CozyTheme.button("Save as new garden", _save_another) if conflict else CozyTheme.button("Try again", _try_save.bind(_destination))
	_recovery.actions.add_child(retry)
	_recovery.present(_hud, "We couldn’t save your garden", retry)


func _save_another() -> void:
	var slot := Session.save_as_new_slot()
	if slot == 0:
		return
	_slot = slot
	if _destination == Exit.STAY:
		_stay()
		Session.told.emit("Saved as %s. Your other garden is safe." % GardenStore.slot_name(slot))
	else:
		_finish_exit()


func _stay() -> void:
	_recovery.dismiss()
	if _opened_for_save:
		_hud.menu.close()
		_opened_for_save = false
	_destination = Exit.STAY


func _finish_exit() -> void:
	var destination := _destination
	if _recovery.visible:
		_stay()
	_destination = Exit.STAY
	if destination == Exit.QUIT:
		Settings.save()
		get_tree().quit()
	elif destination == Exit.TITLE:
		_return_to_menu("", false)
	else:
		Session.told.emit("Your garden is saved.")


func _return_to_menu(message := "", save := true) -> void:
	_photos.close()
	_hud.close_cards()
	Session.leave(save)
	world.leave()
	_hud.visible = false
	_menu.visible = true
	_menu.process_mode = Node.PROCESS_MODE_INHERIT
	_refresh_saved_garden()
	_menu.focus_first()
	_menu.show_status(message)
	Controls.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _capture_mouse() -> void:
	Controls.mouse_mode = Input.MOUSE_MODE_CAPTURED
