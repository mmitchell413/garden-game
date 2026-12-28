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
## The first is said when you have never met.
var greetings: Array = []
var friendly: Array = []
var thanks := ""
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
		neighbor.greetings = entry["greetings"]
		neighbor.friendly = entry["friendly"]
		neighbor.thanks = entry["thanks"]
		neighbor.reasons = entry["reasons"]
		_all[neighbor_id] = neighbor


## How you get on, in a few words.
func bond_words(market: Market) -> String:
	if market.is_friend(id):
		return "Old friends"
	return "Getting to know you" if market.friendship(id) else "New neighbors"


## A different line each day, warmer once you know each other. The first is for the day you meet.
func greeting(market: Market, day: int) -> String:
	if day == 1 and market.earned == 0 and not market.friendship(id):
		return greetings[0]
	var lines := friendly if market.is_friend(id) else greetings.slice(1)
	return lines[day % lines.size()]


func request_text(market: Market) -> String:
	var request := market.requests[id]
	var count := Species.find(request["species"]).count_text(request["count"])
	var reason: String = reasons[hash("%s%d" % [request["species"], request["coins"]]) % reasons.size()]
	return "Might you spare %s %s? Whenever suits." % [count.to_lower(), reason]
