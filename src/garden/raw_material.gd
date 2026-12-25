class_name RawMaterial
extends RefCounted
## Something to craft with, and the resource node it is gathered from, read from
## data/materials.json. Some are found in one garden only, and beeswax comes from a hive.

const DATA := preload("res://data/materials.json")

static var _all: Dictionary[String, RawMaterial] = {}

var id := ""
var title := ""
var note := ""
## The only garden it is found in, or "" when it turns up in all of them.
var garden := ""
## Has no resource node, because it comes with the honey.
var is_from_hive := false
## The one tool that gathers it, and the word for doing so.
var tool := Garden.Tool.HATCHET
var verb := ""
## The whole prompt, where the verb and the node together would sound like taking all of it.
var doing := ""
## What it is called where it lies, and several of those.
var node := ""
var nodes := ""
## Each use of the tool gives one, until the node is used up after this many.
var least := 1
var most := 1


static func all() -> Array[RawMaterial]:
	_load()
	return _all.values()


## What can turn up on the land of this garden.
static func found_in(place_id: String) -> Array[RawMaterial]:
	return all().filter(func(material: RawMaterial) -> bool: return not material.is_from_hive and material.garden in ["", place_id])


## Not to be had everywhere, so its recipes wait until somebody finds the first.
func is_special() -> bool:
	return garden != "" or is_from_hive


## Where to go for it, or "" when it turns up everywhere.
func origin() -> String:
	if is_from_hive:
		return "Comes with honey from a beehive"
	return "Found at %s" % Place.find(garden).title if garden != "" else ""


## Null when there is no such material.
static func find(material_id: String) -> RawMaterial:
	_load()
	return _all.get(material_id)


## What a recipe asks for, such as "2 wood, 1 stone".
static func list_text(needs: Dictionary) -> String:
	var parts := PackedStringArray()
	for material_id: String in needs:
		var material := find(material_id)
		if material:
			parts.append("%d %s" % [needs[material_id], material.title])
		elif material_id == PieceKind.ANY_FLOWER:
			parts.append("%d of any one flower" % needs[material_id])
		elif material_id == PieceKind.ANY_HERB:
			parts.append("%d of any one herb" % needs[material_id])
		else:
			parts.append(Species.find(material_id).count_text(needs[material_id]))
	return ", ".join(parts)


static func _load() -> void:
	if not _all.is_empty():
		return
	for material_id: String in DATA.data:
		var entry: Dictionary = DATA.data[material_id]
		var made := RawMaterial.new()
		made.id = material_id
		made.title = entry["name"]
		made.note = entry["note"]
		made.garden = entry.get("garden", "")
		made.is_from_hive = entry.get("from_hive", false)
		_all[material_id] = made
		if made.is_from_hive:
			continue
		made.tool = Garden.TOOL_NAMES.find(entry["tool"]) as Garden.Tool
		made.verb = entry["verb"]
		made.node = entry["node"]
		made.nodes = entry["nodes"]
		made.doing = entry.get("doing", "%s the %s" % [made.verb, made.node])
		made.least = int(entry["least"])
		made.most = int(entry["most"])
