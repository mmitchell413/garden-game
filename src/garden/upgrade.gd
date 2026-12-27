class_name Upgrade
extends RefCounted
## Something better to garden with, read from data/upgrades.json. Tools have two steps up, and
## everyone in the garden shares them.

const DATA := preload("res://data/upgrades.json")
## In the order of Garden.Tool. The hatchet, pick and rod have no upgrades yet.
const TOOLS: Array[String] = ["shovel", "hoe", "trowel", "can", "shears", "basket", "hatchet", "pick", "rod"]

static var _all: Dictionary[String, Upgrade] = {}

var id := ""
var title := ""
## The neighbor who sells it.
var seller := ""
## Each has "name", "cost" and "note".
var steps: Array = []


static func all() -> Array[Upgrade]:
	_load()
	return _all.values()


## Null when there is no such upgrade.
static func find(upgrade_id: String) -> Upgrade:
	_load()
	return _all.get(upgrade_id)


static func _load() -> void:
	if not _all.is_empty():
		return
	for upgrade_id: String in DATA.data:
		var entry: Dictionary = DATA.data[upgrade_id]
		var upgrade := Upgrade.new()
		upgrade.id = upgrade_id
		upgrade.title = entry["name"]
		upgrade.seller = entry["seller"]
		upgrade.steps = entry["steps"]
		_all[upgrade_id] = upgrade
