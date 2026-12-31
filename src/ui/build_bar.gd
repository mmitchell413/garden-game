class_name BuildBar
extends Control
## The plans sit below the placement marker. The mouse still aims at the garden,
## so only the full collection takes focus. Redraw on a choice or a change of aim.

const Catalog := preload("res://src/ui/inventory_catalog.gd")
const ROOM_NAMES := {Wallpaper.PAPER: "Wallpaper", Wallpaper.FLOORING: "Floors", Wallpaper.CURTAINS: "Curtains"}
const RULE := Color("c69965")
const FOREST := Color("405a23")
const EDGE := Color("83a047")
const INK := CozyTheme.INK
const PAPER := Color("fff2d8")
const GAP := 8.0
const CARD_HEIGHT := 134.0
const MAX_WIDTH := 1300.0

var _builder: Builder
var _bold := CozyTheme.strong_font()
var _book := CozyTheme.painted(CozyTheme.Art.BOOK, 0, Color(1.04, 1.05, 1.04))
var _tile := CozyTheme.painted(CozyTheme.Art.PAPER_SLIP, 0)
var _green := CozyTheme.painted(CozyTheme.Art.GREEN, 0, Color(1.15, 1.16, 1.05))
var _chosen := CozyTheme._box(Color("ffefc8"), FOREST, 15, 0)
var _badge := CozyTheme._box(FOREST, FOREST, 8, 0)
var _flowers: Texture2D
var _group_icons: Array[Texture2D] = []
var _actions: Array[String] = []
var _last_prompt := ""
var _browse := false
var _items: Array = []
var _index := 0
var _shelf := ""
var _navigation := ""
var _browse_hint := ""


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_chosen.border_width_bottom = 2
	_flowers = preload("res://assets/ui/build_flowers.svg")
	# Keep the roll texture alive for the canvas, just like the other group art.
	for group in Builder.groups:
		_group_icons.append(ToolIcons.building(group, 48))
	Controls.changed.connect(refresh)
	Settings.changed.connect(refresh)
	resized.connect(queue_redraw)


func use_builder(builder: Builder) -> void:
	_builder = builder
	builder.chose.connect(refresh)
	builder.toggled.connect(refresh)
	refresh()


func refresh() -> void:
	if not is_instance_valid(_builder) or not _builder.is_open:
		return
	var shelves: Array[String] = []
	var shelf := ""
	var noun := "piece"
	if _builder.is_papering():
		shelves.assign(Wallpaper.DATA.keys())
		shelf = _builder.paper.sort
		_shelf = ROOM_NAMES[shelf]
		_items = Wallpaper.all(shelf)
		_index = _items.find(_builder.paper)
		noun = "sample"
	elif _builder.is_painting():
		_shelf = "Paint"
		_items = Builder.colors()
		_index = _items.find(_builder.color)
		noun = "color"
	else:
		var item := _builder.kind()
		shelf = item.shelf
		shelves = _builder.shelves()
		_shelf = PieceKind.SHELVES.get(shelf, item.group.capitalize())
		_items = _builder.options().filter(func(option: PieceKind) -> bool: return option.shelf == shelf)
		_index = _items.find(item)
	_navigation = _navigation_text(shelves, shelf, noun)
	_browse_hint = Controls.fill("{inventory}   Browse all")
	# The builder emits chose before it refreshes the target. Wait for the HUD
	# update before querying a piece that the last action may have removed.
	_last_prompt = ""
	_actions.clear()
	queue_redraw()


func _group_title(index: int) -> String:
	var group := Builder.groups[index]
	return "Room" if group == Builder.WALLS else group.capitalize()


func _navigation_text(shelves: Array[String], shelf: String, noun: String) -> String:
	if _builder.carrying and Session.garden.layout.pieces.has(_builder.carrying):
		return "Moving " + Session.garden.layout.kind_of(_builder.carrying).title
	var hints: Array[String] = []
	if Controls.is_pad:
		# At the end of the shelf list the same D-pad press changes group.
		var at := shelves.find(shelf)
		if at > 0 and at < shelves.size() - 1:
			hints.append("{group_previous} {group_next}  Shelf")
		else:
			hints.append("{group_previous}  " + ("Shelf" if at > 0 else _group_title(_builder.next_group(-1))))
			hints.append("{group_next}  " + ("Shelf" if at >= 0 and at < shelves.size() - 1 else _group_title(_builder.next_group(1))))
		hints.append("{tool_previous} {tool_next}  " + noun.capitalize())
	else:
		if shelves.size() > 1:
			hints.append("{tool_%d}  Change shelf" % (_builder.group + 1))
		hints.append("{next_seed}  Next " + noun)
	return Controls.fill("       ".join(hints))


