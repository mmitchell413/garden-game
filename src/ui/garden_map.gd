extends Control
## North stays up. The painted land is fixed, the lawn and gates change with
## the garden, and only the gnomes need a fresh layer while someone walks.

const PAPER := {
	"hollow": preload("res://assets/ui/maps/hollow.webp"),
	"prairie": preload("res://assets/ui/maps/prairie.webp"),
	"mossy": preload("res://assets/ui/maps/mossy.webp"),
	"seaside": preload("res://assets/ui/maps/seaside.webp"),
	"alpine": preload("res://assets/ui/maps/alpine.webp"),
	"lagoon": preload("res://assets/ui/maps/lagoon.webp"),
}
const RIM := preload("res://assets/ui/maps/rim.svg")
const SYMBOLS := preload("res://assets/ui/maps/landmarks.svg")
const SPAN := 168.0 # World units across the art, including the rim. See tools/icons/bake_maps.gd.
const HOMES := {"pip": 8, "bramble": 9, "burdock": 10, "wren": 11}
enum { COTTAGE, ROAD, MARKET, FISH, BELL, YOU, LOCK, OPEN }
const GROUNDS := Market.GROUNDS

## The Places page can show a different garden without traveling there.
var preview: Place:
	set(value):
		preview = value
		queue_redraw()
var _players := Control.new()


func _ready() -> void:
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mouse_filter = MOUSE_FILTER_IGNORE
	_players.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_players)
	_players.draw.connect(_draw_players)
	Session.garden_replaced.connect(queue_redraw)
	Session.place_changed.connect(queue_redraw)
	Session.garden_changed.connect(func(patch: Dictionary) -> void:
		if patch.has("pieces") or patch.has("plants") or patch.has("market"):
			queue_redraw())


func _process(_delta: float) -> void:
	if is_visible_in_tree() and (not preview or preview == Place.here):
		_players.queue_redraw()


func _unit() -> float:
	return minf(size.x, size.y) / SPAN


func project(point: Vector2) -> Vector2:
	return size * 0.5 + point * _unit()


static func symbol_region(icon: int) -> Rect2:
	var cell := SYMBOLS.get_width() / 4
	return Rect2(Vector2(icon % 4, icon / 4) * cell, Vector2.ONE * cell)


func _mark(icon: int, at: Vector2, width: float) -> void:
	var extent := Vector2.ONE * width * _unit()
	draw_texture_rect_region(SYMBOLS, Rect2(project(at) - extent * 0.5, extent), symbol_region(icon))


## Main gates lead out from the village. A smaller side gate only opens
## when the group has access to the grounds on both sides.
static func locked_gates(place: Place, market: Market) -> Dictionary[Vector2, bool]:
	var locks: Dictionary[Vector2, bool] = {}
	for id: String in place.land.grounds:
		if not GROUNDS.is_open(place, id, market):
			locks[GROUNDS.gate(place, id)] = true
	for wall: Array in place.land.sides:
		if wall[3] and (not GROUNDS.is_open(place, wall[1], market) or not GROUNDS.is_open(place, wall[2], market)):
			locks[Vector2.from_angle(deg_to_rad(wall[0])) * GROUNDS.SIDE_GATE] = false
	return locks


func _draw() -> void:
	var place := preview if preview else Place.here
	var land := place.land
	var cottage := MapData.point_of(land.cottage)
	var side := cottage.sign()
	var extent := Vector2.ONE * _unit() * SPAN
	var paper := Rect2((size - extent) * 0.5, extent)
	draw_texture_rect(PAPER[place.id], paper, false)
	if place == Place.here:
		_lawn(Session.garden)
	var locks := locked_gates(place, Session.garden.market)
	for gate in locks:
		var width := 8.5 if preview else 11.0
		_mark(LOCK, gate, width if locks[gate] else width * 0.75)
	for id in MapData.HOME_SITES:
		_mark(HOMES[id], MapData.HOME_SITES[id] * side, 8.5 if preview else 10.0)
	_mark(FISH, MapData.point_of(land.pond), 9.5 if preview else 11.0)
	_mark(BELL, MapData.BELL_SITE * side, 8.0 if preview else 9.5)
	_mark(MARKET, MapData.point_of(land.market), 13.5 if preview else 15.0)
	_mark(COTTAGE, cottage, 13.0 if preview else 15.0)
	_mark(ROAD, MapData.point_of(land.tunnel), 10.0 if preview else 12.5)
	draw_texture_rect(RIM, paper, false)
	_players.queue_redraw()


