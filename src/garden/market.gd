class_name Market
extends RefCounted
## The shared purse, basket and seed box, and every deal made with the neighbors. The garden
## owns one, and the host runs it like everything else in the garden.

## First visits belong to the whole group, even after moving a shelter or taking the Mole Road.
const VISITOR_GIFTS := {
	"bee_hotel": "calendula", "butterfly_dish": "zinnia", "ladybug_logs": "dill",
	"pond": "pansy", "birdhouse": "sunflower",
}
const VISITOR_NAMES := {
	"bee_hotel": "Bee", "butterfly_dish": "Butterfly", "ladybug_logs": "Ladybug",
	"pond": "Frog", "birdhouse": "Robin",
}
var visits: Dictionary[String, bool] = {}
## First visits earn seed gifts. Only a close portrait fills the journal.
var portraits: Dictionary[String, bool] = {}
var stories: Dictionary[String, int] = {}
var duet_night := -1

## Each recipe uses only surplus produce. First batches fill the picnic table.
const RECIPES := {
	"salad": {"title": "Garden crunch", "needs": {"radish": 2, "lettuce": 1}},
	"posy": {"title": "Sunshine posy", "needs": {"calendula": 2, "marigold": 1}},
	"jam": {"title": "Strawberry jam", "needs": {"strawberry": 3, "mint": 1}},
	"soup": {"title": "Harvest soup", "needs": {"pumpkin": 1, "carrot": 2}},
}
var picnic: Dictionary[String, bool] = {}

## A zero balance still records that the group bottled this variety.
const HONEY := {
	"clover": {"name": "Clover honey", "price": 5, "cloth": "61964e"},
	"sunflower": {"name": "Sunflower honey", "price": 6, "cloth": "e1663e"},
	"heather": {"name": "Heather honey", "price": 7, "cloth": "9b6298"},
	"spice": {"name": "Spiced honey", "price": 8, "cloth": "608db1"},
}
var jars: Dictionary[String, int] = {}
## Material id -> how many have been gathered and not used yet.
var materials: Dictionary[String, int] = {}
## Piece id -> how many have been crafted and are waiting to be placed.
var crafted: Dictionary[String, int] = {}
## The paints that have been brewed. One pot lasts forever.
var paints: Array[String] = []
## Piece id -> what those that were packed up remember: how many nights they have grown and what
## hangs on them, or their paint. The last one packed comes out first.
var packed: Dictionary[String, Array] = {}

const START_COINS := 80
const START_SEEDS := {"radish": 12, "lettuce": 6}
## Gardens from before there were coins begin with a little of everything.
const OLDER_COINS := 150
const OLDER_SEEDS := 8
const OLDER_KINDS: Array[String] = ["radish", "lettuce", "pea", "tomato", "marigold"]
const OLDER_HARVEST := 20
const START_COMPOST := 2
const COMPOST_PACK := 5
const COMPOST_PRICE := 20

## What the poorest care still earns, as a share of the full price.
const LEAST_QUALITY := 0.5
## Selling this many coins' worth of one crop brings its price down by GLUT_DEPTH, and it
## recovers by GLUT_RECOVERY each night.
const GLUT_COINS := 600.0
const GLUT_DEPTH := 0.4
const GLUT_RECOVERY := 0.2

const DAYS_BETWEEN_REQUESTS := 2
const REQUEST_BONUS := 1.6
const REQUEST_THANKS := 10
## Neighbors ask for about this many coins' worth at most.
const REQUEST_WORTH := 160
## Every so many favors a neighbor adds a packet of seeds.
const GIFT_EVERY := 3
const FORECAST_DAYS := 7
## A favor has no deadline, but after this long a neighbor stops hoping for something that
## has gone out of reach, and can ask for another thing.
const PATIENCE := 10
## What a neighbor brings when purse, seed box and beds are all empty.
const RESCUE_SEED := "radish"

var coins := START_COINS
## Everything earned so far, which never goes down.
var earned := 0
## Ordinary plants established since the last surprise, shared across gardens.
var variety_wait: Dictionary[String, int] = {}
## Packet id -> seeds left. An empty saved packet still records a discovery.
var seeds: Dictionary[String, int] = {}
## Variety id -> the name of a flower that the players bred. See own_bloom.gd.
var names: Dictionary[String, String] = {}
## Species id -> [count, total quality], waiting in the basket.
var stores: Dictionary[String, Array] = {}
## Species id -> how many have ever been harvested.
var harvested: Dictionary[String, int] = {}
## Species id -> how full the market is of it, from 0 to 1.
var glut: Dictionary[String, float] = {}
## Upgrade id -> level bought.
var levels: Dictionary[String, int] = {}
## Neighbor id -> {"species", "count", "coins", "gift", "day"}. The gift is a species id or "".
var requests: Dictionary[String, Dictionary] = {}
## Neighbor id -> favors done for them.
var favors: Dictionary[String, int] = {}
## The garden's season_projects.gd, which counts towards friendship. Saved with the garden.
var project: RefCounted
var folk := Folk.new()
## Species id -> true once the seed seller has been seen to stock it.
var stocked: Dictionary[String, bool] = {}
## Species id -> the best quality ever harvested, from 0 to 1.
var best: Dictionary[String, float] = {}
## Species id -> the biggest one ever picked, in the unit of its species. See crop_size.gd.
var sizes: Dictionary[String, float] = {}
var compost := START_COMPOST
## How many times a plant has been picked, whatever it gave. New common plants wait for this.
var pickings := 0
## Place id -> true for every garden the group may visit.
var gardens: Dictionary[String, bool] = {Place.HOME: true}
## Nights passed in all the gardens together. Neighbors count time by these.
var nights := 0
## One bit per season, shared between gardens.
var prizes := 0

