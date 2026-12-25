extends Node
## Grows all hundred plants from planting to harvest, and checks the rules that only some of
## them follow. Run with tests/run.sh.

const BED := Vector2(Layout.FIRST_BED.position) + Vector2.ONE * 0.25
const YEARS := 7
## Winters and cool spells may stretch the days a plant needs by this much.
const SLOWEST := 1.5
const SUMMER := 40
const WINTER := 90

var _failures := 0
var _checks := 0


func _ready() -> void:
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("garden="):
			Place.here = Place.find(argument.trim_prefix("garden="))
	if "weather" in OS.get_cmdline_user_args():
		_test_real_weather()
		_finish()
		return
	_test_every_plant()
	_test_chill()
	_test_winter_rest()
	_test_pruning()
	_test_compost()
	_test_sweetening()
	_test_places()
	_test_light()
	_test_unlocking()
	_test_words()
	_test_sleeping_out_frost()
	_test_ripe_at_bedtime()
	_test_digging_up()
	_test_glasshouse_stays()
	_finish()


func _finish() -> void:
	print("%d checks, %d failed" % [_checks, _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _check(passed: bool, what: String) -> void:
	_checks += 1
	if not passed:
		_failures += 1
		printerr("FAILED: ", what)


func _equal(actual: Variant, expected: Variant, what: String) -> void:
	_check(actual == expected, "%s: expected %s, got %s" % [what, expected, actual])


## A bed ready for planting, with coins and seeds to spare.
func _prepared_garden() -> Garden:
	var garden := Garden.new()
	garden.market.coins = 1 << 20
	for species in Species.all():
		garden.market.seeds[species.id] = 1 << 20
	_tend(garden)
	return garden


func _tend(garden: Garden) -> void:
	for square in garden.soil.values():
		square["moisture"] = 1.0
		square["nutrients"] = 1.0


## One plant, as grown as asked for.
func _planted(species_id: String, growth: float, day := SUMMER) -> Garden:
	var garden := _prepared_garden()
	garden.current_day = day
	_sow(garden, BED, species_id)
	garden.plants[1]["growth"] = growth
	return garden


## Tended nights of the usual weather. Returns the day it is afterwards.
func _pass_nights(garden: Garden, day: int, nights: int) -> int:
	for i in nights:
		_tend(garden)
		garden.pass_night(DayWeather.usual(day + i), DayWeather.usual(day + i + 1))
	return day + nights


## Plants every species on the first day that suits it, tends it well through years of usual
## weather, and checks that it crops when the forecast says, and yearly ones again after that.
func _test_every_plant() -> void:
	_check(Climate.here().daytime_high(1) < Climate.here().daytime_high(28), "spring warms up")
	_check(Climate.here().daytime_high(45) > 80.0, "summer is hot")
	_check(Climate.here().daytime_high(100) < 50.0, "winter is cold")
	for species in Species.all():
		var garden := _prepared_garden()
		var spot := BED
		if species.is_pond_plant():
			garden.build("pond", Vector2i(0, 8), Vector2i(3, 10))
			spot = Vector2(0.3, 8.3)
		if Climate.here().needs_glass(species):
			garden.build("glasshouse", Garden.square_of(spot), Garden.square_of(spot))
		var day := 1
		while not Climate.here().needs_glass(species) and not GardenWords.is_good_to_plant(species, day) and not (species.is_pond_plant() and species.warmth_score(Climate.here().daytime_high(day)) > 0.5):
			day += 1
			if day > GardenCalendar.DAYS_PER_YEAR:
				break
		_check(day <= GardenCalendar.DAYS_PER_YEAR, "%s has a day that suits it" % species.id)
		garden.current_day = day
		_sow(garden, spot, species.id)
		if not garden.plants.has(1):
			_check(false, "%s can be planted" % species.id)
			continue
		var planted := day
		var forecast := GardenWords._nights_left(garden, 1, DayWeather.usual(day))
		var harvests: Array[int] = []
		while garden.plants.has(1) and garden.stage_of(1) != Garden.Stage.SPENT and day < planted + YEARS * GardenCalendar.DAYS_PER_YEAR and harvests.size() < 2 * species.picks:
			if garden.is_ready(1):
				harvests.append(day - planted)
				garden.use(species.harvest_tool, spot)
				continue
			if garden.wants_pruning(1):
				garden.use(Garden.Tool.SHEARS, spot)
			day = _pass_nights(garden, day, 1)
		_check(not harvests.is_empty(), "%s ripens (forecast %d)" % [species.id, forecast])
		if harvests.is_empty():
			continue
		# Forecasts allow for cloudy days, and there are none here.
		_check(harvests[0] <= forecast + 1 and harvests[0] >= forecast * 0.8 - 3.0, "%s ripens after %d nights as forecast, %d" % [species.id, harvests[0], forecast])
		_check(harvests[0] <= species.days * SLOWEST + 30.0, "%s is not too slow: %d nights for %d days" % [species.id, harvests[0], species.days])
		if species.is_yearly:
			_equal(harvests.size(), 2 * species.picks, "%s crops fully two years running %s" % [species.id, harvests])
		else:
			_check(not garden.plants.has(1) or garden.stage_of(1) == Garden.Stage.SPENT, "%s finishes" % species.id)
			_check(harvests.size() >= ceili(species.picks * 0.5), "%s gives most of its harvests: %d of %d" % [species.id, harvests.size(), species.picks])



func _test_chill() -> void:
	var tulip := Species.find("tulip")
	var garden := _planted("tulip", 0.0, 60)
	var day := _pass_nights(garden, 60, 20)
	_check(garden.stage_of(1) == Garden.Stage.SEED, "a tulip waits underground in autumn")
	_check(garden.plants[1]["chill"] > 0, "counting the cold nights")
	day = _pass_nights(garden, day, 50)
	_check(garden.plants[1]["growth"] > tulip.sprout_days, "and comes up after winter")
	var warm := _planted("tulip", 0.0, 5)
	for i in 60:
		_tend(warm)
		warm.pass_night(DayWeather.usual(SUMMER), DayWeather.usual(SUMMER + 1))
	_check(warm.stage_of(1) == Garden.Stage.SEED, "without a winter it never does")


func _test_winter_rest() -> void:
	var garden := _planted("blueberry", 60.0, 83)
	_pass_nights(garden, 83, 4)
	_check(garden.plants[1]["asleep"], "a blueberry sleeps in winter")
	_check(garden.is_resting(1, 87), "and wants nothing")
	var care: float = garden.plants[1]["care"]
	var growth: float = garden.plants[1]["growth"]
	for square in garden.soil.values():
		square["moisture"] = 0.0
	garden.pass_night(DayWeather.usual(WINTER), DayWeather.usual(WINTER + 1))
	_equal(garden.plants[1]["care"], care, "dry winter soil does it no harm")
	_equal(garden.plants[1]["growth"], growth + 1.0, "and the winter counts as growing time")
	_equal(garden.plants[1]["stress"], 0, "without any stress")
	_check(PlantShapes.look_of(garden, 1)["bare"], "it stands bare")
	_pass_nights(garden, 112, 1)
	_check(not garden.plants[1]["asleep"], "and wakes in spring")


func _test_pruning() -> void:
	for species in Species.all():
		if species.prune == "":
			continue
		var is_winter := species.prune == "winter"
		var garden := _planted(species.id, species.days - species.bloom_days() - 0.5)
		garden.plants[1]["asleep"] = is_winter
		_check(garden.offer(Garden.Tool.SHEARS, BED, "")["can"], "%s can be pruned" % species.id)
		var before := garden.yield_of(1)
		_check(not garden.use(Garden.Tool.SHEARS, BED).is_empty(), "%s takes the shears" % species.id)
		_check(garden.yield_of(1) > before, "%s gives more for it" % species.id)
		_check(not garden.wants_pruning(1), "%s needs it once" % species.id)
	var radish := _planted("radish", 6.0)
	_check(radish.use(Garden.Tool.SHEARS, BED).is_empty(), "a radish is not for pruning")


func _test_compost() -> void:
	var garden := _planted("lettuce", 15.0)
	garden.market.compost = 1
	garden.soil[Garden.square_of(BED)]["nutrients"] = 0.2
	_check(not garden.use(Garden.Tool.HOE, BED).is_empty(), "the hoe works compost in around a plant")
	_check(garden.soil[Garden.square_of(BED)]["nutrients"] > 0.5, "which feeds the soil")
	_equal(garden.market.compost, 0, "and uses it up")
	garden.soil[Garden.square_of(BED)]["nutrients"] = 0.2
	_check(garden.use(Garden.Tool.HOE, BED).is_empty(), "with none left there is nothing to work in")
	garden.plants[1]["ended"] = true
	garden.use(Garden.Tool.SHOVEL, BED)
	_equal(garden.market.compost, 1, "a finished plant makes compost")
	var coins := garden.market.coins
	garden.market.trade("compost", "", 1)
	_equal(garden.market.compost, 1 + Market.COMPOST_PACK, "and more can be bought")
	_equal(coins - garden.market.coins, Market.COMPOST_PRICE, "for a few coins")


func _test_sweetening() -> void:
	var garden := _planted("parsnip", Species.find("parsnip").days, 70)
	garden.plants[1]["care"] = 6.0
	garden.plants[1]["nights"] = 10
	var before := garden.quality_of(1)
	var frost := DayWeather.usual(70)
	frost.low = 28.0
	garden.pass_night(frost, DayWeather.usual(71))
	_check(garden.quality_of(1) > before + 0.1, "a frost sweetens parsnips")


func _test_places() -> void:
	var garden := _prepared_garden()
	_check(_sow(garden, BED, "lotus").is_empty(), "a lotus will not grow in a bed")
	garden.build("pond", Vector2i(0, 8), Vector2i(3, 10))
	var pond := Vector2(0.3, 8.3)
	_check(_sow(garden, pond, "radish").is_empty(), "nor a radish in a pond")
	_check(not _sow(garden, pond, "lotus").is_empty(), "but a lotus will")
	garden.pass_night(DayWeather.usual(SUMMER), DayWeather.usual(SUMMER + 1))
	_equal(garden.soil[Garden.square_of(pond)]["moisture"], 1.0, "a pond never dries")

	var banana := _planted("banana", 30.0, WINTER)
	var cold := DayWeather.usual(WINTER)
	cold.low = 20.0
	_check(banana.fears_hard_frost(1, cold, 0.0), "winter would end a banana outdoors")
	banana.build("glasshouse", Garden.square_of(BED), Garden.square_of(BED))
	_check(not banana.fears_frost(1, cold, 0.0), "but not under heated glass")
	_check(banana.species_of(1).warmth_score(banana.high_for(1, cold)) > 0.75, "where it is warm enough to grow")


func _test_light() -> void:
	_equal(Species.find("wasabi").light_score(1.0), Species.HARSH_SCORE, "full sun is hard on wasabi")
	_equal(Species.find("wasabi").light_score(0.75), 1.0, "shade cloth puts it right")
	_check(Species.find("tomato").light_score(0.6) < Species.find("mint").light_score(0.6), "mint minds dim days less than tomatoes")


func _test_unlocking() -> void:
	var market := Market.new()
	var open: Array[String] = []
	for species in Species.all():
		if market.is_unlocked(species):
			open.append(species.id)
	_equal(open, ["radish", "lettuce", "pea", "spinach", "turnip"], "the first plants for sale")
	# Harvest whatever is in stock, and see that everything comes within reach in the end.
	var rounds := 0
	while open.size() < Species.all().size() and rounds < 60:
		rounds += 1
		for species_id in open:
			market.put_in_basket(Species.find(species_id), 4, 0.8)
		open.clear()
		for species in Species.all():
			if market.is_unlocked(species):
				open.append(species.id)
	_equal(open.size(), Species.all().size(), "all hundred can be unlocked")
	var copy := Market.from_dictionary(market.to_dictionary())
	_equal(copy.best, market.best, "the journal is saved")
	_equal(copy.compost, market.compost, "and the compost")


func _test_words() -> void:
	for species in Species.all():
		_check(GardenWords.facts(species).length() > 60, "%s has facts" % species.id)
		_check(GardenWords.seed_note(species, 10) != "", "%s has a seed note" % species.id)
	var tropical := _planted("bird_of_paradise", 1.0)
	_equal(tropical._harvest_name(1), Species.find("bird_of_paradise").plural, "bird of paradise keeps its whole name")
	_equal(Species.find("onion").named(), "an onion", "an onion")
	_equal(Species.find("spinach").named(), "spinach", "no article for spinach")
	_equal(Species.find("fig").starts_text(1), "1 fig sapling", "one sapling")
	_equal(Species.find("potato").starts_text(4), "4 potato tubers", "seed potatoes")


## Grows every outdoor plant through real weather, watered and fed but never covered. Add
## garden=ID to try another garden than Cottage Hollow.
func _test_real_weather() -> void:
	for species in Species.all():
		if Climate.here().needs_glass(species) or species.is_pond_plant():
			continue
		for weather_seed: int in [11, 42]:
			var weather := Weather.new(weather_seed)
			var garden := _prepared_garden()
			# Hard frost ends even hardy crops. Only a new game at home opens too gently for one.
			var day := 1 if Place.here.id == Place.HOME else Climate.here().last_hard_frost + 1
			while not GardenWords.is_good_to_plant(species, day) and day < GardenCalendar.DAYS_PER_YEAR:
				day += 1
			if day == GardenCalendar.DAYS_PER_YEAR:
				print("%s has no good day here" % species.id)
				_check(Place.here.id != Place.HOME, "%s can be planted at home" % species.id)
				break
			garden.current_day = day
			_sow(garden, BED, species.id)
			_support(garden, species)
			var planted := day
			var forecast := GardenWords._nights_left(garden, 1, weather.on(day))
			while garden.plants.has(1) and not garden.is_ready(1) and garden.stage_of(1) != Garden.Stage.SPENT and day < planted + 5 * GardenCalendar.DAYS_PER_YEAR:
				_tend(garden)
				garden.pass_night(weather.on(day), weather.on(day + 1))
				day += 1
			var nights := day - planted
			_check(garden.plants.has(1) and garden.is_ready(1), "%s ripens in real weather (seed %d, day %d, %d nights)" % [species.id, weather_seed, planted, nights])
			_check(nights <= forecast * 1.15 + 3.0, "%s is about on time: %d nights, forecast %d (seed %d)" % [species.id, nights, forecast, weather_seed])


func _support(garden: Garden, species: Species) -> void:
	if not species.supports.is_empty():
		garden.build(species.supports[0], Garden.square_of(BED), Garden.square_of(BED))


func _test_sleeping_out_frost() -> void:
	var garden := _planted("wasabi", 60.0, WINTER)
	garden.plants[1]["asleep"] = true
	var bitter := DayWeather.usual(WINTER)
	bitter.low = -5.0
	_check(not garden.fears_frost(1, bitter), "a sleeping plant fears no frost")
	garden.pass_night(bitter, DayWeather.usual(WINTER + 1))
	_check(garden.stage_of(1) != Garden.Stage.SPENT, "and lives through the hardest one")


func _test_ripe_at_bedtime() -> void:
	var species := Species.find("blueberry")
	var garden := _planted("blueberry", species.days + 1.0, 86)
	garden.plants[1]["ripe_nights"] = 2
	var day := _pass_nights(garden, 86, 5)
	_check(garden.plants[1]["asleep"], "a bush with berries left still falls asleep")
	_check(not garden.is_ready(1), "without its berries")
	_check(garden.wants_pruning(1), "and can be pruned")
	_equal(garden.plants[1]["cropped"], 1, "the crop counts for the year it ripened, by day %d" % day)
	var lavender := _planted("lavender", Species.find("lavender").days, WINTER)
	lavender.plants[1]["asleep"] = true
	_equal(PlantShapes.look_of(lavender, 1)["fruit"], -1.0, "lavender does not bloom in the snow")


func _test_digging_up() -> void:
	for species_id: String in ["blueberry", "dahlia", "tomato"]:
		var garden := _planted(species_id, 30.0)
		var before: int = garden.market.seeds[species_id]
		garden.use(Garden.Tool.SHOVEL, BED)
		_check(not garden.plants.has(1), "%s is dug up" % species_id)
		_equal(garden.market.seeds[species_id], before + (0 if species_id == "tomato" else 1), "%s goes back in the seed box if it can be moved" % species_id)
	var frosted := _planted("dahlia", 30.0)
	frosted.plants[1]["ended"] = true
	var tubers: int = frosted.market.seeds["dahlia"]
	frosted.use(Garden.Tool.SHOVEL, BED)
	_equal(frosted.market.seeds["dahlia"], tubers + 1, "frost spares the dahlia's tuber")


func _test_glasshouse_stays() -> void:
	var garden := _prepared_garden()
	garden.build("glasshouse", Garden.square_of(BED), Garden.square_of(BED))
	var house := 0
	for id in garden.layout.pieces:
		if garden.layout.kind_of(id).is_heated():
			house = id
	_equal(garden.why_keep(house), "", "an empty glasshouse can be put away")
	_sow(garden, BED, "banana" if Species.find("banana") else "vanilla")
	_check(garden.plants.has(1), "a tropical plant goes in")
	_check(garden.why_keep(house) != "", "and the glasshouse stays while it grows")


## Digs a hole where there is none and plants in it.
func _sow(garden: Garden, spot: Vector2, packet: String) -> Dictionary:
	if not garden.hole_at(spot) and not garden.plant_at(spot):
		garden.use(Garden.Tool.SHOVEL, spot, packet)
	return garden.use(Garden.Tool.TROWEL, spot, packet)
