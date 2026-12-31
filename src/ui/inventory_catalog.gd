extends VBoxContainer
## Search and shelf choices belong to each page, even though they share one grid.
signal changed
signal submitted

const FILTERS := {
	"seeds": ["All", "Plant now", "Varieties"],
	"harvest": ["All", "Requested"],
	"materials": ["All", "In stock"],
	"decorations": ["All", "Fits here"],
	"build": ["All", "Fits here", "Owned"],
	"craft": ["All", "Can make", "New"],
}
const ALL := "All"

var placement_check: Callable
var packet := ""
var ingredient := ""
var search := LineEdit.new()
var shelves := OptionButton.new()
var filters := HBoxContainer.new()
var summary := CozyTheme.heading("", 18)
var _page := ""
var _queries: Dictionary[String, String] = {}
var _shelf: Dictionary[String, String] = {}
var _filter: Dictionary[String, String] = {}
var _new: Array[String] = []
## A stock refresh can list several different packets of the same crop.
var _advice: Dictionary[Species, GardenWords.PlantingAdvice] = {}


func _ready() -> void:
	var tools := HBoxContainer.new()
	add_child(tools)
	tools.add_child(filters)
	shelves.fit_to_longest_item = false
	shelves.custom_minimum_size.x = 178
	shelves.add_theme_font_size_override("font_size", 17)
	shelves.accessibility_name = "Shelf"
	tools.add_child(shelves)
	shelves.item_selected.connect(func(index: int) -> void:
		_shelf[_page] = shelves.get_item_metadata(index)
		changed.emit())
	search.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	search.clear_button_enabled = true
	search.add_theme_font_size_override("font_size", 17)
	search.text_changed.connect(func(words: String) -> void:
		if _page == "craft":
			ingredient = ""
		_queries[_page] = words
		changed.emit())
	search.text_submitted.connect(func(_words: String) -> void: submitted.emit())
	tools.add_child(search)
	summary.add_theme_color_override("font_color", CozyTheme.FADED_INK)
	summary.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	add_child(summary)


func reset() -> void:
	ingredient = ""
	_queries.clear()
	_shelf.clear()
	_filter.clear()
	_new.clear()


func clear_page(page: String, query := "", choice := ALL) -> void:
	if page == "craft":
		ingredient = ""
	_queries[page] = query
	_shelf[page] = ""
	_filter[page] = choice


func filtered() -> bool:
	return _queries.get(_page, "") != "" or _shelf.get(_page, "") != "" or _filter.get(_page, ALL) != ALL


func show_page(page: String, fresh: Array[String]) -> void:
	_page = page
	if page == "craft":
		# Reading an item removes its ribbon, but never pulls the tile out from under focus.
		if _filter.get(page, ALL) != "New":
			_new = fresh.duplicate()
		for id in fresh:
			if id not in _new:
				_new.append(id)
	MenuParts.clear(filters)
	for option: String in FILTERS[page]:
		if option == "New" and _new.is_empty():
			continue
		var button := CozyTheme.tab(option, _choose.bind(option))
		button.add_theme_font_size_override("font_size", 17)
		button.set_pressed_no_signal(_filter.get(page, ALL) == option)
		filters.add_child(button)
	shelves.visible = page in ["craft", "decorations", "build"]
	search.text = _queries.get(page, "")
	search.placeholder_text = "Name or ingredient" if page == "craft" else "Search decorations" if page == "build" else "Search " + page
	search.accessibility_name = search.placeholder_text


func _choose(option: String) -> void:
	_filter[_page] = option
	for button: Button in filters.get_children():
		button.set_pressed_no_signal(button.text == option)
	changed.emit()


## List stock in the order it appears in Build. Index the finished pieces once so
## a full cupboard of filled vases doesn't require a scan for every recipe.
func stock() -> Array[String]:
	var ids: Array[String] = []
	var market := Session.garden.market
	_advice.clear()
	match _page:
		"build":
			for group: String in ["decor", "wildlife"]:
				for kind in Builder.available_pieces(group):
					ids.append(kind.id)
		"seeds":
			for id in market.seeds:
				if market.seeds[id] > 0:
					ids.append(id)
		"harvest":
			for id in market.stores:
				if market.count_of(id) > 0:
					ids.append(id)
			for id in market.jars:
				if market.jars[id] > 0:
					ids.append(HarvestPage.JAR + id)
		"materials":
			for material in RawMaterial.all():
				ids.append(material.id)
		"craft", "decorations":
			var variants := {}
			if _page == "decorations":
				for id in market.crafted:
					if market.crafted[id] > 0:
						variants.get_or_add(PieceKind.find(id).base, []).append(id)
			var by_shelf := {}
			if _page == "craft":
				by_shelf[PieceKind.PAINT] = PieceKind.paints().map(func(paint: PieceKind) -> String: return paint.id)
			for kind in PieceKind.all():
				if _page == "craft" and not kind.craft.is_empty() and market.is_discovered(kind):
					by_shelf.get_or_add(kind.shelf, []).append(kind.id)
				elif variants.has(kind.id):
					variants[kind.id].sort()
					by_shelf.get_or_add(kind.shelf, []).append_array(variants[kind.id])
			for shelf in PieceKind.SHELVES:
				ids.append_array(by_shelf.get(shelf, []))
	return ids


