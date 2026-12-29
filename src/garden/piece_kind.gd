class_name PieceKind
extends RefCounted
## One kind of thing that can be built on the lawn, read from data/pieces.json.

enum Layer { GROUND, HOSE, SUPPORT, COVER, DECOR }
## AREA is one piece as big as you drag it, EACH fills an area with single squares, LINE does
## the same in a straight row, FIXED has a set size, and BED covers whichever bed it is put on.
enum Placing { AREA, EACH, LINE, FIXED, BED }

const DATA := preload("res://data/pieces.json")
const PAINTS := preload("res://data/paints.json")
const GROUPS: Array[String] = ["beds", "paths", "water", "supports", "covers", "wildlife", "decor"]
## The sorts of decoration, in the order the build menu and the Craft page show them.
const SHELVES: Dictionary[String, String] = {
	"seats": "Seats", "tables": "Tables and desks", "storage": "Cupboards and shelves", "lights": "Lights and fire", "fences": "Fences and gates", PAINT: "Paint", "pots": "Pots and planters", "buildings": "Garden buildings",
	"stone": "Stone and water", "yard": "Yard art", "seasons": "Through the seasons", "statues": "Statues and signs", "play": "Play and games", "music": "Music", "comforts": "Home comforts",
	"pantry": "Kitchen and pantry", "hobbies": "Hobbies and collections", "fairy": "Fairy garden", "tiny": "Tiny neighbors", "keepsakes": "Keepsakes",
	"pets": "For your companions", "wildlife": "Wildlife homes",
}
## The shelf and the build group of the paints, which are brewed like a decoration but never placed.
const PAINT := "paint"
## In a recipe, these stand for any one kind of flower or herb. Each kind makes a variant, such
## as "flower_vase/zinnia".
const ANY_FLOWER := "flower"
const ANY_HERB := "herb"
## What can be hung up to dry.
const HERBS: Array[String] = ["basil", "chamomile", "chives", "cilantro", "dill", "lavender", "lemongrass", "mint", "parsley", "rosemary", "thyme"]
## Beds warm up faster than the air below this temperature, and overheat above the other.
const COOL_BELOW := 70.0
const HOT_ABOVE := 80.0

static var _all: Dictionary[String, PieceKind] = {}
static var _paints: Dictionary[String, PieceKind] = {}
static var _variants: Dictionary[String, PieceKind] = {}

var id := ""
var title := ""
var group := ""
## What footsteps on it sound like.
var tread := "grass"
var layer := Layer.GROUND
var placing := Placing.EACH
var note := ""
## Coins for the whole piece, or for each square when it can be different sizes.
var cost := 0
## Material or crop -> how many, for what can be crafted. With no cost as well, it can only be crafted.
var craft: Dictionary[String, int] = {}
var size := Vector2i.ONE
## Pieces that stand free only: how wide and deep they are, in units, whether they can stand in
## the cottage too, and whether they lean with a slope or stay upright.
var foot := Vector2.ONE
var goes_inside := false
var leans := false
## Its sort of decoration, from SHELVES, or "".
var shelf := ""
## Places to sit: a point on the seat, with W the way it faces, in radians.
var seats: Array[Vector4] = []
## What small things can stand on: how wide, how high up and how deep. Zero when there is nothing.
var top := Vector3.ZERO
## Where the middle of that is, when only part of the counter is free or it stands at the back.
var top_offset := Vector2.ZERO
## Buildings only: the part of the floor where other things can stand, and how high the floor lies.
var open := Rect2()
var floor_height := 0.0
## Small enough to stand on a table or a wall.
var is_small := false
## Goes with its back right up to a wall or a trunk that you look at.
var is_backed := false
## Hangs on a wall of the cottage instead of standing.
var hangs := false
## Hangs from the ceiling of the cottage, with its hook at the origin.
var is_ceiling := false
## Can stand in shallow water, and over the edge of a pond.
var wades := false
## Belongs to the fairy garden, and counts for its corners.
var is_fairy := false
## Lies flat, so that other things can stand on it.
var is_rug := false
## Something to walk into. It stands level, and what stands in it moves along.
var is_building := false
## Joins on to the ends of other fences.
var is_fence := false
## Has wood or clay that can be painted. tools/models/paint_marks.py says which parts.
var takes_paint := false
## Paints only: their color.
var coat := Color(0.0, 0.0, 0.0, 0.0)
## How much height it keeps free of other pieces.
var tall := 0.9
## Without "a" in front, such as pickets.
var is_plural := false
## The kind it is a variant of, or its own id, and the flower or herb that makes it one.
var base := ""
var filling := ""
## Its name and note once it is filled, with a place for the flower or herb.
var filled := {}
## The neighbor who has to show you how it is made, or "".
var teacher := ""
## The companion it belongs to, or "", and how close a friend you have to be to make it.
var friend := ""
var friend_step := 0
## The largest area that can be dragged out.
var most := Vector2i.ONE
## Beds only: how high the soil and the sides stand, in units.
var height := 0.0
var rim := 0.0
## Never stays soggy.
var drains := false
var drying := 1.0
## Degrees added on cool days, on hot days and at night.
var cool_gain := 0.0
var heat_gain := 0.0
var night_gain := 0.0
## The share of light let through.
var light := 1.0
var stops_hail := false
## Heated covers only: the coolest and hottest it gets inside by day, and the coolest night.
var keeps_day := Vector2.ZERO
var keeps_night := -INF
## Full of water, for plants that live in a pond.
var is_pond := false
## Paths only: which pattern the ground shader paints, from 1.
var paving := 0
## Sprinklers only: how many squares away it waters.
var waters := 0


