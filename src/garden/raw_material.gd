class_name RawMaterial
extends RefCounted
## Something to craft with, and the resource node it is gathered from, read from
## data/materials.json.

const DATA := preload("res://data/materials.json")

static var _all: Dictionary[String, RawMaterial] = {}

var id := ""
var title := ""
var note := ""
## The one tool that gathers it, and the word for doing so.
var tool := Garden.Tool.HATCHET
var verb := ""
## What it is called where it lies, and several of those.
var node := ""
var nodes := ""
## Each use of the tool gives one, until the node is used up after this many.
var least := 1
var most := 1


static func all() -> Array[RawMaterial]:
	_load()
	return _all.values()


## Null when there is no such material.
static func find(material_id: String) -> RawMaterial:
	_load()
	return _all.get(material_id)


## What a recipe asks for, such as "2 wood, 1 stone".
static func list_text(needs: Dictionary) -> String:
	var parts := PackedStringArray()
	for material_id: String in needs:
		parts.append("%d %s" % [needs[material_id], find(material_id).title])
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
		made.tool = Garden.TOOL_NAMES.find(entry["tool"]) as Garden.Tool
		made.verb = entry["verb"]
		made.node = entry["node"]
		made.nodes = entry["nodes"]
		made.least = int(entry["least"])
		made.most = int(entry["most"])
		_all[material_id] = made
