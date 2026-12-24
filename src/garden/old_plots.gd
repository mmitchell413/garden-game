extends RefCounted
## Opens gardens saved when beds had fixed planting places instead of holes dug anywhere.

## Fixed places along each side of a square.
const PLACES := 2
## How many of them each plant took up, side by side. The rest took one.
const WIDTHS := {
	2: ["chard", "kale", "cucumber", "nasturtium", "potato", "sunflower", "corn", "strawberry", "mint",
		"bell_pepper", "okra", "fennel", "hot_chili", "echinacea", "lavender", "rosemary", "foxglove",
		"hollyhock", "asparagus", "lemongrass", "wasabi", "blue_poppy", "ginger", "turmeric",
		"black_bat_flower", "vanilla"],
	4: ["tomato", "broccoli", "zucchini", "cabbage", "cauliflower", "eggplant", "cantaloupe", "dahlia",
		"brussels", "sweet_potato", "rose", "hydrangea", "raspberry", "grape", "blueberry", "peony",
		"bird_of_paradise", "pineapple", "passionfruit", "dragon_fruit", "coffee"],
	6: ["pumpkin", "butternut", "watermelon", "artichoke", "rhubarb", "lotus", "papaya", "banana", "fig",
		"meyer_lemon", "olive", "cacao", "titan_arum"],
}


## The middle of the space a plant took up, in squares.
static func spot_of(species_id: String, corner: Vector2i) -> Vector2:
	var width := 1
	for size: int in WIDTHS:
		if species_id in WIDTHS[size]:
			width = size
	return (Vector2(corner) + Vector2.ONE * width / 2.0) / PLACES


## Gives a plant from an older save its spot. It keeps its old neighbors without crowding them.
static func settle(plant: Dictionary) -> Dictionary:
	if plant.has("spot") or not plant.get("slot") is Vector2i:
		return plant
	var settled := plant.merged({"spot": spot_of(str(plant.get("species")), plant["slot"]), "settled": true})
	settled.erase("slot")
	return settled
