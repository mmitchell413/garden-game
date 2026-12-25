extends "res://src/garden/grounds/ground_work.gd"
## The old orchard, the hazel wood and the water meadow of Cottage Hollow. All three are looked
## after the old way: fruit trees are pruned, hazel is cut to the stump so that it grows back
## straight, and in winter the stream is let over the grass to keep the frost off next year's hay.

const GARDEN := "hollow"
const REACH := 2.8
const NEAR := 3.4
const WIDE := 4.6
const SPOTS := {
	"tree/0": ["orchard", Vector2(-50.2, 5.3), NEAR], "tree/1": ["orchard", Vector2(-63.6, 6.7), NEAR],
	"tree/2": ["orchard", Vector2(-49.6, -9.6), NEAR], "tree/3": ["orchard", Vector2(-62.8, -12.2), NEAR],
	"tree/4": ["orchard", Vector2(-37.5, -33.8), NEAR], "tree/5": ["orchard", Vector2(-47.6, -42.8), NEAR],
	"tree/6": ["orchard", Vector2(-26.0, -43.3), NEAR], "tree/7": ["orchard", Vector2(-33.0, -54.9), NEAR],
	"orchard/0": ["orchard", Vector2(-57.1, -27.8), REACH], "orchard/1": ["orchard", Vector2(-17.7, -57.9), REACH],
	"orchard/2": ["orchard", Vector2(-7.4, -53.0), REACH], "orchard/3": ["orchard", Vector2(-58.8, 14.1), REACH],
	"windfall": ["orchard", Vector2(-61.4, -2.7), REACH],
	"stool/0": ["wood", Vector2(21.2, 58.3), NEAR], "stool/1": ["wood", Vector2(3.6, 51.9), NEAR],
	"stool/2": ["wood", Vector2(-4.4, 62.3), NEAR], "stool/3": ["wood", Vector2(-31.0, 53.7), NEAR],
	"stool/4": ["wood", Vector2(-32.4, 40.0), NEAR], "stool/5": ["wood", Vector2(-47.9, 40.2), NEAR],
	"wood/0": ["wood", Vector2(22.6, 46.3), REACH], "wood/1": ["wood", Vector2(8.7, 61.9), REACH],
	"wood/2": ["wood", Vector2(-18.3, 59.8), REACH], "wood/3": ["wood", Vector2(-44.6, 26.8), REACH],
	"sticks": ["wood", Vector2(-39.5, 47.1), REACH],
	"hay/0": ["meadow", Vector2(42.0, -35.2), WIDE], "hay/1": ["meadow", Vector2(51.2, -19.6), WIDE],
	"hay/2": ["meadow", Vector2(52.9, 14.2), WIDE], "hay/3": ["meadow", Vector2(46.0, 29.8), WIDE],
	"meadow/0": ["meadow", Vector2(52.3, -30.8), REACH], "meadow/1": ["meadow", Vector2(60.7, 2.6), REACH],
	"meadow/2": ["meadow", Vector2(68.3, -11.4), REACH], "meadow/3": ["meadow", Vector2(38.2, 41.0), REACH],
	"willow/0": ["meadow", Vector2(39.0, -44.9), NEAR], "willow/1": ["meadow", Vector2(67.3, 8.2), NEAR],
	"willow/2": ["meadow", Vector2(55.4, 25.0), NEAR],
	"sluice": ["meadow", Vector2(59.2, -14.2), REACH],
	"clay": ["meadow", Vector2(60.3, 9.1), REACH],
}
const TREES := 8
const STOOLS := 6
const STRIPS := 4
const WILLOWS := 3
const PLACES := 4
## Places with somebody at home on any day, in each of the grounds.
const AT_HOME := 3
## The night a tree was last pruned, a stool last cut and a strip's hay brought in, and how many
## nights the stream ran over the meadow since autumn.
const RECORDS: Array[String] = ["soaks",
	"pruned/0", "pruned/1", "pruned/2", "pruned/3", "pruned/4", "pruned/5", "pruned/6", "pruned/7",
	"coppiced/0", "coppiced/1", "coppiced/2", "coppiced/3", "coppiced/4", "coppiced/5",
	"stacked/0", "stacked/1", "stacked/2", "stacked/3"]
