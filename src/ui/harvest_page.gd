class_name HarvestPage
extends RefCounted
## Shared basket wording for Harvest, the request cards, recipes and Bramble's stall.
## Prefix jars because a flower and its honey can have the same name.
const JAR := "honey/"


static func requests_for(id: String, market: Market) -> Array[String]:
	var names: Array[String] = []
	for who in market.requests:
		if market.requests[who].species == id:
			names.append(who)
	return names


static func wishes(id: String, market: Market) -> String:
	var words: Array[String] = []
	for who in requests_for(id, market):
		words.append("%s wants %d" % [Neighbor.find(who).title, market.requests[who].count])
	return ", ".join(words)


static func spare_text(id: String, market: Market) -> String:
	var spare := market.spare(id)
	return "%d spare · %d coins at Bramble" % [spare, market.quote(id, spare)] if spare else "None to spare"


static func picnic_uses(id: String) -> String:
	var uses: Array[String] = []
	for recipe: Dictionary in Market.RECIPES.values():
		if recipe.needs.has(id):
			uses.append(recipe.title)
	return "At Bramble’s picnic table · " + ", ".join(uses) if uses else ""


## Fruit, flowers and jars waiting in the basket.
static func total(market: Market) -> int:
	var sum := 0
	for id: String in market.stores:
		sum += market.count_of(id)
	for id: String in market.jars:
		sum += market.jars[id]
	return sum
