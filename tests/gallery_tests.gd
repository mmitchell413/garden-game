extends Node
## Builds everything in the developers' gallery once, so a renamed function or model cannot
## quietly break it, and checks that nothing is missing from it and nothing of it is kept.

const GALLERY := preload("res://tools/gallery/gallery.gd")
const EXHIBIT := preload("res://tools/gallery/exhibit.gd")
const STAGE := preload("res://tools/gallery/stage.gd")
const MODEL_FILES := preload("res://tools/gallery/model_files.gd")
## Only their particles show, or they are drawn over time, or all their leaves are drawn at once
## and have no size without a graphics card.
const WITHOUT_BODY := ["Bursts", "Water", "Air and light", "Trees", "Woodland"]

var _checks := 0
var _failures := 0


func _ready() -> void:
	_check_release()
	var name_before := Settings.gnome_name
	var motion_before := Settings.less_motion
	var gallery: GALLERY = GALLERY.new()
	add_child(gallery)
	await get_tree().process_frame
	for section in GALLERY.SECTIONS:
		gallery.open(section)
		for i in 4:
			await get_tree().process_frame
		if GALLERY.SECTIONS[section][0] == GALLERY.Kind.HALL:
			await _check_hall(gallery, section)
	_check_contents(gallery)
	await _check_live(gallery)
	Settings.gnome_name = "Changed"
	Settings.less_motion = not motion_before
	gallery.free()
	_expect(Settings.gnome_name == name_before and Settings.less_motion == motion_before, "settings are put back")
	_expect(not Session.is_active() and Session._save_path == "", "the pretend game is over and was never saved")
	print("%d checks, %d failures" % [_checks, _failures])
	get_tree().quit(1 if _failures else 0)


func _expect(is_right: bool, what: String) -> void:
	_checks += 1
	if not is_right:
		_failures += 1
		printerr("FAILED: " + what)


func _check_release() -> void:
	var presets := ConfigFile.new()
	presets.load("res://export_presets.cfg")
	for name in presets.get_sections():
		if presets.has_section_key(name, "exclude_filter"):
			_expect("tools/*" in presets.get_value(name, "exclude_filter"), "%s leaves the gallery out" % name)


func _check_hall(gallery: GALLERY, section: String) -> void:
	gallery.stage.finish()
	await get_tree().process_frame
	_expect(gallery.stage.exhibits.size() > 0, section + " has something in it")
	for exhibit in gallery.stage.exhibits:
		var name := "%s, %s, %s" % [section, exhibit.group, exhibit.title]
		_expect(exhibit.node != null, name + " is built")
		if exhibit.node and not exhibit.group in WITHOUT_BODY:
			_expect(exhibit.box.size != Vector3.ZERO, name + " can be seen")
		_try_everything(exhibit)
	await get_tree().process_frame
	gallery.choose(gallery.stage.exhibits[0])
	gallery.look_at(gallery.stage.exhibits[0])


func _try_everything(exhibit: EXHIBIT) -> void:
	for line in exhibit.sliders:
		for value: float in [line[1], line[2], line[3]]:
			line[4].call(exhibit.node, value)
	for choice in exhibit.choices:
		choice[3].call(exhibit.node, choice[1].size() - 1)
		choice[3].call(exhibit.node, choice[2])
	for action in exhibit.actions:
		action[1].call(exhibit.node)


func _check_contents(gallery: GALLERY) -> void:
	var titles := {}
	for section in GALLERY.SECTIONS:
		if GALLERY.SECTIONS[section][0] == GALLERY.Kind.HALL:
			titles[section] = gallery.catalog(section).map(func(exhibit: EXHIBIT) -> String: return exhibit.title)
	for species in Species.all():
		_expect(species.label() in titles["Plants"], species.id + " is among the plants")
	for kind in PieceKind.all():
		_expect(kind.label() in titles["Pieces"], kind.id + " is among the pieces")
	for id: String in Market.LOCAL.FINDS:
		_expect(Market.LOCAL.FINDS[id]["name"] in titles["Finds"], id + " is among the finds")
	for id: String in Fauna.KINDS:
		_expect(Fauna.KINDS[id]["name"] in titles["Wildlife"], id + " is among the wildlife")
	_expect(titles["Model files"].size() == MODEL_FILES.paths().size(), "every model file is there")


func _check_live(gallery: GALLERY) -> void:
	gallery.open("Screens")
	for i in 6:
		await get_tree().process_frame
	_expect(gallery._live != null, "a garden grows for the screens")
	for place in Place.all():
		gallery._travel(place)
		for i in 5:
			await get_tree().process_frame
		_expect(Place.here == place and not Session.garden.plants.is_empty(), place.id + " opens with a full lawn")
		for spot: Array in gallery._live.bookmarks():
			gallery._go_to(spot[1])
	for id: String in GardenMenu.SECTIONS:
		for page: String in GardenMenu.SECTIONS[id][2]:
			gallery._show_card(func(hud: Hud) -> void: hud.open_menu(id, page))
			await get_tree().process_frame
			_expect(gallery._live.hud.menu.page == page, "the %s page opens" % page)
			gallery._live.hud.close_cards()
			await get_tree().process_frame
			await get_tree().process_frame
			_expect(not gallery._live.is_walking() and gallery._panels.visible, "closing it leads back to the gallery")