const KINDS: Array[String] = ["apple", "pear", "plum", "cherry", "apple", "plum", "pear", "apple"]
## Days of the year between which each kind bears, and between which it is pruned. Stone fruits
## are cut in summer, because silver leaf disease gets into winter wounds.
const BEARS := {"cherry": Vector2i(33, 44), "plum": Vector2i(47, 58), "pear": Vector2i(58, 72), "apple": Vector2i(64, 84)}
const PRUNED := {"cherry": Vector2i(45, 56), "plum": Vector2i(59, 66), "pear": Vector2i(85, 112), "apple": Vector2i(85, 112)}
const PRICES := {"cherry": 12, "plum": 12, "pear": 14, "apple": 14}
## A pruned tree lets in the light, and its fruit is sweeter.
const WELL_KEPT := 8
const PICK_REST := 4
## One cut lasts until the next time of year for it.
const PRUNE_LASTS := 112
const PRUNE_REST := 40
## Nights after which a stool stands tall, bears nuts and can be cut again.
const YOUNG := 40
const TALL := 100
const COPPICE := 170
const NUTS := Vector2i(57, 74)
const NUT_PRICE := 10
const RODS := 4
const HAY := Vector2i(43, 70)
const DRYING := 2
const HAY_PRICE := 14
const SOAK_PRICE := 2
const MOST_SOAKS := 5
const REGROWTH := 60
## The stream runs over the meadow from late autumn until early spring.
const WATER_FROM := 78
const WATER_TO := 12
const WITHIES := 2
enum Strip { GROWING, RIPE, MOWN, DRY, SHORT }
const IN_ORCHARD: Array[String] = ["mistletoe", "fieldfare", "hedgehog", "red_admiral", "bullfinch", "mason_bee", "little_owl"]
const IN_WOOD: Array[String] = ["bluebells", "primroses", "hazel_catkins", "dormouse", "nightingale", "stag_beetle", "badger", "treecreeper"]
const IN_MEADOW: Array[String] = ["otter", "water_vole", "snakes_head", "marsh_marigold", "demoiselle", "snipe", "barn_owl"]


## The hazel was cut a few stools at a time, so it stands at every height when the gate opens.
static func prepare(ground: String, market: Market) -> void:
	if ground == "wood":
		for stool in STOOLS:
			put_mark(GARDEN, "coppiced/%d" % stool, market, market.nights - [230, 95, 200, 12, 180, 60][stool])


static func opened(ground: String, _hour: float, _market: Market) -> String:
	return "Cut the tall hazel in winter, and it grows back straighter than before." if ground == "wood" else "The sluice lets the stream over the grass in winter. In summer there is hay to make."


static func _number(what: String) -> int:
	return int(what.get_slice("/", 1))


static func _date(day: int) -> int:
	return (day - 1) % GardenCalendar.DAYS_PER_YEAR + 1


static func _within(day: int, days: Vector2i) -> bool:
	return _date(day) >= days.x and _date(day) <= days.y


## Nights since something was last done, or a great many if it never was.
static func _since(what: String, market: Market) -> int:
	return market.nights - mark(GARDEN, what, market) if market.jobs.has("%s/%s" % [GARDEN, what]) else 9999


# --- The state of things --------------------------------------------------------------------------

static func kind(tree: int) -> String:
	return KINDS[tree]


static func has_fruit(tree: int, day: int, market: Market) -> bool:
	return _within(day, BEARS[kind(tree)]) and _since("tree/%d" % tree, market) >= PICK_REST


static func is_well_kept(tree: int, market: Market) -> bool:
	return _since("pruned/%d" % tree, market) <= PRUNE_LASTS


static func wants_pruning(tree: int, day: int, market: Market) -> bool:
	return _within(day, PRUNED[kind(tree)]) and _since("pruned/%d" % tree, market) >= PRUNE_REST


static func stool_age(stool: int, market: Market) -> int:
	return _since("coppiced/%d" % stool, market)


static func may_cut(stool: int, day: int, market: Market) -> bool:
	return GardenCalendar.season_of(day) == GardenCalendar.Season.WINTER and stool_age(stool, market) >= COPPICE


static func has_nuts(stool: int, day: int, market: Market) -> bool:
	return _within(day, NUTS) and stool_age(stool, market) >= TALL and _since("stool/%d" % stool, market) >= PRUNE_REST


static func strip_state(strip: int, day: int, market: Market) -> Strip:
	var mown := _since("hay/%d" % strip, market)
	var stacked := _since("stacked/%d" % strip, market)
	if mown < stacked:
		return Strip.DRY if mown >= DRYING else Strip.MOWN
	if stacked < REGROWTH:
		return Strip.SHORT
	return Strip.RIPE if _within(day, HAY) else Strip.GROWING