const FIREFLY_HOUR := 20.0
const TRAILS := ["cottage", "pond", "market"]
const ALL_LIGHTS := 0b111
var fireflies := 0
const WINGS := preload("res://src/garden/butterflies.gd")
var butterflies := 0
var birds := 0
const FISH := preload("res://src/garden/pond_fish.gd")
var fish_records: Dictionary[String, int] = {}
const LOCAL := preload("res://src/garden/local_finds.gd")
## Local find id -> how often it has been found. See local_finds.gd.
var finds: Dictionary[String, int] = {}
## Place id -> the night count when something was last found there.
var finds_seen: Dictionary[String, int] = {}
## The night on which each wandering animal was last photographed, see fauna.gd.
var met_on: Dictionary[String, int] = {}
const GROUNDS := preload("res://src/garden/grounds.gd")
const STORIES := preload("res://src/garden/neighbor_stories.gd")
## Parts of bigger gardens that have been opened. See grounds.gd.
var grounds: Dictionary[String, bool] = {}
## The night, or for a rock pool the low water, when each small job there was last done.
var jobs: Dictionary[String, int] = {}
## Garden -> the night count when somebody last left it.
var left_on: Dictionary[String, int] = {}
## Companions follow by default. A stay belongs to one garden, even after a trip.
const COMPANIONS := {"zen": "Zen", "junior": "Junior", "clover": "Clover", "pebble": "Pebble", "hazel": "Hazel", "puddle": "Puddle"}
var companions: Dictionary[String, Dictionary] = {}
## A single bluebird travels with the whole garden party.
var clover_days := 0
var tended_today := false
## Shared with visiting players and kept with the garden until the next morning.
var todays_notes: Array[String] = []
## Days spent with each four-legged companion since everybody met it. Whoever is missing here is
## still to be met. Clover has her own count.
var bonds: Dictionary[String, int] = {}
## Who has had their day of friendship already.
var greeted: Dictionary[String, bool] = {}
## The companion chosen to help, and the last one petted, who helps when nobody was chosen.
var chosen_helper := ""
var last_petted := ""
## Who has helped today. From then on it is their day.
var helped := ""
## The night before the last gift from Junior.
var gift_night := -1
## Junior waits at the garden gate from this day on.
const JUNIOR_DAY := 3
const JUNIOR_SPOT := Vector2(0.2, -13.1)
## A first harvest brings Zen to the cottage path.
const ZEN_SPOT := Vector2(-12.0, -15.0)
const ZEN_TASK := "Pick a ripe crop from a garden bed, then look for a tuxedo cat on the cottage path in Cottage Hollow."
const ZEN_READY := "A tuxedo cat is waiting on the cottage path in Cottage Hollow. Say hello to bring Zen along."
## Pebble turns up in Prairie Rise after this many plants have been picked there.
const PEBBLE_PLACE := "prairie"
const PEBBLE_PICKS := 5
const PEBBLE_SPOT := Vector2(-4.2, 12.9)
var prairie_picks := 0
## Hazel watches an old stump in Mossy Wood once pinecones have been gathered on this many days, and
## comes for the ones that somebody leaves there.
const HAZEL_PLACE := "mossy"
const HAZEL_SPOT := Vector2(6.4, 13.2)
const HAZEL_DAYS := 5
const HAZEL_CONES := 3
var cone_days := 0
var cone_night := -1
var cones_left := false
## Puddle comes to the pond of Seaside Terrace once this many kinds of fish have been caught anywhere.
const PUDDLE_PLACE := "seaside"
const PUDDLE_KINDS := 6
## The last fish she found in each garden: the "day", the "kind" (see pond_fish.gd), and whether it was
## "quiet" there, without a bubble until she came.
var fish_found := {}
## Something everybody should hear about soon. The host's game passes it on.
var unheard := ""
## Place id -> what Hazel has buried there: "species", "spot" and "night". See forgotten_stash.gd.
var stashes: Dictionary[String, Dictionary] = {}
## The night before she last buried something.
var stash_night := -99
## The steps of friendship at which a companion begins to help, and helps even more.
const HELPS := 3
const BEST := 5
const NEW_STEPS := {
	"zen": {
		1: "Zen has chosen you! Find him in Journal → Companions.",
		2: "Zen feels at home with you. Wave, and he blinks slowly: that is how a cat smiles.",
		3: "Zen trusts you! After dusk he'll stare at animals that your journal is missing.",
		4: "Zen is devoted to you! A willow cat basket is new in Craft.",
		5: "Zen is your best friend! He keeps watch by day too, and his portrait is new in Craft.",
	},
	"junior": {
		1: "Junior is coming home with you! Find him in Journal → Companions.",
		2: "Junior feels at home with you. Pet him twice for a belly rub.",
		3: "Junior trusts you! Outside the garden fence he'll sniff out things to find and lead the way.",
		4: "Junior is devoted to you! A big dog cushion is new in Craft.",
		5: "Junior is your best friend! He brings a gift every day, and his portrait is new in Craft.",
	},
	"pebble": {
		1: "Pebble is coming along with you, at her own pace! Find her in Journal → Companions.",
		2: "Pebble feels at home with you. She won't hide in her shell when you pet her now.",
		3: "Pebble trusts you! She'll go and rest beside the plant that needs you next.",
		4: "Pebble is devoted to you! A flowerpot hideaway is new in Craft.",
		5: "Pebble is your best friend! She'll let you know what a plant needs and when, and her portrait is new in Craft.",
	},
	"hazel": {
		1: "Hazel is coming along with you! Find her in Journal → Companions.",
		2: "Hazel feels at home with you. She'll sit beside you now and nibble a pinecone.",
		3: "Hazel trusts you! On days when she helps, she may bury a seed in a bed, and forget where.",
		4: "Hazel is devoted to you! A hollow stump nest is new in Craft.",
		5: "Hazel is your best friend! She buries seeds more often, and rarer ones too, and her portrait is new in Craft.",
	},
	"puddle": {
		1: "Puddle is coming along with you! Find her in Journal → Companions.",
		2: "Puddle feels at home with you. In a pond she'll tip up now, with her tail in the air.",
		3: "Puddle trusts you! By a pond she'll paddle to a fish that you've never caught.",
		4: "Puddle is devoted to you! A reed nest is new in Craft.",
		5: "Puddle is your best friend! She finds fish on quiet days too, and bigger ones, and her portrait is new in Craft.",
	},
}
const CLOVER_FINDS := ["pansy", "dill", "sunflower", "zinnia", "calendula"]
const BOND_NAMES := ["Waiting to meet you", "Curious", "Familiar", "Trusting", "Devoted", "Best friends"]
var post := preload("res://src/garden/garden_post.gd").new()


func _init() -> void:
	seeds.assign(START_SEEDS)
	new_on_the_shelf()


# --- Prices ----------------------------------------------------------------------------

func count_of(species_id: String) -> int:
	return stores[species_id][0] if stores.has(species_id) else 0


func quality_of(species_id: String) -> float:
	return stores[species_id][1] / stores[species_id][0] if count_of(species_id) else 0.0


## What this many from the basket would fetch now. Each one sold lowers the next a little.
func quote(species_id: String, count: int) -> int:
	return roundi(_run_down(species_id, count)[0])


## Returns the coins for selling this many, and how full of it the market would be after.
func _run_down(species_id: String, count: int) -> Array[float]:
	var price := Species.find(species_id).price * lerpf(LEAST_QUALITY, 1.0, quality_of(species_id))
	var full: float = glut.get(species_id, 0.0)
	var total := 0.0
	for i in count:
		var paid := price * (1.0 - GLUT_DEPTH * full)
		total += paid
		full = minf(full + paid / GLUT_COINS, 1.0)
	return [total, full]


## How many can be sold without going short of what neighbors asked for.
func spare(species_id: String) -> int:
	return maxi(count_of(species_id) - wanted(species_id), 0)


