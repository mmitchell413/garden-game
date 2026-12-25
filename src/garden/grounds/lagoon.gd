extends "res://src/garden/grounds/ground_work.gd"
## The reef shallows, the mangrove boardwalk and the vanilla grove of Lagoon Isle. Broken pieces
## of coral grow on a frame until they can be set out on bare patches, and each grown coral brings
## more life to the reef. Vanilla flowers in spring, one morning each, and its pods take until
## winter to ripen.

const GARDEN := "lagoon"
const REACH := 2.8
const SPOTS := {
	"frame": ["reef", Vector2(48.6, -1.6), REACH], "drift": ["reef", Vector2(59.0, 20.6), REACH],
	"bed/0": ["reef", Vector2(50.6, -5.0), 2.2], "bed/1": ["reef", Vector2(55.2, -5.4), 2.2],
	"bed/2": ["reef", Vector2(51.2, -10.0), 2.2], "bed/3": ["reef", Vector2(56.0, -10.4), 2.2],
	"bed/4": ["reef", Vector2(51.8, -15.2), 2.2], "bed/5": ["reef", Vector2(56.6, -15.0), 2.2],
	"reef/0": ["reef", Vector2(60.0, 9.6), REACH], "reef/1": ["reef", Vector2(53.2, 13.8), REACH],
	"reef/2": ["reef", Vector2(50.6, 26.6), REACH], "reef/3": ["reef", Vector2(47.4, 17.8), REACH],
	"roots/0": ["mangroves", Vector2(-1.9, -57.6), 3.4], "roots/1": ["mangroves", Vector2(5.6, -57.8), 3.4],
	"roots/2": ["mangroves", Vector2(13.0, -57.6), 3.4], "deep": ["mangroves", Vector2(7.6, -69.4), 5.0],
	"bank": ["mangroves", Vector2(1.0, -49.8), 4.2], "glow": ["mangroves", Vector2(13.6, -66.0), REACH],
	"vine/0": ["vanilla", Vector2(-49.6, 25.8), 2.4], "vine/1": ["vanilla", Vector2(-54.0, 26.8), 2.4],
	"vine/2": ["vanilla", Vector2(-55.2, 31.0), 2.4], "vine/3": ["vanilla", Vector2(-51.8, 33.0), 2.4],
	"vine/4": ["vanilla", Vector2(-48.4, 30.8), 2.4], "vine/5": ["vanilla", Vector2(-51.0, 20.4), 2.4],
	"grove/0": ["vanilla", Vector2(-42.6, 30.6), REACH], "grove/1": ["vanilla", Vector2(-50.2, 38.2), REACH],
	"grove/2": ["vanilla", Vector2(-59.0, 25.8), REACH],
}
## "stirs" is how often somebody stirred the glowing water, "pieces" how many corals still hang on
## the frame, "pods/0" how many pods a vine carries, and "set/0" the night on which each mangrove
## seedling was set into the bank.
const RECORDS: Array[String] = ["stirs", "pieces", "pods/0", "pods/1", "pods/2", "pods/3", "pods/4", "pods/5",
	"set/0", "set/1", "set/2", "set/3", "set/4", "set/5", "set/6", "set/7", "set/8", "set/9"]
enum Coral { BARE, YOUNG, GROWN }
enum Vine { LEAVES, FLOWER, GREEN, RIPE }
const ON_REEF: Array[String] = ["queen_parrotfish", "queen_conch", "reef_squid", "christmas_tree_worm", "spiny_lobster", "diadema"]
const IN_ROOTS: Array[String] = ["mangrove_crab", "spoonbill", "brown_pelican", "lined_seahorse"]
const IN_GROVE: Array[String] = ["melipona", "sloth", "red_eyed_frog", "keel_toucan", "blue_morpho"]
const POOLS := {"reef": ON_REEF, "roots": IN_ROOTS, "grove": IN_GROVE}
const PLACES := {"reef": 4, "roots": 3, "grove": 3}
const BEDS := 6
## How many corals the frame holds, and how many nights they hang there.
const PIECES := 2
const HANGING := 12
## Nights until a coral that was set out is a home for others.
const SETTLING := 16
const REEF_THANKS := 90
const DRIFT_COINS := 18
const DRIFT_WOOD := 2
const SEEDLINGS := 10
const SAPLING := 12
const YOUNG_TREE := 36
const BANK_THANKS := 60
## The water glows once it is dark.
const DARK := 20.0
const VINES := 6
const FIRST_FLOWER := 8
const LAST_FLOWER := 44
const NOON := 12.0
const MOST_PODS := 5
## Vanilla needs eight or nine months on the vine, which is this many nights here.
const RIPENING := 64
const POD_PRICE := 24
## A vine that is already bearing when the gate opens has this many nights left.
const LEFT_OVER := 20
const MANATEE_DAYS := 3


