extends RefCounted
## The flat things: what fills the inventory, every icon and picture, every sound, and the parts
## that menus are made of. A page is a list of tiles.

const RIBBONS := preload("res://src/garden/garden_ribbons.gd")
const SOUND_FOLDER := "res://assets/sounds/"
const PICTURES := "res://assets/ui/"
const ICON := 72


## One tile. The action is optional and runs when it is clicked.
static func _tile(group: String, title: String, note: String, picture: Texture2D, action := Callable()) -> Dictionary:
	return {"group": group, "title": title, "note": note, "picture": picture, "action": action}


static func inventory() -> Array[Dictionary]:
	var all: Array[Dictionary] = []
	for tool in Garden.TOOL_NAMES.size():
		var upgrade := Upgrade.find(Upgrade.TOOLS[tool])
		var steps := ""
		if upgrade:
			for step: Dictionary in upgrade.steps:
				steps += "\n%s, %d coins: %s" % [step["name"], step["cost"], step["note"]]
		all.append(_tile("Tools", Species.capitalized(Garden.TOOL_NAMES[tool]), Garden.Tool.keys()[tool] + steps, ToolIcons.tool(tool as Garden.Tool, ICON)))
	for upgrade in Upgrade.all():
		if upgrade.id in Upgrade.TOOLS:
			continue
		for step: Dictionary in upgrade.steps:
			all.append(_tile("Other upgrades", Species.capitalized(step["name"]), "%s, %d coins\n%s" % [upgrade.id, step["cost"], step["note"]], ToolIcons.coin(48)))
	for species in Species.all():
		all.append(_tile("Seeds and harvest", species.label(), "%s\nPacket %d, crop %d coins\n%s" % [species.id, species.packet_price, species.price, species.tier.capitalize()], ToolIcons.plant(species, ICON)))
	for variety in Variety.all():
		all.append(_tile("Varieties", variety.title, "%s\nPacket %d coins" % [variety.packet, variety.packet_price], ToolIcons.variety(variety.id, ICON)))
	for material in RawMaterial.all():
		all.append(_tile("Materials", Species.capitalized(material.title), material.id + "\n" + ("Comes with honey" if material.is_from_hive else "From %s, with the %s" % [material.nodes, Garden.TOOL_NAMES[material.tool]]), ToolIcons.item(material.id, ICON)))
	for kind in PieceKind.all():
		var recipe := ""
		for id in kind.craft:
			recipe += "\n%d × %s" % [kind.craft[id], _ingredient(id)]
		var has_picture := ResourceLoader.exists(PICTURES + "items/%s.png" % kind.id)
		all.append(_tile("Pieces, bought or crafted", kind.label(), "%s\n%s%s" % [kind.id, kind.cost_text(), recipe],
			ToolIcons.item(kind.id, ICON) if has_picture else ToolIcons.building(kind.group, 56)))
	for id: String in Market.HONEY:
		all.append(_tile("Honey", Market.HONEY[id].name, "%s\n%d coins a jar" % [id, Market.HONEY[id].price], ToolIcons.honey(Market.HONEY[id].cloth)))
	for id: String in Market.RECIPES:
		var needs := ""
		for crop: String in Market.RECIPES[id].needs:
			needs += "\n%d × %s" % [Market.RECIPES[id].needs[crop], Species.find(crop).title]
		all.append(_tile("Picnic recipes", Market.RECIPES[id].title, id + needs, ToolIcons.plant(Species.find(Market.RECIPES[id].needs.keys()[0]), ICON)))
	for id: String in RIBBONS.GOALS:
		var goal: Array = RIBBONS.GOALS[id]
		all.append(_tile("Ribbons", goal[0], "%s\n%s" % [id, goal[2]], ToolIcons.ribbon(goal[4], ICON)))
	return all


static func _ingredient(id: String) -> String:
	if RawMaterial.find(id):
		return RawMaterial.find(id).title
	return Species.find(id).title if Species.find(id) else "any one flower"


static func icons() -> Array[Dictionary]:
	var all: Array[Dictionary] = []
	for part: String in CozyTheme.Art:
		all.append(_tile("Painted sprites", part.capitalize(), "CozyTheme.Art." + part, CozyTheme.art(CozyTheme.Art[part], ICON)))
	for kind in DayWeather.NAMES.size():
		all.append(_tile("Weather", DayWeather.NAMES[kind], "ToolIcons.weather", ToolIcons.weather(kind as DayWeather.Kind, ICON)))
	for need: String in ToolIcons.NEEDS.keys() + ["room"]:
		all.append(_tile("What plants need", need.capitalize(), "ToolIcons.need", ToolIcons.need(need, ICON)))
	for group in PieceKind.GROUPS:
		all.append(_tile("Building groups", group.capitalize(), "ToolIcons.building", ToolIcons.building(group, ICON)))
	all.append(_tile("Small signs", "Coin", "ToolIcons.coin", ToolIcons.coin(ICON)))
	all.append(_tile("Small signs", "Lock", "ToolIcons.lock", ToolIcons.lock(ICON)))
	all.append(_tile("Small signs", "Frost", "ToolIcons.frost", ToolIcons.frost(ICON)))
	all.append(_tile("Small signs", "Lens, not found", "ToolIcons.lens", ToolIcons.lens(false)))
	all.append(_tile("Small signs", "Lens, found", "ToolIcons.lens", ToolIcons.lens(true)))
	for id: String in Market.VISITOR_NAMES.keys() + ["clover"]:
		all.append(_tile("Garden visitors", Market.VISITOR_NAMES.get(id, "Clover"), "ToolIcons.visitor: " + id, ToolIcons.visitor(id, ICON)))
	var guide := Market.WINGS.GUIDE
	for i in guide.BIRD_NAMES.size():
		all.append(_tile("Birds in the journal", guide.BIRD_NAMES[i], guide.BIRD_SCIENTIFIC[i], ToolIcons.songbird(guide.BIRD_COLORS[i])))
	for i in Market.WINGS.NAMES.size():
		all.append(_tile("Insects in the journal", guide.BUG_NAMES[i], guide.BUG_SCIENTIFIC[i], ToolIcons.insect(i)))
	for i in Market.FISH.NAMES.size():
		all.append(_tile("Fish in the journal", guide.FISH_NAMES[i], guide.FISH_SCIENTIFIC[i], ToolIcons.fish(i)))
	for path in _files(PICTURES, ["png", "jpg"]):
		all.append(_tile("Picture files", path.get_file(), path.trim_prefix("res://assets/"), load(path)))
	return all