## How many neighbors are hoping for.
func wanted(species_id: String) -> int:
	var total := 0
	for neighbor in requests:
		if requests[neighbor]["species"] == species_id:
			total += requests[neighbor]["count"]
	return total


func quote_spare() -> int:
	var total := 0
	for species_id in stores:
		total += quote(species_id, spare(species_id))
	return total


# --- Unlocking -------------------------------------------------------------------------

func total_harvest() -> int:
	var total := 0
	for species_id in harvested:
		total += harvested[species_id]
	return total


func is_unlocked(species: Species) -> bool:
	return needed_for(species) <= 0


func kinds_grown(tier := "") -> int:
	var count := 0
	for species_id in harvested:
		if harvested[species_id] > 0 and (tier == "" or Species.find(species_id).tier == tier):
			count += 1
	return count


## How much more has to be grown before a plant is in stock: pickings, kinds or rare kinds.
func needed_for(species: Species) -> int:
	match species.tier:
		"rare":
			return species.unlock_kinds - kinds_grown()
		"exotic":
			return species.unlock_rare - kinds_grown("rare")
	return species.unlock_after - pickings


func level_of(upgrade: String) -> int:
	return levels.get(upgrade, 0)


func forecast_days() -> int:
	return FORECAST_DAYS if level_of("almanac") else Weather.FORECAST_DAYS


# --- Deals -----------------------------------------------------------------------------

## Makes a deal and returns what the neighbor says, or "" if it cannot be made. "deal" is
## sell, sell_spare, seeds, compost, upgrade, garden or give, and "what" is what it is about.
## For an upgrade, "count" is the level wanted, so that pressing twice never buys the next one too.
func trade(deal: String, what: String, count: int) -> String:
	match deal:
		"honey":
			if not HONEY.has(what) or count <= 0 or count > jars.get(what, 0):
				return ""
			var paid: int = HONEY[what].price * count
			jars[what] -= count
			_earn(paid)
			return "%s sold for %d coins." % [HONEY[what].name, paid]
		"recipe":
			return _make_recipe(what) if count == 1 else ""
		"sell":
			return _sell(what, count)
		"sell_spare":
			return _sell_spare()
		"seeds":
			return _buy_seeds(what)
		"compost":
			return _buy_compost()
		"upgrade":
			return _buy_upgrade(what, count)
		"garden":
			return _buy_garden(what)
		"give":
			return _give(what)
	return ""


## The neighbor who handles a deal.
static func dealer(deal: String, what: String) -> String:
	match deal:
		"sell", "sell_spare", "recipe", "honey":
			return Neighbor.with_trade(Neighbor.Trade.CROPS).id
		"seeds", "compost":
			return Neighbor.with_trade(Neighbor.Trade.SEEDS).id
		"upgrade":
			return Upgrade.find(what).seller if Upgrade.find(what) else ""
		"give":
			return what
	return ""


## Value a batch at today's basket prices with a quarter extra for the work.
func recipe_price(id: String) -> int:
	if not RECIPES.has(id):
		return 0
	var needs: Dictionary = RECIPES[id].needs
	var total := 0
	for crop: String in needs:
		if spare(crop) < needs[crop]:
			return 0
		total += quote(crop, needs[crop])
	return total + ceili(total * 0.25)


func _make_recipe(id: String) -> String:
	var paid := recipe_price(id)
	if paid == 0:
		return ""
	var needs: Dictionary = RECIPES[id].needs
	for crop: String in needs:
		glut[crop] = _run_down(crop, needs[crop])[1]
		_take_from_basket(crop, needs[crop])
	_earn(paid)
	var first := not picnic.has(id)
	picnic[id] = true
	return "%s sold for %d coins.%s" % [RECIPES[id].title, paid, " Take a look at the picnic table!" if first else ""]


func _sell(species_id: String, count: int) -> String:
	if count < 1 or count > count_of(species_id):
		return ""
	var sale := _run_down(species_id, count)
	var paid := roundi(sale[0])
	glut[species_id] = sale[1]
	_take_from_basket(species_id, count)
	_earn(paid)
	return "%s for %d coins. Thank you kindly." % [Species.find(species_id).count_text(count), paid]


func _sell_spare() -> String:
	var before := coins
	for species_id: String in stores.keys():
		_sell(species_id, spare(species_id))
	return "That comes to %d coins. A pleasure, as always." % (coins - before) if coins > before else ""


## Seeds of a plant, or of a variety that has been grown before.
func _buy_seeds(packet: String) -> String:
	var species := Species.packet(packet)
	var variety := Variety.in_packet(packet)
	if species == null or packet.begins_with(Cross.MARK) or not (variety.is_known(self) if variety else is_unlocked(species)):
		return ""
	var price := variety.packet_price if variety else species.packet_price
	if coins < price:
		return ""
	coins -= price
	seeds[packet] = seeds.get(packet, 0) + species.packet_seeds
	if variety:
		return "%s, %d %s. I kept some back for you." % [variety.title, species.packet_seeds, variety.starts_noun(species.packet_seeds)]
	return "%s, and good luck to you." % species.starts_text(species.packet_seeds)


func _buy_compost() -> String:
	if coins < COMPOST_PRICE:
		return ""
	coins -= COMPOST_PRICE
	compost += COMPOST_PACK
	return "%d scoops of my best. Work it in with the hoe." % COMPOST_PACK


func _buy_upgrade(id: String, wanted_level: int) -> String:
	var upgrade := Upgrade.find(id)
	var level := level_of(id)
	if upgrade == null or wanted_level != level + 1 or level >= upgrade.steps.size() or coins < upgrade.steps[level]["cost"]:
		return ""
	coins -= int(upgrade.steps[level]["cost"])
	levels[id] = level + 1
	return "One %s. Everyone in your garden can use it." % upgrade.steps[level]["name"]


func _buy_garden(place_id: String) -> String:
	var place := Place.find(place_id)
	if place == null or gardens.has(place_id) or coins < place.cost:
		return ""
	coins -= place.cost
	gardens[place_id] = true
	return "The way to %s is open, and a first bed is waiting there. Days last a little longer now, so there is time for every garden." % place.title


func _give(neighbor_id: String) -> String:
	if not requests.has(neighbor_id):
		return ""
	var request := requests[neighbor_id]
	if count_of(request["species"]) < request["count"]:
		return ""
	_take_from_basket(request["species"], request["count"])
	_earn(request["coins"])
	var before := friendship(neighbor_id)
	favors[neighbor_id] = favors.get(neighbor_id, 0) + 1
	requests.erase(neighbor_id)
	var words := Neighbor.find(neighbor_id).pick_thanks(favors[neighbor_id] - 1)
	if before < Neighbor.FRIEND_AFTER:
		var lesson := lesson_from(neighbor_id)
		if lesson != "":
			words += "\n\n" + lesson
	if request["gift"] != "":
		var gift := Species.find(request["gift"])
		seeds[gift.id] = seeds.get(gift.id, 0) + gift.packet_seeds
		words += " And here, %s for you." % gift.starts_text(gift.packet_seeds)
	return words


