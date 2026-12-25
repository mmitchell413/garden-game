class_name InfoCard
extends PanelContainer
## The plant label that appears when you look at a plant or its soil.

const NEEDS := {"water": "Water", "warmth": "Warmth", "light": "Light", "nutrients": "Soil food", "room": "Room"}

const INKS := {"water": Color("478492"), "warmth": Color("b56541"), "light": Color("c48c30"), "nutrients": Color("687b3d"), "room": Color("8a6a9c")}

var _title := CozyTheme.heading("", 36)
var _portrait := TextureRect.new()
var _shown := ""
var _subtitle := CozyTheme.note()
var _mark := CozyTheme.note()
var _tip := Label.new()
var _divider := HSeparator.new()
var _pollen_of := 0
var _pollen_until := 0
var _pollen_text := ""
var _cross_of := 0
var _cross_until := 0
var _cross_text := ""
var _rows: Dictionary[String, Control] = {}
var _bars: Dictionary[String, ProgressBar] = {}
var _words: Dictionary[String, Label] = {}


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size.x = 348.0
	add_theme_stylebox_override("panel", CozyTheme.painted(CozyTheme.Art.PAPER_SLIP, 22))
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 7)
	add_child(column)
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 12)
	_portrait.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	header.add_child(_portrait)
	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.add_child(_title)
	text.add_child(_subtitle)
	header.add_child(text)
	column.add_child(header)
	column.add_child(_mark)
	column.add_child(HSeparator.new())
	for need: String in NEEDS:
		column.add_child(_make_row(need))
	_tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tip.add_theme_font_size_override("font_size", 21)
	_tip.add_theme_font_override("font", CozyTheme.strong_font())
	_tip.add_theme_color_override("font_color", CozyTheme.LEAF)
	column.add_child(_divider)
	column.add_child(_tip)
	var tack := TextureRect.new()
	tack.texture = CozyTheme.art(CozyTheme.Art.PIN, 27)
	tack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tack.set_anchors_preset(Control.PRESET_CENTER_TOP)
	tack.offset_left = -13
	tack.offset_top = -31
	tack.offset_right = 14
	tack.offset_bottom = -4
	var overlay := Control.new()
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(overlay)
	overlay.add_child(tack)


func show_plant(garden: Garden, id: int, today: DayWeather, snow: float) -> void:
	var species := garden.species_of(id)
	_portrait.visible = true
	_divider.visible = garden.stage_of(id) != Garden.Stage.SPENT and not garden.is_resting(id, today.day)
	_tip.visible = true
	var variety := Variety.find(garden.plants[id]["variety"])
	var is_mystery: bool = garden.plants[id]["mystery"] != ""
	var packet := variety.packet if variety else "mystery" if is_mystery else species.id
	if _shown != packet:
		_portrait.texture = ToolIcons.variety(variety.id, 64) if variety else ToolIcons.mystery(64) if is_mystery else ToolIcons.plant(species, 64)
		_shown = packet
	_title.text = variety.title if variety else "Mystery " + species.title if is_mystery else species.label()
	_subtitle.text = GardenWords.ready_text(garden, id, today)
	if variety:
		_subtitle.text = "%s · %s" % [species.label(), _subtitle.text]
	_mark.text = GardenWords.mark_text(garden, id)
	var scores := garden.needs(id, today)
	for need: String in NEEDS:
		if need == "water":
			# The same bar and words as bare soil. The tip says whether it is enough.
			var moisture := garden.soil_under(id, "moisture")
			_set_row(need, moisture, GardenWords.moisture_word(moisture))
		else:
			_set_row(need, scores[need], GardenWords.room_word(garden, id) if need == "room" else GardenWords.score_word(scores[need]))
		_rows[need].visible = _divider.visible
	var tip := GardenWords.plant_tip(garden, id, today, snow)
	if _divider.visible and _mark.text == "" and tip != GardenWords.room_tip(garden, id):
		_mark.text = GardenWords.crowd_text(garden, id)
		# Some flowers open for a few hours only, so that is worth a second line.
		if _mark.text == "":
			_mark.text = _pollen(garden, id, today)
		elif species.pollination in ["hand", "night", "midge"]:
			_mark.text = ("%s\n%s" % [_mark.text, _pollen(garden, id, today)]).strip_edges()
	if _divider.visible and _crossing(garden, id) != "":
		_mark.text = ("%s\n%s" % [_crossing(garden, id), _mark.text]).strip_edges()
	_mark.visible = _mark.text != ""
	_tip.text = Controls.fill(tip)


