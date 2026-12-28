class_name CalendarCard
extends PanelContainer
## The month at a glance: today's weather, the three days to come, and what to plant now.

const WEATHER_WORDS: Array[String] = [
	"Clear skies. A lovely day to garden.",
	"Soft gray skies. Soil dries slowly.",
	"Fog this morning, clearing later.",
	"Light rain. It waters the bed a little.",
	"Good rain. No need for the can today.",
	"Heavy rain with wind and far-off thunder.",
	"Breezy. Soil dries a little faster.",
	"A short burst of hail. Leaves may bruise, and will mend.",
	"Snow. Plants rest under it.",
	"Very hot. Soil dries fast, so water well.",
]

## The journal has the rest.
const NAMES_SHOWN := 8

var _month := CozyTheme.heading("", 30)
var _cells: Array[PanelContainer] = []
var _cell_icons: Array[TextureRect] = []
var _cell_frosts: Array[TextureRect] = []
var _today_icon := TextureRect.new()
var _today := Label.new()
var _today_note := CozyTheme.note()
var _rows: Array[Dictionary] = []
var _frost_note := CozyTheme.note()
var _plant_note := CozyTheme.note()
var _fair := CozyTheme.heading("", 26)
var _clue := CozyTheme.note()
var _outing := CozyTheme.note()
var _shown := ""


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 24)
	add_child(columns)

	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 12)
	columns.add_child(left)
	left.add_child(_month)
	var grid := GridContainer.new()
	grid.columns = 7
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	left.add_child(grid)
	for i in GardenCalendar.DAYS_PER_SEASON:
		grid.add_child(_make_cell(i + 1))
	left.add_child(_frost_note)
	var key := HBoxContainer.new()
	var frost := TextureRect.new()
	frost.texture = ToolIcons.frost()
	frost.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	key.add_child(frost)
	var legend := Label.new()
	legend.text = "Frost overnight"
	key.add_child(legend)
	left.add_child(key)
	var festival := HBoxContainer.new()
	festival.add_theme_constant_override("separation", 10)
	var flag := Control.new()
	flag.custom_minimum_size = Vector2(26, 30)
	flag.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	flag.draw.connect(func() -> void:
		flag.draw_line(Vector2(3, 4), Vector2(3, 28), Color("864f32"), 3, true)
		flag.draw_colored_polygon(PackedVector2Array([Vector2(4, 5), Vector2(26, 5), Vector2(20, 12), Vector2(26, 19), Vector2(4, 19)]), Color("bc4028"))
		flag.draw_circle(Vector2(3, 3), 3, Color("cd862a"))
		flag.draw_circle(Vector2(12, 12), 3, Color("ffe6ae")))
	festival.add_child(flag)
	_fair.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_fair.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	festival.add_child(_fair)
	left.add_child(festival)
	left.add_child(_clue)

	var right := VBoxContainer.new()
	right.custom_minimum_size.x = 360.0
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 10)
	columns.add_child(right)
	right.add_child(CozyTheme.heading("Today", 26))
	var conditions := HBoxContainer.new()
	_today_icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	conditions.add_child(_today_icon)
	conditions.add_child(_today)
	right.add_child(conditions)
	right.add_child(_today_note)
	_outing.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	right.add_child(_outing)
	right.add_child(HSeparator.new())
	var coming := HBoxContainer.new()
	var coming_title := CozyTheme.heading("Coming up", 26)
	coming_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	coming.add_child(coming_title)
	var units := Label.new()
	units.text = "day / night"
	units.add_theme_color_override("font_color", CozyTheme.FADED_INK)
	coming.add_child(units)
	right.add_child(coming)
	for i in Weather.FORECAST_DAYS:
		right.add_child(_make_row())
	right.add_child(HSeparator.new())
	right.add_child(_plant_note)
	Controls.changed.connect(func() -> void: _shown = "")