static func prepare(ground: String, market: Market) -> void:
	if ground != "vanilla":
		return
	# Somebody tended a few of the vines before.
	for vine: int in [1, 3, 4]:
		put_mark(GARDEN, "vine/%d" % vine, market, market.nights - RIPENING + LEFT_OVER)
		put_mark(GARDEN, "pods/%d" % vine, market, 3)


static func opened(ground: String, _hour: float, _market: Market) -> String:
	if ground == "vanilla":
		return "Vines climb the posts in the shade. In spring they flower in the morning. Three of them carry pods already."
	return "The boards lead out over the mud between the roots. Come back after dark, and stir the water."


static func _number(what: String) -> int:
	return int(what.get_slice("/", 1))


static func today_of(day: int) -> int:
	return (day - 1) % (4 * GardenCalendar.DAYS_PER_SEASON) + 1


static func _age(what: String, market: Market) -> int:
	return market.nights - mark(GARDEN, what, market)


static func _has(what: String, market: Market) -> bool:
	return market.jobs.has("%s/%s" % [GARDEN, what])


static func _is_seen(what: String, market: Market) -> bool:
	return mark(GARDEN, what, market) == market.nights


# --- Coral ----------------------------------------------------------------------------------------

static func pieces(market: Market) -> int:
	return clampi(mark(GARDEN, "pieces", market), 0, PIECES)


static func is_hanging(market: Market) -> bool:
	return pieces(market) > 0


static func nights_to_hang(market: Market) -> int:
	return maxi(HANGING - _age("frame", market), 0) if is_hanging(market) else 0


static func coral(bed: int, market: Market) -> Coral:
	var what := "bed/%d" % bed
	if not _has(what, market):
		return Coral.BARE
	return Coral.GROWN if _age(what, market) >= SETTLING else Coral.YOUNG


static func _count(stage: Coral, market: Market) -> int:
	return range(BEDS).filter(func(bed: int) -> bool: return coral(bed, market) == stage).size()


# --- Mangroves ------------------------------------------------------------------------------------

static func seedlings(market: Market) -> int:
	return range(SEEDLINGS).filter(func(i: int) -> bool: return _has("set/%d" % i, market)).size()


## 0 for no plant, then a seedling, a sapling and a young tree.
static func mangrove(number: int, market: Market) -> int:
	var what := "set/%d" % number
	if not _has(what, market):
		return 0
	return 3 if _age(what, market) >= YOUNG_TREE else 2 if _age(what, market) >= SAPLING else 1


static func is_dark(hour: float) -> bool:
	return hour >= DARK


## A manatee comes by every few days.
static func is_manatee_day(market: Market) -> bool:
	return posmod(hash("manatee %d" % market.nights), MANATEE_DAYS) == 0


# --- Vanilla --------------------------------------------------------------------------------------

static func pods(vine: int, market: Market) -> int:
	return clampi(mark(GARDEN, "pods/%d" % vine, market), 0, MOST_PODS)


static func in_flower(day: int) -> bool:
	return today_of(day) >= FIRST_FLOWER and today_of(day) <= LAST_FLOWER


static func is_ripe(vine: int, market: Market) -> bool:
	return pods(vine, market) > 0 and _age("vine/%d" % vine, market) >= RIPENING


## Pods that already hung here before this spring keep a vine from flowering again.
static func _is_bearing(vine: int, day: int, market: Market) -> bool:
	return pods(vine, market) > 0 and _age("vine/%d" % vine, market) > today_of(day) - FIRST_FLOWER


## Whether a vine has a flower to pollinate on this morning. Not every vine has one each day.
static func has_flower(vine: int, day: int, hour: float, market: Market) -> bool:
	if not in_flower(day) or hour >= NOON or pods(vine, market) >= MOST_PODS or _is_bearing(vine, day, market):
		return false
	return posmod(hash("vanilla %d %d" % [vine, market.nights]), 5) < 3


static func vine(number: int, day: int, hour: float, market: Market) -> Vine:
	if is_ripe(number, market):
		return Vine.RIPE
	if has_flower(number, day, hour, market):
		return Vine.FLOWER
	return Vine.GREEN if pods(number, market) > 0 else Vine.LEAVES


# --- What is where --------------------------------------------------------------------------------

