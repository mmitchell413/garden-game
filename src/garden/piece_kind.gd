class_name PieceKind
extends RefCounted
## One kind of thing that can be built on the lawn, read from data/pieces.json.

enum Layer { GROUND, HOSE, SUPPORT, COVER, DECOR }
## AREA is one piece as big as you drag it, EACH fills an area with single squares, LINE does
## the same in a straight row, FIXED has a set size, and BED covers whichever bed it is put on.
enum Placing { AREA, EACH, LINE, FIXED, BED }

const DATA := preload("res://data/pieces.json")
const GROUPS: Array[String] = ["beds", "paths", "water", "supports", "covers", "wildlife", "decor"]
## Beds warm up faster than the air below this temperature, and overheat above the other.
const COOL_BELOW := 70.0
const HOT_ABOVE := 80.0

static var _all: Dictionary[String, PieceKind] = {}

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
## Material id -> how many, for what can be crafted. With no cost as well, it can only be crafted.
var craft: Dictionary[String, int] = {}
var size := Vector2i.ONE
## Pieces that stand free only: how wide and deep they are, in units, whether they can stand in
## the cottage too, and whether they lean with a slope or stay upright.
var foot := Vector2.ONE
var goes_inside := false
var leans := false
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


## Null when there is no such piece.
static func find(kind_id: String) -> PieceKind:
	_load()
	return _all.get(kind_id)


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


func _init(kind_id: String, entry: Dictionary) -> void:
	id = kind_id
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
		return "Crafted"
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
	if placing == Placing.BED or id in ["stones", "hose", "picket_fence"]:
		return title
	return "a %s" % title