## Keep the controls beside the action they perform. All costs, invalid spots,
## dragging, take-back and move hints come from the builder's live preview.
func show_actions() -> void:
	var prompt := _builder.tray_prompt()
	var browse := _builder.can_browse()
	if _last_prompt == prompt and _browse == browse and not _actions.is_empty():
		return
	_last_prompt = prompt
	_browse = browse
	_actions.assign(Controls.fill(prompt).split("\n", false))
	if _builder.needs_recipe():
		_actions.append(Controls.button_for("menu" if Controls.is_pad else "inventory") + "   Open recipe")
	elif browse:
		_actions.append(_browse_hint)
	_actions.append(Controls.fill("{build}   Finish"))
	if _index >= 0:
		accessibility_name = "%s, %s, %d of %d. %s. %s" % [_title(_items[_index]), _shelf, _index + 1, _items.size(), _navigation, ". ".join(_actions)]
	queue_redraw()


func visible_count() -> int:
	return 4 if size.x < 1400 else 5 if size.x < 1520 else 6


## A card represents a piece, a room sample, or a paint id (empty for bare wood).
func _title(value: Variant) -> String:
	if value is PieceKind:
		return value.label()
	if value is Wallpaper:
		return value.title
	return PieceKind.find(value).label() if value != "" else "Original finish"


func _draw() -> void:
	if not is_instance_valid(_builder) or not _builder.is_open or _index < 0:
		return
	var width := minf(MAX_WIDTH, size.x * 0.9)
	var x := roundf((size.x - width) / 2)
	var bottom := size.y - 20.0
	var footer := _action_rows(width - 128)
	# A second line of actions borrows space from the gaps on small screens.
	# Never grow upward into the center marker.
	var height := 306.0 + 24.0 * (footer.size() - 1)
	var top := maxf(bottom - height, get_viewport_rect().size.y / 2.0 + 31 - global_position.y)
	var squeeze := height - (bottom - top)
	draw_style_box(_book, Rect2(x, top, width, bottom - top))
	x += 16
	width -= 32
	_draw_groups(Rect2(x, top + 6, width, 52 - squeeze * 0.3))
	_rule(x, top + 64 - squeeze * 0.4, width)
	_draw_shelf(Rect2(x + 5, top + 65 - squeeze * 0.4, width - 10, 42 - squeeze * 0.4))
	_rule(x, top + 107 - squeeze * 0.8, width)
	top -= squeeze
	_draw_cards(Rect2(x, top + 119, width, CARD_HEIGHT))
	_rule(x, top + 264, width)
	for row in footer:
		_draw_actions(row, Rect2(x, top + 272, width, 24))
		top += 24
	for side: int in [-1, 1]:
		var pos := Vector2(size.x * 0.5 + side * (width * 0.5 + 6), bottom - 12)
		draw_set_transform(pos, 0, Vector2(-side, 1))
		draw_texture_rect(_flowers, Rect2(-39, -37, 90, 68), false)
	draw_set_transform(Vector2.ZERO)


func _rule(x: float, y: float, width: float) -> void:
	draw_line(Vector2(x, y), Vector2(x + width, y), RULE, 1.5, true)