## Who is at a spot today, or "". A reef with more corals has more guests.
static func visitor(what: String, _day: int, market: Market) -> String:
	if what == "deep":
		return "manatee" if is_manatee_day(market) else ""
	var group := what.get_slice("/", 0)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%s %d" % [group, market.nights])
	var about := shuffled(POOLS[group], rng)
	var most := 2 if group != "reef" else mini(2 + _count(Coral.GROWN, market) / 2, PLACES["reef"])
	about.resize(rng.randi_range(most - 1, most))
	while about.size() < PLACES[group]:
		about.insert(rng.randi() % (about.size() + 1), "")
	return about[_number(what)]


static func _is_visit(what: String) -> bool:
	return what == "deep" or what.get_slice("/", 0) in POOLS


static func is_offered(what: String, day: int, hour: float, market: Market) -> bool:
	if _is_visit(what):
		return visitor(what, day, market) != ""
	match what.get_slice("/", 0):
		"frame":
			return not is_hanging(market) and _count(Coral.BARE, market) > 0
		"bed":
			return coral(_number(what), market) == Coral.BARE and is_hanging(market) and nights_to_hang(market) == 0
		"drift":
			return not _is_seen(what, market)
		"bank":
			return seedlings(market) < SEEDLINGS and not _is_seen(what, market)
		"glow":
			return is_dark(hour)
		"vine":
			return is_ripe(_number(what), market) or (has_flower(_number(what), day, hour, market) and not _is_seen(what, market))
	return false


static func is_done(what: String, _day: int, _hour: float, market: Market) -> bool:
	return (_is_visit(what) or what == "glow") and _is_seen(what, market)


static func prompt(what: String, _day: int, _hour: float, market: Market) -> String:
	if _is_visit(what):
		return "Look again" if _is_seen(what, market) else "Take a look"
	match what.get_slice("/", 0):
		"frame":
			return "Hang broken corals on the frame"
		"bed":
			return "Set a coral on the bare patch"
		"drift":
			return "Look through the drift line"
		"bank":
			return "Set a mangrove seedling in the mud"
		"glow":
			return "Stir the water"
		"vine":
			return "Pick the vanilla pods" if is_ripe(_number(what), market) else "Pollinate the flower"
	return ""


static func hint(what: String, day: int, hour: float, market: Market) -> String:
	match what.get_slice("/", 0):
		"frame":
			if not is_hanging(market):
				return "Every bare patch has its coral. The frame can rest."
			var left := nights_to_hang(market)
			return "The corals need %s more on the frame." % _nights(left) if left > 0 else "Ready to set out. Look for a bare patch on the reef."
		"bed":
			match coral(_number(what), market):
				Coral.BARE:
					return "A bare patch of reef. Corals from the frame could grow here."
				Coral.YOUNG:
					return "It is taking hold. %s until it is a home for others." % _nights(SETTLING - _age(what, market))
			return "Small fish slip between its arms as you come closer."
		"drift":
			return "Nothing more today. The next tide brings the next surprise."
		"bank":
			return "Ten young mangroves hold the bank now." if seedlings(market) >= SEEDLINGS else "One seedling a day. Tomorrow another will have floated in."
		"glow":
			return "Still, dark water. It keeps a secret for after %d PM." % int(DARK - 12.0)
		"deep":
			return "Only the sea grass moves down there today."
		"vine":
			return _about_vine(_number(what), day, hour, market)
		"reef":
			return "A puff of sand, and whoever it was is gone."
		"roots":
			return "Only roots, and bubbles in the mud."
	return "Leaves, and somebody's voice farther up."


static func _about_vine(number: int, day: int, hour: float, market: Market) -> String:
	var what := "vine/%d" % number
	var count := pods(number, market)
	var bearing := "%d green pod%s, ripe in %s." % [count, "" if count == 1 else "s", _nights(RIPENING - _age(what, market))] if count > 0 else ""
	if not in_flower(day) or _is_bearing(number, day, market):
		return bearing if count > 0 else "A vanilla vine. It flowers from the second week of spring until the middle of summer."
	var today := "Only buds this morning."
	if count >= MOST_PODS:
		today = "Five pods are plenty for one vine."
	elif _is_seen(what, market):
		today = "Done for today."
	elif hour >= NOON:
		today = "Its flowers open in the morning, and close by noon."
	return today + ("\n" + bearing if count > 0 else "")


static func _nights(count: int) -> String:
	return "%d night%s" % [count, "" if count == 1 else "s"]