## How much you and a neighbor have done together. Each favor, each project finished with them and
## their keepsake brought back counts once.
func friendship(neighbor_id: String) -> int:
	var shared: int = project.memories(neighbor_id).size() if project else 0
	return favors.get(neighbor_id, 0) + shared + int(stories.get(neighbor_id, STORIES.INTRO) == STORIES.RESTORED) + int(neighbor_id == "wren" and folk.first_flag != "") + folk.tales.get(neighbor_id, 0)


func is_friend(neighbor_id: String) -> bool:
	return friendship(neighbor_id) >= Neighbor.FRIEND_AFTER


## What a neighbor says when you have just become old friends, or "" before that.
func lesson_from(neighbor_id: String) -> String:
	var lessons := PackedStringArray()
	for kind in PieceKind.all():
		if kind.teacher == neighbor_id:
			lessons.append(kind.with_article())
	if lessons.is_empty() or not is_friend(neighbor_id):
		return ""
	return "Let me show you how I make %s! Look under Inventory, on the Craft page." % " and ".join(lessons)


## The showpieces have to be learned from a neighbor, who shows them to friends. What belongs to a
## companion takes friendship with that one.
func knows(kind: PieceKind) -> bool:
	if kind.friend != "":
		return bond(kind.friend) >= kind.friend_step
	return kind.teacher == "" or is_friend(kind.teacher)


## Recipes with something from another garden or a hive turn up with the first of it, and those for
## a companion once you have met.
func is_discovered(kind: PieceKind) -> bool:
	if kind.friend != "":
		return bond(kind.friend) > 0
	var special := kind.craft.keys().filter(func(id: String) -> bool: return RawMaterial.find(id) and RawMaterial.find(id).is_special())
	return special.is_empty() or special.any(func(id: String) -> bool: return materials.has(id))


## The recipes that the first of this material has just brought.
func recipes_brought_by(material_id: String) -> Array[String]:
	var before := Market.new()
	before.materials = materials.duplicate()
	before.materials.erase(material_id)
	before.bonds = bonds
	before.clover_days = clover_days
	var brought: Array[String] = []
	for kind in PieceKind.all():
		if kind.craft.has(material_id) and is_discovered(kind) and not before.is_discovered(kind):
			brought.append(kind.id)
	return brought


## Whether it is known how to make this decoration, and the materials for one more are there.
func can_craft(kind: PieceKind) -> bool:
	return not kind.craft.is_empty() and knows(kind) and not kind.id in paints and kind.craft.keys().all(
		func(material_id: String) -> bool: return count_to_craft(material_id) >= kind.craft[material_id])


## How much there is of a material, or of a crop in the basket.
func count_to_craft(ingredient: String) -> int:
	return materials.get(ingredient, 0) if RawMaterial.find(ingredient) else count_of(ingredient)


func make(kind: PieceKind) -> bool:
	if not can_craft(kind):
		return false
	for material_id in kind.craft:
		if RawMaterial.find(material_id):
			materials[material_id] -= kind.craft[material_id]
		else:
			_take_from_basket(material_id, kind.craft[material_id])
	if kind.is_paint():
		paints.append(kind.id)
	else:
		store(kind.id, 1)
	return true


## Puts crafted decorations away, or takes them out for a number below nothing.
func store(kind_id: String, count: int) -> void:
	crafted[kind_id] = crafted.get(kind_id, 0) + count
	if crafted[kind_id] <= 0:
		crafted.erase(kind_id)


## The paint on the next one of these to be taken out, or "".
func packed_paint(kind_id: String) -> String:
	return packed[kind_id][-1].get("paint", "") if crafted.has(kind_id) and packed.has(kind_id) and not packed[kind_id].is_empty() else ""


func has_companion(id: String) -> bool:
	return clover_days > 0 if id == "clover" else bonds.has(id)


func companion_mode(id: String) -> String:
	return companions[id].mode if companions.has(id) else "follow"


func companion_here(id: String) -> bool:
	return not companions.has(id) or companions[id].get("place", "") == Place.here.id


func stay_spot(id: String) -> Vector3:
	return companions[id].spot if companion_mode(id) == "stay" else Vector3.INF


func restore_companions(raw: Variant) -> void:
	companions.clear()
	if not raw is Dictionary:
		return
	for id: String in COMPANIONS:
		if not has_companion(id) or not raw.get(id) is Dictionary:
			continue
		var order: Dictionary = raw[id]
		if is_same(order.get("mode"), "away"):
			companions[id] = {"mode": "away"}
		elif is_same(order.get("mode"), "stay") and order.get("place") is String and Place.find(order.place):
			var spot: Variant = order.get("spot")
			if spot is Vector3 and spot.is_finite() and spot.length() <= MapData.USUAL_SIZE:
				companions[id] = {"mode": "stay", "place": order.place, "spot": spot}


## How far a friendship has come, from 0 before the first meeting to BEST.
func bond(id := "clover") -> int:
	if id == "clover":
		return mini(clover_days, BEST)
	return clampi(bonds[id], 1, BEST) if bonds.has(id) else 0


## One day with a companion, or the first meeting. Returns what is new about it.
func befriend(id: String) -> String:
	if greeted.has(id) or not NEW_STEPS.has(id):
		return ""
	var before := bond(id)
	greeted[id] = true
	bonds[id] = mini(bonds.get(id, 0) + 1, BEST)
	return NEW_STEPS[id].get(bond(id), "") if bond(id) > before else ""


## Counts plants picked in Prairie Rise until Pebble comes out. Returns what there is to notice.
func pick_near_pebble(place_id: String, count: int) -> String:
	if place_id != PEBBLE_PLACE or has_companion("pebble") or prairie_picks >= PEBBLE_PICKS:
		return ""
	prairie_picks += count
	return "A big oak leaf just outside the garden gate moved. Is somebody under it?" if prairie_picks >= PEBBLE_PICKS else ""


## Counts the days with pinecones until Hazel shows herself.
func note_pinecones() -> void:
	if has_companion("hazel") or cone_days >= HAZEL_DAYS or cone_night == nights:
		return
	cone_night = nights
	cone_days += 1
	if cone_days >= HAZEL_DAYS:
		unheard = "Somebody small and red has been counting your pinecones. She might like a few on the old stump by the gate of Mossy Wood."


## Whether the old stump waits for a few pinecones.
func is_stump_bare() -> bool:
	return cone_days >= HAZEL_DAYS and not cones_left and not has_companion("hazel")