func show_day(weather: Weather, day: int, days_known: int) -> void:
	# Friends can find festival prizes while the calendar is open.
	var key := "%s %d %d %d" % [Place.here.id, weather.garden_seed, day, days_known]
	var invitation := Session.garden.first_days.clue(day, Session.garden.festival_stops) if Place.here.id == Place.HOME else ""
	if day == 5 and Place.here.id == Place.HOME:
		invitation = ""
	elif day >= Session.garden.outing.START or Place.here.id != Place.HOME:
		invitation = Session.outing_clue()
		if Place.here.id == Place.HOME and Session.garden.project.current != "":
			invitation += "\n" + Session.garden.project.clue(day)
	key += invitation
	key += " %d %d %s" % [Session.garden.festival_stops, Session.garden.market.prizes, Session.garden.market.folk.evenings]
	if key == _shown:
		return
	_shown = key
	var season := GardenCalendar.season_of(day)
	var date := GardenCalendar.day_of_season(day)
	_fair.text = "%s   ·   %s %d–%d" % [GardenCalendar.FESTIVALS[season], GardenCalendar.SEASON_NAMES[season], GardenCalendar.FESTIVAL_START, GardenCalendar.FESTIVAL_END]
	var prize: String = GardenCalendar.PRIZES[season]
	var gift := PieceKind.find(prize).title
	if Session.garden.festival_stops == GardenCalendar.ALL_STOPS:
		_clue.text = "All three found! The %s is yours to build in Decor." % gift
	elif date > GardenCalendar.FESTIVAL_END:
		_clue.text = "The fair returns next year. Next up is the %s." % GardenCalendar.FESTIVALS[(season + 1) % 4]
	else:
		var reward := "three scoops of compost" if Session.garden.market.has_plan(prize) else "a " + gift
		_clue.text = "Walk up to all three flags for %s." % reward
		if GardenCalendar.festival_open(day):
			_clue.text += "\nStill to visit: " + Session.garden.festival_clues()
	var evening := FestivalEvening.invitation(Session.garden.market.folk, day)
	if evening != "":
		_clue.text += "\n" + evening
	_outing.visible = invitation != ""
	_outing.text = invitation
	_month.text = "%s, Year %d" % [GardenCalendar.SEASON_NAMES[season], GardenCalendar.year_of(day)]
	for i in _cells.size():
		var cell_day := day - date + 1 + i
		_cells[i].add_theme_stylebox_override("panel", CozyTheme.painted(CozyTheme.Art.STITCH, 7, Color("ffce79")) if cell_day == day else CozyTheme.painted(CozyTheme.Art.PAPER_SLIP, 7))
		_cells[i].modulate.a = 0.55 if cell_day < day else 1.0
		var is_known := cell_day <= day + days_known
		_cell_icons[i].texture = ToolIcons.weather(weather.on(cell_day).kind, 30) if is_known else null
		_cell_frosts[i].visible = is_known and weather.on(cell_day).has_frost()
	var climate := weather.climate
	var today := weather.on(day)
	_today_icon.texture = ToolIcons.weather(today.kind, 40)
	_today.text = "%s   Day %d°F, night %d°F" % [today.name_text(), roundi(today.high), roundi(today.low)]
	_today_note.text = WEATHER_WORDS[today.kind]
	if today.has_frost():
		_today_note.text += " A hard frost tonight." if today.has_hard_frost() else " Frost tonight."
	_plant_note.text = Controls.fill(planting_text(day))
	for i in _rows.size():
		var coming := weather.on(day + 1 + i)
		_rows[i]["day"].text = "Tomorrow" if i == 0 else short_date(coming.day)
		_rows[i]["icon"].texture = ToolIcons.weather(coming.kind, 30)
		_rows[i]["words"].text = coming.name_text() + frost_words(coming)
		_rows[i]["heat"].text = temperatures(coming)
	if not climate.has_frost():
		_frost_note.text = "It never freezes here, so tender plants are safe all year."
		return
	match season:
		GardenCalendar.Season.SPRING:
			_frost_note.text = "Frosty nights end around Spring %d." % climate.last_frost
		GardenCalendar.Season.AUTUMN:
			var begins := GardenCalendar.day_of_season(climate.first_frost)
			var is_later := GardenCalendar.season_name(climate.first_frost) != GardenCalendar.season_name(day)
			if is_later:
				_frost_note.text = "No frost until winter."
			elif GardenCalendar.day_of_season(day) > begins:
				_frost_note.text = "Frosty nights can come now, until spring."
			else:
				_frost_note.text = "Frosty nights begin around Autumn %d." % begins
		GardenCalendar.Season.WINTER:
			_frost_note.text = "Most nights are frosty. The garden is resting."
		_:
			_frost_note.text = "No frost until around %s %d." % [GardenCalendar.season_name(climate.first_frost).capitalize(), GardenCalendar.day_of_season(climate.first_frost)]