static func act(what: String, day: int, hour: float, market: Market) -> Dictionary:
	if not is_offered(what, day, hour, market):
		return {}
	if _is_visit(what):
		var id := visitor(what, day, market)
		if _is_seen(what, market):
			return meet_again(id, market)
		put_mark(GARDEN, what, market, market.nights)
		return meet(id, market)
	if what == "glow":
		put_mark(GARDEN, "stirs", market, maxi(mark(GARDEN, "stirs", market), 0) + 1)
		if _is_seen(what, market):
			return {"market": market.to_dictionary(), "say": "Blue sparks run away from your hand, and fade."}
		put_mark(GARDEN, what, market, market.nights)
		return meet("sea_sparkle", market)
	if what.begins_with("vine/"):
		return _tend(_number(what), market)
	put_mark(GARDEN, what, market, market.nights)
	match what:
		"frame":
			put_mark(GARDEN, "pieces", market, PIECES)
			return worked(market, "Two pieces that the waves broke off now hang on the frame, clear of the sand.\nIn %s they can go out onto the reef." % _nights(HANGING))
		"drift":
			if posmod(market.nights, 2) == 0:
				market.coins += DRIFT_COINS
				return worked(market, "Sea glass, worth %d coins.\nThe waves need years to rub a broken bottle this smooth." % DRIFT_COINS)
			add_material(market, "wood", DRIFT_WOOD)
			return worked(market, "%d pieces of driftwood for crafting.\nIt came a long way. Some of it has been a home for worms with shells." % DRIFT_WOOD)
		"bank":
			return _set_seedling(market)
	return _set_coral(market)


static func _set_coral(market: Market) -> Dictionary:
	put_mark(GARDEN, "pieces", market, pieces(market) - 1)
	if _count(Coral.BARE, market) == 0:
		market.coins += REEF_THANKS
		return worked(market, "The last bare patch has its coral.\nThe fishers saw what you did here, and left %d coins." % REEF_THANKS)
	return worked(market, "The coral sits firmly on the rock, and will grow over the edge by itself.\nEvery second coral that grows up brings another guest to the reef.")


static func _set_seedling(market: Market) -> Dictionary:
	var number := seedlings(market)
	put_mark(GARDEN, "set/%d" % number, market, market.nights)
	if number + 1 == SEEDLINGS:
		market.coins += BANK_THANKS
		return worked(market, "Ten seedlings stand in the bank.\nOnce they are trees, storms will break on their roots. The fishers left %d coins." % BANK_THANKS)
	return worked(market, "Seedling %d of %d stands upright in the mud.\n%s" % [number + 1, SEEDLINGS,
		["It sprouted while it still hung on the tree.", "It can float in the sea for months before it takes root.", "Its first roots grow within days."][number % 3]])


static func _tend(number: int, market: Market) -> Dictionary:
	var what := "vine/%d" % number
	var count := pods(number, market)
	if is_ripe(number, market):
		market.coins += count * POD_PRICE
		market.jobs.erase("%s/pods/%d" % [GARDEN, number])
		market.jobs.erase("%s/%s" % [GARDEN, what])
		return worked(market, "%d vanilla pod%s, sold for %d coins.\nThey smell of nothing yet. That comes with months of sun by day and blankets by night." % [count, "" if count == 1 else "s", count * POD_PRICE])
	put_mark(GARDEN, what, market, market.nights)
	put_mark(GARDEN, "pods/%d" % number, market, count + 1)
	return worked(market, "You lift the little flap and press the pollen home with a splinter of bamboo.\n%s" %
		("That makes %d pods on this vine. All of them ripen together, in %s." % [count + 1, _nights(RIPENING)] if count > 0
		else "Edmond Albius found this way in 1841, when he was twelve. The pod will be ripe in %s." % _nights(RIPENING)))


static func news(open: Array, day: int, market: Market, _weather: Weather) -> PackedStringArray:
	var lines := PackedStringArray()
	if is_hanging(market) and nights_to_hang(market) == 0 and _count(Coral.BARE, market) > 0:
		lines.append("The corals on the frame are ready to set out on the reef.")
	else:
		for spot: int in PLACES["reef"]:
			var id := visitor("reef/%d" % spot, day, market)
			if id != "":
				lines.append("On the reef: %s." % _lower(Market.LOCAL.FINDS[id]["clue"]))
				break
	if "mangroves" in open and is_manatee_day(market):
		lines.append("Something big is breathing on the far side of the boardwalk.")
	if "vanilla" in open:
		var ripe := range(VINES).filter(func(number: int) -> bool: return is_ripe(number, market)).size()
		var flowers := range(VINES).filter(func(number: int) -> bool: return has_flower(number, day, 6.0, market)).size()
		if ripe > 0:
			lines.append("Vanilla pods are ripe on %d vine%s." % [ripe, "" if ripe == 1 else "s"])
		elif flowers > 0:
			lines.append("Vanilla flowers are open on %d vine%s until noon." % [flowers, "" if flowers == 1 else "s"])
	return lines


static func _lower(words: String) -> String:
	return words[0].to_lower() + words.substr(1)