func _draw_groups(area: Rect2) -> void:
	var count := 0
	for i in Builder.groups.size():
		count += int(_builder.is_offered(i))
	var tab := Rect2(area.position, Vector2((area.size.x + 3) / count - 3, area.size.y))
	for i in Builder.groups.size():
		if not _builder.is_offered(i):
			continue
		var active := i == _builder.group
		draw_style_box(_green if active else _tile, tab)
		if active:
			_stitch(tab.grow(-6), Color("f4d983"))
		var title := Toolbar.slot_name(i, _group_title(i))
		var pixels := 24 if count == 4 else 18 if tab.size.x > 145 else 16
		var art := minf(tab.size.y - 7, tab.size.x - _width(title, pixels) - 21)
		var x := tab.get_center().x - (art + 6 + _width(title, pixels)) / 2
		_picture(_group_icons[i], Rect2(x, tab.position.y + 3, art, tab.size.y - 6))
		_words(title, Rect2(x + art + 6, tab.position.y, tab.end.x - x - art - 10, tab.size.y), pixels, PAPER if active else INK)
		tab.position.x += tab.size.x + 3


func _draw_shelf(area: Rect2) -> void:
	var center := area.position + Vector2(16, area.size.y / 2)
	for i in 4:
		var direction := Vector2.from_angle(PI * 0.5 * i + 0.4)
		draw_circle(center + direction * 6.3, 5.8, FOREST if i % 2 else Color("739136"), true, -1, true)
		draw_line(center, center + direction * 10, EDGE, 1.2, true)
	draw_line(center, center + Vector2(-11, 14), FOREST, 1.8, true)
	var title := _shelf + "    %d / %d" % [_index + 1, _items.size()]
	var left := area.position.x + 38
	var space := area.size.x - 56 - _width(_navigation, 19)
	_words(title, Rect2(left, area.position.y, space, area.size.y), 25, FOREST)
	var hints := Rect2(area.end.x - _width(_navigation, 19) - 4, area.position.y, _width(_navigation, 19) + 4, area.size.y)
	_words(_navigation, hints, 19)


func _draw_cards(area: Rect2) -> void:
	var count := visible_count()
	var first := clampi(_index - count / 2, 0, maxi(0, _items.size() - count))
	var details := 312.0 if size.x >= 1400 else 300.0
	var step := (area.size.x - details - 70) / count
	# Give a short shelf's spare space to practical notes about the piece.
	if _items.size() < count:
		step = minf(188, (area.size.x - 485) / _items.size())
		details = minf(620, area.size.x - step * _items.size() - 72)
		area.position.x += (area.size.x - details - step * _items.size() - 72) / 2
	var card := Rect2(area.position + Vector2(24, 0), Vector2(step - GAP, area.size.y))
	if first > 0:
		_chevron(card.position.x - 17, card.get_center().y, -1)
	for i in range(first, mini(first + count, _items.size())):
		_draw_card(card, _items[i], i == _index)
		card.position.x += step
	if first + count < _items.size():
		_chevron(card.position.x + 10, card.get_center().y, 1)
	var divider := card.position + Vector2(43, 0)
	draw_line(divider, divider + Vector2(0, area.size.y), RULE, 1.6, true)
	_draw_details(Rect2(divider + Vector2(26, 0), Vector2(details - 26, area.size.y)))


func _chevron(x: float, y: float, direction: int) -> void:
	var corner := Vector2(x + direction * 5, y)
	draw_polyline(PackedVector2Array([corner + Vector2(-direction * 10, -11), corner, corner + Vector2(-direction * 10, 11)]), INK, 4, true)