static func is_watering_time(day: int) -> bool:
	return _date(day) >= WATER_FROM or _date(day) <= WATER_TO


static func is_under_water(day: int, market: Market) -> bool:
	return is_watering_time(day) and _is_seen("sluice", market)


static func has_withies(willow: int, day: int, market: Market) -> bool:
	return GardenCalendar.season_of(day) == GardenCalendar.Season.WINTER and _since("willow/%d" % willow, market) >= PRUNE_REST


## How many nights of water this year's grass has had, as far as they count.
static func soaks(market: Market) -> int:
	return clampi(mark(GARDEN, "soaks", market), 0, MOST_SOAKS) if _since("sluice", market) < GardenCalendar.DAYS_PER_YEAR else 0


## Who or what is at a spot today, or "".
static func visitor(what: String, day: int, market: Market) -> String:
	var group := what.get_slice("/", 0)
	var pool: Array[String] = {"orchard": IN_ORCHARD, "wood": IN_WOOD, "meadow": IN_MEADOW}[group]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%s %d" % [group, market.nights])
	var about := shuffled(in_season(pool, day), rng)
	about.resize(mini(about.size(), AT_HOME))
	while about.size() < PLACES:
		about.insert(rng.randi() % (about.size() + 1), "")
	return about[_number(what)]


static func _is_seen(what: String, market: Market) -> bool:
	return mark(GARDEN, what, market) == market.nights


static func _is_visit(what: String) -> bool:
	return what.get_slice("/", 0) in ["orchard", "wood", "meadow"]


# --- What there is to do --------------------------------------------------------------------------

static func is_offered(what: String, day: int, _hour: float, market: Market) -> bool:
	if _is_visit(what):
		return visitor(what, day, market) != ""
	match what.get_slice("/", 0):
		"tree":
			return has_fruit(_number(what), day, market) or wants_pruning(_number(what), day, market)
		"stool":
			return may_cut(_number(what), day, market) or has_nuts(_number(what), day, market)
		"hay":
			return strip_state(_number(what), day, market) in [Strip.RIPE, Strip.DRY]
		"willow":
			return has_withies(_number(what), day, market)
		"sluice":
			return is_watering_time(day) and not _is_seen(what, market)
	return not _is_seen(what, market)


static func is_done(what: String, _day: int, _hour: float, market: Market) -> bool:
	return (_is_visit(what) or not "/" in what) and _is_seen(what, market)


static func prompt(what: String, day: int, _hour: float, market: Market) -> String:
	if _is_visit(what):
		return "Look again" if _is_seen(what, market) else "Take a look"
	match what.get_slice("/", 0):
		"tree":
			var tree := _number(what)
			return "Pick %s" % _fruits(tree) if has_fruit(tree, day, market) else "Prune the %s tree" % kind(tree)
		"stool":
			return "Cut the hazel" if may_cut(_number(what), day, market) else "Gather hazelnuts"
		"hay":
			return "Bring in the hay" if strip_state(_number(what), day, market) == Strip.DRY else "Mow the grass for hay"
		"willow":
			return "Cut the willow rods"
		"sluice":
			return "Let the stream over the meadow"
		"windfall":
			return "Rake up windfalls" if _has_windfalls(day) else "Gather fallen twigs"
		"clay":
			return "Dig a little clay"
	return "Gather sticks"


static func _fruits(tree: int) -> String:
	return {"cherry": "cherries", "plum": "plums", "pear": "pears", "apple": "apples"}[kind(tree)]


static func _has_windfalls(day: int) -> bool:
	return _within(day, Vector2i(47, 90))


static func hint(what: String, day: int, _hour: float, market: Market) -> String:
	if _is_visit(what):
		return "Nobody is here today."
	var number := _number(what)
	match what.get_slice("/", 0):
		"tree":
			return _tree_hint(number, day, market)
		"stool":
			return _stool_hint(number, day, market)
		"hay":
			match strip_state(number, day, market):
				Strip.MOWN:
					return "The hay is drying in the sun.\n%s to go." % _nights(DRYING - _since(what, market))
				Strip.SHORT:
					return "Mown and brought in. The grass is growing back."
			return "The flowers set seed first. Mow from the middle of summer." if _date(day) < HAY.x else "Too late to dry hay this year. The seeds feed the birds."
		"willow":
			return "Cut, and already budding again." if _since(what, market) < PRUNE_REST else "Rods for baskets are cut in winter."
		"sluice":
			return "The stream is running over the grass tonight.\n%s this year." % _nights(soaks(market)) if is_under_water(day, market) else "The board stays down until the cold comes back, late in autumn."
	return ""