func leave_cones() -> bool:
	if not is_stump_bare() or materials.get("pinecone", 0) < HAZEL_CONES:
		return false
	materials["pinecone"] -= HAZEL_CONES
	cones_left = true
	return true


## What Puddle has found in this garden today, or "".
func fish_shown(place: String, day: int) -> String:
	var found: Dictionary = fish_found.get(place, {})
	return found.kind if found.get("day") == day else ""


## Whether she has already livened up a quiet pond today. Once a day is all she can do.
func has_stirred_pond(day: int) -> bool:
	return fish_found.values().any(func(found: Dictionary) -> bool: return found.quiet and found.day == day)


## Whether Puddle has settled on her pond and nobody has said hello yet.
func is_duck_waiting() -> bool:
	return fish_records.size() >= PUDDLE_KINDS and not has_companion("puddle")


func where_the_duck_is() -> String:
	return "A brown duck has settled on the pond in Seaside Terrace. " + ("Wade in beside her to say hello." if gardens.has(PUDDLE_PLACE) else "Open that garden in Places to meet her.")


## Whoever's talent counts today, or "". Clover always finds her seeds.
func helper() -> String:
	if helped != "":
		return helped
	var ready: Array[String] = []
	for id in bonds:
		if bond(id) >= HELPS and companion_mode(id) == "follow":
			ready.append(id)
	for id: String in [chosen_helper, last_petted]:
		if id in ready:
			return id
	return "" if ready.is_empty() else ready[0]


## Once somebody has helped, a choice counts from tomorrow.
func choose_helper(id: String) -> bool:
	if not bonds.has(id) or bond(id) < HELPS or companion_mode(id) != "follow" or chosen_helper == id:
		return false
	chosen_helper = id
	return true


## A gift from Junior: a little of what lies around this garden.
func bring_material(place_id: String) -> Dictionary:
	var pool := RawMaterial.found_in(place_id)
	var kind: RawMaterial = pool[hash([place_id, nights, "junior"]) % pool.size()]
	materials[kind.id] = materials.get(kind.id, 0) + 2
	gift_night = nights
	return {"kind": kind.id, "count": 2}


func new_day_with_friends() -> void:
	todays_notes.clear()
	greeted.clear()
	helped = ""


func restore_friends(raw: Variant) -> void:
	greeted.clear()
	if not raw is Dictionary:
		# In older gardens both of them were there from the start.
		bonds = {"zen": 1, "junior": 1}
		return
	bonds = {}
	for id: String in NEW_STEPS:
		if raw.get("bonds") is Dictionary and raw.bonds.get(id) is int:
			bonds[id] = clampi(raw.bonds[id], 0, BEST)
		if raw.get("greeted") is Dictionary and raw.greeted.has(id):
			greeted[id] = true
	chosen_helper = raw.chosen if raw.get("chosen") in NEW_STEPS else ""
	last_petted = raw.petted if raw.get("petted") in NEW_STEPS else ""
	gift_night = raw.gift_night if raw.get("gift_night") is int else -1
	prairie_picks = maxi(raw.prairie_picks, 0) if raw.get("prairie_picks") is int else 0
	helped = raw.helped if raw.get("helped") in NEW_STEPS else ""
	cone_days = clampi(raw.cone_days, 0, HAZEL_DAYS) if raw.get("cone_days") is int else 0
	cone_night = raw.cone_night if raw.get("cone_night") is int else -1
	cones_left = is_same(raw.get("cones_left"), true)
	stash_night = raw.stash_night if raw.get("stash_night") is int else -99
	fish_found.clear()
	if raw.get("fish_found") is Dictionary:
		for place_id: Variant in raw.fish_found:
			var found: Variant = raw.fish_found[place_id]
			if place_id is String and found is Dictionary and found.get("day") is int and found.get("kind") in ["new", "bigger"] and found.get("quiet") is bool:
				fish_found[place_id] = {"day": found.day, "kind": found.kind, "quiet": found.quiet}
	stashes.clear()
	if raw.get("stashes") is Dictionary:
		for place_id: Variant in raw.stashes:
			var stash: Variant = raw.stashes[place_id]
			if place_id is String and Place.find(place_id) and stash is Dictionary and stash.get("species") is String and Species.find(stash.species) \
					and stash.get("spot") is Vector2 and stash.spot.is_finite() and stash.get("night") is int:
				stashes[place_id] = {"species": stash.species, "spot": stash.spot, "night": stash.night}


func tend_with_clover() -> String:
	if tended_today:
		return ""
	tended_today = true
	clover_days += 1
	if clover_days % 3 == 0:
		var id: String = CLOVER_FINDS[(floori(clover_days / 3.0) - 1) % CLOVER_FINDS.size()]
		var count := 3 if bond() == BOND_NAMES.size() - 1 else 2
		seeds[id] = seeds.get(id, 0) + count
		return "Clover found %s for your seed box!" % Species.find(id).starts_text(count)
	if clover_days == 1:
		return "A bluebird has joined you! Meet Clover in Journal → Companions."
	if clover_days == BOND_NAMES.size() - 1:
		return "Clover is your best friend! She finds an extra seed, and her portrait is new in Craft."
	if clover_days == BOND_NAMES.size() - 2:
		return "Clover is devoted to you! A bird landing rail is new in Craft."
	return "Clover settles a little closer." if clover_days < BOND_NAMES.size() and companion_mode("clover") == "follow" else ""


func missing_lights() -> PackedStringArray:
	var paths := PackedStringArray()
	for i in TRAILS.size():
		if not (fireflies & (1 << i)):
			paths.append(TRAILS[i])
	return paths


func has_plan(id: String) -> bool:
	if id == "sanctuary":
		return butterflies != 0
	if id == "moon_lamp":
		return fireflies == ALL_LIGHTS
	var season := GardenCalendar.PRIZES.find(id)
	return season < 0 or (prizes & (1 << season)) != 0


func collect_mail(expected_night: int) -> bool:
	if expected_night != nights or post.pending.is_empty():
		return false
	for gift in post.pending:
		var count := post.pending[gift]
		match gift:
			"coins": coins += count
			"compost": compost += count
			_: seeds[gift] = seeds.get(gift, 0) + count
	post.pending.clear()
	return true


func _earn(amount: int) -> void:
	coins += amount
	earned += amount


func share_spare(id: String) -> bool:
	if not stores.has(id) or spare(id) < 1:
		return false
	_take_from_basket(id, 1)
	return true


func _take_from_basket(species_id: String, count: int) -> void:
	var quality := quality_of(species_id)
	var left := count_of(species_id) - count
	if left:
		stores[species_id] = [left, quality * left]
	else:
		stores.erase(species_id)


func add_produce(id: String, count: int, quality: float) -> void:
	var tally: Array = stores.get(id, [0, 0.0])
	stores[id] = [tally[0] + count, tally[1] + quality * count]


