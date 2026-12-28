extends HBoxContainer
## The packet chosen by this player. The supply belongs to the whole garden.

const LARGE := 56
const SMALL := 34

var _art := TextureRect.new()
var _name := CozyTheme.heading("", 27)
var _quantity := CozyTheme.heading("", 19)
var _heading := HBoxContainer.new()
var _note := CozyTheme.note()
var _line := VSeparator.new()
var _keys := CozyTheme.heading("", 18)


func _init() -> void:
	add_theme_constant_override("separation", 15)
	alignment = BoxContainer.ALIGNMENT_CENTER
	_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_art.custom_minimum_size = Vector2.ONE * LARGE
	add_child(_art)
	var words := VBoxContainer.new()
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.add_theme_constant_override("separation", 0)
	add_child(words)
	_heading.add_theme_constant_override("separation", 14)
	_heading.add_child(_name)
	_quantity.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_quantity.add_theme_font_override("font", CozyTheme.strong_font())
	_heading.add_child(_quantity)
	words.add_child(_heading)
	_note.autowrap_mode = TextServer.AUTOWRAP_OFF
	_note.add_theme_font_size_override("font_size", 18)
	words.add_child(_note)
	add_child(_line)
	_keys.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(_keys)


func refresh(belt: ToolBelt) -> void:
	var id := belt.packet
	var species := belt.seed_species()
	var market := Session.garden.market
	var left: int = market.seeds.get(id, 0)
	_art.texture = ToolIcons.packet(id, LARGE)
	_name.text = Species.capitalized(GardenWords.packet_name(id))
	_quantity.text = "%d %s" % [left, GardenWords.packet_unit(id, left)]
	if left <= 1:
		_quantity.text = "Last " + GardenWords.packet_unit(id, 1) if left == 1 else "Empty"
	_quantity.add_theme_color_override("font_color", CozyTheme.CLAY if left <= 1 else CozyTheme.LEAF)
	var another := market.has_seeds(id)
	_keys.text = Controls.fill(("{next_seed}  Next packet\n" if another else "") + "{inventory}  Seed box")
	_note.add_theme_color_override("font_color", CozyTheme.FADED_INK)
	var spacing := species.spacing_text() + " apart"
	if left == 0:
		_note.text = ""
	elif belt.tool == Garden.Tool.SHOVEL:
		_note.text = "Dig holes " + spacing
		if belt.dig_choices().size() > 1:
			_note.text += "   ·   " + ("One at a time" if belt.dig_count == 1 else "Up to %d at once" % belt.dig_count)
	else:
		var advice := GardenWords.planting_advice(species, Session.clock.day)
		_note.text = spacing + "   ·   " + (advice.tag if advice.tag != "" else "In season")
		if not advice.ready:
			_note.add_theme_color_override("font_color", CozyTheme.CLAY)


## Measure both layouts independently of which one is visible right now.
func fit(room: float, compact: bool) -> bool:
	var heading := _heading.get_combined_minimum_size().y
	var note := _note.get_combined_minimum_size().y if _note.text != "" else 0.0
	var full := maxf(LARGE, maxf(_keys.get_combined_minimum_size().y, heading + note))
	var folded := compact or room < full
	_note.visible = not folded and _note.text != ""
	_line.visible = not folded
	_keys.visible = not folded
	_art.custom_minimum_size = Vector2.ONE * (SMALL if folded else LARGE)
	return room >= maxf(SMALL, heading)