static func _tree_hint(tree: int, day: int, market: Market) -> String:
	if _within(day, BEARS[kind(tree)]):
		var wait := PICK_REST - _since("tree/%d" % tree, market)
		if wait <= BEARS[kind(tree)].y - _date(day):
			return "More %s will be ripe in %s." % [_fruits(tree), _nights(wait)]
		return "That was the last of the %s this year." % _fruits(tree)
	if _within(day, PRUNED[kind(tree)]):
		return "Pruned, with room for the light."
	var from: int = PRUNED[kind(tree)].x if not is_well_kept(tree, market) else BEARS[kind(tree)].x
	var when: String = {"cherry": "in early summer", "plum": "late in summer", "pear": "early in autumn", "apple": "in autumn"}[kind(tree)]
	if from == PRUNED[kind(tree)].x and _until(day, from) < _until(day, BEARS[kind(tree)].x):
		return "An old %s tree. Prune it %s, once the fruit is off." % [kind(tree), "in winter" if from == 85 else "in summer" if from == 45 else "early in autumn"]
	return "An old %s tree. It bears %s." % [kind(tree), when]


static func _until(day: int, date: int) -> int:
	return posmod(date - _date(day), GardenCalendar.DAYS_PER_YEAR)


static func _stool_hint(stool: int, day: int, market: Market) -> String:
	var age := stool_age(stool, market)
	if age < YOUNG:
		return "Cut to the stump, with new shoots on the way."
	if age >= COPPICE:
		return "Tall enough to cut. Wait for winter, when the leaves are down."
	if age >= TALL and _until(day, NUTS.x) < 60:
		return "It bears nuts in autumn."
	# It is only cut in winter, so it may stand ready for a while.
	var winter := GardenCalendar.DAYS_PER_YEAR - GardenCalendar.DAYS_PER_SEASON + 1
	var ripe := COPPICE - age
	if _date(day) >= winter and _date(day) + ripe <= GardenCalendar.DAYS_PER_YEAR:
		return "Growing back straight and tall.\nReady to cut in %s." % _nights(ripe)
	return "Growing back straight and tall.\nReady to cut %s." % ("next winter" if ripe <= _until(day + 1, winter) + GardenCalendar.DAYS_PER_SEASON else "the winter after next")


static func _nights(count: int) -> String:
	return "%d night%s" % [count, "" if count == 1 else "s"]


# --- Doing it -------------------------------------------------------------------------------------

static func act(what: String, day: int, _hour: float, market: Market) -> Dictionary:
	var number := _number(what)
	if _is_visit(what):
		var id := visitor(what, day, market)
		if id == "":
			return {}
		if _is_seen(what, market):
			return meet_again(id, market)
		put_mark(GARDEN, what, market, market.nights)
		return meet(id, market)
	match what.get_slice("/", 0):
		"tree":
			return _on_tree(number, day, market)
		"stool":
			return _on_stool(number, day, market)
		"hay":
			return _on_strip(number, day, market)
		"willow":
			if not has_withies(number, day, market):
				return {}
			put_mark(GARDEN, what, market, market.nights)
			add_material(market, "willow", WITHIES)
			return worked(market, "%d willow for baskets and fences.\nCut above the reach of cattle, a willow sprouts a new head of rods and lives far longer." % WITHIES)
	if _is_seen(what, market) or (what == "sluice" and not is_watering_time(day)):
		return {}
	if what == "sluice":
		var before := soaks(market) if _since(what, market) < REGROWTH else 0
		put_mark(GARDEN, "soaks", market, before + 1)
	put_mark(GARDEN, what, market, market.nights)
	match what:
		"sluice":
			var count := mark(GARDEN, "soaks", market)
			return worked(market, "The stream spreads over the grass.\n%s" % ("Moving water is warmer than the frost, so the grass starts growing early." if count <= MOST_SOAKS else "The meadow has had plenty this year, but it looks lovely."))
		"windfall":
			if _has_windfalls(day):
				market.compost += 2
				return worked(market, "Windfalls for 2 scoops of compost.\nA few stay in the grass for the blackbirds and the butterflies.")
			add_material(market, "wood", 1)
			return worked(market, "1 wood from under the old trees.\nLichen on a twig is a sign of clean air.")
		"clay":
			add_material(market, "clay", 1)
			return worked(market, "1 clay from the stream bank.\nFloods laid it down a spoonful at a time.")
	add_material(market, "wood", 1)
	return worked(market, "1 wood for crafting.\nThe thickest logs stay behind for the beetles.")


