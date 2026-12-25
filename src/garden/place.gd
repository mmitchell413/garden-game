class_name Place
extends RefCounted
## One of the gardens a group of gnomes can look after, read from data/gardens.json. Every
## garden keeps its own beds, date and weather, and grows gently by itself while nobody is there.

const DATA := preload("res://data/gardens.json")
const HOME := "hollow"

# Has to stand above "here", which fills it. Below, it would be emptied again afterwards, and
# "here" would be a second copy of the home garden that no one else can find.
static var _all: Dictionary[String, Place] = {}

## The garden everyone is in now. Session changes it, and every player's computer agrees.
static var here: Place = find(HOME)

var id := ""
var title := ""
## Coins to open the way there.
var cost := 0
## The day a new garden begins, which is later where spring is.
var first_day := 1
var about := ""
var suits := ""
## Plants that show what it is good for.
var show: Array[String] = []
## Planted in the first bed before the group arrives.
var welcome := ""
var climate: Climate
## Where everything stands. See MapData.
var land := {}

var _map: MapData


static func all() -> Array[Place]:
	_load()
	return _all.values()


## Null when there is no such garden.
static func find(place_id: String) -> Place:
	_load()
	return _all.get(place_id)


static func _load() -> void:
	if not _all.is_empty():
		return
	for place_id: String in DATA.data:
		var entry: Dictionary = DATA.data[place_id]
		var place := Place.new()
		place.id = place_id
		place.title = entry["name"]
		place.cost = int(entry["cost"])
		place.first_day = int(entry["first_day"])
		place.about = entry["about"]
		place.suits = entry["suits"]
		place.show.assign(entry["show"])
		place.welcome = entry.get("welcome", "")
		place.climate = Climate.new(entry["climate"], place.first_day)
		place.land = entry["land"]
		_all[place_id] = place


## The land never changes, so every scene shares one copy.
func map() -> MapData:
	if _map == null:
		_map = MapData.new(land)
	return _map