func _lawn(garden: Garden) -> void:
	var layout := garden.layout
	for id in layout.pieces:
		var piece := layout.pieces[id]
		if DecorSpots.is_free(piece):
			if not piece.inside:
				var foot := DecorSpots.foot_of(piece)
				var half := foot.half * _unit()
				draw_set_transform(project(foot.middle), -foot.turn)
				draw_rect(Rect2(-half, half * 2.0), Color("9b6841"))
				draw_set_transform(Vector2.ZERO)
			continue
		var kind := layout.kind_of(id)
		if kind.layer != PieceKind.Layer.GROUND:
			continue
		var at := Vector2(piece.at) * MapData.SQUARE - MapData.GRID_HALF
		var box := Rect2(project(at), Vector2(piece.size) * MapData.SQUARE * _unit())
		if kind.is_bed():
			draw_rect(box, Color("824c33"))
			draw_rect(box.grow(-_unit() * 0.32), Color("59a7b3") if kind.is_pond else Color("b7744d"))
		else:
			draw_rect(box, Color("ffe0aa"))
	for plant: Dictionary in garden.plants.values():
		var at := project(plant.spot * MapData.SQUARE - MapData.GRID_HALF)
		draw_circle(at, 0.52 * _unit(), Color("527441"), true, -1.0, true)
		draw_circle(at - Vector2.ONE * 0.16 * _unit(), 0.32 * _unit(), Color("c6d966"), true, -1.0, true)


func _draw_players() -> void:
	if preview and preview != Place.here:
		return
	var own: Gnome
	for gnome: Gnome in get_tree().get_nodes_in_group(&"gnomes"):
		if not Session.roster.has(gnome.peer_id) or Session.is_in_bed(gnome.peer_id) or gnome.position.y < -20.0:
			continue
		if gnome.is_own:
			own = gnome
			continue
		var at := project(DecorSpots.flat(gnome.position))
		var radius := 10.0 if preview else 5.0
		var profile := Session.roster[gnome.peer_id]
		var hat: int = profile.hat
		_players.draw_circle(at, radius + 1.5, CozyTheme.INK, true, -1.0, true)
		_players.draw_circle(at, radius, CozyTheme.PAPER, true, -1.0, true)
		_players.draw_circle(at, radius - 1.5, GnomeProfile.HAT_COLORS[hat], true, -1.0, true)
		if preview:
			var initial := str(profile.name).left(1).to_upper()
			var start := at + Vector2(-radius, 5.0)
			_players.draw_string_outline(get_theme_default_font(), start, initial, HORIZONTAL_ALIGNMENT_CENTER, radius * 2, 14, 3, CozyTheme.INK)
			_players.draw_string(get_theme_default_font(), start, initial, HORIZONTAL_ALIGNMENT_CENTER, radius * 2, 14, Color.WHITE)
	if own:
		var half := Vector2.ONE * (16.0 if preview else 12.0)
		# Godot yaw turns around +Y, while the paper's vertical axis points south.
		_players.draw_set_transform(project(DecorSpots.flat(own.position)), -own.rotation.y)
		_players.draw_circle(Vector2.DOWN, half.x * 0.86, Color("48334355"), true, -1.0, true)
		_players.draw_texture_rect_region(SYMBOLS, Rect2(-half, half * 2.0), symbol_region(YOU))
