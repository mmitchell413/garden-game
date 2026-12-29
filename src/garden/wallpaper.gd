class_name Wallpaper
extends RefCounted
## One wallpaper, floor or pair of curtains for the cottage, read from data/wallpapers.json,
## data/floors.json and data/curtains.json. tools/wallpapers draws them.
##
## Every garden keeps what is in its own cottage in Garden.walls: the place, and what is there as in
## NEW. The first four places are the walls, by the way they face in quarter turns as in DecorSpots.
## Then come the floor and the three windows.

const PAPER := "paper"
const FLOORING := "floor"
const CURTAINS := "curtains"
const DATA := {PAPER: preload("res://data/wallpapers.json"), FLOORING: preload("res://data/floors.json"), CURTAINS: preload("res://data/curtains.json")}
const SHEETS := {PAPER: "wallpapers", FLOORING: "floors", CURTAINS: "curtains"}
const SAMPLES_OF := {PAPER: preload("res://assets/ui/wallpapers.png"), FLOORING: preload("res://assets/ui/floors.png"), CURTAINS: preload("res://assets/ui/curtains.png")}
const NEW := {"paper": "", "by": 1, "paid": 0}
const WALLS := 4
const EVERY_WALL := -1
const FLOOR := 4
## The windows, by the wall they are in. There is none beside the door.
const WINDOWS: Dictionary[int, int] = {0: 5, 1: 6, 3: 7}
const PLACES := 8

static var _all: Dictionary[String, Wallpaper] = {}

var id := ""
## PAPER, FLOORING or CURTAINS.
var sort := PAPER
var title := ""
var note := ""
## Coins for one wall, one window or the whole floor.
var cost := 0
## The paint of the boards below the chair rail, and of the printed lines along both edges.
var boards := Color.WHITE
var line := Color.WHITE


## Everything of one sort.
static func all(wanted := PAPER) -> Array[Wallpaper]:
	if _all.is_empty():
		for one: String in DATA:
			for paper_id: String in DATA[one].data:
				_all[paper_id] = Wallpaper.new(paper_id, one, DATA[one].data[paper_id])
	var found: Array[Wallpaper] = []
	for paper: Wallpaper in _all.values():
		if paper.sort == wanted:
			found.append(paper)
	return found


## Null when there is no such paper.
static func find(paper_id: String) -> Wallpaper:
	all()
	return _all.get(paper_id)


func _init(paper_id: String, its_sort: String, entry: Dictionary) -> void:
	id = paper_id
	sort = its_sort
	title = entry["name"]
	note = entry["note"]
	cost = int(entry["cost"])
	boards = Color(entry.get("boards", "ffffff"))
	line = Color(entry.get("line", "ffffff"))


## The whole sheet, from the beam down to the chair rail, or as much of a floor or cloth as repeats.
func sheet() -> Texture2D:
	return load("res://assets/%s/%s.jpg" % [SHEETS[sort], id])


## A small square of it for the build bar.
func sample() -> Texture2D:
	var cut := AtlasTexture.new()
	cut.atlas = SAMPLES_OF[sort]
	var side: int = SAMPLES_OF[sort].get_height()
	cut.region = Rect2(side * all(sort).find(self), 0, side, side)
	return cut


## What goes in a place: PAPER on the walls, and so on.
static func sort_of(place: int) -> String:
	return PAPER if place < WALLS else FLOORING if place == FLOOR else CURTAINS


## Every place for one sort.
static func places_for(wanted: String) -> Array[int]:
	var found: Array[int] = []
	for place in PLACES:
		if sort_of(place) == wanted:
			found.append(place)
	return found


## The wall that faces this way, from 0 to 3.
static func wall_facing(normal: Vector3) -> int:
	return posmod(roundi(atan2(normal.x, normal.z) / (PI / 2.0)), WALLS)


## Walls as they were saved or sent, without anything that makes no sense.
static func settle(raw: Variant) -> Dictionary[int, Dictionary]:
	var found: Dictionary[int, Dictionary] = {}
	if raw is Dictionary:
		for wall: Variant in raw:
			var hung: Variant = raw[wall]
			if wall is int and wall >= 0 and wall < PLACES and hung is Dictionary and hung.get("paper") is String and find(hung["paper"]) and find(hung["paper"]).sort == sort_of(wall) and hung.get("by") is int and hung.get("paid") is int:
				found[wall] = {"paper": hung["paper"], "by": hung["by"], "paid": maxi(hung["paid"], 0)}
	return found