## The card is drawn every frame, and a big cornfield takes a moment to look over.
func _pollen(garden: Garden, id: int, today: DayWeather) -> String:
	var now := Time.get_ticks_msec()
	if id != _pollen_of or now > _pollen_until:
		_pollen_of = id
		_pollen_until = now + 500
		_pollen_text = GardenWords.pollen_text(garden, id, today, Session.clock.hour)
	return _pollen_text


func _crossing(garden: Garden, id: int) -> String:
	var now := Time.get_ticks_msec()
	if id != _cross_of or now > _cross_until:
		_cross_of = id
		_cross_until = now + 250
		_cross_text = GardenWords.cross_text(garden, id)
	return _cross_text


func show_soil(garden: Garden, spot: Vector2, day: int, guided := false) -> void:
	var place := Garden.square_of(spot)
	var square := garden.soil[place]
	_mark.visible = false
	_portrait.visible = false
	var bed := garden.layout.kind_of(garden.layout.bed_at(place))
	var has_hole := garden.hole_at(spot) != 0
	_title.text = bed.label() if bed.is_pond else "Ready to plant" if has_hole else "Garden soil"
	var warmth := bed.felt_high(Climate.here().soil(day))
	var cover := garden.layout.piece_at(PieceKind.Layer.COVER, place)
	if cover:
		warmth = garden.layout.kind_of(cover).felt_high(warmth)
	_subtitle.text = "Water at %d°F" % roundi(warmth) if bed.is_pond else "%s, soil at %d°F" % [bed.label(), roundi(warmth)]
	_set_row("water", square["moisture"], "Full" if bed.is_pond else GardenWords.moisture_word(square["moisture"]))
	_set_row("nutrients", square["nutrients"], GardenWords.score_word(square["nutrients"] / Garden.FULL_NUTRIENTS))
	_rows["warmth"].visible = false
	_rows["light"].visible = false
	_rows["room"].visible = false
	_rows["water"].visible = true
	_rows["nutrients"].visible = true
	_tip.text = "" if guided else GardenWords.soil_tip(square, bed, has_hole)
	_tip.visible = not guided
	_divider.visible = not guided


func _make_row(need: String) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 9)
	var icon := TextureRect.new()
	icon.texture = ToolIcons.need(need)
	icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	row.add_child(icon)
	var label := Label.new()
	label.text = NEEDS[need]
	label.custom_minimum_size.x = 88.0
	row.add_child(label)
	var bar := ProgressBar.new()
	var swatch := StyleBoxFlat.new()
	swatch.bg_color = INKS[need]
	swatch.set_corner_radius_all(7)
	swatch.corner_radius_top_left = 4
	swatch.corner_radius_bottom_right = 4
	swatch.border_width_bottom = 2
	swatch.border_color = swatch.bg_color.darkened(0.16)
	bar.add_theme_stylebox_override("fill", swatch)
	bar.max_value = 1.0
	bar.show_percentage = false
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.custom_minimum_size.y = 12.0
	row.add_child(bar)
	var word := Label.new()
	word.custom_minimum_size.x = 62.0
	word.add_theme_font_override("font", CozyTheme.strong_font())
	word.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(word)
	_rows[need] = row
	_bars[need] = bar
	_words[need] = word
	return row


func _set_row(need: String, amount: float, word: String) -> void:
	_bars[need].value = amount
	_words[need].text = word
