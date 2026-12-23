extends RefCounted
## Every goal is based on a lasting record shared by all gardens and players.

const GOALS := {
	"first": ["First picking", 1, "Harvest your first crop.", "Start with a radish. Once it’s ripe, pick it with the basket.", "cd463b"],
	"friend": ["Birds of a feather", 5, "Garden with Clover on five different days.", "Plant, water, prune or pick. Days away never cost you friendship.", "488bbc"],
	"grower": ["Many little seeds", 10, "Harvest ten different kinds of plants.", "Check Plant now for crops in season. Flowers count too.", "658739"],
	"neighbor": ["A good neighbor", 4, "Do a favor for each of the four neighbors.", "Look for flags above the stalls and bring the crops your neighbors ask for.", "c77196"],
	"wild": ["Room for everyone", 5, "Welcome all five garden visitors.", "The Wildlife page shows what each visitor needs. Look for news of new arrivals in the morning.", "247c6c"],
	"picnic": ["Table for four", 4, "Make every picnic recipe at Bramble’s stall.", "Combine spare crops in Picnic recipes. Each first batch adds a dish or bouquet to the market table.", "d88924"],
	"seasons": ["Round the year", 4, "Finish the festival walk in every season.", "Follow the flower flags on days 5 through 9. The calendar lists the stops you still need.", "85649d"],
	"road": ["Far and wide", 6, "Open the way to all six gardens.", "Take coins to the round door on the Mole Road. Your first garden counts too.", "485e95"],
}


static func progress(market: Market) -> Dictionary:
	var helpers := 0
	for neighbor in Neighbor.all():
		if market.favors.get(neighbor.id, 0) > 0:
			helpers += 1
	var festivals := 0
	for id: String in GardenCalendar.PRIZES:
		if market.has_plan(id):
			festivals += 1
	var grown := market.kinds_grown()
	return {
		"first": mini(grown, 1), "friend": market.bond(), "grower": mini(grown, 10),
		"neighbor": helpers, "wild": market.visits.size(), "picnic": market.picnic.size(),
		"seasons": festivals, "road": market.gardens.size(),
	}


static func earned(market: Market) -> Array[String]:
	var counts := progress(market)
	var won: Array[String] = []
	for id: String in GOALS:
		if counts[id] >= GOALS[id][1]:
			won.append(id)
	return won


static func remaining(market: Market, id: String) -> String:
	var missing: Array[String] = []
	match id:
		"neighbor":
			for neighbor in Neighbor.all():
				if market.favors.get(neighbor.id, 0) == 0:
					missing.append(neighbor.title)
		"wild":
			for habitat: String in Market.VISITOR_NAMES:
				if not market.visits.has(habitat):
					missing.append(Market.VISITOR_NAMES[habitat])
		"picnic":
			for dish: String in Market.RECIPES:
				if not market.picnic.has(dish):
					missing.append(Market.RECIPES[dish].title)
		"seasons":
			for i in GardenCalendar.PRIZES.size():
				if not market.has_plan(GardenCalendar.PRIZES[i]):
					missing.append(GardenCalendar.SEASON_NAMES[i])
		"road":
			for place in Place.all():
				if not market.gardens.has(place.id):
					missing.append(place.title)
	return "Still to go — " + ", ".join(missing) if not missing.is_empty() else ""
