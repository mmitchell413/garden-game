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
## Flowers bred by the players, made as they come up. See own_bloom.gd.
static var _own: Dictionary[String, Variety] = {}
## Gives the names that the players chose. Session fills this in for the garden on screen.
static var names := func() -> Dictionary: return {}

var id := ""
var title := "":
	get:
		return names.call().get(id, title) if is_own else title
var species: Species
## How to tell it from the ordinary plant.
var marks := ""
var sure_by := SURE_BY
## Whether the players bred it themselves, so it is not in data/varieties.json.
var is_own := false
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
	if OwnBloom.is_own(variety_id):
		if not _own.has(variety_id):
			var made := OwnBloom.entry(variety_id)
			if made.is_empty():
				return null
			_own[variety_id] = Variety.new(variety_id, made)
		return _own[variety_id]
	return _all.get(variety_id)


## Null for ordinary seeds.
static func in_packet(packet_id: String) -> Variety:
	return find(packet_id.trim_prefix(Species.SAVED)) if packet_id.begins_with(Species.SAVED) else null


static func of(plant: Species) -> Array[Variety]:
	return all().filter(func(variety: Variety) -> bool: return variety.species == plant)


## Those that the players bred and named, and any without a name that are in the seed box.
static func own_in(market: Market) -> Array[Variety]:
	var found: Array[Variety] = []
	for variety_id in market.names:
		found.append(find(variety_id))
	for packet_id in market.seeds:
		if packet_id.begins_with(Species.SAVED + OwnBloom.MARK) and not market.names.has(packet_id.trim_prefix(Species.SAVED)):
			found.append(in_packet(packet_id))
	return found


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
	is_own = OwnBloom.is_own(id)
	looks = entry.get("looks", {})
	packet = Species.SAVED + id
	packet_price = species.packet_price * PRICE


func is_known(market: Market) -> bool:
	return market.names.has(id) if is_own else market.seeds.has(packet)


func has_name() -> bool:
	return not is_own or names.call().has(id)


## What it is grown from. A rose of our own is copied by cuttings.
func starts_noun(count: int) -> String:
	if is_own and species.id == "rose":
		return "cutting" if count == 1 else "cuttings"
	return species.starts_noun(count)
