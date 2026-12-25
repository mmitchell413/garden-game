class_name Variety
extends RefCounted
## The special kinds of a plant, such as the Honey Drop tomato, from data/varieties.json. A
## variety needs the same care as its plant and sells for the same price, but looks different.
##
## The first five have the id of their plant, because that is how older saves name them.

const DATA := preload("res://data/varieties.json")
## A young plant is special once in this many times.
const LUCK := 16
## The first find of a kind is certain by this many young plants.
const SURE_BY := 8
## How many times the price of ordinary seeds the seed seller asks.
const PRICE := 2

static var _all: Dictionary[String, Variety] = {}

var id := ""
var title := ""
var species: Species
## How to tell it from the ordinary plant.
var marks := ""
var sure_by := SURE_BY
## Whether it only comes from crossing two plants. The others are lucky finds.
var is_cross := false
## Changes to the entry of its plant in data/plant_looks.json.
var looks := {}
## Its seeds in Market.seeds. Once this is there, even with none left, the variety is known.
var packet := ""
var packet_price := 0


static func all() -> Array[Variety]:
	_load()
	return _all.values()


## Null when there is no such variety.
static func find(variety_id: String) -> Variety:
	_load()
	return _all.get(variety_id)


## Null for ordinary seeds.
static func in_packet(packet_id: String) -> Variety:
	return find(packet_id.trim_prefix(Species.SAVED)) if packet_id.begins_with(Species.SAVED) else null


static func of(plant: Species) -> Array[Variety]:
	return all().filter(func(variety: Variety) -> bool: return variety.species == plant)


static func _load() -> void:
	if _all.is_empty():
		for variety_id: String in DATA.data:
			_all[variety_id] = Variety.new(variety_id, DATA.data[variety_id])


func _init(variety_id: String, entry: Dictionary) -> void:
	id = variety_id
	title = entry["name"]
	species = Species.find(entry["plant"])
	marks = entry["marks"]
	sure_by = int(entry.get("sure_by", SURE_BY))
	is_cross = entry.get("cross", false)
	looks = entry.get("looks", {})
	packet = Species.SAVED + id
	packet_price = species.packet_price * PRICE


func is_known(market: Market) -> bool:
	return market.seeds.has(packet)
