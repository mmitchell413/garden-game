class_name Neighbor
extends RefCounted
## A gnome with a stall at the market, read from data/neighbors.json.

enum Trade { CROPS, SEEDS, TOOLS, WEATHER }

const DATA := preload("res://data/neighbors.json")
## Favors, projects and keepsakes before a neighbor greets you as an old friend.
const FRIEND_AFTER := 3

static var _all: Dictionary[String, Neighbor] = {}

var id := ""
var title := ""
## Such as "seed seller".
var role := ""
var trade := Trade.CROPS
## For GnomeModel.dress().
var look := {}
## Said when you have never met. Everything after that is in neighbor_talk.gd.
var hello := ""
## What they say about their wares.
var tips: Array = []
var thanks: Array = []
## Said when you put something off. Nothing here is ever urgent.
var later: Array = []
## Ways to ask for a favor, with "what" and "why" in curly brackets, or "What" and "Why" to
## begin a sentence.
var asks: Array = []
## What a neighbor wants something for, such as "for a soup".
var reasons: Array = []


static func all() -> Array[Neighbor]:
	_load()
	return _all.values()


## Null when there is no such neighbor.
static func find(neighbor_id: String) -> Neighbor:
	_load()
	return _all.get(neighbor_id)


static func with_trade(which: Trade) -> Neighbor:
	for neighbor in all():
		if neighbor.trade == which:
			return neighbor
	return null


static func _load() -> void:
	if not _all.is_empty():
		return
	for neighbor_id: String in DATA.data:
		var entry: Dictionary = DATA.data[neighbor_id]
		var neighbor := Neighbor.new()
		neighbor.id = neighbor_id
		neighbor.title = entry["name"]
		neighbor.role = entry["role"]
		neighbor.trade = Trade[entry["trade"].to_upper()]
		neighbor.look = entry["look"]
		neighbor.hello = entry["hello"]
		neighbor.tips = entry["tips"]
		neighbor.thanks = entry["thanks"]
		neighbor.reasons = entry["reasons"]
		neighbor.later = entry["later"]
		neighbor.asks = entry["asks"]
		_all[neighbor_id] = neighbor


## How you get on, in a few words.
func bond_words(market: Market) -> String:
	if market.is_friend(id):
		return "Old friends"
	return "Getting to know you" if market.friendship(id) else "New neighbors"


func request_text(market: Market) -> String:
	var request := market.requests[id]
	var count := Species.find(request["species"]).count_text(request["count"])
	var luck := hash("%s%d" % [request["species"], request["coins"]])
	var why: String = reasons[luck % reasons.size()]
	return (asks[luck / 7 % asks.size()] as String).format({"what": count.to_lower(), "What": Species.capitalized(count), "why": why, "Why": Species.capitalized(why)})


## How a favor stands: what is in the basket, and what they give for it.
static func request_terms(request: Dictionary, have: int) -> String:
	return "You have %d. In return: %d coins%s." % [have, request["coins"],
		" and some %s" % Species.find(request["gift"]).starts_name() if request["gift"] != "" else ""]


func pick_later(day: int) -> String:
	return later[day % later.size()]


func pick_thanks(count: int) -> String:
	return thanks[count % thanks.size()]