static func sounds() -> Array[Dictionary]:
	var all: Array[Dictionary] = []
	for path in _files(SOUND_FOLDER, ["wav", "ogg", "mp3"]):
		var file := path.get_file().get_basename()
		var stream: AudioStream = load(path)
		var group := "Sound effects"
		if file.begins_with("tune_"):
			group = "Music"
		elif file.begins_with("loop_"):
			group = "Weather and places, looping"
		elif file.begins_with("cue_"):
			group = "Cues"
		all.append(_tile(group, file, "%.1f s" % stream.get_length(), null, _play.bind(stream, group)))
	# Files come by name, so put those of a kind together.
	const ORDER := ["Music", "Weather and places, looping", "Cues", "Sound effects"]
	var sorted: Array[Dictionary] = []
	for group: String in ORDER:
		sorted.append_array(all.filter(func(tile: Dictionary) -> bool: return tile.group == group))
	all = sorted
	for neighbor in Neighbor.all():
		all.append(_tile("Voices", neighbor.title, "The murmur at the stall", null, func() -> void:
			var camera := Sounds.get_viewport().get_camera_3d()
			Sounds.speak(neighbor.id, camera.global_position if camera else Vector3.ZERO)))
	return all


## Longer pieces take over from each other, so only one is ever heard. Playing one again stops it.
static func _play(stream: AudioStream, group: String) -> void:
	var is_long := group.begins_with("Music") or group.begins_with("Weather")
	var player := _player("GalleryLong" if is_long else "GalleryShort")
	var was_this := player.playing and player.stream == stream
	player.stop()
	if is_long and was_this:
		return
	player.bus = "Music" if group == "Music" else ("Nature" if is_long else "Effects")
	player.stream = stream
	player.play()


static func _player(name: String) -> AudioStreamPlayer:
	if not Sounds.has_node(name):
		var made := AudioStreamPlayer.new()
		made.name = name
		Sounds.add_child(made)
	return Sounds.get_node(name)


## The tune or loop that can be heard now, or "".
static func playing() -> String:
	var player := _player("GalleryLong")
	return player.stream.resource_path.get_file().get_basename() if player.playing else ""


static func hush() -> void:
	for name: String in ["GalleryLong", "GalleryShort"]:
		if Sounds.has_node(name):
			(Sounds.get_node(name) as AudioStreamPlayer).stop()


static func _files(folder: String, kinds: Array[String]) -> Array[String]:
	var found: Array[String] = []
	for file in DirAccess.get_files_at(folder):
		if file.get_extension() in kinds:
			found.append(folder + file)
	for inner in DirAccess.get_directories_at(folder):
		found.append_array(_files(folder + inner + "/", kinds))
	return found


## The building blocks of every menu, each in all of its states.
static func menu_parts() -> Control:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 18)
	var paper := MenuParts.slip(column)
	paper.add_child(CozyTheme.heading("Heading in the script font", 40))
	paper.add_child(CozyTheme.heading("Smaller heading", 24))
	var plain := Label.new()
	plain.text = "Plain text, the way most of the game speaks."
	paper.add_child(plain)
	paper.add_child(CozyTheme.note("A note in faded ink, for what matters a little less."))
	var chosen := MenuParts.slip(column, true)
	MenuParts.line(chosen, ToolIcons.tool(Garden.Tool.SHOVEL), "A row on a chosen slip", "With a note under it", "and an end")
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	column.add_child(row)
	var nothing := func() -> void: pass
	row.add_child(CozyTheme.button("Button", nothing))
	row.add_child(CozyTheme.secondary(CozyTheme.button("Secondary", nothing)))
	var resting := CozyTheme.button("Disabled", nothing)
	resting.disabled = true
	row.add_child(resting)
	var price := CozyTheme.button("120", nothing)
	CozyTheme.price(price)
	row.add_child(price)
	for name: String in ["Tab", "Open tab"]:
		var tab := CozyTheme.tab(name, nothing)
		tab.button_pressed = name == "Open tab"
		row.add_child(tab)
	var switch := CheckButton.new()
	CozyTheme.style_switch(switch, "Switch")
	column.add_child(switch)
	var slider := HSlider.new()
	slider.value = 40.0
	slider.custom_minimum_size = Vector2(320.0, 40.0)
	slider.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	column.add_child(slider)
	var bar := ProgressBar.new()
	bar.value = 65.0
	bar.custom_minimum_size.x = 320.0
	bar.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	column.add_child(bar)
	var words := LineEdit.new()
	words.placeholder_text = "Type here"
	words.custom_minimum_size.x = 320.0
	words.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	column.add_child(words)
	var over := Label.new()
	over.text = "Text that floats over the garden"
	CozyTheme.float_text(over, 26)
	column.add_child(over)
	return column
