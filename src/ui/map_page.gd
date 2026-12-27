extends HBoxContainer
## Browse the maps without leaving the garden. Only the garden where the
## group is playing has a live lawn and player markers.

const Map := preload("res://src/ui/garden_map.gd")
const GROUNDS := Market.GROUNDS
const COMPASS := ["E", "SE", "S", "SW", "W", "NW", "N", "NE"]

var chart := Map.new()
var _title := CozyTheme.heading("", 32)
var _where := CozyTheme.note()
var _grounds := VBoxContainer.new()


func _ready() -> void:
	add_theme_constant_override("separation", 20)
	chart.size_flags_horizontal = SIZE_EXPAND_FILL
	add_child(chart)
	var key := VBoxContainer.new()
	key.custom_minimum_size.x = 422
	key.size_flags_vertical = SIZE_SHRINK_CENTER
	key.add_theme_constant_override("separation", 9)
	add_child(key)
	var top := HBoxContainer.new()
	key.add_child(top)
	top.add_child(_arrow(-1))
	_title.size_flags_horizontal = SIZE_EXPAND_FILL
	_title.size_flags_vertical = SIZE_SHRINK_CENTER
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	top.add_child(_title)
	top.add_child(_arrow(1))
	_where.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_where.add_theme_font_size_override("font_size", 18)
	key.add_child(_where)
	key.add_child(HSeparator.new())
	var legend := GridContainer.new()
	legend.columns = 2
	legend.add_theme_constant_override("h_separation", 14)
	legend.add_theme_constant_override("v_separation", 3)
	key.add_child(legend)
	for part: Array in [[Map.YOU, "You"], [Map.COTTAGE, "Your cottage"], [Map.ROAD, "Mole Road"],
			[Map.MARKET, "Market"], [Map.FISH, "Fishing pond"], [Map.BELL, "Garden bell"]]:
		_entry(legend, part[0], part[1])
	for id: String in Map.HOMES:
		_entry(legend, Map.HOMES[id], Neighbor.find(id).title + "’s home")
	key.add_child(HSeparator.new())
	key.add_child(CozyTheme.heading("Beyond the garden", 26))
	_grounds.add_theme_constant_override("separation", 3)
	key.add_child(_grounds)


func _arrow(step: int) -> Button:
	var button := CozyTheme.button("", func() -> void:
		var gardens := Place.all()
		show_garden(gardens[posmod(gardens.find(chart.preview) + step, gardens.size())])
		Sounds.play("page"))
	button.accessibility_name = "Previous garden" if step < 0 else "Next garden"
	button.tooltip_text = button.accessibility_name
	var points := "15 4 7 12 15 20" if step < 0 else "9 4 17 12 9 20"
	button.icon = CozyTheme.svg('<svg width="24" height="24" xmlns="http://www.w3.org/2000/svg"><polyline points="%s" fill="none" stroke="#fff3d0" stroke-width="4" stroke-linejoin="round" stroke-linecap="round"/></svg>' % points)
	return button


func _entry(parent: Control, icon: int, title: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.size_flags_horizontal = SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 8)
	parent.add_child(row)
	var art := AtlasTexture.new()
	art.atlas = Map.SYMBOLS
	art.region = Map.symbol_region(icon)
	var stamp := TextureRect.new()
	stamp.texture = art
	stamp.texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	stamp.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stamp.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	stamp.custom_minimum_size = Vector2.ONE * 32
	row.add_child(stamp)
	var words := CozyTheme.heading(title, 20)
	words.size_flags_horizontal = SIZE_EXPAND_FILL
	row.add_child(words)
	return row


func show_garden(place: Place) -> void:
	chart.preview = place
	_title.text = place.title
	refresh()


func refresh() -> void:
	var place := chart.preview
	var market := Session.garden.market
	if place == Place.here:
		_where.text = "You’re here"
	elif market.gardens.has(place.id):
		_where.text = "Open on the Mole Road"
	else:
		_where.text = "%s coins at the Mole Road" % GROUNDS.thousands(place.cost)
	MenuParts.clear(_grounds)
	for id: String in place.land.grounds:
		var ground: Dictionary = place.land.grounds[id]
		var open := GROUNDS.is_open(place, id, market)
		var title := str(ground.name).trim_prefix("the ").capitalize()
		var row := _entry(_grounds, Map.OPEN if open else Map.LOCK, title)
		var turn := float(ground.gate) if ground.has("gate") else rad_to_deg(MapData.point_of(ground.walk[-1]).angle())
		var direction: String = COMPASS[posmod(roundi(turn / 45.0), 8)]
		var detail := direction if open else "%s   ·   %s coins" % [direction, GROUNDS.thousands(ground.cost)]
		var note := CozyTheme.heading(detail, 18)
		note.add_theme_color_override("font_color", CozyTheme.FADED_INK)
		row.add_child(note)