func update_shelves(ids: Array[String]) -> void:
	if not shelves.visible:
		return
	shelves.clear()
	shelves.add_item("All shelves")
	shelves.set_item_metadata(0, "")
	var chosen := 0
	for id in ids:
		var shelf := PieceKind.find(id).shelf
		if shelf == shelves.get_item_metadata(shelves.item_count - 1):
			continue
		shelves.add_item(PieceKind.SHELVES[shelf])
		shelves.set_item_metadata(shelves.item_count - 1, shelf)
		if shelf == _shelf.get(_page, ""):
			chosen = shelves.item_count - 1
	shelves.select(chosen)
	_shelf[_page] = shelves.get_item_metadata(chosen)


func placement_problem(kind: PieceKind) -> String:
	if not Session.may_build(Session.own_id()):
		return "Only the host can build"
	return placement_check.call(kind) if placement_check.is_valid() else ""


static func location(kind: PieceKind) -> String:
	if kind.is_paint():
		return "For wood, clay and fences"
	if kind.hangs:
		return "Cottage wall"
	if kind.is_ceiling:
		return "Cottage ceiling"
	var words := "Indoors or out" if kind.goes_inside else "Outdoors only"
	if not kind.seats.is_empty():
		words += " · Seats %d" % kind.seats.size()
	if kind.top != Vector3.ZERO:
		words += " · Holds small things"
	if kind.open.has_area():
		words += " · Room for furniture"
	return words


func advice(id: String) -> GardenWords.PlantingAdvice:
	var species := Species.packet(id)
	if not _advice.has(species):
		_advice[species] = GardenWords.planting_advice(species, Session.clock.day)
	return _advice[species]


static func uses(kind: PieceKind, id: String) -> bool:
	var crop := Species.find(id)
	return kind.craft.has(id) or (crop != null and kind.takes(crop))


## Include all available fillings in the search, even if the last one used ran out.
func matches(id: String, can_make: bool) -> bool:
	var query := search.text.strip_edges()
	var label := title(id)
	if _page in ["craft", "decorations", "build"]:
		var shelf: String = _shelf.get(_page, "")
		var kind := PieceKind.find(id)
		if shelf != "" and kind.shelf != shelf:
			return false
		if _page == "craft" and ingredient != "":
			if not uses(kind, ingredient):
				return false
			query = ""
		elif _page == "craft" and query != "":
			for item in kind.craft:
				var raw := RawMaterial.find(item)
				var crop := Species.find(item)
				label += " " + (raw.title if raw else crop.title + " " + crop.plural if crop else item + "s")
			if kind.has_choice():
				for crop in Species.all():
					if kind.takes(crop) and (crop.title.containsn(query) or crop.plural.containsn(query)):
						label += " " + crop.title + " " + crop.plural
						break
	elif _page == "seeds":
		label += " " + Species.packet(id).title
	elif _page == "harvest":
		label += " " + HarvestPage.wishes(id, Session.garden.market)
	if query != "" and not label.containsn(query):
		return false
	match _filter.get(_page, ALL):
		"Owned":
			return Session.garden.market.crafted.get(id, 0) > 0
		"Can make":
			return can_make
		"New":
			return id in _new
		"Fits here":
			return placement_problem(PieceKind.find(id)) == ""
		"In stock":
			return Session.garden.market.materials.get(id, 0) > 0
		"Requested":
			return Session.garden.market.wanted(id) > 0
		"Plant now":
			return advice(id).ready
		"Varieties":
			return Variety.in_packet(id) != null or Cross.in_packet(id) != null
	return true


func title(id: String) -> String:
	match _page:
		"seeds":
			return Species.capitalized(GardenWords.packet_name(id))
		"harvest":
			return Market.HONEY[id.trim_prefix(HarvestPage.JAR)].name if id.begins_with(HarvestPage.JAR) else Species.find(id).label()
		"materials":
			return RawMaterial.find(id).title.capitalize()
	return PieceKind.find(id).label()


func picture(id: String, pixels: int) -> Texture2D:
	if _page == "seeds":
		return ToolIcons.packet(id, pixels)
	if _page == "harvest":
		if id.begins_with(HarvestPage.JAR):
			return ToolIcons.honey(Market.HONEY[id.trim_prefix(HarvestPage.JAR)].cloth)
		return ToolIcons.plant(Species.find(id), pixels)
	return ToolIcons.item(id, pixels)


func tag(id: String, can_make: bool) -> String:
	var market := Session.garden.market
	match _page:
		"seeds":
			return "In hand" if id == packet else advice(id).tag
		"harvest":
			if id.begins_with(HarvestPage.JAR):
				return "%d coins a jar" % Market.HONEY[id.trim_prefix(HarvestPage.JAR)].price
			var text := HarvestPage.wishes(id, market)
			return "%d requested" % market.wanted(id) if text.contains(",") else text
		"decorations", "build":
			return location(PieceKind.find(id))
		"craft":
			var kind := PieceKind.find(id)
			if not market.knows(kind) and kind.friend != "":
				return "%s, step %d" % [Market.COMPANIONS[kind.friend], kind.friend_step]
			if not market.knows(kind):
				return "Ask " + Neighbor.find(kind.teacher).title
			if id in market.paints:
				return "Brewed"
			return "Can make" if can_make else ""
	return ""