static func all() -> Array[PieceKind]:
	_load()
	return _all.values()


## The paints. They are found by their id as well, but are not among all().
static func paints() -> Array[PieceKind]:
	_load()
	return _paints.values()


## The color of a paint, or a clear one for "" and the finish a piece came with.
static func coat_of(paint_id: String) -> Color:
	_load()
	return _paints[paint_id].coat if _paints.has(paint_id) else Color(0.0, 0.0, 0.0, 0.0)


## Null when there is no such piece.
static func find(kind_id: String) -> PieceKind:
	_load()
	if not _all.has(kind_id) and kind_id.contains("/"):
		var plain: PieceKind = _all.get(kind_id.get_slice("/", 0))
		var species := Species.find(kind_id.get_slice("/", 1))
		if plain == null or species == null or not plain.takes(species) or kind_id != "%s/%s" % [plain.id, species.id]:
			return null
		_variants.get_or_add(kind_id, plain._filled_with(species))
	return _variants.get(kind_id, _all.get(kind_id, _paints.get(kind_id)))


## The recipe asks for a flower or herb that has not been chosen yet.
func has_choice() -> bool:
	return craft.has(ANY_FLOWER) or craft.has(ANY_HERB)


## Whether this flower or herb can be chosen for it.
func takes(species: Species) -> bool:
	return (craft.has(ANY_FLOWER) and species.picture == "flower") or (craft.has(ANY_HERB) and species.id in HERBS)


func _filled_with(species: Species) -> PieceKind:
	var variant := PieceKind.new(id, DATA.data[id])
	variant.id = "%s/%s" % [id, species.id]
	variant.filling = species.id
	var any := ANY_FLOWER if craft.has(ANY_FLOWER) else ANY_HERB
	var words := species.plural if any == ANY_FLOWER and craft[any] > 1 else species.title
	variant.title = filled["name"] % words
	variant.note = filled["note"] % words
	variant.craft[species.id] = craft[any]
	variant.craft.erase(any)
	return variant


static func in_group(which: String) -> Array[PieceKind]:
	var found: Array[PieceKind] = []
	for kind in all():
		if kind.group == which:
			found.append(kind)
	return found


static func _load() -> void:
	if not _all.is_empty():
		return
	for kind_id: String in DATA.data:
		_all[kind_id] = PieceKind.new(kind_id, DATA.data[kind_id])
	for paint_id: String in PAINTS.data:
		_paints[paint_id] = PieceKind.new(paint_id, PAINTS.data[paint_id].merged({"group": PAINT, "shelf": PAINT, "layer": "ground", "placing": "fixed", "cost": 0}))
		_paints[paint_id].coat = Color(PAINTS.data[paint_id]["color"])