func put_in_basket(species: Species, count: int, quality: float) -> void:
	add_produce(species.id, count, quality)
	harvested[species.id] = harvested.get(species.id, 0) + count
	pickings += 1
	folk.picked = species.id
	folk.picked_on = nights
	best[species.id] = maxf(best.get(species.id, 0.0), quality)


## Compares a fruit or vegetable with the biggest so far and keeps the bigger one. "is_new_tier"
## means that it earned a medal the garden did not have yet.
func measure(species: Species, size: float) -> Dictionary:
	var before: float = sizes.get(species.id, 0.0)
	var tier := CropSize.tier_of(species, size)
	var is_record := size > before
	if is_record:
		sizes[species.id] = size
	if is_record and tier > CropSize.tier_of(species, before):
		folk.medal = species.id
		folk.medal_on = nights
	return {"species": species.id, "size": size, "tier": tier, "is_record": is_record, "before": before,
		"is_new_tier": is_record and tier > CropSize.tier_of(species, before)}


## The medal a crop has earned so far.
func size_tier(species: Species) -> CropSize.Tier:
	return CropSize.tier_of(species, sizes.get(species.id, 0.0))


# --- Overnight -------------------------------------------------------------------------

## Prices recover, and neighbors who are not waiting for anything think of something. The
## ids of plants that could be had soon come from the garden,
## with those in other gardens, which are only waited for. Returns the neighbors who ask.
func pass_night(day: int, in_reach: Array[String], elsewhere: Array[String] = []) -> Array[String]:
	for species_id: String in glut.keys():
		glut[species_id] -= GLUT_RECOVERY
		if glut[species_id] <= 0.0:
			glut.erase(species_id)
	for neighbor_id: String in requests.keys():
		var request := requests[neighbor_id]
		if day - request["day"] >= PATIENCE and not request["species"] in in_reach and not request["species"] in elsewhere:
			requests.erase(neighbor_id)
	var asking: Array[String] = []
	# They wait until the first harvest, and then ask one at a time.
	if day % DAYS_BETWEEN_REQUESTS or harvested.is_empty() or in_reach.is_empty():
		return asking
	for neighbor in Neighbor.all():
		if not requests.has(neighbor.id) and favors.get(neighbor.id, 0) <= _fewest_favors():
			requests[neighbor.id] = _think_of_something(neighbor, day, in_reach)
			asking.append(neighbor.id)
			break
	return asking


## Neighbors take turns, so nobody is forgotten.
func _fewest_favors() -> int:
	var fewest := 1 << 30
	for neighbor in Neighbor.all():
		if not requests.has(neighbor.id):
			fewest = mini(fewest, favors.get(neighbor.id, 0))
	return fewest


func _think_of_something(neighbor: Neighbor, day: int, in_reach: Array[String]) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%s %d %d" % [neighbor.id, day, earned])
	var species := Species.find(in_reach[rng.randi() % in_reach.size()])
	var count := rng.randi_range(3, 6) if species.amount == 1 else species.amount * rng.randi_range(1, 3)
	while count > species.amount and count * species.price > REQUEST_WORTH:
		count -= 1 if species.amount == 1 else species.amount
	var gift := ""
	if (favors.get(neighbor.id, 0) + 1) % GIFT_EVERY == 0:
		var gifts := in_reach.filter(func(id: String) -> bool: return Species.find(id).packet_price <= REQUEST_WORTH)
		gift = gifts[rng.randi() % gifts.size()] if not gifts.is_empty() else ""
	return {
		"species": species.id, "count": count, "gift": gift, "day": day,
		"coins": roundi(count * species.price * REQUEST_BONUS) + REQUEST_THANKS,
	}


## The seeds that have come into stock since this was last asked.
func new_on_the_shelf() -> Array[String]:
	var found: Array[String] = []
	for species in Species.all():
		if not stocked.has(species.id) and is_unlocked(species):
			stocked[species.id] = true
			found.append(species.id)
	return found


func has_seeds(except_packet := "") -> bool:
	for packet in seeds:
		if packet != except_packet and seeds[packet] > 0:
			return true
	return false


## Leaves a packet for someone with nothing left to grow, sell or spend.
func rescue(has_plants: bool) -> bool:
	var cheapest := 1 << 30
	for species in Species.all():
		if is_unlocked(species):
			cheapest = mini(cheapest, species.packet_price)
	if has_plants or coins >= cheapest or not stores.is_empty() or has_seeds():
		return false
	seeds[RESCUE_SEED] = Species.find(RESCUE_SEED).packet_seeds
	return true


# --- Flowers of our own ----------------------------------------------------------------

## Why a flower cannot have this name, or "" if it can.
func name_problem(id: String, text: String) -> String:
	var title := OwnBloom.tidy(text)
	if title == "":
		return "It needs a name first."
	if not names.has(id) and names.size() >= OwnBloom.MOST_NAMES:
		return "The journal has no room for more names."
	for other in names:
		if other != id and names[other].nocasecmp_to(title) == 0:
			return "Another flower has that name."
	for variety in Variety.all():
		if variety.title.nocasecmp_to(title) == 0:
			return "Another variety has that name."
	for species in Species.all():
		if title.to_lower() in [species.title.to_lower(), species.plural.to_lower()]:
			return "That would be easy to mix up with the ordinary kind."
	return ""


## Names a flower, or changes its name. The first name comes with something to grow it from.
func give_name(id: String, text: String) -> String:
	var variety := Variety.find(id)
	var is_first := not names.has(id)
	names[id] = OwnBloom.tidy(text)
	if not is_first:
		return "It is called %s now." % names[id]
	seeds[variety.packet] = seeds.get(variety.packet, 0) + OwnBloom.STARTS
	return "%s is in the journal!\nYou took %d %s to grow more." % [names[id], OwnBloom.STARTS, variety.starts_noun(OwnBloom.STARTS)]


## Mystery seeds of two flowers, and flowers without a name, leave no empty packets behind.
func drop_empty() -> void:
	for id: String in seeds.keys():
		if seeds[id] > 0:
			continue
		var variety := Variety.in_packet(id)
		var cross := Cross.in_packet(id)
		if (cross and cross.is_own) or (variety and variety.is_own and not variety.is_known(self)):
			seeds.erase(id)


# --- Sharing and saving ----------------------------------------------------------------

## Roll once when a seedling is too old to dig back up for a refund. Returns the id of the
## variety it turns out to be, or "" for an ordinary plant. Those not known yet
## and not among the ones "growing" now come first.
func try_variety(id: String, plant_id: int, slot: Vector2i, growing: Array[String] = []) -> String:
	var choices := Variety.of(Species.find(id)).filter(func(variety: Variety) -> bool: return not variety.is_cross)
	if choices.is_empty():
		return ""
	var new_ones := choices.filter(func(variety: Variety) -> bool: return not variety.is_known(self) and not variety.id in growing)
	if not new_ones.is_empty():
		choices = new_ones
	var count: int = variety_wait.get(id, 0) + 1
	var limit: int = Variety.LUCK if new_ones.is_empty() else choices[0].sure_by
	var chance := hash([id, plant_id, slot, nights])
	if count < limit and chance % Variety.LUCK != 0:
		variety_wait[id] = count
		return ""
	variety_wait[id] = 0
	return choices[(chance / Variety.LUCK) % choices.size()].id


