class_name Wallpaper
extends RefCounted
## One wallpaper for the cottage, read from data/wallpapers.json. tools/wallpapers draws them.
##
## Every garden keeps the papers on the walls of its own cottage, in Garden.walls: the wall, by
## the way it faces in quarter turns as in DecorSpots, and what hangs there as in NEW.

const DATA := preload("res://data/wallpapers.json")
const NEW := {"paper": "", "by": 1, "paid": 0}
const WALLS := 4
const EVERY_WALL := -1
const SAMPLES := preload("res://assets/ui/wallpapers.png")

static var _all: Dictionary[String, Wallpaper] = {}

var id := ""
var title := ""
var note := ""
## Coins for one wall.
var cost := 0
## The paint of the boards below the chair rail, and of the printed lines along both edges.
var boards := Color.WHITE
var line := Color.WHITE


static func all() -> Array[Wallpaper]:
	if _all.is_empty():
		for paper_id: String in DATA.data:
			_all[paper_id] = Wallpaper.new(paper_id, DATA.data[paper_id])
	return _all.values()


## Null when there is no such paper.
static func find(paper_id: String) -> Wallpaper:
	all()
	return _all.get(paper_id)


func _init(paper_id: String, entry: Dictionary) -> void:
	id = paper_id
	title = entry["name"]
	note = entry["note"]
	cost = int(entry["cost"])
	boards = Color(entry["boards"])
	line = Color(entry["line"])


## The whole sheet, from the beam down to the chair rail.
func sheet() -> Texture2D:
	return load("res://assets/wallpapers/%s.jpg" % id)


## A small square of it for the build bar.
func sample() -> Texture2D:
	var cut := AtlasTexture.new()
	cut.atlas = SAMPLES
	var side := SAMPLES.get_height()
	cut.region = Rect2(side * _all.keys().find(id), 0, side, side)
	return cut


## The wall that faces this way, from 0 to 3.
static func wall_facing(normal: Vector3) -> int:
	return posmod(roundi(atan2(normal.x, normal.z) / (PI / 2.0)), WALLS)


## Walls as they were saved or sent, without anything that makes no sense.
static func settle(raw: Variant) -> Dictionary[int, Dictionary]:
	var found: Dictionary[int, Dictionary] = {}
	if raw is Dictionary:
		for wall: Variant in raw:
			var hung: Variant = raw[wall]
			if wall is int and wall >= 0 and wall < WALLS and hung is Dictionary and hung.get("paper") is String and find(hung["paper"]) and hung.get("by") is int and hung.get("paid") is int:
				found[wall] = {"paper": hung["paper"], "by": hung["by"], "paid": maxi(hung["paid"], 0)}
	return found