func _draw_card(area: Rect2, value: Variant, active: bool) -> void:
	draw_style_box(_chosen if active else _tile, area)
	if active:
		_stitch(area.grow(-6), FOREST)
	var art: Texture2D
	var title := _title(value)
	var stock := 0
	var price := 0
	var faded := false
	var need: Texture2D
	if value is PieceKind:
		var item := value as PieceKind
		art = ToolIcons.item(item.id, 96, true)
		stock = Session.garden.market.crafted.get(item.id, 0)
		price = item.cost if stock == 0 else 0
		faded = stock == 0 and item.is_craft_only()
	elif value is Wallpaper:
		art = value.sample()
	else:
		art = ToolIcons.item(value if value != "" else "bare_wood", 96)
		faded = not _builder.has_brewed(value)
		if faded:
			var ingredient: String = PieceKind.find(value).craft.keys()[0]
			need = ToolIcons.item(ingredient, 30) if RawMaterial.find(ingredient) else ToolIcons.plant(Species.find(ingredient), 30)
	var caption := Rect2(area.position + Vector2(8, 83), Vector2(area.size.x - 16, 42))
	var pixels := 19 if area.size.x >= 150 else 18
	while pixels > 16 and _width(title, pixels) > caption.size.x:
		pixels -= 1
	if _width(title, pixels) > caption.size.x:
		pixels = 18
		if active:
			caption.size.x -= 12
			caption.position.x += 6
		# A filled piece can have a three-line name. Let it borrow room from the art.
		if _bold.get_multiline_string_size(title, HORIZONTAL_ALIGNMENT_CENTER, caption.size.x, 16).y > caption.size.y + 5:
			caption.position.y -= 20
			caption.size.y += 20
	_words(title, caption, pixels, INK, HORIZONTAL_ALIGNMENT_CENTER, _bold, true)
	var art_height := caption.position.y - area.position.y - 10
	_picture(art, Rect2(area.position + Vector2(16, 11), Vector2(area.size.x - 32, art_height)), 0.55 if faded and not active else 1.0)
	if need:
		_picture(need, Rect2(area.end.x - 40, area.position.y + 6, 32, 32))
	elif stock or price:
		var text := str(stock if stock else price)
		var w := maxf(30, _width(text, 17) + (30 if price else 14))
		var badge := Rect2(area.end.x - w - 11, area.position.y + 1, w, 23)
		draw_style_box(_badge, badge)
		if price:
			_picture(ToolIcons.coin(18), Rect2(badge.position + Vector2(4, 2), Vector2(18, 18)))
			badge.position.x += 18
			badge.size.x -= 18
		_words(text, badge, 17, PAPER, HORIZONTAL_ALIGNMENT_CENTER)
	if active:
		var mark := area.end - Vector2(12, 10)
		draw_circle(mark, 15, PAPER, true, -1, true)
		draw_circle(mark, 12.5, FOREST, true, -1, true)
		draw_polyline(PackedVector2Array([mark + Vector2(-6, 0), mark + Vector2(-2, 4), mark + Vector2(6, -4)]), PAPER, 3, true)


func _draw_details(area: Rect2) -> void:
	var title := _title(_items[_index])
	var note: String
	var status: String
	var after := ""
	var coin := false
	if _builder.is_papering():
		var paper := _builder.paper
		note = paper.note
		status = "%d coins%s" % [paper.cost, {Wallpaper.PAPER: " a wall", Wallpaper.FLOORING: "", Wallpaper.CURTAINS: " a window"}[paper.sort]]
		coin = true
	elif _builder.is_painting():
		var paint := _builder.color
		note = "Remove paint for free." if paint == "" else PieceKind.find(paint).note
		status = "Free" if paint == "" else "Never runs out" if _builder.has_brewed(paint) else "Not brewed yet"
	else:
		var item := _builder.kind()
		if _builder.carrying:
			item = Session.garden.layout.kind_of(_builder.carrying)
			title = item.label()
		var stock: int = Session.garden.market.crafted.get(item.id, 0)
		note = Catalog.location(item) if item.is_free() else item.note
		if item.group == "wildlife" and not _builder.is_offered(0):
			note = "Only for show here. Visitors come to the ones outdoors."
		var color := _builder.color_for(item)
		if color != "" and not _builder.carrying:
			note = "Goes up in %s." % PieceKind.find(color).title
		if _builder.carrying:
			status = "Moving for free"
		elif stock:
			status = "%d owned" % stock
			if item.cost:
				after = "After that: " + item.cost_text() + ("" if item.is_priced_by_square() else " each")
				coin = true
		else:
			status = "None left" if item.is_craft_only() else item.cost_text()
			coin = item.cost > 0
		if area.size.x > 430 and item.is_free() and item.note != "" and after == "" and color == "" and item.group != "wildlife":
			note += " · " + item.note
	var line := Rect2(area.position, Vector2(area.size.x, 37))
	var long_title := CozyTheme.SCRIPT.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x > line.size.x
	_words(title, line, 30, INK, HORIZONTAL_ALIGNMENT_LEFT, CozyTheme.SCRIPT, long_title)
	var extra := 27 if after != "" else 0
	line.position.y += 38
	line.size.y = area.size.y - 76 - extra
	_words(note, line, 19, CozyTheme.FADED_INK, HORIZONTAL_ALIGNMENT_LEFT, get_theme_default_font(), true)
	line.position.y = area.end.y - 38 - extra
	line.size.y = 36
	_words(status, line, 26, FOREST)
	if after != "":
		line.position.y += 37
		line.size.y = 25
		_words(after, line, 19, INK, HORIZONTAL_ALIGNMENT_LEFT, get_theme_default_font())
	if coin:
		var advance := get_theme_default_font().get_string_size(after, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x if after != "" else _width(status, 26)
		_picture(ToolIcons.coin(24), Rect2(minf(line.position.x + advance + 7, line.end.x - 22), line.get_center().y - 11, 22, 22))


func _action_rows(room: float) -> Array:
	var rows: Array = []
	var row: Array[String] = []
	var used := 0.0
	for action in _actions:
		var advance := _action_width(action)
		if used + advance > room and not row.is_empty():
			rows.append(row)
			row = []
			used = 0
		row.append(action)
		used += advance + 60
	rows.append(row)
	return rows


func _action_width(action: String) -> float:
	return _width(action, 20) + (28 if action == _browse_hint else 0)


func _draw_actions(row: Array, area: Rect2) -> void:
	var width := (row.size() - 1) * 60.0
	for action: String in row:
		width += _action_width(action)
	var x := area.get_center().x - width / 2
	for i in row.size():
		var w := _width(row[i], 20)
		if i:
			var pos := Vector2(x - 30, area.position.y)
			draw_line(pos, pos + Vector2(0, area.size.y), RULE, 2, true)
		if row[i] == _browse_hint:
			for col in 3:
				for line in 3:
					draw_rect(Rect2(x + col * 7, area.position.y + 3 + line * 7, 5, 5), FOREST)
			x += 28
		_words(row[i], Rect2(x, area.position.y, w + 3, area.size.y), 20)
		x += w + 60


func _width(text: String, pixels: int) -> float:
	return _bold.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, pixels).x