func to_dictionary() -> Dictionary:
	return {
		"coins": coins, "earned": earned, "seeds": seeds.duplicate(), "stores": stores.duplicate(true),
		"harvested": harvested.duplicate(), "glut": glut.duplicate(), "levels": levels.duplicate(),
		"requests": requests.duplicate(true), "favors": favors.duplicate(),
		"stocked": stocked.duplicate(), "best": best.duplicate(), "sizes": sizes.duplicate(), "compost": compost, "pickings": pickings,
		"names": names.duplicate(), "variety_wait": variety_wait.duplicate(), "visits": visits.duplicate(), "portraits": portraits.duplicate(), "gardens": gardens.duplicate(), "nights": nights, "post": post.to_dictionary(), "prizes": prizes, "fireflies": fireflies,
		"folk": folk.to_dictionary(), "stories": stories.duplicate(), "duet_night": duet_night,
		"materials": materials.duplicate(), "crafted": crafted.duplicate(), "paints": paints.duplicate(), "packed": packed.duplicate(true),
		"jars": jars.duplicate(), "butterflies": butterflies, "birds": birds, "fish_records": fish_records.duplicate(), "finds": finds.duplicate(), "finds_seen": finds_seen.duplicate(), "met_on": met_on.duplicate(), "grounds": grounds.duplicate(), "jobs": jobs.duplicate(), "left_on": left_on.duplicate(), "picnic": picnic.duplicate(),
		"todays_notes": todays_notes.duplicate(),
		"clover_days": clover_days, "tended_today": tended_today, "companions": companions.duplicate(true),
		"friends": {"bonds": bonds.duplicate(), "greeted": greeted.duplicate(), "chosen": chosen_helper, "petted": last_petted, "helped": helped, "gift_night": gift_night, "prairie_picks": prairie_picks,
			"cone_days": cone_days, "cone_night": cone_night, "cones_left": cones_left, "stashes": stashes.duplicate(true), "stash_night": stash_night, "fish_found": fish_found.duplicate(true)},
	}