func _init(kind_id: String, entry: Dictionary) -> void:
	id = kind_id
	base = kind_id
	title = entry["name"]
	group = entry["group"]
	tread = entry.get("tread", "grass")
	layer = Layer[entry["layer"].to_upper()]
	placing = Placing[entry["placing"].to_upper()]
	note = entry["note"]
	cost = int(entry["cost"])
	for material_id: String in entry.get("craft", {}):
		craft[material_id] = int(entry["craft"][material_id])
	if entry.has("size"):
		size = Vector2i(int(entry["size"][0]), int(entry["size"][1]))
	if entry.has("foot"):
		foot = Vector2(entry["foot"][0], entry["foot"][1])
		goes_inside = not entry.get("outdoors", false)
		leans = entry.get("leans", false)
	shelf = entry.get("shelf", "wildlife" if group == "wildlife" else "")
	for seat: Array in entry.get("seats", []):
		seats.append(Vector4(seat[0], seat[1], seat[2], deg_to_rad(seat[3])))
	if entry.has("top"):
		top = Vector3(entry["top"][0], entry["top"][1], entry["top"][2])
		var aside: Variant = entry.get("top_offset", 0.0)
		top_offset = Vector2(aside[0], aside[1]) if aside is Array else Vector2(aside, 0.0)
	if entry.has("open"):
		open = Rect2(entry["open"][0], entry["open"][1], entry["open"][2], entry["open"][3])
	floor_height = entry.get("floor", floor_height)
	is_building = shelf == "buildings"
	filled = entry.get("filled", filled)
	teacher = entry.get("taught", teacher)
	if entry.has("friend"):
		friend = entry["friend"][0]
		friend_step = int(entry["friend"][1])
	is_small = entry.get("small", is_small)
	is_backed = entry.get("backed", is_backed)
	hangs = entry.get("hangs", hangs)
	is_ceiling = entry.get("ceiling", is_ceiling)
	wades = entry.get("wades", wades)
	is_fairy = entry.get("fairy", is_fairy)
	is_rug = entry.get("rug", is_rug)
	is_fence = entry.get("fence", is_fence)
	takes_paint = entry.get("paint", takes_paint)
	tall = entry.get("tall", tall)
	is_plural = entry.get("plural", is_plural)
	if entry.has("most"):
		most = Vector2i(int(entry["most"][0]), int(entry["most"][1]))
	height = entry.get("height", height)
	rim = entry.get("rim", rim)
	drains = entry.get("drains", drains)
	drying = entry.get("drying", drying)
	cool_gain = entry.get("cool_gain", cool_gain)
	heat_gain = entry.get("heat_gain", heat_gain)
	night_gain = entry.get("night_gain", night_gain)
	light = entry.get("light", light)
	stops_hail = entry.get("stops_hail", stops_hail)
	if entry.has("keeps_day"):
		keeps_day = Vector2(entry["keeps_day"][0], entry["keeps_day"][1])
		keeps_night = entry["keeps_night"]
	is_pond = entry.get("is_pond", false)
	paving = int(entry.get("paving", paving))
	waters = int(entry.get("waters", waters))


func is_paint() -> bool:
	return group == PAINT


func is_bed() -> bool:
	return group == "beds"


## Decorations and wildlife homes stand anywhere, turned any way. The rest follows the squares.
func is_free() -> bool:
	return layer == Layer.DECOR


## Small things that stand in the middle of their square.
func is_fixture() -> bool:
	return group == "water" and layer == Layer.GROUND


func is_heated() -> bool:
	return keeps_day != Vector2.ZERO


func felt_low(low: float) -> float:
	return maxf(low + night_gain, keeps_night)


## Supports and covers only make sense on a bed.
func needs_bed() -> bool:
	return layer in [Layer.SUPPORT, Layer.COVER]


func is_priced_by_square() -> bool:
	return placing != Placing.FIXED


func is_craft_only() -> bool:
	return cost == 0 and not craft.is_empty()


func cost_for(squares: int) -> int:
	return cost * squares if is_priced_by_square() else cost


func cost_text() -> String:
	if id == "sanctuary":
		return "Butterfly gift"
	if id == "moon_lamp":
		return "Firefly gift"
	if id in GardenCalendar.PRIZES:
		return "Festival gift"
	if is_craft_only():
		return "Brewed once" if is_paint() else "Crafted"
	return "%d coins%s" % [cost, (" a panel" if is_free() else " a square") if is_priced_by_square() else ""]


## How warm a day feels to plants in or under this.
func felt_high(high: float) -> float:
	if is_heated():
		return clampf(high, keeps_day.x, keeps_day.y)
	if high < COOL_BELOW:
		return minf(high + cool_gain, COOL_BELOW)
	if high <= HOT_ABOVE:
		return high
	# Heat builds up bit by bit, and shade never makes a hot day cool.
	return high + minf(heat_gain, high - HOT_ABOVE) if heat_gain > 0.0 else maxf(high + heat_gain, HOT_ABOVE)


## For the start of a line, such as "Raised bed".
func label() -> String:
	return title[0].to_upper() + title.substr(1)


func with_article() -> String:
	if placing == Placing.BED or is_plural:
		return title
	return "%s %s" % ["an" if title.left(1).to_lower() in ["a", "e", "i", "o", "u"] else "a", title]