func _words(text: String, area: Rect2, pixels: int, color := INK, align := HORIZONTAL_ALIGNMENT_LEFT, font: Font = _bold, wrap := false) -> void:
	var bounds := font.get_multiline_string_size(text, align, area.size.x if wrap else -1.0, pixels)
	while pixels > 14 and (bounds.y > area.size.y + 5 or bounds.x > area.size.x + 1):
		pixels -= 1
		bounds = font.get_multiline_string_size(text, align, area.size.x if wrap else -1.0, pixels)
	var baseline := area.position + Vector2(0, (area.size.y - bounds.y) / 2 + font.get_ascent(pixels))
	if wrap:
		draw_multiline_string(font, baseline.round(), text, align, area.size.x, pixels, -1, color)
	else:
		# The glyphs for controller buttons can extend a little past their advance.
		# Only centered badges need a fixed drawing width.
		draw_string(font, baseline.round(), text, align, -1 if align == HORIZONTAL_ALIGNMENT_LEFT else area.size.x, pixels, color)


func _picture(art: Texture2D, area: Rect2, opacity := 1.0) -> void:
	var factor := area.size / art.get_size()
	var scaled := art.get_size() * minf(factor.x, factor.y)
	draw_texture_rect(art, Rect2((area.get_center() - scaled / 2).round(), scaled.round()), false, Color(1, 1, 1, opacity))


func _stitch(area: Rect2, color: Color) -> void:
	var radius := 9.0
	for sign: int in [-1, 1]:
		var center := area.get_center()
		var edge := (area.size / 2 - Vector2.ONE * radius) * sign
		var across := center + Vector2(0, area.size.y * sign / 2)
		var down := center + Vector2(area.size.x * sign / 2, 0)
		draw_dashed_line(across - Vector2(edge.x, 0), across + Vector2(edge.x, 0), color, 2, 6)
		draw_dashed_line(down - Vector2(0, edge.y), down + Vector2(0, edge.y), color, 2, 6)
		for x: int in [-1, 1]:
			var angle := Vector2(x, sign).angle()
			draw_arc(center + edge.abs() * Vector2(x, sign), radius, angle - 0.41, angle + 0.41, 8, color, 2, true)