## Returns null if the data does not add up. Plants and neighbors this version does not know
## are left out.
static func from_dictionary(raw: Dictionary) -> Market:
	for key: String in ["coins", "earned"]:
		if not raw.get(key) is int or raw[key] < 0:
			return null
	for key: String in ["seeds", "stores", "harvested", "glut", "levels", "requests", "favors"]:
		if not raw.get(key) is Dictionary:
			return null
	var market := Market.new()
	if raw.get("todays_notes") is Array:
		for line: Variant in raw.todays_notes:
			if line is String and line != "":
				market.todays_notes.append(line)
	if raw.get("visits") is Dictionary:
		for habitat: String in VISITOR_GIFTS:
			if is_same(raw["visits"].get(habitat), true):
				market.visits[habitat] = true
	# First visits were journal entries before the camera was introduced.
	var portraits: Variant = raw.get("portraits", market.visits)
	if portraits is Dictionary:
		for habitat: String in VISITOR_NAMES:
			if is_same(portraits.get(habitat), true):
				market.portraits[habitat] = true
	market.coins = raw["coins"]
	market.earned = raw["earned"]
	market.seeds.assign(_known(raw["seeds"], TYPE_INT, func(id: String) -> bool: return Species.packet(id) != null))
	if raw.get("names") is Dictionary:
		for id: String in _known(raw["names"], TYPE_STRING, func(id: String) -> bool: return not OwnBloom.read(id).is_empty()):
			if market.names.size() < OwnBloom.MOST_NAMES and OwnBloom.tidy(raw["names"][id]) != "":
				market.names[id] = OwnBloom.tidy(raw["names"][id])
	market.drop_empty()
	if raw.get("variety_wait") is Dictionary:
		for id: String in Variety.all().map(func(variety: Variety) -> String: return variety.species.id):
			var wait: Variant = raw["variety_wait"].get(id)
			if wait is int:
				market.variety_wait[id] = clampi(wait, 0, Variety.LUCK - 1)
	market.harvested.assign(_known(raw["harvested"], TYPE_INT, _is_species))
	market.glut.assign(_known(raw["glut"], TYPE_FLOAT, _is_species))
	market.levels.assign(_known(raw["levels"], TYPE_INT, func(id: String) -> bool: return Upgrade.find(id) != null))
	for id in market.seeds:
		market.seeds[id] = maxi(market.seeds[id], 0)
	for id in market.levels:
		market.levels[id] = clampi(market.levels[id], 0, Upgrade.find(id).steps.size())
	for id in market.glut:
		market.glut[id] = clampf(market.glut[id], 0.0, 1.0) if is_finite(market.glut[id]) else 0.0
	market.pickings = maxi(raw["pickings"], 0) if raw.get("pickings") is int else market.total_harvest()
	market.new_on_the_shelf()
	# A plant that comes into stock overnight is still news in the morning.
	if raw.get("stocked") is Dictionary:
		market.stocked.assign(_known(raw["stocked"], TYPE_BOOL, _is_species))
	if raw.get("best") is Dictionary:
		market.best.assign(_known(raw["best"], TYPE_FLOAT, _is_species))
	if raw.get("sizes") is Dictionary:
		var sizes_known := _known(raw["sizes"], TYPE_FLOAT, func(id: String) -> bool: return _is_species(id) and Species.find(id).has_size())
		for id: String in sizes_known:
			var species := Species.find(id)
			if sizes_known[id] >= species.smallest - 0.05 and sizes_known[id] <= species.biggest + 0.05:
				market.sizes[id] = sizes_known[id]
	market.folk.restore(raw.get("folk"))
	if not raw.has("folk") and market.earned > 0:
		# A garden from before anybody kept count has met them all.
		for neighbor in Neighbor.all():
			market.folk.met[neighbor.id] = true
	market.compost = maxi(raw["compost"], 0) if raw.get("compost") is int else START_COMPOST
	market.favors.assign(_known(raw["favors"], TYPE_INT, func(id: String) -> bool: return Neighbor.find(id) != null))
	var tallies := _known(raw["stores"], TYPE_ARRAY, _is_species)
	for id: String in tallies:
		var tally: Array = tallies[id]
		if tally.size() != 2 or not tally[0] is int or tally[0] < 1 or not tally[1] is float or not is_finite(tally[1]):
			return null
		market.stores[id] = [tally[0], clampf(tally[1], 0.0, tally[0])]
	var asked := _known(raw["requests"], TYPE_DICTIONARY, func(id: String) -> bool: return Neighbor.find(id) != null)
	for id: String in asked:
		var request: Dictionary = asked[id]
		if (request.get("species") is String and _is_species(request["species"]) and request.get("count") is int and request["count"] > 0
				and request.get("coins") is int and request["coins"] >= 0 and request.get("gift") is String
				and (request["gift"] == "" or _is_species(request["gift"]))):
			market.requests[id] = request.duplicate()
			if not request.get("day") is int:
				market.requests[id]["day"] = 0
	if raw.get("gardens") is Dictionary:
		market.gardens.assign(_known(raw["gardens"], TYPE_BOOL, func(id: String) -> bool: return Place.find(id) != null))
	market.gardens[Place.HOME] = true
	if raw.get("finds") is Dictionary:
		market.finds.assign(_known(raw["finds"], TYPE_INT, func(id: String) -> bool: return (LOCAL.FINDS.has(id) or Fauna.KINDS.has(id)) and raw["finds"][id] is int and raw["finds"][id] > 0))
	if raw.get("finds_seen") is Dictionary:
		market.finds_seen.assign(_known(raw["finds_seen"], TYPE_INT, func(id: String) -> bool: return Place.find(id) != null))
	if raw.get("met_on") is Dictionary:
		market.met_on.assign(_known(raw["met_on"], TYPE_INT, func(id: String) -> bool: return Fauna.KINDS.has(id)))
	if raw.get("grounds") is Dictionary:
		market.grounds.assign(GROUNDS.known_grounds(raw["grounds"]))
	if raw.get("jobs") is Dictionary:
		market.jobs.assign(GROUNDS.known_jobs(raw["jobs"]))
	if raw.get("left_on") is Dictionary:
		market.left_on.assign(_known(raw["left_on"], TYPE_INT, func(id: String) -> bool: return Place.find(id) != null))
	if raw.get("stories") is Dictionary:
		for neighbor in Neighbor.all():
			var stage: Variant = raw.stories.get(neighbor.id)
			if stage is int and stage >= 1 and stage <= 3:
				market.stories[neighbor.id] = stage
	if raw.get("jars") is Dictionary:
		for flavor: String in HONEY:
			var amount: Variant = raw.jars.get(flavor)
			if amount is int and amount >= 0 and amount <= 100000000:
				market.jars[flavor] = amount
	if raw.get("materials") is Dictionary:
		for kind in RawMaterial.all():
			var amount: Variant = raw["materials"].get(kind.id)
			# None left still means that it has been found before.
			if amount is int and amount >= 0:
				market.materials[kind.id] = amount
	if raw.get("crafted") is Dictionary:
		for kind_id: Variant in raw["crafted"]:
			var kind: PieceKind = PieceKind.find(kind_id) if kind_id is String else null
			var amount: Variant = raw["crafted"][kind_id]
			if amount is int and amount > 0 and kind and not kind.craft.is_empty() and not kind.has_choice() and not kind.is_paint():
				market.crafted[kind.id] = amount
	if raw.get("paints") is Array:
		for paint in PieceKind.paints():
			if paint.id in raw["paints"]:
				market.paints.append(paint.id)
	if raw.get("packed") is Dictionary:
		for kind_id: Variant in raw["packed"]:
			if kind_id is String and market.crafted.has(kind_id) and raw["packed"][kind_id] is Array:
				var kept: Array = raw["packed"][kind_id].filter(func(one: Variant) -> bool: return one is Dictionary and one.get("age") is int and one.get("step") is int)
				for one: Dictionary in kept:
					if one.has("paint") and not (one["paint"] is String and PieceKind.coat_of(one["paint"]).a > 0.0 and PieceKind.find(kind_id).takes_paint):
						one.erase("paint")
					if one.has("shows") and not (one["shows"] is String and Species.find(one["shows"])):
						one.erase("shows")
				market.packed[kind_id] = kept.slice(-market.crafted[kind_id])
	if raw.get("butterflies") is int and raw.butterflies >= 0 and raw.butterflies < (1 << WINGS.IDS.size()):
		market.butterflies = raw.butterflies
	if raw.get("birds") is int and raw.birds >= 0 and raw.birds < (1 << WINGS.GUIDE.BIRD_NAMES.size()):
		market.birds = raw.birds
	if raw.get("fish_records") is Dictionary:
		for i in FISH.IDS.size():
			var cm: Variant = raw.fish_records.get(FISH.IDS[i])
			if cm is int and cm >= FISH.MIN_CM[i] and cm <= FISH.MAX_CM[i]:
				market.fish_records[FISH.IDS[i]] = cm
	if raw.get("fireflies") is int and raw.fireflies >= 0 and raw.fireflies <= ALL_LIGHTS:
		market.fireflies = raw.fireflies
	if raw.get("prizes") is int:
		market.prizes = clampi(raw.prizes, 0, (1 << GardenCalendar.SEASONS_PER_YEAR) - 1)
	if raw.get("clover_days") is int:
		market.clover_days = maxi(0, raw.clover_days)
		market.tended_today = raw.get("tended_today") is bool and raw.tended_today
	market.restore_friends(raw.get("friends"))
	market.restore_companions(raw.get("companions"))
	if raw.get("picnic") is Dictionary:
		for id: String in RECIPES:
			if raw.picnic.get(id) is bool and raw.picnic[id]:
				market.picnic[id] = true
	market.post.restore(raw.get("post"))
	market.nights = maxi(raw["nights"], 0) if raw.get("nights") is int else 0
	if not raw.get("post") is Dictionary or not raw.post.has("sent"):
		market.post.catch_up(market)
	if raw.get("duet_night") is int and raw.duet_night == market.nights:
		market.duet_night = market.nights
	return market


## For a garden saved before there was a market. Nothing that could be grown is locked again.
static func for_older_garden(raw_stores: Dictionary) -> Market:
	var market := Market.new()
	market.coins = OLDER_COINS
	for species_id in OLDER_KINDS:
		market.seeds[species_id] = OLDER_SEEDS
	market.harvested[RESCUE_SEED] = OLDER_HARVEST
	market.pickings = OLDER_HARVEST
	market.new_on_the_shelf()
	for id: Variant in raw_stores:
		var tally: Variant = raw_stores[id]
		if _is_species(str(id)) and tally is Array and tally.size() == 2 and int(tally[0]) > 0:
			market.stores[str(id)] = [int(tally[0]), float(tally[1])]
	return market


static func _is_species(id: String) -> bool:
	return Species.find(id) != null


static func _known(raw: Dictionary, type: Variant.Type, is_known: Callable) -> Dictionary:
	var found := {}
	for id: Variant in raw:
		if id is String and typeof(raw[id]) == type and is_known.call(id):
			found[id] = raw[id]
	return found