static func temperatures(weather: DayWeather) -> String:
	return "%d° / %d°F" % [roundi(weather.high), roundi(weather.low)]


static func short_date(day: int) -> String:
	return "%s %d" % [GardenCalendar.SEASON_NAMES[GardenCalendar.season_of(day)], GardenCalendar.day_of_season(day)]


static func frost_words(weather: DayWeather) -> String:
	if weather.has_hard_frost():
		return ", hard frost"
	return ", frosty night" if weather.has_frost() else ""


static func planting_text(day: int) -> String:
	var names: Array[String] = []
	var later: Array[String] = []
	var market := Session.garden.market
	for species in Species.all():
		if market.is_unlocked(species) and not Climate.here().needs_glass(species) and GardenWords.is_worth_planting(species, day):
			if GardenWords.is_too_early(species, day):
				later.append(species.title)
			elif species.id in Place.here.show:
				# What the garden is known for comes first.
				names.push_front(species.title)
			else:
				names.append(species.title)
	if names.is_empty():
		return "Nothing to plant until spring. Prune sleeping bushes, leave them in the ground, and look out for the robin."
	var text := "Good to plant now: %s." % GardenWords.shorten(names, NAMES_SHOWN)
	if names.size() > NAMES_SHOWN + 1:
		text += " The journal has the full list, under In season."
	return text if later.is_empty() else "%s\nAfter Spring %d: %s." % [text, Climate.here().last_frost, GardenWords.shorten(later, NAMES_SHOWN)]


func _make_cell(date: int) -> Control:
	var cell := PanelContainer.new()
	cell.custom_minimum_size = Vector2(66.0, 72.0)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 0)
	cell.add_child(column)
	var number := Label.new()
	number.text = str(date)
	var top := HBoxContainer.new()
	top.alignment = BoxContainer.ALIGNMENT_CENTER
	top.add_theme_constant_override("separation", 3)
	if GardenCalendar.festival_open(date):
		number.add_theme_color_override("font_color", Color("a33f22"))
		number.add_theme_font_override("font", CozyTheme.strong_font())
		number.draw.connect(func() -> void:
			var y := number.size.y - 1
			number.draw_line(Vector2(0, y), Vector2(number.size.x, y), Color("a33f22"), 2, true))
	top.add_child(number)
	var frost := TextureRect.new()
	frost.texture = ToolIcons.frost()
	frost.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	top.add_child(frost)
	_cell_frosts.append(frost)
	column.add_child(top)
	var icon := TextureRect.new()
	icon.custom_minimum_size.y = 30.0
	icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	column.add_child(icon)
	_cells.append(cell)
	_cell_icons.append(icon)
	return cell


func _make_row() -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var day := Label.new()
	day.custom_minimum_size.x = 104.0
	var icon := TextureRect.new()
	icon.custom_minimum_size.x = 32.0
	icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	var words := Label.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var heat := Label.new()
	for part: Control in [day, icon, words, heat]:
		row.add_child(part)
	_rows.append({"day": day, "icon": icon, "words": words, "heat": heat})
	return row