static func _on_tree(tree: int, day: int, market: Market) -> Dictionary:
	if has_fruit(tree, day, market):
		put_mark(GARDEN, "tree/%d" % tree, market, market.nights)
		var kept := is_well_kept(tree, market)
		var price: int = PRICES[kind(tree)] + (WELL_KEPT if kept else 0)
		market.coins += price
		return worked(market, "A basket of %s, sold for %d coins.\n%s" % [_fruits(tree), price, "Pruning let the sun in, and it shows." if kept else "Small and sweet. A pruned tree bears larger ones."])
	if not wants_pruning(tree, day, market):
		return {}
	put_mark(GARDEN, "pruned/%d" % tree, market, market.nights)
	add_material(market, "wood", 1)
	return worked(market, "Pruned, with 1 wood to keep.\n%s" % ("Apple and pear trees are cut while they sleep. A blackbird should be able to fly through the crown." if kind(tree) in ["apple", "pear"] else "Cherry and plum trees are cut while they are in leaf, so that the wounds close before winter."))


static func _on_stool(stool: int, day: int, market: Market) -> Dictionary:
	if may_cut(stool, day, market):
		put_mark(GARDEN, "coppiced/%d" % stool, market, market.nights)
		add_material(market, "wood", RODS)
		return worked(market, "%d wood in straight, springy rods.\nHazel that is cut this way can live for hundreds of years, and flowers follow the light in spring." % RODS)
	if not has_nuts(stool, day, market):
		return {}
	put_mark(GARDEN, "stool/%d" % stool, market, market.nights)
	market.coins += NUT_PRICE
	return worked(market, "Hazelnuts, sold for %d coins.\nThe ones out of reach are for the dormice." % NUT_PRICE)


static func _on_strip(strip: int, day: int, market: Market) -> Dictionary:
	match strip_state(strip, day, market):
		Strip.RIPE:
			put_mark(GARDEN, "hay/%d" % strip, market, market.nights)
			return worked(market, "The grass is down. Leave it for %s to dry.\nThe flowers have dropped their seed, so they will be back." % _nights(DRYING))
		Strip.DRY:
			put_mark(GARDEN, "stacked/%d" % strip, market, market.nights)
			var price := HAY_PRICE + SOAK_PRICE * soaks(market)
			market.coins += price
			return worked(market, "Sweet dry hay, sold for %d coins.\n%s" % [price, "The winter water made it thick." if soaks(market) > 0 else "Water the meadow in winter, and the next hay will be thicker."])
	return {}


# --- News -----------------------------------------------------------------------------------------

static func news(open: Array, day: int, market: Market, _weather: Weather) -> PackedStringArray:
	var lines := PackedStringArray()
	for tree in TREES:
		if has_fruit(tree, day, market):
			lines.append("%s are ripe in the old orchard." % _fruits(tree).capitalize())
			break
	if lines.is_empty() and range(TREES).any(func(tree: int) -> bool: return wants_pruning(tree, day, market)):
		lines.append("The old orchard is ready for pruning.")
	if "wood" in open:
		if range(STOOLS).any(func(stool: int) -> bool: return may_cut(stool, day, market)):
			lines.append("There is hazel to cut in the wood.")
		elif range(STOOLS).any(func(stool: int) -> bool: return has_nuts(stool, day, market)):
			lines.append("The hazelnuts are ripe.")
	if "meadow" in open:
		var states := range(STRIPS).map(func(strip: int) -> Strip: return strip_state(strip, day, market))
		if Strip.DRY in states:
			lines.append("The hay is dry and ready to bring in.")
		elif Strip.RIPE in states:
			lines.append("The water meadow is ready to mow.")
		elif is_watering_time(day) and soaks(market) < MOST_SOAKS and not _is_seen("sluice", market):
			lines.append("Cold nights ahead. The meadow would like some water.")
	if lines.is_empty():
		for spot in PLACES:
			var id := visitor("orchard/%d" % spot, day, market)
			if id != "":
				var clue: String = Market.LOCAL.FINDS[id]["clue"]
				lines.append("In the old orchard: %s." % (clue[0].to_lower() + clue.substr(1)))
				break
	return lines
