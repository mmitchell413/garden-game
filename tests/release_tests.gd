extends Node
## Exercise the actual title, camera, recovery and waiting controls with a disposable garden.

var _checks := 0
var _failures := 0


func _check(ok: bool, what: String) -> void:
	_checks += 1
	if not ok:
		_failures += 1
		printerr("FAILED: ", what)


func _ready() -> void:
	var initial_orphans := Node.get_orphan_node_ids()
	var main: Node = load("res://scenes/main.tscn").instantiate()
	var path := "user://release-test-%d-%d.save" % [OS.get_process_id(), Time.get_ticks_usec()]
	main._photos.album.path = path + ".dat"
	add_child(main)
	await get_tree().process_frame
	var menu: MainMenu = main._menu
	menu._credits.open(menu._title)
	_check(menu._credits.visible and menu._credits._text.text.contains(ProjectSettings.get_setting("application/config/version")), "the title credits identify this build")
	for i in range(1, 5):
		menu._credits._select(i)
		_check(menu._credits._text.text.length() > 500, "license page %d is readable offline" % i)
	menu._credits.dismiss()
	_check(not menu._credits.visible and menu._title.process_mode != Node.PROCESS_MODE_DISABLED, "return to the title")
	_check(main._slot_warning(GardenStore.SlotStatus.NEWER) != "" and main._slot_warning(GardenStore.SlotStatus.UNREADABLE) != "", "blocked gardens have a reason")
	Session.start_solo(GnomeProfile.create("Fern", 0))
	_check(Session.keep_garden_at(path) and Session.save_garden() == OK, "start a temporary garden")
	main._enter_garden()
	await get_tree().process_frame
	Session.clock.hour = 15.0
	main._pass_hour()
	_check(Session.clock.hour == 16.0, "wait an hour when alone")
	Session.roster[42] = GnomeProfile.create("Moss", 1)
	main._pass_hour()
	_check(Session.clock.hour == 16.0, "a friend never loses an hour")
	Session.roster.erase(42)
	Session.clock.hour = 23.0
	var day := Session.clock.day
	main._pass_hour()
	_check(Session.clock.day == day and Session.clock.hour == 23.0, "waiting cannot skip the night")
	Session.clock.hour = 12.0
	for album in [false, true]:
		_check(main._photos.start(), "start the camera")
		if album:
			main._photos._open_book()
		# A regular file can't be a folder, so this write will fail.
		Session._save_path = path + "/blocked.save"
		if album:
			main._notification(NOTIFICATION_WM_CLOSE_REQUEST)
		else:
			Session.save_garden()
		_check(main._recovery.visible and not main._photos.visible and main._hud.visible, "a failed write brings recovery to the front")
		_check(main._destination == (main.Exit.QUIT if album else main.Exit.STAY), "the requested destination is preserved")
		Session._save_path = path
		if album:
			main._stay()
		else:
			main._recovery.actions.get_child(-1).pressed.emit()
		_check(not main._recovery.visible and main._destination == main.Exit.STAY and Session.is_active(), "retry or cancel leaves the garden open")
		await get_tree().process_frame
	main._save_failed(ERR_ALREADY_IN_USE)
	_check(main._recovery.actions.get_child(-1).text == "Save as new garden", "conflicts offer to keep both gardens")
	main._stay()
	Session.leave(false)
	main.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
	var remaining := Node.get_orphan_node_ids()
	for id in initial_orphans:
		remaining.erase(id)
	_check(remaining.is_empty(), "closing a garden leaves no orphan nodes")
	for file in [path, path + ".old"]:
		if FileAccess.file_exists(file):
			DirAccess.remove_absolute(file)
	print("%d checks, %d failed" % [_checks, _failures])
	get_tree().quit(1 if _failures else 0)
