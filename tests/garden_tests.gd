extends Node
## Checks the garden's rules, saving, bedtime and tools. Run with tests/run.sh.

## Late enough in spring for a radish to be at its happiest.
const MILD_DAY := 20
const SAVE_PATH := "user://test-garden.save"

## A spot near the corner of the bed every garden begins with.
const BED := Vector2(Layout.FIRST_BED.position) + Vector2.ONE * 0.25
const FIRST := Layout.FIRST_BED.position

var _failures := 0
var _checks := 0


func _ready() -> void:
	_test_plant_data()
	_test_soil_and_planting()
	_test_spacing()
	_test_older_plots()
	_test_growth()
	_test_harvest()
	_test_sizes()
	_test_distress()
	_test_soil_food()
	_test_weather()
	_test_frost_and_hail()
	_test_rain()
	_test_patches()
	_test_building()
	_test_decor()
	_test_wallpaper()
	_test_paint()
	_test_decor_anywhere()
	_test_old_decorations()
	_test_gathering()
	_test_special_materials()
	_test_crafting()
	_test_moving()
	_test_water()
	_test_beds_and_covers()
	_test_supports()
	_test_permissions()
	_test_selling()
	_test_shopping()
	_test_better_tools()
	_test_costs()
	_test_stories()
	_test_first_days()
	_test_first_week()
	_test_honey()
	_test_visitors()
	_test_woodland_visitors()
	_test_pollination()
	_test_full_pollination()
	_test_corn_blocks()
	_test_pollination_elsewhere()
	_test_brushing()
	_test_photos()
	_test_ribbons()
	_test_picnic()
	_test_companion()
	_test_butterflies()
	_test_field_guide()
	_test_fishing()
	_test_fireflies()
	_test_festivals()
	_test_mail()
	_test_saved_seeds()
	_test_several_varieties()
	_test_crossing()
	_test_crossing_new_first()
	_test_own_blooms()
	_test_own_names()
	_test_left_to_flower()
	_test_crossing_overnight()
	_test_favors()
	_test_friendship()
	_test_frost_outlook()
	_test_older_purse()
	_test_saving()
	_test_bedtime()
	_test_furnishings()
	_test_ingredients()
	_test_showpieces()
	_test_play_pieces()
	_test_minigames()
	_test_play_props()
	_test_tops_and_walls()
	_test_gates()
	await _test_using_tools()
	print("%d checks, %d failed" % [_checks, _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _check(passed: bool, what: String) -> void:
	_checks += 1
	if not passed:
		_failures += 1
		printerr("FAILED: ", what)


func _equal(actual: Variant, expected: Variant, what: String) -> void:
	_check(actual == expected, "%s: expected %s, got %s" % [what, expected, actual])


## Coins and seeds to spare, for tests that are about something else.
func _rich_garden() -> Garden:
	var garden := Garden.new()
	garden.market.coins = 1 << 20
	for species in Species.all():
		garden.market.seeds[species.id] = 1 << 20
	return garden


func _prepared_garden() -> Garden:
	var garden := _rich_garden()
	_water_all(garden)
	return garden


func _water_all(garden: Garden) -> void:
	for square in garden.soil.values():
		square["moisture"] = 1.0


## Digs a hole where there is none and plants in it.
func _sow(garden: Garden, spot: Vector2, packet: String, player := 1) -> Dictionary:
	if not garden.hole_at(spot) and not garden.plant_at(spot):
		garden.use(Garden.Tool.SHOVEL, spot, packet, player)
	return garden.use(Garden.Tool.TROWEL, spot, packet, player)


func _test_plant_data() -> void:
	_equal(Species.all().size(), 100, "a hundred plants")
	for species in Species.all():
		_check(species.sprout_days < species.days, "%s sprouts before it is ripe" % species.id)
		_check(species.regrow_days > 0.0 or species.picks == 1, "%s regrows if picked often" % species.id)
		_check(PlantShapes.FULL_SIZE.has(species.id) or not PlantForms.look_for(species.id).is_empty(), "%s has a shape" % species.id)
	_equal(Species.find("radish").days, 9.0, "radish days")
	_equal(Species.find("tomato").days, 34.0, "tomato days")
	_equal(Species.find("pea").count_text(5), "Five pea pods", "counting peas")


func _test_soil_and_planting() -> void:
	var garden := _rich_garden()
	var spot := BED + Vector2(1.37, 0.81)
	var empty := Garden.new()
	empty.market.seeds.clear()
	empty.market.seeds["radish"] = 0
	var offer := empty.offer(Garden.Tool.TROWEL, spot, "radish")
	_check(not offer.can and offer.tool == -1 and "Pip" in offer.text, "an empty seed box leads to Pip before digging")
	empty.market.seeds["lettuce"] = 1
	offer = empty.offer(Garden.Tool.TROWEL, spot, "radish")
	_check(not offer.can and offer.tool == -1 and "another packet" in offer.text, "an empty packet suggests switching before digging")
	empty.use(Garden.Tool.SHOVEL, spot)
	var between := empty.offer(Garden.Tool.TROWEL, spot + Vector2(0.4, 0), "lettuce")
	_check("Aim at a hole" in between.text and between.tool == Garden.Tool.SHOVEL, "a nearby hole can be used without digging again")
	_check(empty.use(Garden.Tool.TROWEL, spot, "radish").is_empty() and empty.market.seeds.lettuce == 1, "an empty packet never substitutes a different crop")
	_equal(empty.offer(Garden.Tool.TROWEL, spot, "lettuce").text, "Sow lettuce", "the prompt names the crop")
	empty.use(Garden.Tool.TROWEL, spot, "lettuce")
	_check(not empty.market.has_seeds() and empty.offer(Garden.Tool.TROWEL, spot, "lettuce").tool == Garden.Tool.CAN, "the new plant's care still takes priority over the empty packet")
	_check(garden.use(Garden.Tool.TROWEL, spot, "radish").is_empty(), "no planting without a hole")
	_equal(garden.offer(Garden.Tool.TROWEL, spot, "radish")["tool"], Garden.Tool.SHOVEL, "the prompt names the shovel")
	garden.use(Garden.Tool.SHOVEL, spot)
	_equal(garden.holes.values(), [spot], "a hole goes exactly where it was dug")
	_equal(garden.offer(Garden.Tool.SHOVEL, spot)["tool"], Garden.Tool.TROWEL, "then the trowel")
	_check(garden.use(Garden.Tool.SHOVEL, spot + Vector2(0.23, 0.0)).is_empty(), "holes do not run into each other")
	_check(not garden.use(Garden.Tool.TROWEL, spot + Vector2(0.1, 0.1), "radish").is_empty(), "a radish goes into the hole")
	_equal(garden.plants.values()[0]["spot"], spot, "right in the middle of it")
	_check(garden.holes.is_empty(), "and fills it")
	_check(garden.use(Garden.Tool.TROWEL, spot, "pea").is_empty(), "one plant to a hole")
	garden.use(Garden.Tool.SHOVEL, BED)
	_check(garden.use(Garden.Tool.TROWEL, BED, "nonsense").is_empty(), "unknown seeds are refused")
	garden.use(Garden.Tool.HOE, BED)
	_check(garden.holes.is_empty(), "the hoe fills a hole in again")
	for outside: Vector2 in [Vector2(-1.0, 40.0), Vector2.INF, Vector2(NAN, 3.0)]:
		for tool in Garden.TOOL_NAMES.size():
			_check(garden.use(tool as Garden.Tool, outside, "radish").is_empty(), "nothing happens outside the bed")
	garden.use(Garden.Tool.SHOVEL, Vector2(FIRST))
	_equal(garden.holes.values()[0], Vector2(FIRST) + Vector2.ONE * Garden.BED_MARGIN, "holes keep clear of the boards")

	garden = _prepared_garden()
	var tomato := BED + Vector2(4.7, 1.6)
	_sow(garden, tomato, "tomato")
	var id := garden.plant_at(tomato)
	_equal(garden.offer(Garden.Tool.SHOVEL, tomato)["hold"], true, "digging up needs a steady press")
	for square in garden.soil.values():
		square["moisture"] = 0.0
	_equal(garden.offer(Garden.Tool.SHOVEL, tomato)["tool"], Garden.Tool.CAN, "but a thirsty plant is offered the can first")
	garden.use(Garden.Tool.CAN, tomato)
	_equal(garden.needs(id, DayWeather.usual(MILD_DAY))["water"], 1.0, "one click waters all of a large plant")


## Plants grow as well as their neighbors let them.
func _test_spacing() -> void:
	for species in Species.all():
		_check(species.spacing_inches >= 2 and species.spacing > Garden.LEAST_GAP, "%s has room for the trowel at the advised distance" % species.id)
	_equal(Species.find("tomato").spacing_text(), "24 in", "a tomato's distance")
	_equal(Species.find("fig").spacing_text(), "10 ft", "a fig's distance")
	var radish := Species.find("radish")
	var middle := Vector2(FIRST) + Vector2(3.0, 1.5)
	var finished := {}
	for share: float in [1.0, 0.75, 0.52]:
		var garden := _prepared_garden()
		_sow(garden, middle, "radish")
		for side in Layout.SIDES:
			var beside := middle + Vector2(side) * radish.spacing * share
			garden.use(Garden.Tool.SHOVEL, beside, "radish")
			_equal(garden.offer(Garden.Tool.TROWEL, beside, "radish")["text"].contains("Close to"), share < 0.9, "the trowel warns at %.2f" % share)
			_sow(garden, beside, "radish")
		_equal(garden.plants.size(), 5, "nothing stops close planting")
		var id := garden.plant_at(middle)
		_equal(garden.room_of(id), 1.0, "seeds do not mind")
		var nights := 0
		while not garden.is_ready(id) and nights < 60:
			_water_all(garden)
			garden.pass_night(DayWeather.usual(MILD_DAY), DayWeather.usual(MILD_DAY + 1))
			nights += 1
		finished[share] = [nights, garden.quality_of(id)]
		if share < 0.9:
			_check(GardenWords.room_tip(garden, id).contains("another radish"), "and the card says why")
	_equal(finished[1.0][0], 9, "the advised distance costs nothing")
	_check(finished[0.75][0] > 9 and finished[0.52][0] > finished[0.75][0], "closer is slower: %s" % finished)
	_check(finished[1.0][1] > 0.95 and finished[0.75][1] < 0.9 and finished[0.52][1] < finished[0.75][1], "and poorer: %s" % finished)

	var income := {}
	for share: float in [1.0, 0.8, 0.6]:
		var full := _prepared_garden()
		var step := radish.spacing * share
		for y in ceili(2.7 / step):
			for x in ceili(5.7 / step):
				_sow(full, Vector2(FIRST) + Vector2.ONE * 0.15 + Vector2(x, y) * step, "radish")
		for night in 10:
			_water_all(full)
			full.pass_night(DayWeather.usual(MILD_DAY), DayWeather.usual(MILD_DAY + 1))
		income[share] = 0.0
		for id in full.plants:
			income[share] += full.quality_of(id) if full.is_ready(id) else 0.0
	_check(income[1.0] >= income[0.8] and income[0.8] >= income[0.6], "a crammed bed never gives more: %s" % income)

	var mixed := _prepared_garden()
	_sow(mixed, middle, "tomato")
	_sow(mixed, middle + Vector2(0.6, 0.0), "radish")
	var tomato := mixed.plant_at(middle)
	mixed.plants[tomato]["growth"] = 25.0
	mixed.plants[mixed.plant_at(middle + Vector2(0.6, 0.0))]["growth"] = 4.0
	var before := mixed.room_of(tomato)
	_check(before < 1.0, "different kinds crowd each other too")
	mixed.use(Garden.Tool.SHOVEL, middle + Vector2(0.6, 0.0))
	_equal(mixed.room_of(tomato), 1.0, "digging one up gives the other its room back")

	var early := _prepared_garden()
	_sow(early, middle, "tomato")
	_check(not early.is_crowded(early.plant_at(middle)), "one tomato has plenty of room")
	_sow(early, middle + Vector2(0.6, 0.0), "tomato")
	_check(early.is_crowded(early.plant_at(middle)), "seeds too close say so before it matters")
	_equal(GardenWords.room_word(early, early.plant_at(middle)), "Tight soon", "in the room row too")
	var pond := _rich_garden()
	pond.build("pond", Vector2i(0, 8), Vector2i(3, 10))
	pond.market.seeds["lotus"] = 9
	pond.use(Garden.Tool.TROWEL, Vector2(1.5, 9.5), "lotus")
	_check(pond.offer(Garden.Tool.TROWEL, Vector2(1.9, 9.5), "lotus")["close"], "a sweep over a pond keeps its distance")

	var small := _rich_garden()
	small.build("basic_bed", Vector2i.ZERO, Vector2i.ZERO)
	small.build("basic_bed", Vector2i(1, 0), Vector2i(1, 0))
	_sow(small, Vector2(0.8, 0.5), "radish")
	_sow(small, Vector2(1.2, 0.5), "pumpkin")
	small.plants[small.plant_at(Vector2(0.8, 0.5))]["growth"] = 4.0
	small.plants[small.plant_at(Vector2(1.2, 0.5))]["growth"] = 20.0
	_equal(small.room_of(small.plant_at(Vector2(0.8, 0.5))), 1.0, "plants in another bed are no crowd")
	_check(small.room_of(small.plant_at(Vector2(1.2, 0.5))) < 0.8, "a pumpkin wants more than one square of bed")


## Gardens saved with fixed planting places open with everything where it was.
func _test_older_plots() -> void:
	var garden := _prepared_garden()
	_sow(garden, BED, "lettuce")
	_sow(garden, BED + Vector2(1.0, 0.0), "lettuce")
	_sow(garden, BED + Vector2(3.0, 1.0), "tomato")
	var raw := garden.to_dictionary()
	raw.erase("holes")
	var corners: Array[Vector2i] = [Vector2i(0, 0), Vector2i(1, 0), Vector2i(4, 2)]
	var ids: Array = raw["plants"].keys()
	for i in 3:
		var plant: Dictionary = raw["plants"][ids[i]]
		plant.erase("spot")
		plant.erase("settled")
		plant["slot"] = FIRST * 2 + corners[i]
		plant["growth"] = 12.0
	for square: Dictionary in raw["soil"].values():
		square["ground"] = 2
	var opened := Garden.from_dictionary(raw)
	_check(opened != null, "a garden with planting places opens")
	if opened == null:
		return
	_equal(opened.plants[ids[1]]["spot"], BED + Vector2(0.5, 0.0), "small plants stand in the middle of their places")
	_equal(opened.plants[ids[2]]["spot"], Vector2(FIRST) + Vector2(3.0, 2.0), "and large ones in the middle of theirs")
	for id: int in ids:
		_equal(opened.room_of(id), 1.0, "nothing planted before is suddenly crowded")
	_check(not opened.soil[FIRST].has("ground") and opened.to_dictionary() == Garden.from_dictionary(opened.to_dictionary()).to_dictionary(), "and it saves in the new way")


func _test_growth() -> void:
	var garden := _prepared_garden()
	_sow(garden, BED, "radish")
	var report := garden.pass_night(DayWeather.usual(MILD_DAY), DayWeather.usual(MILD_DAY + 1))
	_equal(report["sprouted"], {"radish": 1}, "a radish sprouts the first night")
	var nights := 1
	while not garden.is_ready(1) and nights < 40:
		_water_all(garden)
		garden.pass_night(DayWeather.usual(MILD_DAY), DayWeather.usual(MILD_DAY + 1))
		nights += 1
	_equal(nights, 9, "a well-kept radish takes nine nights")
	_check(garden.quality_of(1) > 0.95, "good care makes good quality")
	for i in 8:
		garden.pass_night(DayWeather.usual(MILD_DAY), DayWeather.usual(MILD_DAY + 1))
	_equal(garden.stage_of(1), Garden.Stage.PAST, "a forgotten radish goes past its best")
	_check(garden.is_ready(1), "but can still be pulled")


func _test_harvest() -> void:
	var garden := _prepared_garden()
	var lettuce := Species.find("lettuce")
	_sow(garden, BED, "lettuce")
	_sow(garden, BED + Vector2(4, 0) / 2.0, "radish")
	garden.plants[1]["growth"] = lettuce.days
	garden.plants[2]["growth"] = Species.find("radish").days
	_check(garden.use(Garden.Tool.BASKET, BED).is_empty(), "lettuce is cut, not picked")
	_equal(garden.offer(Garden.Tool.BASKET, BED)["tool"], Garden.Tool.SHEARS, "the prompt names the shears")
	garden.use(Garden.Tool.SHEARS, BED)
	garden.use(Garden.Tool.BASKET, BED + Vector2(4, 0) / 2.0)
	_equal(garden.stores["lettuce"][0], 1, "lettuce in the basket")
	_check(garden.plants.has(1) and not garden.plants.has(2), "lettuce regrows and the radish is pulled up")
	_check(not garden.is_ready(1), "cut lettuce needs time")
	for pick in lettuce.picks - 1:
		garden.plants[1]["growth"] = lettuce.days
		garden.use(Garden.Tool.SHEARS, BED)
	_equal(garden.stage_of(1), Garden.Stage.SPENT, "lettuce is done after its last cutting")
	var before: float = garden.soil[FIRST]["nutrients"]
	garden.use(Garden.Tool.SHOVEL, BED)
	_check(garden.soil[FIRST]["nutrients"] > before and garden.plants.is_empty(), "digging it in feeds the soil")


func _test_sizes() -> void:
	for species in Species.measured():
		var steps: Array[float] = [CropSize.at(species, 0.0)]
		for tier: CropSize.Tier in [CropSize.Tier.BRONZE, CropSize.Tier.SILVER, CropSize.Tier.GOLD]:
			steps.append(CropSize.least(species, tier))
			_equal(CropSize.tier_of(species, steps[-1]), tier, "%s earns %s at the size the journal gives" % [species.id, CropSize.TIER_NAMES[tier]])
			_check(steps[-1] > steps[-2], "%s has a step up to %s" % [species.id, CropSize.TIER_NAMES[tier]])
		_check(species.biggest > steps[-1], "%s can go beyond gold" % species.id)
		_check(species.size_unit in ["in", "lb"], "%s has a unit" % species.id)
	for id: String in ["marigold", "rose", "mint", "saffron"]:
		_check(not Species.find(id).has_size(), "%s is not measured" % id)
	_check(CropSize.share_for(0.9, 1.0) > CropSize.share_for(0.4, 1.0), "care makes bigger ones")
	_check(CropSize.share_for(0.9, 0.9) > CropSize.share_for(0.9, 0.2), "and so does luck")
	_check(CropSize.share_for(0.4, 1.0) < CropSize.TIER_SHARES[CropSize.Tier.GOLD], "luck alone earns no gold")
	var counts: Array[int] = [0, 0, 0, 0]
	var carrot := Species.find("carrot")
	for i in 1000:
		counts[CropSize.tier_of(carrot, CropSize.at(carrot, CropSize.share_for(0.85, i / 999.0)))] += 1
	_check(counts[1] + counts[2] + counts[3] > 450 and counts[2] + counts[3] > 200, "good care often earns a medal: %s" % [counts])
	_check(counts[3] > 60 and counts[3] < 160, "and gold about one time in ten: %s" % [counts])

	var garden := _prepared_garden()
	garden.market.levels["basket"] = 0
	var picks: Array[Dictionary] = []
	for luck: float in [0.0, 0.9, 0.5, 0.92, 1.0]:
		_sow(garden, BED, "carrot")
		var id := garden.plant_at(BED)
		garden.plants[id].merge({"growth": carrot.days, "care": 9.0, "nights": 10, "luck": luck}, true)
		picks.append(garden.use(Garden.Tool.BASKET, BED, "", 7))
	_check(picks[0]["record"]["before"] == 0.0 and picks[0]["record"]["by"] == 7, "the first carrot starts the record, for whoever picked it")
	_check(not picks[0]["record"]["is_new_tier"], "a small one earns no medal")
	_check(picks[1]["record"]["is_new_tier"], "a big one does")
	_equal(picks[1]["record"]["tier"], CropSize.Tier.GOLD, "gold can come before bronze")
	_check(not picks[2].has("record") and picks[2]["say"].contains(" in"), "a smaller one is measured but is no record")
	_check(picks[3].has("record") and not picks[3]["record"]["is_new_tier"], "a bigger gold is a record without a new medal")
	_check(picks[4]["say"].contains("New record, up from"), "and says so: %s" % picks[4]["say"])
	_equal(garden.market.sizes["carrot"], 14.0, "the biggest is kept")
	_sow(garden, BED, "marigold")
	garden.plants[garden.plant_at(BED)]["growth"] = Species.find("marigold").days
	_check(not garden.use(Garden.Tool.SHEARS, BED).get("say", "").contains("\n"), "flowers have no size")

	# What everyone sees on the plant is what is picked, on every computer and after a save.
	_sow(garden, BED + Vector2(2, 0), "tomato")
	var vine := garden.plant_at(BED + Vector2(2, 0))
	garden.plants[vine].merge({"growth": Species.find("tomato").days, "care": 9.0, "nights": 10}, true)
	var opened := Garden.from_dictionary(garden.to_dictionary())
	_equal(opened.size_of(vine), garden.size_of(vine), "the size on the plant survives a save")
	_equal(opened.market.sizes, garden.market.sizes, "and so do the records")
	var luck: float = garden.plants[vine]["luck"]
	garden.use(Garden.Tool.BASKET, BED + Vector2(2, 0))
	_check(garden.plants[vine]["luck"] != luck, "every picking has its own luck")
	var older := garden.to_dictionary()
	older["market"].erase("sizes")
	older["plants"][vine].erase("luck")
	opened = Garden.from_dictionary(older)
	_check(opened != null and opened.market.sizes.is_empty(), "older saves open with no records")
	older["market"]["sizes"] = {"carrot": 900.0, "marigold": 2.0, "dodo": 3.0, "beet": NAN, "radish": 2.0}
	_equal(Garden.from_dictionary(older).market.sizes, {"radish": 2.0}, "sizes that cannot be are left out")


func _test_distress() -> void:
	var garden := _prepared_garden()
	_sow(garden, BED, "radish")
	garden.plants[1]["growth"] = 4.0
	for i in 40:
		garden.pass_night(DayWeather.usual(MILD_DAY), DayWeather.usual(MILD_DAY + 1))
	_check(garden.plants.has(1), "a forgotten plant does not die")
	_check(garden.plants[1]["growth"] < 9.0, "but it stops growing")
	_equal(garden.plants[1]["stress"], Garden.MAX_STRESS, "and looks unhappy")
	for i in 2:
		_water_all(garden)
		garden.pass_night(DayWeather.usual(MILD_DAY), DayWeather.usual(MILD_DAY + 1))
	_equal(garden.plants[1]["stress"], 0, "two good nights bring it back")


func _test_soil_food() -> void:
	var peas := _prepared_garden()
	_sow(peas, BED, "pea")
	peas.plants[1]["growth"] = 5.0
	for i in 5:
		_water_all(peas)
		peas.pass_night(DayWeather.usual(MILD_DAY), DayWeather.usual(MILD_DAY + 1))
	_check(peas.soil[FIRST]["nutrients"] > Garden.START_NUTRIENTS, "peas feed the soil")
	_test_tired_soil()


## Growing the same crop again and again slows down but never gets stuck.
func _test_tired_soil() -> void:
	var garden := _prepared_garden()
	var pulled := 0
	for night in GardenCalendar.DAYS_PER_YEAR:
		for slot: Vector2 in [BED, BED + Vector2(1, 0) / 2.0, BED + Vector2(0, 1) / 2.0, BED + Vector2(1, 1) / 2.0]:
			pulled += 0 if garden.use(Garden.Tool.BASKET, slot).is_empty() else 1
			_sow(garden, slot, "radish")
		_water_all(garden)
		garden.pass_night(DayWeather.usual(MILD_DAY), DayWeather.usual(MILD_DAY + 1))
	_check(pulled >= 32, "a year of radishes in one square keeps giving, pulled %d" % pulled)
	for square in garden.soil.values():
		square["nutrients"] = 0.0
	garden = Garden.from_dictionary(garden.to_dictionary())
	for id: int in garden.plants.keys():
		garden.use(Garden.Tool.SHOVEL, garden.plants[id]["spot"])
	_sow(garden, BED, "pea")
	for night in 25:
		_water_all(garden)
		garden.pass_night(DayWeather.usual(MILD_DAY), DayWeather.usual(MILD_DAY + 1))
	_check(garden.is_ready(garden.plants.keys()[0]), "peas grow even in tired soil")


## Many gardens, two years each, all have a full and fair helping of weather.
func _test_weather() -> void:
	_equal(Weather.new(7).on(60).high, Weather.new(7).on(60).high, "the same garden always gets the same weather")
	_check(Weather.new(7).on(60).high != Weather.new(8).on(60).high, "and other gardens get their own")
	var counts := {}
	for garden_seed in range(1, 41):
		var weather := Weather.new(garden_seed)
		var kinds := {}
		for day in range(1, GardenCalendar.DAYS_PER_YEAR * 2 + 1):
			var today := weather.on(day)
			var day_of_year := (day - 1) % GardenCalendar.DAYS_PER_YEAR + 1
			kinds[today.kind] = kinds.get(today.kind, 0) + 1
			counts[today.kind] = counts.get(today.kind, 0) + 1
			if today.low >= today.high or today.ends > DayClock.DAY_END_HOUR + 1.0:
				_check(false, "day %d of garden %d makes sense" % [day, garden_seed])
			if today.has_frost() and day_of_year > Climate.here().last_frost and day_of_year < Climate.here().first_frost:
				_check(false, "no frost on day %d of garden %d" % [day, garden_seed])
		for kind: DayWeather.Kind in [DayWeather.Kind.HEAT, DayWeather.Kind.HAIL, DayWeather.Kind.SNOW, DayWeather.Kind.RAIN]:
			_check(kinds.get(kind, 0) >= 2, "garden %d sees %s every year" % [garden_seed, DayWeather.NAMES[kind]])
		var first := _prepared_garden()
		_sow(first, BED, "radish")
		_equal(first.pass_night(weather.on(1), weather.on(2))["sprouted"], {"radish": 1}, "garden %d opens with a sprout" % garden_seed)
		var has_early_frost := false
		for day in range(1, 15):
			has_early_frost = has_early_frost or weather.on(day).has_frost()
		_check(has_early_frost, "garden %d has frost in early spring" % garden_seed)
		var most_snow := 0.0
		for day in range(85, 113):
			most_snow = maxf(most_snow, weather.snow_depth(day, 18.0))
		_check(most_snow > 0.5, "snow settles in garden %d" % garden_seed)
		_equal(weather.snow_depth(56, 18.0), 0.0, "and is gone by summer")
	var shares: Array[String] = []
	for kind: DayWeather.Kind in counts:
		shares.append("%s %.1f" % [DayWeather.NAMES[kind], counts[kind] / 80.0])
	print("Days a year: ", ", ".join(shares))


func _test_frost_and_hail() -> void:
	var lettuce := Species.find("lettuce")
	_check(not GardenWords.is_too_late(lettuce, 57), "lettuce suits early autumn")
	_check(GardenWords.is_too_late(lettuce, 70), "but not Autumn 14")
	_check(not GardenWords.is_too_late(Species.find("radish"), 74), "radishes still suit Autumn 18")
	var garden := _prepared_garden()
	_sow(garden, BED + Vector2(0, 0) / 2.0, "tomato")
	_sow(garden, BED + Vector2(6, 0) / 2.0, "pea")
	_sow(garden, BED + Vector2(8, 0) / 2.0, "tomato")
	garden.plants[1]["growth"] = 20.0
	garden.plants[2]["growth"] = 10.0
	var cold := DayWeather.usual(MILD_DAY)
	cold.low = 31.0
	var report := garden.pass_night(cold, DayWeather.usual(MILD_DAY))
	_equal(report["nipped"], {"tomato": 1}, "a light frost nips the tomato but not the pea or the seed")
	_check(garden.stage_of(1) != Garden.Stage.SPENT, "and does not end it")
	cold.low = 27.0
	garden.plants[3]["growth"] = 0.0
	report = garden.pass_night(cold, DayWeather.usual(MILD_DAY))
	_equal(report["ended"], {"tomato": 1}, "a hard frost does")
	_equal(garden.stage_of(1), Garden.Stage.SPENT, "leaving it ready to dig in")
	cold.low = 24.0
	_check(garden.fears_frost(2, cold) and not garden.fears_frost(2, cold, 0.6), "snow keeps peas safe from the cold")
	var hail := DayWeather.usual(MILD_DAY)
	hail.kind = DayWeather.Kind.HAIL
	garden.pass_night(hail, DayWeather.usual(MILD_DAY))
	_check(garden.plants[2]["bruised"] > 0, "hail bruises")
	for i in Garden.MARKED_NIGHTS:
		_water_all(garden)
		garden.pass_night(DayWeather.usual(MILD_DAY), DayWeather.usual(MILD_DAY))
	_equal(garden.plants[2]["bruised"], 0, "and bruises heal")


func _test_rain() -> void:
	var rain := DayWeather.usual(MILD_DAY)
	rain.kind = DayWeather.Kind.RAIN
	rain.starts = 8.0
	rain.ends = 12.0
	_equal(rain.fallen_by(10.0), 0.5, "half the rain has fallen halfway through")
	var early := _rich_garden()
	var late := _rich_garden()
	late.soak(rain.rainfall())
	for garden: Garden in [early, late]:
		garden.pass_night(rain, DayWeather.usual(MILD_DAY))
	_check(is_equal_approx(early.soil[FIRST]["moisture"], late.soil[FIRST]["moisture"]), "sleeping early does not lose the rain")
	_check(early.soil[FIRST]["moisture"] > Garden.START_MOISTURE, "rain leaves the bed wetter")
	Session.start_solo(GnomeProfile.create("Moss", 0))
	Session.clock.day = 3
	Session.clock.hour = Session.today().starts - 0.1
	var before: float = Session.garden.soil[FIRST + Vector2i(4, 0)]["moisture"]
	Session.skip_hours(12.0)
	Session._process(0.0)
	_check(Session.garden.soil[FIRST + Vector2i(4, 0)]["moisture"] > before + 0.5, "the first rain waters the bed")
	_equal(_rich_garden().soak(0.2)["rained"], 0.2, "guests learn how much rain has fallen")
	Session.leave()
	var thirsty := _prepared_garden()
	_sow(thirsty, BED, "lettuce")
	thirsty.soil[FIRST]["moisture"] = 0.1
	_check(not thirsty.wants_water(1, rain), "no need for the can when rain is coming")
	rain.kind = DayWeather.Kind.DRIZZLE
	_check(thirsty.wants_water(1, rain), "but drizzle is not enough for lettuce")

	# A garden saved before there was weather.
	var old := _prepared_garden()
	_sow(old, BED, "pea")
	var raw := old.to_dictionary()
	raw.erase("rained")
	for key: String in ["frosted", "bruised", "ended"]:
		raw["plants"][1].erase(key)
	_check(Garden.from_dictionary(raw) != null, "older saves still open")


## A guest who only receives patches ends up with the same garden as the host.
func _test_patches() -> void:
	var host := _rich_garden()
	var guest := Garden.from_dictionary(host.to_dictionary())
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in 6000:
		var tool := (rng.randi() % Garden.TOOL_NAMES.size()) as Garden.Tool
		var squares: Array = host.soil.keys()
		var slot := Vector2(squares[rng.randi() % squares.size()]) + Vector2(rng.randf(), rng.randf())
		guest.apply_patch(host.use(tool, slot, Species.all()[rng.randi() % 100].id, 1, [1, 4, 9][rng.randi() % 3]))
		if i % 5 == 0:
			var kind := PieceKind.all()[rng.randi() % PieceKind.all().size()]
			var from := Vector2i(rng.randi() % 18, rng.randi() % 12)
			guest.apply_patch(host.build(kind.id, from, from + Vector2i(rng.randi() % 5 - 2, rng.randi() % 5 - 2)))
			var any: int = host.layout.pieces.keys()[rng.randi() % host.layout.pieces.size()]
			guest.apply_patch(host.move_piece(any, from, rng.randf() < 0.5))
			if rng.randf() < 0.4 and not host.layout.kind_of(any).is_bed():
				guest.apply_patch(host.take_back(any))
		if i % 100 == 99:
			for garden: Garden in [host, guest]:
				for id in garden.plants:
					garden.plants[id]["growth"] = garden.species_of(id).days
	var expected := host.to_dictionary()
	var received := guest.to_dictionary()
	# Only the host hands out ids.
	for key: String in ["next_id", "next_piece", "resting"]:
		expected.erase(key)
		received.erase(key)
	_equal(received, expected, "patches keep guests in step")
	_check(Garden.from_dictionary(host.to_dictionary()) != null, "and the busy garden can be saved")
	_check(not host.stores.is_empty(), "the busy garden gave a harvest")
	_check(Garden.from_dictionary({"soil": [], "plants": {}, "stores": {}, "next_id": 1}) == null, "a broken garden is refused")


func _test_building() -> void:
	for species in Species.all():
		for support: String in species.supports:
			_check(PieceKind.find(support) != null, "%s can be built for %s" % [support, species.id])
	var garden := _rich_garden()
	_equal(garden.soil.size(), 18, "a new garden has one bed")
	_check(garden.build("raised_bed", Vector2i(5, 4), Vector2i(7, 7)).is_empty(), "beds cannot overlap")
	_check(garden.build("raised_bed", Vector2i(2, 8), Vector2i(40, 9)).is_empty(), "or leave the lawn")
	_check(not garden.build("raised_bed", Vector2i(4, 9), Vector2i(2, 8)).is_empty(), "a bed can be dragged out backwards")
	_equal(garden.soil.size(), 24, "and brings its own soil")
	_check(garden.has_spot(Vector2(2.1, 8.1)) and not garden.has_spot(Vector2(2.1, 7.9)), "only beds can be planted")
	_check(garden.build("trellis", Vector2i(0, 0), Vector2i(1, 0)).is_empty(), "a trellis needs a bed")
	garden.build("gravel", Vector2i(0, 7), Vector2i(17, 7))
	garden.build("brick", Vector2i(3, 6), Vector2i(3, 9))
	_equal(garden.layout.kind_of(garden.layout.piece_at(PieceKind.Layer.GROUND, Vector2i(3, 7))).id, "brick", "one path can replace another")
	_equal(garden.layout.kind_of(garden.layout.bed_at(Vector2i(3, 8))).id, "raised_bed", "but not a bed")
	garden.build("hose", Vector2i(3, 7), Vector2i(3, 10))
	_equal(garden.layout.piece_at(PieceKind.Layer.HOSE, Vector2i(3, 8)), 0, "hoses go around beds")
	_check(garden.layout.piece_at(PieceKind.Layer.HOSE, Vector2i(3, 7)) != 0, "and across paths")

	var bed := garden.layout.bed_at(Vector2i(2, 8))
	_sow(garden, Vector2(2.3, 8.3), "radish")
	_check(garden.take_back(bed).is_empty(), "a bed with plants stays")
	garden.use(Garden.Tool.SHOVEL, Vector2(2.3, 8.3))
	garden.build("hail_net", Vector2i(3, 9), Vector2i(3, 9))
	garden.take_back(bed)
	_equal(garden.soil.size(), 18, "an empty bed takes its soil away")
	_check(not garden.layout.pieces.values().any(func(piece: Dictionary) -> bool: return piece["kind"] == "hail_net"), "and its netting")

	var tired := _prepared_garden()
	_sow(tired, BED, "radish")
	tired.soil[FIRST]["nutrients"] = 0.2
	tired.build("metal_bed", FIRST, FIRST)
	_check(tired.bed_of(1).id == "metal_bed" and tired.soil[FIRST]["nutrients"] == 0.2, "a bed can be rebuilt around its plants")
	tired.use(Garden.Tool.SHOVEL, BED)
	_check(tired.take_back(tired.layout.bed_at(FIRST)).is_empty(), "the only bed stays")
	tired.build("basic_bed", Vector2i.ZERO, Vector2i.ZERO)
	_check(not tired.take_back(tired.layout.bed_at(FIRST)).is_empty(), "but not once there is another")
	tired = Garden.from_dictionary(tired.to_dictionary())
	tired.build("basic_bed", FIRST, FIRST)
	_check(is_equal_approx(tired.soil[FIRST]["nutrients"], 0.2), "a new bed does not freshen tired ground")


func _test_decor() -> void:
	var garden := Garden.new()
	var guest := Garden.from_dictionary(garden.to_dictionary())
	var at := Vector2i(7, 7)
	var spot := MapData.area_middle(Rect2i(at, Vector2i.ONE)) + Vector3(0.37, 0, -0.21)
	_check(InputMap.has_action("tool_7") and PieceKind.GROUPS[6] == "decor", "seventh group opens decorations")
	_check(garden.build("glow_post", FIRST, FIRST).is_empty(), "decorations stay out of beds")
	guest.apply_patch(garden.decorate("rose_arch", spot, spot, 0.4, false))
	guest.apply_patch(garden.build("stones", at, at))
	var arch := garden.layout.free_at(spot)
	var path := garden.layout.piece_at(PieceKind.Layer.GROUND, at)
	_check(arch != 0 and path != 0 and arch != path, "a path passes beneath the arch")
	_equal([garden.layout.pieces[arch]["stand"], garden.layout.pieces[arch]["turn"]], [spot, 0.4], "it stands exactly where it was put, at any angle")
	_check(garden.decorate("bench", spot + Vector3(0.3, 0, 0), spot, 0.0, false).is_empty(), "decorations cannot be stacked")
	guest.apply_patch(garden.take_back(arch))
	_equal(guest.layout.piece_at(PieceKind.Layer.GROUND, at), path, "lifting the arch leaves the path")
	guest.apply_patch(garden.decorate("flower_sign", spot, spot, 0.0, false, 7))
	var sign := garden.layout.free_at(spot)
	_check(sign and garden.layout.belongs_to(sign, 7), "a guest can decorate an existing path")
	guest.apply_patch(garden.arrange(sign, spot + Vector3(0.1, 0, 0.1), 1.23))
	_equal(guest.layout.pieces[sign]["turn"], 1.23, "the guest sees it turned")
	var saved := Garden.from_dictionary(guest.to_dictionary())
	_equal(saved.layout.pieces[sign], garden.layout.pieces[sign], "the sign still points the same way after loading")
	guest.apply_patch(garden.take_back(path))
	_check(garden.build("basic_bed", at, at).is_empty(), "a new bed cannot bury a decoration")
	guest.apply_patch(garden.take_back(sign))
	_equal(guest.market.coins, Market.START_COINS, "returning all the pieces refunds every coin")
	# A fence can run in any direction, and ends where the drag does.
	var end := spot + Vector3(3.9, 0, 2.6)
	guest.apply_patch(garden.decorate("picket_fence", spot, end, 0.0, false))
	_equal(guest.market.coins, Market.START_COINS - 3 * PieceKind.find("picket_fence").cost, "a drag buys a straight fence")
	var ends: Array[Vector3] = []
	for piece: Dictionary in guest.layout.pieces.values():
		if piece["kind"] == "picket_fence":
			ends.append_array(Array(DecorSpots.ends_of(piece)))
	_check(ends.any(func(point: Vector3) -> bool: return point.distance_to(spot) < 0.01) and ends.any(
		func(point: Vector3) -> bool: return point.distance_to(end) < 0.01), "it reaches from one end of the drag to the other")
	var join := DecorSpots.joined(garden, end + Vector3(0.2, 0, 0.2), false)
	_check(join[0].distance_to(end) < 0.01 and join[1].dot((end - spot).normalized()) > 0.99, "a second row joins the first and leads on")
	_check(not garden.decorate("picket_fence", end, end + Vector3(-1.0, 0, 1.3), 0.0, false).is_empty(), "fences turn corners at any angle")
	_check(garden.decorate("picket_fence", spot, end, 0.0, false).is_empty(), "but never lie on top of each other")
	_equal(DecorSpots.joined(garden, end, false)[1], Vector3.ZERO, "a corner leads nowhere on its own")


func _test_paint() -> void:
	_equal(PieceKind.paints().size(), 6, "six paints")
	for paint in PieceKind.paints():
		_check(paint.is_paint() and paint.coat.a == 1.0 and paint.note != "" and PieceKind.find(paint.id) == paint and not paint in PieceKind.all(), paint.id + " is a paint and not a piece")
		_check(ToolIcons.item(paint.id) != null, paint.id + " has a picture")
		for ingredient in paint.craft:
			_check(RawMaterial.find(ingredient) != null or Species.find(ingredient) != null, "%s is made of %s" % [paint.id, ingredient])
	var paintable := PieceKind.all().filter(func(kind: PieceKind) -> bool: return kind.takes_paint)
	_equal(paintable.size(), 41, "pieces that take paint")
	for kind: PieceKind in paintable:
		var visual := PieceModel.create(kind, kind.size).get_child(0) as MeshInstance3D
		var bare := 0
		var painted := 0
		for i in visual.mesh.get_surface_count():
			for point: Color in visual.mesh.surface_get_arrays(i)[Mesh.ARRAY_COLOR]:
				if point.a > 0.95:
					bare += 1
				elif point.a > 0.02:
					painted += 1
		_check(painted > 20 and bare > 20, "%s has painted parts and parts that keep their color: %d and %d" % [kind.id, painted, bare])
		visual.get_parent().free()
	var garden := Garden.new()
	var guest := Garden.new()
	garden.market.coins = 500
	garden.market.materials["clay"] = 7
	guest.apply_patch(garden.craft("paint_cream"))
	_equal([garden.market.materials["clay"], garden.market.paints, guest.market.paints], [4, ["paint_cream"], ["paint_cream"]], "a color is brewed for everybody")
	_check(not garden.market.crafted.has("paint_cream") and garden.craft("paint_cream").is_empty() and garden.market.materials["clay"] == 4, "and only once")
	_check(garden.build("paint_cream", Vector2i(2, 7), Vector2i(2, 7)).is_empty() and garden.decorate("paint_cream", Vector3.ZERO, Vector3.ZERO, 0.0, false).is_empty(), "a pot of paint is not put down")
	var spot := Place.here.map().on_ground(Vector2(-3, 9))
	var end := Place.here.map().on_ground(Vector2(1.8, 9))
	guest.apply_patch(garden.decorate("picket_fence", spot, end, 0.0, false))
	var fence: Array[int] = [garden.layout.free_at(spot + Vector3.RIGHT * 0.5), garden.layout.free_at(end + Vector3.LEFT * 0.5)]
	var patch := garden.paint("paint_cream", fence[0])
	guest.apply_patch(patch)
	_equal([guest.paint_on(fence[0]), guest.paint_on(fence[1]), garden.market.coins], ["paint_cream", "", 500 - 9], "one panel is painted, for nothing")
	_check(garden.paint("paint_cream", fence[0]).is_empty(), "the same color does not go on twice")
	_check(garden.paint("paint_red", fence[0]).is_empty() and garden.why_not_paint("paint_red", fence[0]).contains("Brew"), "paint has to be brewed first")
	guest.apply_patch(garden.paint("paint_cream", fence[0], true))
	_equal(guest.layout.pieces.values().filter(func(piece: Dictionary) -> bool: return piece.get("paint") == "paint_cream").size(), 3, "the whole fence follows")
	_check(garden.paint("", fence[0], false, 7).is_empty(), "a guest leaves what the host built alone")
	garden.market.crafted["bench"] = 1
	garden.market.crafted["sundial"] = 1
	var seat := Place.here.map().on_ground(Vector2(-4, 6))
	guest.apply_patch(garden.decorate("bench", seat, seat, 0.0, false, 7, "paint_cream"))
	var bench := garden.layout.free_at(seat)
	_equal([guest.paint_on(bench), garden.paint("", bench, false, 7).is_empty()], ["paint_cream", false], "a piece can go up painted, and whoever built it can take the paint off")
	_check(not garden.layout.pieces[bench].has("paint"), "which leaves nothing behind")
	var dial := seat + Vector3.RIGHT * 2.0
	garden.decorate("sundial", dial, dial, 0.0, false, 1, "paint_cream")
	_check(garden.paint_on(garden.layout.free_at(dial)) == "" and garden.paint("paint_cream", garden.layout.free_at(dial)).is_empty(), "stone keeps its own color")
	garden.arrange(fence[1], garden.layout.pieces[fence[1]]["stand"] + Vector3(0, 0, 2), 0.4)
	_equal(garden.paint_on(fence[1]), "paint_cream", "a moved piece keeps its paint")
	var saved: Dictionary = bytes_to_var(var_to_bytes(garden.to_dictionary()))
	var loaded := Garden.from_dictionary(saved)
	_equal([loaded.paint_on(fence[0]), loaded.market.paints], ["paint_cream", ["paint_cream"]], "paint is saved")
	saved["pieces"][fence[0]]["paint"] = "gone"
	saved["market"]["paints"] = ["gone", 4]
	loaded = Garden.from_dictionary(saved)
	_check(loaded != null and loaded.paint_on(fence[0]) == "" and loaded.market.paints.is_empty(), "what makes no sense is left out")
	saved["market"].erase("paints")
	_check(Garden.from_dictionary(saved).market.paints.is_empty(), "older saves have no paint")


## They share the walls' bookkeeping, so only what differs is looked at here.
func _test_floors_and_curtains() -> void:
	_equal([Wallpaper.all(Wallpaper.FLOORING).size(), Wallpaper.all(Wallpaper.CURTAINS).size()], [6, 6], "six floors and six pairs of curtains")
	for paper in Wallpaper.all(Wallpaper.FLOORING) + Wallpaper.all(Wallpaper.CURTAINS):
		_check(paper.sheet() != null and paper.cost > 0 and paper.note != "", paper.id + " can be had")
		_equal((paper.sample() as AtlasTexture).region.end.x <= Wallpaper.SAMPLES_OF[paper.sort].get_width(), true, paper.id + " has a sample")
	var garden := Garden.new()
	var guest := Garden.from_dictionary(garden.to_dictionary())
	garden.market.coins = 200
	guest.apply_patch(garden.hang_paper("tiles", Wallpaper.FLOOR))
	_equal([guest.paper_on(Wallpaper.FLOOR), garden.market.coins], ["tiles", 160], "a floor is laid and paid for")
	guest.apply_patch(garden.hang_paper("stars", 6))
	_equal([guest.paper_on(6), guest.paper_on(5), garden.market.coins], ["stars", "", 146], "each window has its own curtains")
	guest.apply_patch(garden.hang_paper("sea", Wallpaper.EVERY_WALL))
	_equal([5, 6, 7].map(func(place: int) -> String: return guest.paper_on(place)), ["sea", "sea", "sea"], "or all of them the same")
	_equal([garden.market.coins, guest.paper_on(Wallpaper.FLOOR), guest.paper_on(0)], [124, "tiles", ""], "with the old ones paid back, and nothing on the walls or the floor")
	for bad: Array in [["tiles", 0], ["tiles", 5], ["sea", Wallpaper.FLOOR], ["picnic", Wallpaper.FLOOR], ["sea", 8], ["", 8]]:
		_check(garden.hang_paper(bad[0], bad[1]).is_empty(), "it only goes where it belongs: %s" % [bad])
	_equal(Garden.from_dictionary(bytes_to_var(var_to_bytes(garden.to_dictionary()))).walls, garden.walls, "it is all saved")
	_equal(Wallpaper.settle({4: {"paper": "sea", "by": 1, "paid": 12}, 5: {"paper": "sea", "by": 1, "paid": 12}}).keys(), [5], "nonsense in a save is left out")
	_check(garden.hang_paper("rushes", Wallpaper.FLOOR, 7).is_empty() and garden.why_not_paper("rushes", Wallpaper.FLOOR, 7).contains("host can change this floor"), "a guest leaves the host's floor alone")
	garden.hang_paper("", Wallpaper.EVERY_WALL)
	_equal(garden.walls.size(), 4, "bare walls leave the floor and the curtains")
	for place: int in [4, 5, 6, 7]:
		guest.apply_patch(garden.hang_paper("", place))
	_equal([garden.market.coins, guest.walls.size()], [200, 0], "every coin comes back")


func _test_wallpaper() -> void:
	_equal(Wallpaper.all().size(), 12, "a dozen wallpapers")
	_test_floors_and_curtains()
	for paper in Wallpaper.all():
		_check(paper.sheet() != null and paper.cost > 0 and paper.note != "", paper.id + " has a sheet, a price and a note")
		_equal(paper.sample().get_size(), Vector2.ONE * Wallpaper.SAMPLES_OF[Wallpaper.PAPER].get_height(), paper.id + " has a sample")
	for wall in 4:
		_equal(Wallpaper.wall_facing(Vector3.BACK.rotated(Vector3.UP, wall * PI / 2.0)), wall, "walls count in quarter turns")
	var garden := Garden.new()
	var guest := Garden.from_dictionary(garden.to_dictionary())
	garden.market.coins = 100
	var roses := Wallpaper.find("roses").cost
	var check := Wallpaper.find("picnic").cost
	guest.apply_patch(garden.hang_paper("roses", 1))
	_equal(garden.market.coins, 100 - roses, "paper costs coins")
	_equal(guest.paper_on(1), "roses", "friends see it")
	_check(garden.hang_paper("roses", 1).is_empty(), "the same paper is not hung twice")
	guest.apply_patch(garden.hang_paper("picnic", 1))
	_equal(garden.market.coins, 100 - check, "old paper is paid back in full")
	guest.apply_patch(garden.hang_paper("picnic", Wallpaper.EVERY_WALL))
	_equal(garden.market.coins, 100 - check * 4, "the whole room pays only for the other walls")
	guest.apply_patch(garden.hang_paper("", 2))
	_check(garden.paper_on(2) == "" and guest.paper_on(2) == "" and garden.market.coins == 100 - check * 3, "paper comes down for its price")
	_check(garden.hang_paper("", 2).is_empty(), "a bare wall has nothing to take down")
	garden.market.coins = 0
	_check(garden.hang_paper("roses", 2).is_empty() and garden.why_not_paper("roses", 2).contains("%d coins" % roses), "no overdrafts")
	garden.market.coins = 100
	garden.hang_paper("moths", 2, 7)
	_check(garden.hang_paper("roses", 0, 7).is_empty() and garden.hang_paper("", 0, 7).is_empty(), "a guest leaves the host's walls alone")
	_equal(garden.walls_to_paper("roses", Wallpaper.EVERY_WALL, 7), [2] as Array[int], "also when papering the whole room")
	for bad: Array in [["nonsense", 0], ["roses", 4], ["roses", -2], ["", 9]]:
		_check(garden.hang_paper(bad[0], bad[1]).is_empty(), "nonsense is refused: %s" % [bad])
	var saved := garden.to_dictionary()
	_equal(Garden.from_dictionary(saved).walls, garden.walls, "walls are saved")
	saved["walls"] = {0: {"paper": "gone", "by": 1, "paid": 5}, 9: garden.walls[1], 1: garden.walls[1], 3: "x"}
	_equal(Garden.from_dictionary(saved).walls.keys(), [1], "and what makes no sense is left out")
	saved.erase("walls")
	_check(Garden.from_dictionary(saved).walls.is_empty(), "older saves have bare walls")


func _test_decor_anywhere() -> void:
	for place in Place.all():
		var before := Place.here
		Place.here = place
		var map := place.map()
		var garden := Garden.new()
		var rng := RandomNumberGenerator.new()
		rng.seed = 5
		var stood := 0
		var beyond := 0
		for i in 300:
			var angle := rng.randf() * TAU
			var at := map.on_ground(Vector2.from_angle(angle) * sqrt(rng.randf()) * map.reach_towards(angle))
			garden.market.coins = 1000
			if not garden.decorate("glow_post", at, at, rng.randf() * TAU, false).is_empty():
				stood += 1
				if MapData.garden_distance(Vector2(at.x, at.z)) > 2.0:
					beyond += 1
		_check(stood > 120 and beyond > 90, "%s can be decorated all over: %d of 300, %d beyond the lawn" % [place.id, stood, beyond])
		_equal(Garden.from_dictionary(garden.to_dictionary()).layout.pieces, garden.layout.pieces, "and it is all saved in " + place.id)
		for clear in DecorSpots.ways_through(map):
			var way := map.on_ground(Vector2(clear.x, clear.y))
			_check(garden.decorate("bench", way, way, 0.0, false).is_empty(), "nothing blocks a way through in " + place.id)
		for ground: String in place.land["grounds"]:
			if not place.land["grounds"][ground].has("gate"):
				continue
			var gate := map.on_ground(Market.GROUNDS.gate(place, ground) * 1.01)
			_check(garden.decorate("beehive", gate, gate, 0.0, false).is_empty(), "nothing blocks the gate to %s in %s" % [ground, place.id])
		var pond := map.on_ground(map.pond)
		_check(garden.decorate("bench", pond, pond, 0.0, false).is_empty(), "nothing floats on the pond of " + place.id)
		_check(garden.decorate("bench", pond + Vector3.UP * 2.0, pond, 0.0, false).is_empty(), "or above it")
		var outside := map.on_ground(Vector2.from_angle(1.0) * (map.outer + 3.0))
		_check(garden.decorate("bench", outside, outside, 0.0, false).is_empty(), "nothing is out of reach in " + place.id)
		Place.here = before
	var garden := Garden.new()
	var spot := Vector3(4.3, 0, 7.7)
	for bad: Array in [[Vector3.INF, spot, 0.0], [spot, Vector3(NAN, 0, 0), 0.0], [spot, spot, NAN], [spot + Vector3.UP * 9.0, spot, 0.0]]:
		_check(garden.decorate("bench", bad[0], bad[1], bad[2], false).is_empty(), "nonsense places are refused: %s" % [bad])
	_check(garden.decorate("tap", spot, spot, 0.0, false).is_empty(), "taps still follow the grid")
	garden.wilds.standing[7] = {"kind": "stone", "at": Vector2(4.3, 7.7), "left": 1}
	_check(garden.decorate("bench", spot, spot, 0.0, false).is_empty(), "nothing buries a stone pile")
	garden.wilds.standing.clear()
	garden.decorate("bench", spot, spot, 0.0, false)
	_check(garden.build("tap", MapData.square_at(spot), MapData.square_at(spot)).is_empty(), "a tap does not go through a bench")


## Decorations stood on squares, and on six mats in the cottage.
func _test_old_decorations() -> void:
	var raw := Garden.new().to_dictionary()
	var at := Vector2i(7, 7)
	raw["pieces"][20] = {"kind": "flower_sign", "at": at, "size": Vector2i.ONE, "by": 1, "paid": 6, "facing": 3}
	raw["pieces"][21] = {"kind": "bee_hotel", "at": at + Vector2i(0, 2), "size": Vector2i.ONE, "by": 1, "paid": 12}
	for i in 3:
		raw["pieces"][22 + i] = {"kind": "picket_fence", "at": at + Vector2i(2 + mini(i, 1), 1 + i / 2), "size": Vector2i.ONE, "by": 1, "paid": 3}
	raw["next_piece"] = 30
	raw["furnishings"] = {0: "bench", 3: "glow_post"}
	var garden := Garden.from_dictionary(raw)
	_check(garden != null, "older saves open")
	var sign := garden.layout.pieces[20]
	_check(sign["stand"].is_equal_approx(MapData.area_middle(Rect2i(at, Vector2i.ONE))), "a sign stays where it was")
	_check(absf(angle_difference(sign["turn"], -3.0 * PI / 2.0)) < 0.001, "and points the same way")
	_equal([DecorSpots.sides_of(garden.layout.pieces[22]), DecorSpots.sides_of(garden.layout.pieces[23])],
		[[Vector2i.RIGHT] as Array[Vector2i], [Vector2i.DOWN, Vector2i.LEFT] as Array[Vector2i]], "fences keep their corners")
	var inside := garden.layout.pieces.values().filter(func(piece: Dictionary) -> bool: return piece.get("inside", false))
	_equal(inside.map(func(piece: Dictionary) -> String: return piece["kind"]), ["bench", "glow_post"], "what was on the mats is still in the cottage")
	var coins := garden.market.coins
	garden.take_back(garden.layout.pieces.find_key(inside[0]))
	_equal(garden.market.coins, coins + PieceKind.find("bench").cost, "and gives its full price back")
	_equal(Garden.from_dictionary(garden.to_dictionary()).layout.pieces, garden.layout.pieces, "and nothing is moved twice")


func _test_gathering() -> void:
	var map := Place.find(Place.HOME).map()
	var garden := Garden.new()
	garden.wilds.scatter(map, 3, 77)
	for kind in RawMaterial.found_in(Place.HOME):
		_check(garden.wilds.count_of(kind.id) >= WildNodes.OF_EACH, "every day brings some %s" % kind.title)
	for kind in RawMaterial.all():
		_check(kind.is_from_hive or (kind.tool >= 0 and kind.least <= kind.most), "%s has a tool" % kind.title)
	_equal(garden.wilds.standing.size(), RawMaterial.found_in(Place.HOME).size() * WildNodes.OF_EACH + WildNodes.EXTRA, "there is room for all of them")
	var other := Garden.new()
	other.wilds.scatter(map, 4, 77)
	_check(other.wilds.standing.values()[0]["at"] != garden.wilds.standing.values()[0]["at"], "the next day they stand elsewhere")
	_check(not other.wilds.standing.keys().any(func(id: int) -> bool: return garden.wilds.standing.has(id)), "and none answers to an old name")
	var guest := Garden.from_dictionary(garden.to_dictionary())
	_equal(guest.wilds.standing, garden.wilds.standing, "guests see the same ones")
	_equal(guest.wilds.day, 3, "and know which day they are from")
	var id: int = garden.wilds.standing.keys()[0]
	var node := garden.wilds.standing[id].duplicate()
	var kind := RawMaterial.find(node["kind"])
	var wrong := Garden.Tool.HOE
	_check(garden.gather(id, wrong, node["at"]).is_empty(), "the hoe gathers nothing")
	_equal(garden.offer_node(id, wrong)["tool"], kind.tool, "the prompt names the right tool")
	_check(garden.gather(id, kind.tool, node["at"] + Vector2(9, 0)).is_empty(), "nobody gathers from afar")
	for i: int in node["left"]:
		guest.apply_patch(garden.gather(id, kind.tool, node["at"]))
	_check(garden.gather(id, kind.tool, node["at"]).is_empty(), "a used up node gives nothing more")
	_equal(garden.market.materials[kind.id], node["left"], "each use gives one")
	_equal(guest.market.materials, garden.market.materials, "materials are shared")
	_equal(guest.wilds.standing, garden.wilds.standing, "and the node is gone for guests too")
	var saved := Garden.from_dictionary(guest.to_dictionary())
	_equal(saved.market.materials, garden.market.materials, "materials are saved")
	var raw := garden.to_dictionary()
	raw.erase("wilds")
	raw["market"].erase("materials")
	raw["market"].erase("crafted")
	_check(Garden.from_dictionary(raw) != null and Garden.from_dictionary(raw).wilds.day == 0, "older saves open and wait for new nodes")
	raw["wilds"] = {"day": 1, "standing": {5: {"kind": "gold", "at": Vector2.ZERO, "left": 1}, 6: "log"}}
	_check(Garden.from_dictionary(raw).wilds.standing.is_empty(), "nonsense nodes are left out")


## What only one garden has, and the recipes that come with it.
func _test_special_materials() -> void:
	var special := RawMaterial.all().filter(func(kind: RawMaterial) -> bool: return kind.is_special())
	_equal(special.size(), 6, "six materials are not to be had everywhere")
	for kind: RawMaterial in special:
		_check(kind.is_from_hive or Place.find(kind.garden) != null, "%s comes from somewhere" % kind.title)
		var market := Market.new()
		var hidden := PieceKind.all().filter(func(piece: PieceKind) -> bool: return piece.craft.has(kind.id) and piece.friend == "")
		_check(hidden.size() >= 2, "%s is good for a few things" % kind.title)
		_check(not hidden.any(market.is_discovered), "nobody knows what to make of %s before finding any" % kind.title)
		market.materials[kind.id] = 1
		_check(hidden.all(market.is_discovered), "the first %s brings its recipes" % kind.title)
		_equal(market.recipes_brought_by(kind.id).size(), hidden.size(), "and says which")
		market.materials[kind.id] = 0
		var opened := Market.from_dictionary(market.to_dictionary())
		_check(hidden.all(opened.is_discovered), "they stay known when the %s is used up and the garden saved" % kind.title)
	var both := Market.new()
	both.materials = {"shells": 4, "beeswax": 1}
	_equal(both.recipes_brought_by("beeswax").size(), 14, "a shell lamp that is known already is not new")
	for place in Place.all():
		var wilds := WildNodes.new()
		wilds.scatter(place.map(), 5, 31)
		for kind: RawMaterial in special:
			_equal(wilds.count_of(kind.id), WildNodes.LOCAL if kind.garden == place.id else 0, "%s in %s" % [kind.title, place.title])
	var garden := Garden.new()
	garden.wilds.scatter(Place.find("alpine").map(), 5, 31)
	for id in garden.wilds.standing:
		var node := garden.wilds.standing[id]
		if node["kind"] == "wool":
			_check(garden.gather(id, Garden.Tool.BASKET, node["at"])["gathered"]["first"], "the first wool is news")
			_check(not garden.gather(id, Garden.Tool.BASKET, node["at"])["gathered"]["first"], "the second is not")
			break
	var raw := {"day": 1, "standing": {7: {"kind": "beeswax", "at": Vector2.ZERO, "left": 1}}}
	garden.wilds.restore(raw)
	_check(garden.wilds.standing.is_empty(), "wax never lies around in the grass")


func _test_crafting() -> void:
	var garden := Garden.new()
	var guest := Garden.from_dictionary(garden.to_dictionary())
	var at := Vector2i(7, 7)
	for kind in PieceKind.all():
		for material_id in kind.craft:
			_check((RawMaterial.find(material_id) or Species.find(material_id) or material_id in [PieceKind.ANY_FLOWER, PieceKind.ANY_HERB]) and kind.craft[material_id] > 0, "%s is made of real things" % kind.title)
	_check(garden.craft("log_stool").is_empty(), "nothing is made out of nothing")
	_check(garden.craft("bloom_bunny").is_empty() and garden.craft("tap").is_empty(), "only recipes can be crafted")
	_check(garden.build("log_stool", at, at).is_empty(), "a stool has to be crafted first")
	garden.market.materials = {"wood": 7}
	guest.apply_patch(garden.craft("log_stool"))
	_equal([guest.market.materials["wood"], guest.market.crafted], [4, {"log_stool": 1}], "wood becomes a stool")
	_equal(Garden.from_dictionary(guest.to_dictionary()).market.crafted, {"log_stool": 1}, "and is saved")
	guest.apply_patch(garden.build("log_stool", at, at))
	_equal(guest.market.crafted, {}, "placing it takes it out of the inventory")
	_equal(guest.market.coins, Market.START_COINS, "for no coins")
	_check(garden.build("log_stool", at + Vector2i(2, 0), at + Vector2i(2, 0)).is_empty(), "there was only one")
	var stool := garden.layout.free_at(MapData.area_middle(Rect2i(at, Vector2i.ONE)))
	garden = Garden.from_dictionary(garden.to_dictionary())
	guest.apply_patch(garden.take_back(stool))
	_equal(guest.market.crafted, {"log_stool": 1}, "taking it back puts it in the inventory, even after loading")
	# Two crafted pickets and two bought ones.
	garden.craft("picket_fence")
	garden.craft("picket_fence")
	var pickets := PieceKind.find("picket_fence")
	var from := MapData.area_middle(Rect2i(at, Vector2i.ONE))
	_equal(garden.decor_cost(pickets, 4), 2 * pickets.cost, "coins pay only for what was not crafted")
	var fence := garden.decorate("picket_fence", from, from + Vector3(6.4, 0, 0), 0.0, false)
	_equal([garden.market.coins, garden.market.crafted], [Market.START_COINS - 2 * pickets.cost, {"log_stool": 1}], "a fence uses crafted pickets first")
	for id: int in fence["pieces"]:
		garden.take_back(id)
	_equal([garden.market.coins, garden.market.crafted["picket_fence"]], [Market.START_COINS, 2], "and each goes back where it came from")


## Moves and turns a bed with everything in it, there and back.
func _test_moving() -> void:
	var garden := _prepared_garden()
	_sow(garden, BED, "radish")
	_sow(garden, BED + Vector2(5, 3) / 2.0, "tomato")
	garden.use(Garden.Tool.SHOVEL, BED + Vector2(4.5, 0.5))
	garden.build("stake", FIRST + Vector2i(3, 2), FIRST + Vector2i(3, 2))
	garden.soil[FIRST + Vector2i(5, 0)]["nutrients"] = 0.5
	var stake := garden.layout.piece_at(PieceKind.Layer.SUPPORT, FIRST + Vector2i(2, 1))
	_check(stake != 0, "a stake settles around its tomato")
	_equal(garden.propped_spot(garden.layout.area_of(stake), PieceKind.find("stake")), BED + Vector2(2.5, 1.5), "right at its stem")
	var bed := garden.layout.bed_at(FIRST)
	var guest := Garden.from_dictionary(garden.to_dictionary())
	_check(garden.move_piece(bed, Vector2i(17, 0), true).size() > 0, "a bed can be turned and moved")
	_equal(garden.layout.area_of(bed), Rect2i(15, 0, 3, 6), "and slides back onto the lawn")
	_equal(garden.plant_at(Vector2(17.75, 0.25)) != 0, true, "its corner radish is now at the other corner")
	_equal(garden.plant_at(Vector2(16.25, 2.75)) != 0, true, "the tomato moved too")
	_equal(garden.layout.area_of(stake), Rect2i(16, 2, 1, 1), "with its stake")
	_equal(garden.holes.values(), [Vector2(17.25, 4.75)], "and the hole beside them")
	_equal(garden.soil[Vector2i(17, 5)]["nutrients"], 0.5, "and its soil")
	for i in 3:
		guest.apply_patch(garden.move_piece(bed, FIRST, true))
	guest = Garden.from_dictionary(garden.to_dictionary())
	guest.apply_patch(garden.move_piece(bed, FIRST + Vector2i(1, 1), false))
	_equal(_shared_part(guest), _shared_part(garden), "guests see the move, even onto its old place")
	garden.build("basic_bed", Vector2i(0, 8), Vector2i(1, 9))
	_check(garden.move_piece(garden.layout.bed_at(Vector2i(0, 8)), FIRST + Vector2i(1, 1), false).is_empty(), "beds cannot be stacked")


func _shared_part(garden: Garden) -> Dictionary:
	return {"pieces": garden.layout.pieces, "soil": garden.soil, "holes": garden.holes, "plants": garden.plants}


func _test_water() -> void:
	var garden := _rich_garden()
	garden.build("sprinkler", Vector2i(8, 6), Vector2i(8, 6))
	garden.build("tap", Vector2i(12, 7), Vector2i(12, 7))
	garden.build("hose", Vector2i(9, 6), Vector2i(10, 6))
	_equal(garden.layout.running_sprinklers().size(), 0, "a sprinkler needs a whole hose")
	var patch := garden.build("hose", Vector2i(11, 6), Vector2i(12, 6))
	_equal(garden.layout.running_sprinklers().size(), 1, "and runs once joined to a tap")
	_check(patch["soil"].size() > 0, "it waters straight away")
	_equal(garden.soil[Vector2i(8, 4)]["moisture"], Garden.SPRINKLED, "as far as two squares")
	_equal(garden.soil[Vector2i(8, 3)]["moisture"], Garden.START_MOISTURE, "and no further")
	var report := garden.pass_night(DayWeather.usual(MILD_DAY), DayWeather.usual(MILD_DAY + 1))
	_check(report["sprinkled"] > 0, "and again each morning")
	var rain := DayWeather.usual(MILD_DAY)
	rain.kind = DayWeather.Kind.RAIN
	_equal(garden.pass_night(DayWeather.usual(MILD_DAY), rain)["sprinkled"], 0, "but not on a rainy one")


func _test_beds_and_covers() -> void:
	var gardens: Dictionary[String, Garden] = {}
	for kind: String in ["basic_bed", "raised_bed", "metal_bed"]:
		var garden := _rich_garden()
		garden.build("basic_bed", Vector2i.ZERO, Vector2i.ZERO)
		garden.take_back(garden.layout.bed_at(FIRST))
		garden.take_back(garden.layout.bed_at(Vector2i.ZERO))
		garden.build(kind, FIRST, FIRST + Vector2i(1, 1))
		_water_all(garden)
		_sow(garden, BED, "lettuce")
		garden.plants.values()[0]["growth"] = 4.0
		gardens[kind] = garden
	var cool := DayWeather.usual(1)
	cool.high = 50.0
	var hot := DayWeather.usual(45)
	hot.high = 90.0
	_equal(gardens["raised_bed"].high_for(1, cool), 54.0, "raised beds are warmer in spring")
	_equal(gardens["metal_bed"].high_for(1, cool), 57.0, "metal ones more so")
	_equal(gardens["metal_bed"].high_for(1, hot), 95.0, "but they overheat")
	var rain := DayWeather.usual(MILD_DAY)
	rain.kind = DayWeather.Kind.RAIN
	for kind in gardens:
		for i in 2:
			gardens[kind].pass_night(rain, rain)
	_check(gardens["basic_bed"].is_soggy(1), "two days of rain make a basic bed soggy")
	_check(not gardens["raised_bed"].is_soggy(1), "but a raised bed drains")
	gardens["basic_bed"].pass_night(DayWeather.usual(MILD_DAY), rain)
	_check(not gardens["basic_bed"].is_soggy(1), "and a dry day puts it right")

	var garden := gardens["basic_bed"]
	var hail := DayWeather.usual(MILD_DAY)
	hail.kind = DayWeather.Kind.HAIL
	_check(garden.fears_hail(1, hail), "hail hurts an open bed")
	garden.build("hail_net", FIRST, FIRST)
	_check(not garden.fears_hail(1, hail), "netting stops it")
	garden.take_back(garden.layout.piece_at(PieceKind.Layer.COVER, FIRST))
	var frost := DayWeather.usual(MILD_DAY)
	frost.low = 25.0
	_check(garden.fears_frost(1, frost), "a cold night nips lettuce")
	garden.build("frost_cloth", FIRST, FIRST)
	_check(not garden.fears_frost(1, frost), "unless it has a frost cloth")
	_check(garden.light_for(1, frost) < 0.9, "which costs a little light")
	garden.take_back(garden.layout.piece_at(PieceKind.Layer.COVER, FIRST))
	garden.build("shade_cloth", FIRST, FIRST)
	_equal(garden.high_for(1, hot), 80.0, "shade cools a hot day")


func _test_supports() -> void:
	var garden := _prepared_garden()
	_sow(garden, BED, "pea")
	garden.plants[1]["growth"] = 12.0
	var wind := DayWeather.usual(MILD_DAY)
	wind.kind = DayWeather.Kind.WIND
	_check(garden.lacks_support(1), "peas want something to climb")
	_check(GardenWords.plant_tip(garden, 1, DayWeather.usual(MILD_DAY)).contains("a trellis"), "and say so")
	_equal(garden.pass_night(wind, wind)["bent"], {"pea": 1}, "wind bends them without it")
	garden.build("cage", FIRST, FIRST)
	_check(garden.lacks_support(1), "a cage is no use to peas")
	garden.take_back(garden.layout.piece_at(PieceKind.Layer.SUPPORT, FIRST))
	garden.build("trellis", FIRST, FIRST)
	_check(not garden.lacks_support(1), "a trellis is")
	_equal(garden.pass_night(wind, wind)["bent"], {}, "then wind does no harm")
	_equal(garden.plants[1]["bent"], 0, "and they stand up again")
	garden.build("cage", FIRST + Vector2i(3, 1), FIRST + Vector2i(3, 1))
	_sow(garden, BED + Vector2(3.3, 1.1), "tomato")
	var tomato := garden.plant_at(BED + Vector2(3.3, 1.1))
	garden.plants[tomato]["growth"] = 20.0
	_check(not garden.lacks_support(tomato), "a tomato planted at a waiting cage is held up")

	# A garden from before there was building, with one bed counted from its own corner.
	var ground := []
	for i in 18:
		ground.append({"ground": 2, "moisture": 0.5, "nutrients": 0.4 if i == 7 else 0.8})
	var raw := {"soil": ground, "stores": {}, "next_id": 3, "rained": 0.0, "plants": {
		1: {"species": "pea", "slot": Vector2i(3, 2), "growth": 12.0, "stress": 0, "care": 1.0, "nights": 1, "ripe_nights": 0, "picked": 0, "by": 1},
		2: {"species": "tomato", "slot": Vector2i(8, 2), "growth": 20.0, "stress": 0, "care": 1.0, "nights": 1, "ripe_nights": 0, "picked": 0, "by": 1},
	}}
	var old := Garden.from_dictionary(raw)
	_check(old != null, "a one-bed save opens")
	if old:
		_equal(old.plants[1]["spot"], BED + Vector2(3, 2) / 2.0, "its plants keep their places")
		_equal(old.soil[FIRST + Vector2i(1, 1)]["nutrients"], 0.4, "and so does its soil")
		_check(not old.lacks_support(1) and not old.lacks_support(2), "its climbers keep their supports")


func _test_selling() -> void:
	var market := Market.new()
	var radish := Species.find("radish")
	market.put_in_basket(radish, 20, 1.0)
	_equal(market.quote("radish", 1), radish.price, "good care earns the full price")
	var all := market.quote("radish", 20)
	_check(all < radish.price * 20 and all > radish.price * 15, "selling many lowers the price a little: %d" % all)
	market.trade("sell", "radish", 5)
	market.trade("sell", "radish", 15)
	_check(absi(market.coins - Market.START_COINS - all) <= 1, "in parts or all at once, it comes to the same")
	_equal(market.trade("sell", "radish", 1), "", "nothing left to sell")
	market.put_in_basket(radish, 1, 1.0)
	_check(market.quote("radish", 1) < radish.price, "the price stays down for a while")
	for night in 5:
		market.pass_night(2 + night, [])
	_equal(market.quote("radish", 1), radish.price, "and is back within days")
	market = Market.new()
	market.put_in_basket(radish, 1, 0.0)
	_equal(market.quote("radish", 1), radish.price / 2, "even the poorest radish earns half")
	_equal(market.trade("sell", "radish", -3), "", "nobody sells less than nothing")
	_equal(market.trade("sell", "nonsense", 1), "", "or things that do not exist")


func _test_shopping() -> void:
	var garden := Garden.new()
	var market := garden.market
	_equal(market.coins, Market.START_COINS, "a new garden has a few coins")
	market.trade("seeds", "pea", 1)
	_equal(market.seeds.get("pea"), Species.find("pea").packet_seeds, "peas come by the packet")
	_equal(market.trade("seeds", "tomato", 1), "", "tomatoes are not in stock yet")
	market.put_in_basket(Species.find("radish"), 100, 1.0)
	_check(not market.is_unlocked(Species.find("tomato")), "one big picking is still one picking")
	market.pickings = Species.find("tomato").unlock_after
	market.coins = 0
	_equal(market.trade("seeds", "tomato", 1), "", "and cannot be had for nothing")
	market.coins = 100
	_check(market.trade("seeds", "tomato", 1) != "", "but can after a few harvests")

	market.seeds.assign({"radish": 1})
	_sow(garden, BED, "radish")
	_equal(market.seeds["radish"], 0, "planting takes a seed")
	_check(_sow(garden, BED + Vector2(1, 0) / 2.0, "radish").is_empty() or market.seeds["radish"] < 0, "and there has to be one")
	garden.use(Garden.Tool.SHOVEL, BED)
	_equal(market.seeds["radish"], 1, "a seed dug up goes back in the packet")

	market.seeds.clear()
	market.stores.clear()
	market.coins = 3
	var report := garden.pass_night(DayWeather.usual(MILD_DAY), DayWeather.usual(MILD_DAY + 1))
	_check(report["rescued"] and market.seeds["radish"] > 0, "someone with nothing at all finds seeds at the door")
	_check(not garden.pass_night(DayWeather.usual(MILD_DAY), DayWeather.usual(MILD_DAY + 1))["rescued"], "but only when it is needed")


func _test_better_tools() -> void:
	var garden := _rich_garden()
	var middle := Vector2(FIRST) + Vector2(3.0, 1.5)
	garden.use(Garden.Tool.SHOVEL, middle, "radish", 1, 9)
	_equal(garden.holes.size(), 1, "the first shovel digs one hole, whatever is asked")
	garden.trade("upgrade", "shovel", 1)
	_check(garden.trade("upgrade", "shovel", 1).is_empty(), "pressing twice does not buy the next one")
	garden.use(Garden.Tool.HOE, middle)
	garden.use(Garden.Tool.SHOVEL, middle, "radish", 1, 4)
	_equal(garden.holes.size(), 4, "a broad spade digs four holes")
	var radish := Species.find("radish")
	for hole in garden.holes.values():
		_check(not garden.is_hole_cramped(hole, radish), "spaced for the seeds in hand")
	garden = _rich_garden()
	for level in [1, 2]:
		garden.trade("upgrade", "shovel", level)
	_check(garden.trade("upgrade", "shovel", 3).is_empty(), "there is none better")
	garden.use(Garden.Tool.SHOVEL, middle, "radish", 1, 1)
	_equal(garden.holes.size(), 1, "the best spade can still dig a single hole")
	garden.use(Garden.Tool.HOE, middle)
	garden.use(Garden.Tool.SHOVEL, middle, "lettuce", 1, 9)
	_equal(garden.holes.size(), 9, "or nine")
	garden.use(Garden.Tool.HOE, middle)
	garden.holes.clear()
	garden.use(Garden.Tool.SHOVEL, BED, "lettuce", 1, 9)
	_equal(garden.holes.size(), 9, "the block slides to fit into a corner")
	for hole in garden.holes.values():
		_check(garden.has_spot(hole), "and never beyond the bed")

	garden = _prepared_garden()
	for tool: String in ["trowel", "basket", "can"]:
		garden.trade("upgrade", tool, 1)
	for i in 4:
		garden.use(Garden.Tool.SHOVEL, BED + Vector2(i * 0.51, 0.0), "radish")
	garden.use(Garden.Tool.TROWEL, BED + Vector2(0.75, 0.0), "radish")
	_equal(garden.plants.size(), 4, "a dibber plants every hole close by")
	for plant in garden.plants.values():
		plant["growth"] = 9.0
	garden.use(Garden.Tool.BASKET, BED + Vector2(0.51, 0.0))
	_equal(garden.market.count_of("radish"), 3, "a wide basket picks those within reach")
	for square in garden.soil.values():
		square["moisture"] = 0.0
	garden.use(Garden.Tool.CAN, BED)
	_check(garden.soil[FIRST]["moisture"] > 0.0 and garden.soil.size() == 18, "a wide can stays inside the bed")
	var before := garden.plants.size()
	garden.market.seeds["pea"] = 2
	garden.use(Garden.Tool.TROWEL, BED + Vector2(0.51, 0.0), "pea")
	_equal(garden.plants.size(), before + 2, "a dibber plants only as many seeds as there are")


func _test_costs() -> void:
	var garden := Garden.new()
	var basic := PieceKind.find("basic_bed")
	garden.market.coins = basic.cost * 4
	_check(garden.build("basic_bed", Vector2i.ZERO, Vector2i(2, 1)).is_empty(), "a bed has to be paid for")
	_check(garden.why_not_build(basic, Vector2i.ZERO, Vector2i(2, 1)).contains("costs"), "and the prompt says so")
	garden.build("basic_bed", Vector2i.ZERO, Vector2i.ONE)
	_equal(garden.market.coins, 0, "it costs its squares")
	garden.move_piece(garden.layout.bed_at(Vector2i.ZERO), Vector2i(0, 8), false)
	_equal(garden.market.coins, 0, "moving is free")
	garden.market.coins = 1000
	var bed := garden.layout.bed_at(Vector2i(0, 8))
	garden.build("hail_net", Vector2i(0, 8), Vector2i(0, 8))
	garden.build("metal_bed", Vector2i(0, 8), Vector2i(0, 8))
	garden.build("basic_bed", Vector2i(0, 8), Vector2i(0, 8))
	garden.build("raised_bed", Vector2i(0, 8), Vector2i(0, 8))
	garden.take_back(bed)
	_equal(garden.market.coins, 1000 + basic.cost * 4, "all of it comes back, however often it was rebuilt")
	garden.build("gravel", Vector2i(0, 7), Vector2i(3, 7))
	garden.build("brick", Vector2i(0, 7), Vector2i(3, 7))
	_equal(garden.market.coins, 1000 + basic.cost * 4 - PieceKind.find("brick").cost * 4, "a path laid over another pays for the first")
	var before := garden.market.coins
	garden.take_back(garden.layout.bed_at(FIRST))
	_equal(garden.market.coins, before, "the first bed was a gift, so it returns nothing")


func _test_first_days() -> void:
	var garden := Garden.new()
	var first := garden.first_days
	var market := garden.market
	var bramble: Vector2 = Place.here.map().stalls.bramble
	var guest := Garden.from_dictionary(garden.to_dictionary())
	_check(first.take("pull", 1, Vector2.ZERO, market, false).is_empty(), "no distant radishes")
	guest.apply_patch(first.take("pull", 1, first.PLANTER, market, false))
	_equal(guest.market.count_of("radish"), 2, "friends see both inherited radishes")
	_check(guest.first_days.pulled and first.take("pull", 1, first.PLANTER, market, false).is_empty(), "planter pays once")
	garden.trade("sell", "radish", 2)
	_equal(market.coins, Market.START_COINS + 20, "inherited produce can be sold")
	_check(market.harvested.is_empty() and market.pickings == 0, "no early unlocks")
	_equal(GuideCard.step_of(garden, 1, Vector3(0, 0, 30)), 0, "finding the planter first preserves the lesson")
	_check(not first.take("pot", 1, bramble, market, false).is_empty(), "free pot even with an empty basket")
	_check(first.take("pot", 1, bramble, market, false).is_empty(), "one pot per save")
	_check(first.take("lift", 1, first.PACKET, market, false).is_empty(), "packet waits for morning")
	_check(first.take("cut", 2, first.POT, market, true).is_empty(), "let the cress grow")
	var before: int = market.seeds.get("pansy", 0)
	guest.apply_patch(first.take("lift", 2, first.PACKET, market, false))
	_equal(guest.market.seeds.pansy, before + 1, "one pansy even without meeting Clover")
	_equal(market.clover_days, 0, "packet leaves friendship alone")
	_check(first.take("cut", 3, first.POT, market, false).is_empty(), "cress needs shears")
	guest.apply_patch(first.take("cut", 3, first.POT, market, true))
	_check(guest.first_days.cut and not guest.first_days.shared, "cutting can be kept")
	garden.current_day = 3
	var loaded := Garden.from_dictionary(garden.to_dictionary())
	_check(loaded.first_days.take("cut", 3, first.POT, loaded.market, true).is_empty(), "can't cut again after reload")
	_check(not loaded.first_days.take("share", 5, bramble, loaded.market, false).is_empty(), "Bramble accepts a late cutting")
	_check(loaded.market.picnic.is_empty(), "sandwiches leave recipe slots free")
	_check(loaded.first_days.take("share", 5, bramble, loaded.market, false).is_empty(), "can't share twice")
	var skipped := Garden.new()
	_check(skipped.first_days.has_pot(2), "pot delivered if market skipped")
	_check(not skipped.first_days.take("cut", 3, first.POT, skipped.market, true).is_empty(), "no earlier tasks required")
	var legacy := garden.to_dictionary()
	legacy.erase("first_days")
	legacy.today = 20
	_check(not Garden.from_dictionary(legacy).first_days.enabled, "no new starter rewards in established gardens")


func _test_first_week() -> void:
	var map := Place.here.map()
	var garden := Garden.new()
	var first := garden.first_days
	var market := garden.market
	var guest := Garden.new()
	var stall: Vector2 = map.stalls.bramble
	_check(first.watch_pond(3, map.fishing_bank, map).is_empty(), "wait until spring 4 for the pond")
	_check(first.watch_pond(4, Vector2.ZERO, map).is_empty(), "the fish waits for a visitor")
	guest.apply_patch(first.watch_pond(4, map.fishing_bank, map))
	_check(guest.first_days.splash and market.fish_records.is_empty(), "watching is shared but counts as no catch")
	_check(first.watch_pond(4, map.fishing_bank, map).is_empty(), "only one leap")
	_check(first.clue(5, 1).contains("Mole Road") and not first.clue(5, 1).contains("cottage"), "only unvisited flags")
	_check(first.clue(5, GardenCalendar.ALL_STOPS).contains("Decor"), "hint for the unlocked bunny")
	_check(first.take("kit", 5, first.KIT, market, false).is_empty(), "perch project waits until spring 6")
	_check(first.take("pond", 6, first.SITES.pond, market, false).is_empty(), "need the kit")
	guest.apply_patch(first.take("kit", 6, first.KIT, market, false))
	_check(guest.first_days.kit, "group shares Burdock's kit")
	_check(first.take("pond", 6, first.KIT, market, false).is_empty(), "walk to the stake")
	guest.apply_patch(first.take("pond", 6, first.SITES.pond, market, false))
	_equal(guest.first_days.perch, "pond", "pond perch appears")
	_equal(first.nearby(6, first.SITES.pond, false), "call", "installed perch can call Clover")
	guest.apply_patch(first.take("cottage", 9, first.SITES.cottage, market, false))
	_equal(guest.first_days.perch, "cottage", "late relocation")
	_equal(market.coins, Market.START_COINS, "perch and move cost nothing")
	_check(first.tea("friends", 6, stall, market, true).is_empty(), "tea waits until spring 7")
	_check(first.tea("friends", 7, map.fishing_bank, market, true).is_empty(), "toast at the stall")
	market.add_produce("radish", 2, 1.0)
	market.requests["pip"] = {"species": "radish", "count": 2}
	_check(first.tea("bring/radish", 7, stall, market, true).is_empty(), "never spend promised produce")
	market.requests.clear()
	_check(first.tea("bring/radish", 7, stall, market, false).is_empty(), "respect guest trade limits")
	guest.apply_patch(first.tea("bring/radish", 7, stall, market, true))
	_check(first.tea("bring/radish", 7, stall, market, true).is_empty(), "share only once")
	_equal(guest.market.count_of("radish"), 1, "one crop leaves the basket")
	guest.apply_patch(first.tea("garden", 7, stall, market, true))
	_check(first.tea("friends", 7, stall, market, true).is_empty(), "one toast per group")
	garden.current_day = 7
	var late := Garden.from_dictionary(garden.to_dictionary())
	_equal(late.first_days.snapshot(), first.snapshot(), "week survives reload and late join")
	_check(late.market.picnic.is_empty(), "paid recipe slots stay separate")
	var skipped := Garden.new()
	_check(skipped.first_days.memory().contains("moved in"), "Bramble remembers a quiet week")
	_check(not skipped.first_days.tea("friends", 12, stall, skipped.market, false).is_empty(), "free late tea without earlier tasks")


func _test_stories() -> void:
	const Stories := preload("res://src/garden/neighbor_stories.gd")
	var map := Place.here.map()
	var market := Market.new()
	var guest := Garden.new()
	for who: String in Stories.TALES:
		var stall := Vector2(map.stalls[who])
		var item := Vector2(map.keepsakes[who])
		_check(Stories.advance(market, who, 1, item, map).is_empty(), "meet the neighbor before searching")
		_check(Stories.advance(market, who, 0, item, map).is_empty(), "no starting stories from afar")
		guest.apply_patch(Stories.advance(market, who, 0, stall, map))
		_equal(guest.market.stories[who], Stories.SEARCH, "a guest gets the clue")
		_check(Stories.advance(market, who, 1, stall, map).is_empty(), "finds require exploration")
		guest.apply_patch(Stories.advance(market, who, 1, item, map))
		_check(Stories.advance(market, who, 1, item, map).is_empty(), "no duplicate finds")
		market = Market.from_dictionary(market.to_dictionary())
		_equal(market.stories[who], Stories.RETURN, "return clue survives reload")
		guest.apply_patch(Stories.advance(market, who, 2, stall, map))
		_check(Stories.advance(market, who, 3, stall, map).is_empty(), "completed stories do not restart")
	_equal(Stories.restored(guest.market.stories), 4, "each neighbor restores one part")
	var saved := guest.market.to_dictionary()
	saved.stories = {"bramble": 99, "pip": 2, "unknown": 3, "wren": -2}
	_equal(Market.from_dictionary(saved).stories, {"pip": 2}, "skip invalid story stages")
	saved.erase("stories")
	_check(Market.from_dictionary(saved).stories.is_empty(), "older saves start at the opening")


func _test_honey() -> void:
	var square := Vector2i(7, 7)
	var garden := Garden.new()
	var id := garden.layout.next_id
	garden.build("beehive", square, square)
	_equal(garden.market.coins, 56, "a hive costs 24 coins")
	var feet := MapData.area_middle(Rect2i(square, Vector2i.ONE))
	for day in [26, 27]:
		garden.pass_night(DayWeather.usual(day), DayWeather.usual(day + 1))
	_check(garden.bottle_honey(id, Vector2(feet.x, feet.z)).is_empty(), "no half-filled jars")
	garden = Garden.from_dictionary(garden.to_dictionary())
	_equal(garden.layout.pieces[id].comb, 2, "partial comb survives a save")
	var report := garden.pass_night(DayWeather.usual(28), DayWeather.usual(29))
	_equal(report.honey, 1, "one full hive in the morning")
	_equal(garden._fill_hives(29), 0, "full hives wait for bottling")
	_check(garden.take_back(id).is_empty(), "taking back a full hive cannot discard its crop")
	square += Vector2i.RIGHT * 2
	garden.arrange(id, MapData.area_middle(Rect2i(square, Vector2i.ONE)), 0.0)
	_equal(garden.layout.pieces[id].honey, "clover", "moving a hive preserves spring honey into summer")
	_check(garden.bottle_honey(id, Vector2(feet.x, feet.z)).is_empty(), "cannot bottle from the old square")
	feet = MapData.area_middle(Rect2i(square, Vector2i.ONE))
	var guest := Garden.from_dictionary(garden.to_dictionary())
	var patch := garden.bottle_honey(id, Vector2(feet.x, feet.z))
	_equal([garden.market.materials.get("beeswax"), patch["first_wax"]], [2, true], "a little wax comes with the honey")
	guest.apply_patch(patch)
	_equal(guest.market.jars, {"clover": 1}, "shared jar")
	_check(not guest.layout.pieces[id].has("comb"), "guest sees an empty comb")
	_check(garden.bottle_honey(id, Vector2(feet.x, feet.z)).is_empty(), "a second gardener cannot bottle twice")
	var market := Market.from_dictionary(garden.market.to_dictionary())
	var before := market.coins
	for count in [-1, 0, 2]:
		_equal(market.trade("honey", "clover", count), "", "invalid sale is ignored")
	_equal(market.trade("honey", "unknown", 1), "", "no unknown jars")
	_equal(Market.dealer("honey", "clover"), "bramble", "Bramble buys jars")
	_check(market.trade("honey", "clover", 1) != "", "sell a jar")
	_equal(market.coins, before + 5, "honey sale adds to the purse")
	_equal(market.earned, 5, "income includes honey")
	_equal(market.jars.clover, 0, "sold the last jar")
	var old := market.to_dictionary()
	old.erase("jars")
	_check(Market.from_dictionary(old).jars.is_empty(), "old gardens start with no jars")
	old.jars = {"clover": -1, "unknown": 2, "spice": 3}
	_equal(Market.from_dictionary(old).jars, {"spice": 3}, "skip bad balances")
	var raw := garden.to_dictionary()
	raw.pieces[id].comb = 3
	_check(Garden.from_dictionary(raw) == null, "reject a full hive missing its flavor")
	for season in 4:
		var blooming := _prepared_garden()
		var hive := blooming.layout.next_id
		blooming.build("beehive", square, square)
		_sow(blooming, BED, "calendula")
		blooming.plants[blooming.plant_at(BED)].growth = Species.find("calendula").days
		var day := 1 + season * 28
		blooming._fill_hives(day)
		_equal(blooming.layout.pieces[hive].comb, 2, "flowers help bees fill a comb")
		blooming._fill_hives(day + 1)
		_equal(blooming.layout.pieces[hive].honey, Market.HONEY.keys()[season], "seasonal variety")


func _test_visitors() -> void:
	var garden := _prepared_garden()
	garden.market = Market.new()
	var spot := Vector2i(8, 6)
	var mild := DayWeather.usual(MILD_DAY)
	mild.high = 68.0
	mild.kind = DayWeather.Kind.SUN
	var tomorrow := DayWeather.usual(MILD_DAY + 1)
	tomorrow.high = 68.0
	tomorrow.kind = DayWeather.Kind.SUN
	_check(garden.visitor_spots(mild).is_empty(), "no invitations on an empty lawn")
	garden.build("bee_hotel", spot, spot)
	garden.build("butterfly_dish", spot + Vector2i.RIGHT, spot + Vector2i.RIGHT)
	_equal(garden.market.coins, 52, "both shelters fit the starting purse")
	for weather in [DayWeather.Kind.RAIN, DayWeather.Kind.STORM, DayWeather.Kind.WIND]:
		tomorrow.kind = weather
		_check(garden.visitor_spots(tomorrow).is_empty(), "shelters wait for a fine day")
	tomorrow.kind = DayWeather.Kind.SUN
	tomorrow.high = 55.0
	_check(garden.visitor_spots(tomorrow).is_empty(), "too cold to fly")
	tomorrow.high = 68.0
	var report := garden.pass_night(mild, tomorrow)
	_equal(report["visitors"], ["bee_hotel"], "only a bee comes before bloom")
	_check(garden.market.portraits.is_empty(), "a seed gift alone does not record a portrait")
	var legacy := garden.market.to_dictionary()
	legacy.erase("portraits")
	_check(Market.from_dictionary(legacy).portraits.has("bee_hotel"), "old visitor records survive the change")
	_check(garden.photograph_visitor("bee_hotel", 3.01).is_empty(), "shelter bees need a close-up too")
	_check(garden.photograph_visitor("bee_hotel", 2.0).has("portrait"), "a close visitor photo fills the journal")
	_check(garden.photograph_visitor("bee_hotel", 2.0).is_empty(), "only the first visitor portrait counts")
	_check("calendula" in GardenWords.morning_notes(report, garden, tomorrow)[0], "Pip names the flower gift")
	var packet := Species.find("calendula").packet_seeds
	_equal(garden.market.seeds.get("calendula"), packet, "first visitor earns a packet")
	_sow(garden, BED, "calendula")
	_equal(garden.market.seeds.get("calendula"), packet - 1, "the gift can be sown before Pip sells it")
	_check(not garden.visitor_spots(mild).has("butterfly_dish"), "a seed is not a blossom")
	const Visitors := preload("res://src/world/visitors.gd")
	_check(Visitors.blossoms(garden).is_empty(), "bees skip seedlings")
	garden.plants[garden.plant_at(BED)]["growth"] = Species.find("calendula").days
	_check(GardenView.top_of(garden, garden.plant_at(BED)) in Visitors.blossoms(garden), "bees rest on a blooming calendula")
	var saved := Garden.from_dictionary(garden.to_dictionary())
	_equal(saved.visitor_spots(mild), garden.visitor_spots(mild), "the same shelters appear on a guest")
	_check(saved.market.portraits.has("bee_hotel"), "visitor portraits survive a reload")
	report = saved.pass_night(mild, tomorrow)
	_equal(report["visitors"], ["butterfly_dish"], "a blooming calendula attracts a butterfly")
	_equal(saved.market.seeds.get("zinnia"), Species.find("zinnia").packet_seeds, "butterflies earn zinnia seeds")
	_equal(saved.market.seeds.get("calendula"), packet - 1, "no repeat gift after loading")
	_check(saved.pass_night(mild, tomorrow)["visitors"].is_empty(), "both first visits are recorded")
	var older := saved.market.to_dictionary()
	older.erase("visits")
	_check(Market.from_dictionary(older).visits.is_empty(), "older saves start with a blank wildlife page")


func _test_woodland_visitors() -> void:
	var garden := Garden.new()
	var at := Vector2i(8, 6)
	for habitat in ["pond", "ladybug_logs", "birdhouse"]:
		garden.build(habitat, at, at)
		at.x += 1
	var day := DayWeather.new()
	day.high = 68.0
	var report := garden.pass_night(day, day)
	_equal(report["visitors"].size(), 3, "the pond, logs and birdhouse all welcome visitors")
	for seed in ["dill", "pansy", "sunflower"]:
		_equal(garden.market.seeds.get(seed), Species.find(seed).packet_seeds, "a first visit earns " + seed)
	day.kind = DayWeather.Kind.RAIN
	_equal(garden.visitor_spots(day).keys(), ["pond", "birdhouse"], "the frog likes rain")
	day.high = 50.0
	_equal(garden.visitor_spots(day).keys(), ["birdhouse"], "the robin stays in cooler weather")
	day.kind = DayWeather.Kind.HAIL
	_check(garden.visitor_spots(day).is_empty(), "everyone shelters in hail")
	day.kind = DayWeather.Kind.SUN
	day.high = 68.0
	var logs := garden.visitor_spots(day)["ladybug_logs"]
	garden.take_back(logs)
	_check(not garden.visitor_spots(day).has("ladybug_logs"), "taking back the logs removes the stop")
	_check(garden.market.visits.has("ladybug_logs"), "the journal remembers a departed guest")


func _test_pollination() -> void:
	var garden := _prepared_garden()
	var at := Vector2i(8, 6)
	var day := DayWeather.usual(MILD_DAY)
	day.kind = DayWeather.Kind.SUN
	day.high = 76
	day.low = 58
	var rain := DayWeather.usual(MILD_DAY + 1)
	rain.kind = DayWeather.Kind.RAIN
	var crop := Species.find("cucumber")
	_sow(garden, BED, crop.id)
	var id := garden.plant_at(BED)
	garden.plants[id]["growth"] = crop.days - 1.5
	_equal(garden.stage_of(id), Garden.Stage.FLOWERING, "the cucumber is flowering")
	var bare := Garden.from_dictionary(garden.to_dictionary())
	bare.pass_night(day, day)
	_equal(bare.yield_of(id), crop.amount, "no bee hotel leaves the normal harvest intact")
	garden.build("bee_hotel", at, at)
	var covered := Garden.from_dictionary(garden.to_dictionary())
	covered.build("hail_net", FIRST, FIRST)
	covered.pass_night(day, day)
	_equal(covered.yield_of(id), crop.amount, "a net keeps bees out")
	var wet := Garden.from_dictionary(garden.to_dictionary())
	wet.pass_night(rain, day)
	_equal(wet.yield_of(id), crop.amount, "tomorrow's sun cannot pollinate in today's rain")
	var report := garden.pass_night(day, rain)
	_equal(report["pollinated"], {"cucumber": 1}, "bees visit before tomorrow's rain")
	var saved := Garden.from_dictionary(garden.to_dictionary())
	_equal(saved.yield_of(id), crop.amount + 1, "pollination survives a save")
	_check(saved.pass_night(day, day)["pollinated"].is_empty(), "no second bonus on the same bloom")
	saved.plants[id]["growth"] = crop.days
	saved.use(crop.harvest_tool, BED, crop.id)
	_equal(saved.market.count_of(crop.id), crop.amount + 1, "the bonus reaches the basket once")
	_equal(saved.yield_of(id), crop.amount, "regrowth needs another visit")


## A fine day in the middle of the warm months.
func _fine_day() -> DayWeather:
	var day := DayWeather.usual(MILD_DAY)
	day.kind = DayWeather.Kind.SUN
	day.high = 76
	day.low = 58
	return day


## Puts a plant in the ground at once, this many days from its harvest.
func _put_flowering(garden: Garden, id: int, species_id: String, spot: Vector2, left := 2.5) -> void:
	garden._put_plant(id, {"species": species_id, "spot": spot,
		"growth": Species.find(species_id).days - left, "luck": 0.0}.merged(Garden.NEW_PLANT))
	garden._next_id = maxi(garden._next_id, id + 1)


func _level(garden: Garden, id: int, visited := true) -> int:
	return Garden.Pollination.level_for(garden, id, Garden.Pollination.blooms(garden, garden.current_day), visited)


func _test_full_pollination() -> void:
	const LEVEL := Garden.Pollination.Level
	var day := _fine_day()
	var hive := Vector2i(8, 6)
	var garden := _prepared_garden()
	garden.current_day = MILD_DAY
	_put_flowering(garden, 1, "cucumber", BED)
	_equal(_level(garden, 1, false), LEVEL.NONE, "nothing visits by itself")
	_equal(_level(garden, 1), LEVEL.WELL, "bees alone pollinate well")
	_put_flowering(garden, 2, "zinnia", BED + Vector2(1.5, 0), 1.0)
	_put_flowering(garden, 3, "zinnia", BED + Vector2(3, 0), 1.0)
	_equal(_level(garden, 1), LEVEL.WELL, "one kind of flower is not enough")
	_put_flowering(garden, 4, "cosmos", BED + Vector2(1.5, 1.5), 0.0)
	_equal(_level(garden, 1), LEVEL.FULL, "two kinds are, and ripe flowers still stand")
	garden.plants[4]["growth"] = 5.0
	_equal(_level(garden, 1), LEVEL.WELL, "a cut flower feeds nobody")
	garden.plants[4]["growth"] = Species.find("cosmos").days
	garden.build("beehive", hive, hive)
	var report := garden.pass_night(day, day)
	_equal(report["well_set"], {"cucumber": 1}, "a beehive pollinates too")
	_equal(report["pollinated"], {"cucumber": 1}, "and the news tells of the extra fruit")
	_equal(garden.yield_of(1), Species.find("cucumber").amount + 1, "still one extra fruit")
	_check(garden.plants[1]["luck"] > 0.0, "with another chance at a big one")
	_check("cucumber" in "\n".join(GardenWords.morning_notes(report, garden, day)), "the morning note names it")
	garden.plants[1]["growth"] = Species.find("cucumber").days
	garden.use(Species.find("cucumber").harvest_tool, BED, "cucumber")
	_check(not garden.plants[1]["well_set"], "the next picking starts over")

	for pair: Array in [["blueberry", LEVEL.WELL], ["tomato", LEVEL.FULL], ["olive", LEVEL.NONE], ["vanilla", LEVEL.NONE], ["lettuce", LEVEL.NONE]]:
		var alone := _prepared_garden()
		alone.current_day = MILD_DAY
		_put_flowering(alone, 1, pair[0], BED, 1.0)
		_equal(_level(alone, 1), pair[1], "%s alone, with bees" % pair[0])
	for species_id: String in ["blueberry", "olive"]:
		var pair := _prepared_garden()
		pair.current_day = MILD_DAY
		_put_flowering(pair, 1, species_id, BED, 1.0)
		_put_flowering(pair, 2, species_id, BED + Vector2(minf(Species.find(species_id).spacing, 5.0), 0), 1.0)
		_equal(_level(pair, 1), LEVEL.FULL, "%s with a partner" % species_id)
		pair.build("shade_cloth", Garden.square_of(BED + Vector2(4, 0)), Garden.square_of(BED + Vector2(4, 0)))
		_check(pair.cover_of(1) != null, "the cloth covers the whole bed")
		_equal(_level(pair, 1), LEVEL.FULL if species_id == "olive" else LEVEL.NONE, "wind blows under a cover, bees do not")
	var vine := _prepared_garden()
	_put_flowering(vine, 1, "tomato", BED)
	Garden.Pollination.raise(vine.plants[1], LEVEL.FULL)
	_equal(vine.yield_of(1), Species.find("tomato").amount, "bees make tomatoes bigger, not more")
	_check(not Garden.Pollination.raise(vine.plants[1], LEVEL.WELL), "a plant never loses what it has")

	var older := garden.to_dictionary()
	older["plants"][1].erase("well_set")
	older["plants"][1]["pollinated"] = true
	_equal(Garden.from_dictionary(older).yield_of(1), Species.find("cucumber").amount + 1, "older saves keep the bees' work")
	for species in Species.all():
		_check(species.pollination in Garden.Pollination.KINDS, "%s has a known pollination" % species.id)
		_check(species.pollination == "" or species.has_flowers and species.has_size(), "%s can use it" % species.id)


func _corn(columns: int, rows: int, jitter := 0.0) -> Garden:
	var garden := _rich_garden()
	garden.build("basic_bed", Vector2i(6, 6), Vector2i(13, 9))
	garden.current_day = MILD_DAY
	var step := Species.find("corn").spacing
	for i in columns * rows:
		var wobble := Vector2(sin(i * 2.4), cos(i * 3.7)) * jitter
		_put_flowering(garden, i + 1, "corn", Vector2(6.2, 6.2) + Vector2(i % columns, i / columns) * step + wobble)
	return garden


func _test_corn_blocks() -> void:
	const LEVEL := Garden.Pollination.Level
	for case: Array in [[1, 1, LEVEL.NONE], [6, 1, LEVEL.NONE], [2, 1, LEVEL.NONE], [2, 2, LEVEL.WELL], [6, 2, LEVEL.WELL], [4, 3, LEVEL.WELL], [5, 3, LEVEL.FULL], [6, 3, LEVEL.FULL], [4, 4, LEVEL.FULL], [5, 4, LEVEL.FULL]]:
		for jitter: float in [0.0, 0.08]:
			var garden := _corn(case[0], case[1], jitter)
			for id in garden.plants:
				_equal(_level(garden, id, false), case[2], "corn %d by %d, plant %d" % [case[0], case[1], id])
	_equal(_level(_corn(2, 2, 0.15), 1, false), LEVEL.WELL, "a loose block counts")
	var fresh := _corn(2, 2)
	_check("tonight" in GardenWords.pollen_text(fresh, 1, _fine_day()), "the label sees a good layout at once")
	fresh.pass_night(_fine_day(), _fine_day())
	_check("Three rows" in GardenWords.pollen_text(fresh, 1, _fine_day()), "and then says how to do better")
	var field := _corn(7, 4)
	var start := Time.get_ticks_msec()
	field.pass_night(_fine_day(), _fine_day())
	_check(Time.get_ticks_msec() - start < 500, "a full bed of corn does not hold up the night")
	_check(field.plants.values().all(func(plant: Dictionary) -> bool: return plant["well_set"]), "and all of it is fully pollinated")
	var block := _corn(2, 2)
	block.plants[4]["growth"] = 5.0
	_equal(_level(block, 1), LEVEL.NONE, "a young plant has no pollen to give")
	var garden := _prepared_garden()
	garden.current_day = MILD_DAY
	garden.use(Garden.Tool.SHOVEL, BED, "corn")
	_check("block" in garden.offer(Garden.Tool.TROWEL, BED, "corn")["text"], "the trowel suggests a block")


func _test_pollination_elsewhere() -> void:
	var garden := _prepared_garden()
	garden.current_day = MILD_DAY
	_put_flowering(garden, 1, "cucumber", BED)
	var hotel := Vector2i(8, 6)
	garden.build("bee_hotel", hotel, hotel)
	preload("res://src/garden/away_growth.gd").grow(garden, _fine_day(), _fine_day())
	_check(garden.plants[1]["pollinated"], "bees work in gardens nobody is in")


## Like _put_flowering, but with its first flowers open.
func _put_blooming(garden: Garden, id: int, species_id: String, spot: Vector2) -> void:
	_put_flowering(garden, id, species_id, spot, 0.0)
	# Cabbages and their kin have no such stage before they are ripe.
	if not garden.species_of(id).has_flowers:
		return
	while garden.stage_of(id) != Garden.Stage.FLOWERING or PlantShapes.look_of(garden, id)["fruit"] > 0.2:
		garden.plants[id]["growth"] -= 0.05


func _test_brushing() -> void:
	const LEVEL := Garden.Pollination.Level
	for case: Array in [["cucumber", 10.0, LEVEL.WELL], ["blueberry", 10.0, LEVEL.WELL], ["tomato", 10.0, LEVEL.FULL], ["cacao", 22.0, LEVEL.FULL],
			["vanilla", 6.0, LEVEL.WELL], ["vanilla", 11.9, LEVEL.WELL], ["vanilla", 12.0, LEVEL.NONE], ["dragon_fruit", 18.9, LEVEL.NONE],
			["dragon_fruit", 19.0, LEVEL.WELL], ["dragon_fruit", 7.0, LEVEL.WELL], ["dragon_fruit", 8.0, LEVEL.NONE],
			["corn", 10.0, LEVEL.NONE], ["olive", 10.0, LEVEL.NONE], ["zinnia", 10.0, LEVEL.NONE]]:
		var garden := _prepared_garden()
		garden.current_day = MILD_DAY
		_put_blooming(garden, 1, case[0], BED)
		var patch := garden.brush(1, case[1])
		_equal(patch.is_empty(), case[2] == LEVEL.NONE, "%s brushed at %.1f" % [case[0], case[1]])
		_equal(Garden.Pollination.level_of(garden.plants[1]), case[2], "how well %s took it at %.1f" % [case[0], case[1]])
		if case[2] != LEVEL.NONE:
			_equal(patch["brushed"]["plant"], 1, "the patch names the plant")
			_check(garden.brush(1, case[1]).is_empty(), "%s gains nothing from a second friend's brush" % case[0])
			_check(GardenWords.pollen_text(garden, 1, _fine_day(), case[1]) != "", "%s says how it went" % case[0])
	_equal(_prepared_garden().brush(7, 10.0), {}, "no such plant")
	for species_id: String in ["blueberry", "dragon_fruit"]:
		var pair := _prepared_garden()
		pair.current_day = MILD_DAY
		_put_blooming(pair, 1, species_id, BED)
		pair.brush(1, 6.5)
		_put_blooming(pair, 2, species_id, BED + Vector2(minf(Species.find(species_id).spacing, 5.0), 0))
		pair.build("shade_cloth", Garden.square_of(BED + Vector2(4, 0)), Garden.square_of(BED + Vector2(4, 0)))
		_check("again" in GardenWords.pollen_text(pair, 1, _fine_day(), 6.5), "the label offers %s another go" % species_id)
		pair.brush(1, 6.5)
		_equal(Garden.Pollination.level_of(pair.plants[1]), LEVEL.FULL, "a brush carries pollen between two %s under a cover" % species_id)
	var young := _prepared_garden()
	young.current_day = MILD_DAY
	_put_blooming(young, 1, "cucumber", BED)
	young.plants[1]["growth"] = 4.0
	_check(not young.can_brush(1, 10.0), "nothing to brush before it flowers")
	young.plants[1]["growth"] = Species.find("cucumber").days
	_check(not young.can_brush(1, 10.0), "or once it is ripe")
	young.plants[1]["growth"] -= 0.4
	_check(not young.can_brush(1, 10.0), "or once its flowers have fallen")
	_check("Setting fruit" in GardenWords.ready_text(young, 1, _fine_day()), "which the label shows")
	var row := _prepared_garden()
	row.current_day = MILD_DAY
	for i in 5:
		_put_blooming(row, i + 1, "cucumber", BED + Vector2(i * 1.2, 0))
	_put_blooming(row, 9, "tomato", BED + Vector2(0, 1.2))
	_equal(row.brush_round(1, 10.0), [1, 2, 3], "one round does its own kind close by")
	_equal(row.brush(1, 10.0)["plants"].keys(), [1, 2, 3], "and the patch has them all")
	_equal(row.brush_round(3, 10.0), [], "nothing left to do there")
	_equal(row.brush_round(5, 10.0), [5, 4], "the rest still wait")
	var vanilla := _prepared_garden()
	vanilla.current_day = MILD_DAY
	_put_blooming(vanilla, 1, "vanilla", BED)
	_check("Open until noon" in GardenWords.pollen_text(vanilla, 1, _fine_day(), 8.0), "vanilla in the morning")
	_check("Closed" in GardenWords.pollen_text(vanilla, 1, _fine_day(), 13.0), "vanilla after noon")
	var usual := vanilla.yield_of(1)
	vanilla.brush(1, 8.0)
	_equal(vanilla.yield_of(1), usual + 1, "a brushed vanilla gives one extra")


func _write_bytes(path: String, bytes: PackedByteArray) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_buffer(bytes)
	file.close()


func _test_photos() -> void:
	var album := preload("res://src/garden/photo_album.gd").new()
	album.path = "user://test-garden-photos.dat"
	var image := Image.create_empty(72, 48, false, Image.FORMAT_RGB8)
	image.fill(Color.CORAL)
	_check(album.keep(image, 1, "hollow", "Clover"), "save a spring portrait")
	_check(album.frame(0), "choose a cottage print")
	_check(album.keep(image, 30, "seaside", ""), "save a summer landscape")
	album.read()
	_equal(album.pictures.size(), 2, "both photographs reload")
	_equal(album.lost_stamps(1), ["Spring", "Clover"], "removing a unique shot warns about both stamps")
	_equal(album.favorite, 1, "adding a photo preserves the framed picture")
	_equal(album.pictures[1].animal, "Clover", "the portrait retains its subject")
	_equal(album.pictures[0].place, "seaside", "the landscape retains its garden")
	_check(not album.keep(image, 1, "hollow", "unknown"), "unknown subjects are rejected")
	_check(not album.remove(-1) and not album.frame(2), "invalid indexes are rejected")
	_check(album.remove(0) and album.favorite == 0, "deleting a newer print preserves the favorite")
	_check(album.remove(0) and album.favorite == -1, "deleting a favorite clears the frame")
	_check(album.keep(image, 1, "hollow", "Western honey bee"), "a bee portrait keeps its species")
	_check(album.keep(image, 1, "hollow", "Northern cardinal"), "a bird portrait keeps its species")
	album.read()
	_check(album.readable and album.pictures[0].animal == "Northern cardinal", "named portraits reload")
	_equal(album.lost_stamps(1), ["Bee"], "a named bee still earns the bee stamp")
	_check(album.remove(1) and album.remove(0), "remove both prints")
	for i in 60:
		_check(album.keep(image, i + 1, "hollow", ""), "add a photograph to the album")
	album.read()
	_equal(album.pictures.size(), 60, "an album has no limit")
	_equal(album.pictures.back().day, 1, "the oldest photo is still there")
	_equal(album.texture(59).get_size(), Vector2(image.get_size()), "the oldest photo opens")
	_equal(album.thumbnail(59).get_size(), Vector2(album.THUMBNAIL), "the oldest photo has a small print")
	DirAccess.remove_absolute(album._small_file(album.pictures[0].file))
	_check(album.thumbnail(0) != null and FileAccess.file_exists(album._small_file(album.pictures[0].file)), "a lost small print is made again")
	DirAccess.remove_absolute(album._file(album.pictures[0].file))
	_check(album.texture(0) == null and album.remove(0), "a lost photo can be cleared away")
	var list := album.folder().path_join(album.LIST)
	var bytes := FileAccess.get_file_as_bytes(list)
	_write_bytes(list, "nonsense".to_utf8_buffer())
	album.read()
	_check(not album.readable and not album.keep(image, 1, "hollow", ""), "an unreadable album is never written over")
	_write_bytes(list, bytes)
	album.read()
	_equal(album.pictures.size(), 59, "the album reads again")
	while not album.pictures.is_empty():
		album.remove(0)
	_equal(DirAccess.get_files_at(album.folder()), PackedStringArray([album.LIST]), "deleting photos leaves no files behind")
	DirAccess.remove_absolute(list)

	# An album from before, all in one file.
	var old: Array[Dictionary] = []
	for i in 24:
		old.append({"jpeg": image.save_jpg_to_buffer(0.9), "day": 24 - i, "place": "hollow", "animal": "Clover" if i == 3 else ""})
	var file := FileAccess.open(album.path, FileAccess.WRITE)
	file.store_var({"pictures": old, "favorite": 3})
	file.close()
	for i in 2:
		album.read()
		_check(album.readable and album.pictures.size() == 24, "an old album moves in once")
		_check(album.favorite == 3 and album.pictures[3].animal == "Clover", "the old album keeps its order and frame")
		_check(album.texture(23) != null and album.thumbnail(23) != null, "the old photos open")
	_check(FileAccess.file_exists(album.path), "the old file is left alone")
	while not album.pictures.is_empty():
		album.remove(0)
	album.read()
	_check(album.pictures.is_empty(), "deleted photos do not come back from the old file")
	DirAccess.remove_absolute(list)
	DirAccess.remove_absolute(album.folder())
	DirAccess.remove_absolute(album.path)


func _test_ribbons() -> void:
	const Awards := preload("res://src/garden/garden_ribbons.gd")
	var market := Market.new()
	_check(Awards.earned(market).is_empty(), "the garden begins with no awards")
	market.put_in_basket(Species.find("radish"), 20, 1.0)
	market.trade("sell", "radish", 20)
	_equal(Awards.earned(market), ["first"], "selling a harvest keeps its ribbon")
	_equal(Awards.progress(market).grower, 1, "many radishes are still one crop")
	market.favors["pip"] = 5
	_equal(Awards.progress(market).neighbor, 1, "each neighbor counts only once")
	_check(not Awards.remaining(market, "neighbor").contains("Pip"), "only unhelped neighbors remain")
	market.prizes = 5
	_equal(Awards.progress(market).seasons, 2, "festival ribbons count different seasons")
	_check(Awards.remaining(market, "seasons").contains("Winter"), "the journal names missing seasons")
	for plant in Species.all().slice(0, 10):
		market.put_in_basket(plant, 1, 1.0)
	for neighbor in Neighbor.all():
		market.favors[neighbor.id] = 1
	for habitat: String in Market.VISITOR_NAMES:
		market.visits[habitat] = true
	for dish: String in Market.RECIPES:
		market.picnic[dish] = true
	for place in Place.all():
		market.gardens[place.id] = true
	market.clover_days = 5
	market.prizes = 15
	var guest := Garden.new()
	guest.apply_patch({"market": market.to_dictionary()})
	_equal(Awards.earned(guest.market).size(), 8, "a guest sees the whole ribbon collection")
	_equal(Awards.earned(Market.from_dictionary(market.to_dictionary())), Awards.earned(market), "past work earns ribbons on load")
	for id: String in Awards.GOALS:
		_equal(Awards.remaining(market, id), "", "no tasks left for " + id)
		_check(MarketGreen.ROSETTES.has(id), "every ribbon has a model")


func _test_picnic() -> void:
	var garden := Garden.new()
	var market := garden.market
	var guest := Garden.new()
	_equal(Market.dealer("recipe", "salad"), "bramble", "recipes are sold at the crop stall")
	_check(garden.trade("recipe", "unknown", 1).is_empty(), "unknown recipes are refused")
	market.put_in_basket(Species.find("radish"), 2, 0.8)
	market.put_in_basket(Species.find("lettuce"), 1, 0.7)
	market.requests["pip"] = {"species": "radish", "count": 1}
	var before := market.to_dictionary()
	_check(garden.trade("recipe", "salad", 1).is_empty(), "promised radishes are reserved")
	_equal(market.to_dictionary(), before, "a missing ingredient spends nothing")
	market.requests.clear()
	_check(garden.trade("recipe", "salad", -1).is_empty(), "invalid batches are refused")
	for id: String in Market.RECIPES:
		var needs: Dictionary = Market.RECIPES[id].needs
		var plain := 0
		for crop: String in needs:
			if id != "salad":
				market.put_in_basket(Species.find(crop), needs[crop], 0.8)
			plain += market.quote(crop, needs[crop])
		var price := market.recipe_price(id)
		_equal(price, ceili(plain * 1.25), "fresh ingredients earn the advertised bonus")
		var purse := market.coins
		guest.apply_patch(garden.trade("recipe", id, 1))
		_equal(guest.market.coins, purse + price, "the whole group sees the recipe sale")
		_check(guest.market.picnic.has(id), "each new dish appears at the table")
		_check(garden.trade("recipe", id, 1).is_empty(), "a sold batch cannot be spent twice")
		_check(market.stores.is_empty(), "a recipe consumes exactly one batch")
	var saved := market.to_dictionary()
	_equal(Market.from_dictionary(saved).picnic, market.picnic, "the picnic survives a save")
	saved.erase("picnic")
	_check(Market.from_dictionary(saved).picnic.is_empty(), "older gardens start with an empty picnic")


func _test_companion() -> void:
	Session.start_solo({})
	var market := Session.garden.market
	Session.use_tool(Garden.Tool.TROWEL, BED, "radish")
	_equal(market.clover_days, 0, "a failed planting does not count")
	market.bonds["zen"] = 2
	for tool in [Garden.Tool.SHOVEL, Garden.Tool.TROWEL, Garden.Tool.CAN]:
		Session.use_tool(tool, BED, "radish")
	_equal(market.clover_days, 1, "planting and watering together count once")
	_check(market.todays_notes.has(Market.NEW_STEPS.zen[3]), "Zen's news has its own entry when Clover also has news")
	var garden := Garden.from_dictionary(Session.garden.to_dictionary())
	Session.leave()
	market = garden.market
	_equal(market.tend_with_clover(), "", "reloading cannot earn a second day")
	var weather := Weather.new(31)
	garden.pass_night(weather.on(1), weather.on(2))
	garden.pass_night(weather.on(2), weather.on(3))
	_equal(market.bond(), 1, "skipping a day does not cost friendship")
	for day in range(3, 8):
		market.tend_with_clover()
		_equal(market.tend_with_clover(), "", "only one find per gardening day")
		garden.pass_night(weather.on(day), weather.on(day + 1))
	_equal(market.seeds.get("pansy"), 2, "the third gardening day brings two seeds")
	_equal(market.seeds.get("dill"), 3, "a close friend brings an extra seed")
	_equal(market.bond(), 5, "friendship tops out after five days together")
	var legacy := market.to_dictionary()
	legacy.erase("clover_days")
	legacy.erase("tended_today")
	_equal(Market.from_dictionary(legacy).bond(), 0, "older gardens can meet Clover")


func _test_butterflies() -> void:
	var garden := Garden.new()
	var at := Vector2i(7, 7)
	_check(garden.build("sanctuary", at, at).is_empty(), "sanctuary needs a first discovery")
	_check(garden.photograph(0, false, 6.99, 1.0).is_empty(), "butterflies wait for daylight")
	_check(garden.photograph(0, false, 18, 1.0).is_empty(), "butterflies go home at six")
	for bad in [3.01, INF, NAN, -1.0]:
		_check(garden.photograph(0, false, 10, bad).is_empty(), "no distant or invalid bug photos")
	for bad in [-1, 3, 36]:
		_check(garden.photograph(bad, false, 10, 1.0).is_empty(), "reject absent species")
	var guest := Garden.from_dictionary(garden.to_dictionary())
	for day in range(1, 5):
		garden.current_day = day
		var index := Market.WINGS.species(0, day)
		var patch := garden.photograph(index, false, 7, Market.WINGS.BUG_RANGE)
		_check(patch.butterfly in Market.WINGS.HOMES.bugs(Place.HOME), "a cottage garden visitor")
		_equal(patch.sanctuary, day == 1, "only unlock the sanctuary once")
		guest.apply_patch(patch)
		_check(guest.market.has_plan("sanctuary"), "shared sanctuary plan")
		_check(garden.photograph(index, false, 9, 1.0).is_empty(), "duplicate portraits are harmless")
	for slot in [1, 2]:
		garden.photograph(Market.WINGS.species(slot, garden.current_day), false, 17, 2.0)
	var saved := garden.market.to_dictionary()
	_equal(Market.from_dictionary(saved).butterflies, garden.market.butterflies, "every portrait survives a reload")
	saved.butterflies = -1
	_equal(Market.from_dictionary(saved).butterflies, 0, "reject malformed collection")
	saved.erase("butterflies")
	_equal(Market.from_dictionary(saved).butterflies, 0, "older saves start with empty collection")
	var coins := garden.market.coins
	_check(not garden.build("sanctuary", at, at).is_empty(), "build a refuge")
	_equal(garden.market.coins, coins, "sanctuary is a gift")


func _test_field_guide() -> void:
	const Guide := Market.WINGS.GUIDE
	var species := {}
	for group in [Guide.BUG_SCIENTIFIC, Guide.BIRD_SCIENTIFIC, Guide.FISH_SCIENTIFIC]:
		for scientific: String in group:
			_equal(scientific.split(" ").size(), 2, "genus and species for " + scientific)
			species[scientific] = true
	_equal(species.size(), 100, "every entry represents a distinct species")
	_equal(Guide.FISH_IDS.slice(0, 6), ["minnow", "perch", "petal", "sun", "maple", "frost"], "original fish record keys")
	var garden := Garden.new()
	var guest := Garden.new()
	_check(garden.photograph(0, true, 7, 1.0).is_empty(), "birds leave when bugs arrive")
	_check(garden.photograph(0, true, 21, 1.0).is_empty(), "perches empty at night")
	_check(garden.photograph(0, true, 6, 6.01).is_empty(), "no distant sightings")
	_check(garden.photograph(-1, true, 6, 1.0).is_empty(), "no unknown birds")
	# A year in each garden in turn meets everything that lives there.
	for visit in GardenCalendar.DAYS_PER_YEAR * Place.all().size():
		var day := visit % GardenCalendar.DAYS_PER_YEAR + 1
		Place.here = Place.all()[visit / GardenCalendar.DAYS_PER_YEAR]
		garden.current_day = day
		for index in Market.WINGS.visitors(day, true):
			var sighting := garden.photograph(index, true, 6 if day % 2 else 18, Market.WINGS.BIRD_RANGE)
			if not sighting.is_empty():
				guest.apply_patch(sighting)
				_check(garden.photograph(index, true, 19, 2.0).is_empty(), "no duplicate sightings")
		var insects := Market.WINGS.visitors(day, false)
		_check(insects.any(Market.WINGS.is_bee), "a local bee visits the flowers")
		for index in insects:
			var photo := garden.photograph(index, false, 12, 1.0)
			if not photo.is_empty():
				guest.apply_patch(photo)
				_equal(Market.WINGS.next_sighting(index, day, 12, false), day, "the journal knows today's visitors")
	Place.here = Place.find(Place.HOME)
	var saved := Market.from_dictionary(guest.market.to_dictionary())
	_equal(saved.butterflies, (1 << 36) - 1, "all bugs can be photographed, shared and saved")
	_equal(saved.birds, (1 << 30) - 1, "all birds can be spotted, shared and saved")
	var raw := saved.to_dictionary()
	raw.birds = 1 << 30
	_equal(Market.from_dictionary(raw).birds, 0, "reject invalid bird mask")
	raw.erase("birds")
	_equal(Market.from_dictionary(raw).birds, 0, "old saves start with no sightings")
	_equal(Market.FISH.IDS.size(), 34, "full pond catalogue")
	_equal(Market.WINGS.next_visit(0, 1, 20, true), "Today", "birds stay until nine")
	_equal(Market.WINGS.next_visit(0, 1, 21, true), "Spring 4", "next bird visit after dusk")
	_equal(Market.WINGS.next_visit(8, 60, 21, true), "Autumn and Winter  ·  Alpine Ledge", "birds that live elsewhere name their garden")
	_equal(Market.WINGS.next_visit(26, 1, 6, true, {"alpine": true}), "Spring to Autumn  ·  Alpine Ledge", "an open garden is named first")


func _test_fishing() -> void:
	var garden := Garden.new()
	var days := {}
	for place in Place.all():
		var active: Array[int] = []
		for day in range(1, 1001):
			if Market.FISH.spawns(place.id, day, 1):
				active.append(day)
		_check(active.size() > 430 and active.size() < 570, "about half of days have a fish in " + place.id)
		_check(not days.has(active), "each pond has an independent schedule")
		days[active] = true
	garden.fished_on = garden.current_day
	var snapshot := garden.to_dictionary()
	_equal(Garden.from_dictionary(snapshot).fished_on, garden.current_day, "a catch stays used on reload")
	snapshot.erase("fished_on")
	_equal(Garden.from_dictionary(snapshot).fished_on, 0, "old saves use the day's normal roll")
	for season in 4:
		var day := season * GardenCalendar.DAYS_PER_SEASON + 1
		for i in Market.FISH.IDS.size():
			_equal(Market.FISH.available(i, day), i in Market.WINGS.HOMES.fish(Place.HOME) and (i < 2 or (i - 2) % 4 == season), "two residents and seasonal visitors")
		for attempt in 8:
			var before := garden.market.fish_records.duplicate()
			var fish := Market.FISH.land(garden.market.fish_records, day)
			var id: String = Market.FISH.IDS[fish.index]
			_check(Market.FISH.available(fish.index, day), "only fish in season take the bait")
			_equal(garden.market.fish_records[id], maxi(before.get(id, 0), fish.cm), "keep the longest catch")
			_equal(fish.first, not before.has(id), "only announce a discovery once")
	var saved := garden.market.to_dictionary()
	_equal(Market.from_dictionary(saved).fish_records, garden.market.fish_records, "fish records survive a save")
	saved.fish_records = {"minnow": 1000, "sun": -2, "mystery": 8, "perch": 18}
	_equal(Market.from_dictionary(saved).fish_records, {"perch": 18}, "invalid lengths and unknown fish are skipped")
	saved.erase("fish_records")
	_check(Market.from_dictionary(saved).fish_records.is_empty(), "old saves start with an empty fish page")


func _test_fireflies() -> void:
	var map := Place.here.map()
	var garden := Garden.new()
	var at := Vector2i(7, 7)
	var spots := map.mooncaps
	_check(garden.build("moon_lamp", at, at).is_empty(), "find the lights before making a lamp")
	_check(garden.gather_light(spots[0], map, 19.99).is_empty(), "no lights before evening")
	_check(garden.gather_light(Vector2.ZERO, map, 21).is_empty(), "no collecting from afar")
	garden.gather_light(spots[0], map, 20)
	_check(garden.gather_light(spots[0], map, 21).is_empty(), "each path gives one light")
	var weather := Weather.new(3)
	garden.pass_night(weather.on(1), weather.on(2))
	garden = Garden.from_dictionary(garden.to_dictionary())
	_equal(garden.market.missing_lights(), PackedStringArray(["pond", "market"]), "lights survive sleep and reload")
	var guest := Garden.from_dictionary(garden.to_dictionary())
	for i in [2, 1]:
		guest.apply_patch(garden.gather_light(spots[i], map, 22))
	_check(guest.market.has_plan("moon_lamp"), "friends learn the lantern plan together")
	var coins := garden.market.coins
	_check(not garden.build("moon_lamp", at, at).is_empty(), "three paths unlock the lantern")
	_equal(garden.market.coins, coins, "mooncap lanterns are free")
	var old := garden.market.to_dictionary()
	old.erase("fireflies")
	_equal(Market.from_dictionary(old).fireflies, 0, "old gardens can start the trail")
	old.fireflies = -1
	_equal(Market.from_dictionary(old).fireflies, 0, "invalid progress cannot unlock the lamp")


func _test_festivals() -> void:
	var map := Place.here.map()
	var stops := map.festival_stops
	var garden := Garden.new()
	var at := Vector2i(7, 7)
	var weather := Weather.new(3)
	for season in 4:
		var day := 5 + season * 28
		var prize: String = GardenCalendar.PRIZES[season]
		garden.current_day = day - 1
		_check(garden.visit_festival(stops[0], map).is_empty(), "no early collecting")
		_check(garden.build(prize, at, at).is_empty(), "the plan is locked before the hunt")
		garden.pass_night(weather.on(day - 1), weather.on(day))
		_check(garden.visit_festival(Vector2.ZERO, map).is_empty(), "the lawn is outside the trail")
		garden.visit_festival(stops[1], map)
		garden.pass_night(weather.on(day), weather.on(day + 1))
		garden = Garden.from_dictionary(garden.to_dictionary())
		_equal(garden.festival_stops, 2, "a find survives the night and a save")
		_check(garden.visit_festival(stops[1], map).is_empty(), "the same stop cannot count twice")
		var guest := Garden.from_dictionary(garden.to_dictionary())
		guest.apply_patch(garden.visit_festival(stops[0], map))
		_equal(guest.festival_clues(), "market green", "friends share the same remaining clue")
		guest.apply_patch(garden.visit_festival(stops[2], map))
		_check(guest.market.has_plan(prize), "everyone learns the pattern")
		_check(garden.visit_festival(stops[0], map).is_empty(), "a fourth visit earns nothing")
		garden.pass_night(weather.on(day + 4), weather.on(day + 5))
		_equal(garden.festival_stops, 0, "the trail closes after the ninth")
		garden = Garden.from_dictionary(garden.to_dictionary())
		_check(not garden.build(prize, at, at).is_empty(), "the decoration stays available")
		var piece := garden.layout.free_at(MapData.area_middle(Rect2i(at, Vector2i.ONE)))
		_equal(garden.refund_of(piece), 0, "the free prize cannot be sold back for coins")
		garden.take_back(piece)
	garden.current_day = 117
	var before := garden.market.compost
	for stop in stops:
		garden.visit_festival(stop, map)
	_equal(garden.market.compost, before + 3, "returning walkers get compost next year")


func _test_mail() -> void:
	var garden := Garden.new()
	var weather := Weather.new(31)
	var report := garden.pass_night(weather.on(1), weather.on(2))
	var market := garden.market
	_equal(report.mail, "Pip", "the first morning brings a welcome letter")
	_equal(market.post.pending.get("calendula"), 3, "seeds wait in the mailbox")
	var old := market.to_dictionary()
	old.erase("post")
	_check(Market.from_dictionary(old).post.letters.is_empty(), "older saves start without mail")
	market.post.sent["met_zen"] = 1
	var rain := weather.on(3)
	rain.kind = DayWeather.Kind.RAIN
	garden.pass_night(weather.on(2), rain)
	_equal(market.post.letters.front().id, "rain", "Wren writes about the morning rain")
	for day in range(4, 32):
		var before := market.post.letters.duplicate()
		garden.pass_night(weather.on(day - 1), weather.on(day))
		for previous: Dictionary in before:
			_check(previous.id != market.post.letters.front().id, "no repeats from the last week")
	_equal(market.post.letters.size(), 7, "just a week of letters in the album")
	var saved := Market.from_dictionary(market.to_dictionary())
	_equal(saved.post.letters, market.post.letters, "mail survives a save")
	_equal(saved.post.pending, market.post.pending, "unclaimed gifts survive a save")
	_check(not saved.collect_mail(saved.nights - 1), "a stale request cannot take today's mail")
	_check(saved.collect_mail(saved.nights), "the garden collects the whole bundle")
	_check(not saved.collect_mail(saved.nights), "two readers cannot collect twice")
	_equal(saved.seeds.calendula, 3, "even gifts from archived letters are kept")
	_equal(saved.compost, market.compost + market.post.pending.compost, "compost reaches the heap")
	_equal(saved.coins, market.coins + market.post.pending.get("coins", 0), "coins reach the purse")
	garden.apply_patch({"market": saved.to_dictionary()})
	_check(garden.market.post.pending.is_empty(), "a guest sees the flag go down")
	_equal(garden.market.post.letters.size(), 7, "the guest can still read the letters")
	for place in Place.all():
		var map := place.map()
		_check(map.mailbox.distance_to(map.door) > MapData.MAIL_REACH, "mail leaves the door clear in " + place.title)


func _test_saved_seeds() -> void:
	var garden := _prepared_garden()
	var packet := Species.SAVED + "radish"
	var day := DayWeather.usual(MILD_DAY)
	_check(_sow(garden, BED, packet).is_empty(), "no borrowing special seeds from a plain packet")
	_check(_sow(garden, BED, "saved:carrot").is_empty(), "an unknown cultivar cannot be planted")
	garden.market.variety_wait["radish"] = 7
	_sow(garden, BED, "radish")
	var id := garden.plant_at(BED)
	var older := garden.to_dictionary()
	older["plants"][id]["variety"] = false
	older["market"].erase("variety_wait")
	var restored := Garden.from_dictionary(older)
	_check(restored.plants[id]["variety"] == "" and restored.market.variety_wait.is_empty(), "older plant records load as ordinary")
	older["plants"][id]["variety"] = true
	_equal(Garden.from_dictionary(older).plants[id]["variety"], "radish", "a special plant from an older save keeps its variety")
	older["plants"][id].erase("variety")
	_equal(Garden.from_dictionary(older).plants[id]["variety"], "", "the oldest plants are ordinary")
	for wrong: Variant in ["lettuce", "nonsense"]:
		older["plants"][id]["variety"] = wrong
		_check(Garden.from_dictionary(older) == null, "a radish cannot be a variety of something else")
	garden.plants[id]["growth"] = Garden.JUST_PLANTED - 0.1
	garden = Garden.from_dictionary(garden.to_dictionary())
	var report := garden.pass_night(day, day)
	_equal(report["varieties"], {"radish": 1}, "the eighth ordinary seedling guarantees a find")
	_check("Plum Pearl" in GardenWords.morning_notes(report, garden, day)[0], "the morning note names the find")
	_check(not garden.market.seeds.has(packet), "the packet waits for the first picking")
	_check(garden.pass_night(day, day)["varieties"].is_empty(), "a variety is announced once")
	garden.plants[id]["growth"] = Species.find("radish").days
	var guest := Garden.from_dictionary(garden.to_dictionary())
	var patch := garden.use(Garden.Tool.BASKET, BED)
	guest.apply_patch(patch)
	_equal(guest.market.seeds.get(packet), 2, "harvest shares two saved seeds with guests")
	_equal(guest.market.count_of("radish"), 1, "the harvest is still available to sell")
	garden.use(Garden.Tool.HOE, BED)
	var ordinary: int = garden.market.seeds["radish"]
	_sow(garden, BED, packet)
	_equal(garden.plants[garden.plant_at(BED)]["variety"], "radish", "saved seed grows true")
	garden.use(Garden.Tool.SHOVEL, BED)
	_equal(garden.market.seeds[packet], 2, "digging returns the seed to its own packet")
	_equal(garden.market.seeds["radish"], ordinary, "the ordinary packet stays separate")
	garden.trade("upgrade", "trowel", 1)
	garden.trade("upgrade", "basket", 1)
	for i in 3:
		garden.use(Garden.Tool.SHOVEL, BED + Vector2(0.5 * i, 0.0))
	_sow(garden, BED, packet)
	_equal(garden.plants.size(), 2, "a wide trowel stops at the last special seed")
	garden = Garden.from_dictionary(garden.to_dictionary())
	_equal(garden.market.seeds.get(packet), 0, "the empty packet records the discovery")
	for plant in garden.plants.values():
		plant["growth"] = Species.find("radish").days
	garden.use(Garden.Tool.BASKET, BED)
	_equal(garden.market.seeds[packet], 4, "wide harvest saves two per special plant")
	for variety in Variety.all():
		var species := variety.species
		var saved := variety.packet
		garden = _prepared_garden()
		garden.market.seeds[saved] = 1
		_sow(garden, BED, saved)
		id = garden.plant_at(BED)
		garden.plants[id]["growth"] = species.days
		var look := PlantShapes.look_of(garden, id)
		var special := PlantShapes.mesh_for(species, look, 1)
		look["variety"] = ""
		_check(special != PlantShapes.mesh_for(species, look, 1), variety.title + " has its own cached mesh")
		garden.use(species.harvest_tool, BED)
		_equal(garden.market.seeds[saved], 2, variety.title + " keeps its variety")
		if species.regrow_days > 0:
			garden.plants[id]["growth"] = species.days
			garden.use(species.harvest_tool, BED)
			_equal(garden.market.seeds[saved], 2, "later pickings do not repeat the seed gift")


## Two plants in flower, a step apart.
func _put_pair(one: String, other: String) -> Garden:
	var garden := _prepared_garden()
	garden.current_day = MILD_DAY
	for i in 2:
		var parent: String = [one, other][i]
		_put_blooming(garden, i + 1, Species.packet(parent).id, BED + Vector2(i * 2.0, 0))
		if garden.species_of(i + 1).picture == "flower":
			garden.plants[i + 1]["growth"] = garden.species_of(i + 1).days - 0.1
		if garden.species_of(i + 1).bolts():
			garden.plants[i + 1]["growth"] = garden.species_of(i + 1).days
			garden.plants[i + 1]["ripe_nights"] = garden.species_of(i + 1).bolts_after
		garden.plants[i + 1]["variety"] = parent.trim_prefix(Species.SAVED) if parent.begins_with(Species.SAVED) else ""
	return garden


func _test_crossing() -> void:
	for variety in Variety.all():
		_equal(Cross.that_makes(variety) != null, variety.is_cross, variety.title + " is either found or bred")
	for cross in Cross.all():
		for id in cross.gives:
			_equal(Variety.find(id).species, cross.species, "everything from one cross grows alike")
		_check(Species.packet(cross.packet) == cross.species, cross.title + " has a packet")
		var garden := _put_pair(cross.parents[0], cross.parents[1])
		_equal(Cross.possible(garden, 1, 2), cross, cross.title + " can be crossed")
		_equal(Cross.possible(garden, 2, 1), cross, "either way round")
		if cross.by_wind:
			_check(garden.brush(2, 10.0, 1).is_empty() and Cross.partners(garden, 1).is_empty(), "corn leaves it to the wind")
			continue
		var patch := garden.brush(1, 10.0)
		_check(not patch.is_empty() and garden.plants[1]["crossed"] == "", "taking pollen crosses nothing yet")
		_check("crossed with" in GardenWords.cross_text(garden, 2), "the label says there is a match")
		garden.brush(2, 10.0, 1)
		_equal([garden.plants[1]["crossed"], garden.plants[2]["crossed"]], ["", cross.packet], "the second one carries the seeds")
		_check(Cross.possible(garden, 2, 1) == null, "once is enough")
		garden = Garden.from_dictionary(garden.to_dictionary())
		var species := garden.species_of(2)
		garden.plants[2]["growth"] = species.days
		var usual := garden.yield_of(2)
		garden.use(species.harvest_tool, garden.plants[2]["spot"])
		_equal(garden.market.seeds.get(cross.packet), Cross.SEEDS, cross.title + " gives mystery seeds")
		_equal(garden.market.count_of(species.id), usual, "on top of the whole harvest")
	var apart := _put_pair("zucchini", "pumpkin")
	apart.plants[2]["growth"] = 4.0
	_check(apart.brush(2, 10.0, 1).is_empty(), "both have to be in flower")
	apart = _put_pair("zucchini", "butternut")
	_check(Cross.possible(apart, 1, 2) == null, "butternut is another species")
	apart = _put_pair("sunflower", "saved:rusty_crown")
	apart.plants[2]["spot"] = BED + Vector2(5.4, 2.4)
	_check(Cross.possible(apart, 1, 2) == null or BED.distance_to(apart.plants[2]["spot"]) <= Garden.Pollination.reach_of(Species.find("sunflower")), "pollen does not go far")
	# From the seed to the bloom.
	var packet := Cross.between("saved:red_velvet", "saved:snow_dragon").packet
	var garden := _prepared_garden()
	garden.current_day = MILD_DAY
	garden.market.seeds[packet] = 2
	garden.market.coins = 500
	garden.market.trade("seeds", packet, 1)
	_equal(garden.market.seeds[packet], 2, "Pip does not sell mystery seeds")
	_sow(garden, BED, packet)
	var id := garden.plant_at(BED)
	_equal([garden.plants[id]["mystery"], garden.plants[id]["variety"]], [packet, ""], "nobody knows what it is")
	garden.use(Garden.Tool.SHOVEL, BED)
	_equal(garden.market.seeds[packet], 2, "digging it up returns the mystery seed")
	_sow(garden, BED, packet)
	id = garden.plant_at(BED)
	garden = Garden.from_dictionary(garden.to_dictionary())
	_check(garden.plants[id]["mystery"] == packet and garden.market.seeds[packet] == 1, "mystery plants and seeds are saved")
	garden.market.variety_wait["snapdragon"] = 7
	garden.plants[id]["growth"] = Garden.JUST_PLANTED - 0.1
	_check(garden.pass_night(DayWeather.usual(MILD_DAY), DayWeather.usual(MILD_DAY))["varieties"].is_empty(), "it is never a lucky find as well")
	garden.plants[id]["growth"] = Species.find("snapdragon").days - 0.5
	var report := garden.pass_night(DayWeather.usual(MILD_DAY), DayWeather.usual(MILD_DAY))
	_equal(report["revealed"], {"dragon_blush": 1}, "it shows itself when it flowers")
	_check(GardenWords.reveal_note(Variety.find("dragon_blush")) in GardenWords.morning_notes(report, garden, DayWeather.usual(MILD_DAY)), "and makes the news")
	var older := garden.to_dictionary()
	for key: String in ["mystery", "crossed"]:
		older["plants"][id].erase(key)
	_check(Garden.from_dictionary(older) != null, "gardens from before crossing still load")
	older["plants"][id]["crossed"] = "cross:nonsense"
	_check(Garden.from_dictionary(older) == null, "an unknown cross is refused")
	var counts := {}
	var again := Cross.between("saved:dragon_blush", "saved:dragon_blush")
	for i in 400:
		_count_one(counts, again.grow((i + 0.5) / 400.0))
	_equal(counts, {"red_velvet": 100, "dragon_blush": 200, "snow_dragon": 100}, "two pinks give one, two and one in four")


func _count_one(counts: Dictionary, key: String) -> void:
	counts[key] = counts.get(key, 0) + 1


## With several matches close by, the one that gives something new comes first.
## Any two dahlias or roses cross, and every seedling is a flower that a later visit still knows.
func _test_own_blooms() -> void:
	for kind: String in OwnBloom.SHAPES:
		var species := Species.find(kind)
		var first := Cross.between(kind, kind)
		_check(first != null and first.is_own and Cross.in_packet(first.packet) == first, "two %s cross" % species.plural)
		_check(Species.packet(first.packet) == species, "and their seeds have a packet")
		var seen := {}
		var shapes := {}
		var known: Array[String] = [kind]
		for i in 120:
			var cross := Cross.between(known[i % known.size()], known[(i * 7) % known.size()])
			var id := cross.grow(i / 120.0)
			var genes := OwnBloom.read(id)
			_check(not genes.is_empty() and Variety.find(id) != null and Variety.find(id).species == species, id + " can be grown")
			_equal(OwnBloom.write(genes["species"], genes["outer"], genes["heart"], genes["shape"]), id, "and copied")
			_check(PlantShapes.posy(species, id) != null and ToolIcons.variety(id) != null, "and drawn")
			for part: String in ["outer", "heart"]:
				var color: Color = genes[part]
				_check(color.ok_hsl_s < 0.15 or color.ok_hsl_h <= OwnBloom.NEVER[0] + 0.01 or color.ok_hsl_h >= OwnBloom.NEVER[1] - 0.01, "%s is no blue or green" % id)
			seen[id] = true
			shapes[genes["shape"]] = true
			known.append("saved:" + id)
		_check(seen.size() > 100, "hardly any two are alike: %d" % seen.size())
		_equal(shapes.size(), OwnBloom.SHAPES[kind].size(), "every shape turns up")
	_check(Cross.between("dahlia", "rose") == null, "a dahlia does not cross with a rose")
	_equal(Variety.all().size(), Variety.DATA.data.size(), "flowers of our own are not on the list of things to find")
	for wrong: String in ["own.dahlia", "own.tulip.c8385a.c8385a.cup", "own.dahlia.c8385a.c8385a.wild", "own.dahlia.C8385A.c8385a.single", "own.dahlia.xyzxyz.c8385a.single", "own.dahlia.+f3fa0.c8385a.single", "own.dahlia.c8385a.c8385a.single.x", "own.rose.c8385.c8385a.full"]:
		_check(Variety.find(wrong) == null and Species.packet("saved:" + wrong) == null, wrong + " is refused")
	for wrong: String in ["cross:dahlia", "cross:dahlia+rose", "cross:dahlia+", "cross:dahlia+dahlia+dahlia", "cross:cross:dahlia+dahlia", "cross:saved:own.dahlia.c8385a.c8385a.single+dahlia"]:
		_check(Cross.in_packet(wrong) == null, wrong + " is refused")


## From two plain dahlias to a named flower with tubers to share.
func _test_own_names() -> void:
	var garden := _put_pair("dahlia", "dahlia")
	_check(not garden.brush(2, 10.0, 1).is_empty(), "a brush crosses two dahlias")
	var packet: String = garden.plants[2]["crossed"]
	_equal(packet, "cross:dahlia+dahlia", "and the second holds the seeds")
	_check(Cross.overnight(_put_pair("dahlia", "dahlia"), 3, true).is_empty(), "bees leave them alone")
	garden.market.seeds[packet] = 1
	garden.plants[1].merge({"mystery": packet, "crossed": "", "variety": ""}, true)
	_check(Garden.from_dictionary(garden.to_dictionary()) != null, "a garden with both is saved")
	_check(garden.reveal(1), "a seedling shows its flower")
	var id: String = garden.plants[1]["variety"]
	var variety := Variety.find(id)
	_check(variety.is_own and not variety.is_known(garden.market), "which has no name yet")
	var news := GardenWords.reveal_note(variety)
	_check(news.begins_with(GardenWords.NEW_BLOOM % "dahlia") and variety.marks in news, "the morning news describes it")
	_check("Name it" in GardenWords.cross_text(garden, 1), "and the label says so")
	garden.plants[1]["crossed"] = ""
	var before: Dictionary = garden.market.seeds.duplicate()
	var patch := garden._harvest(Garden.Tool.SHEARS, 1, 1)
	_check(not garden.market.seeds.has(variety.packet) and "Name the plant" in patch["say"], "picking it saves nothing until it has a name")
	_check(before.size() <= garden.market.seeds.size(), "nothing else is lost")
	var market := garden.market
	_check(market.name_problem(id, "  ") != "" and market.name_problem(id, "honey drop") != "", "empty and taken names are refused")
	_equal(market.name_problem(id, "Evening {Glow}%s"), "", "others are fine")
	_check(market.name_problem(id, "Rose") != "" and market.name_problem(id, "dahlias") != "" and market.name_problem(id, char(0x3164) + char(0xad)) != "", "names that mislead or cannot be seen are refused")
	market.give_name(id, "  Evening   {Glow}%")
	_equal(market.names[id], "Evening Glow", "and tidied")
	_equal(market.seeds[variety.packet], OwnBloom.STARTS, "the name brings tubers")
	market.give_name(id, "Dusk")
	_equal([market.names[id], market.seeds[variety.packet]], ["Dusk", OwnBloom.STARTS], "a new name does not")
	_check(market.name_problem("own.dahlia.c8385a.c8385a.single", "dusk") != "", "no two have one name")
	_check(OwnBloom.tidy("a" + char(0x202e) + "b" + char(10) + "c") == "abc" and OwnBloom.tidy("x".repeat(90)).length() == OwnBloom.MOST_LETTERS, "names hold no tricks")
	market.seeds[variety.packet] = 0
	market.seeds["cross:dahlia+dahlia"] = 0
	market.seeds["saved:own.dahlia.c8385a.c8385a.single"] = 0
	var again := Market.from_dictionary(market.to_dictionary())
	_equal(again.names, market.names, "names are kept")
	_check(again.seeds.has(variety.packet) and not again.seeds.has("cross:dahlia+dahlia") and not again.seeds.has("saved:own.dahlia.c8385a.c8385a.single"), "and only named flowers leave an empty packet")
	again.coins = 1000
	_check(again.trade("seeds", variety.packet, 1) != "" and again.seeds[variety.packet] == variety.species.packet_seeds, "Pip sells more of a named one")
	_equal(again.trade("seeds", "saved:own.dahlia.c8385a.c8385a.single", 1), "", "but none that he never saw")
	var older := market.to_dictionary()
	older.erase("names")
	_check(Market.from_dictionary(older).names.is_empty(), "saves from before still load")
	older["names"] = {"own.nonsense": "A", id: 5}
	_check(Market.from_dictionary(older).names.is_empty(), "and odd names are left out")


func _test_crossing_new_first() -> void:
	var garden := _put_pair("zucchini", "pumpkin")
	_put_blooming(garden, 3, "zucchini", BED + Vector2(0, 2.4))
	garden.plants[3]["variety"] = "gold_bar"
	_equal(Cross.partners(garden, 1), [2, 3] as Array[int], "the closest match comes first")
	garden.market.seeds["saved:harlequin_squash"] = 0
	_equal(Cross.partners(garden, 1), [3, 2] as Array[int], "unless its cross is known")


func _test_left_to_flower() -> void:
	var day := DayWeather.usual(MILD_DAY)
	for id: String in ["kale", "cabbage", "brussels", "broccoli", "cauliflower", "onion", "green_onion"]:
		var species := Species.find(id)
		var garden := _prepared_garden()
		garden.current_day = MILD_DAY
		_put_blooming(garden, 1, id, BED)
		garden.plants[1]["growth"] = species.days
		garden.plants[1]["ripe_nights"] = species.bolts_after - 1
		_check(not garden.has_bolted(1) and not Cross.is_in_bloom(garden, 1) and not garden._has_blossoms(MILD_DAY), "%s has no flowers when it is just ripe" % id)
		_check("flowers in about 1 day" in GardenWords.plant_tip(garden, 1, day), "%s says when it will flower" % id)
		var ripe := PlantShapes.look_of(garden, 1)
		var report := garden.pass_night(day, day)
		_equal(report["flowering"], {id: 1}, "%s flowers when nobody picks it" % id)
		_check(garden.has_bolted(1) and Cross.is_in_bloom(garden, 1) and garden._has_blossoms(MILD_DAY), "%s is in flower for the bees" % id)
		_check(garden.pass_night(day, day)["flowering"].is_empty(), "which is news only once")
		_check(GardenWords.ready_text(garden, 1, day) == "In flower" and "Bees" in GardenWords.plant_tip(garden, 1, day), "the label says so")
		var look := PlantShapes.look_of(garden, 1)
		_check(PlantShapes.mesh_for(species, look, 1) != PlantShapes.mesh_for(species, ripe, 1), "%s looks different in flower" % id)
		_check(PlantShapes.height_of(species, look) > PlantShapes.height_of(species, ripe), "and stands taller")
		_equal(Garden.Pollination.flowers_near(garden, 1, {1: true} as Dictionary[int, bool]), 1, "it counts as a kind of flower")
		garden.plants[1]["ripe_nights"] = species.bolts_after
		_check(garden.stage_of(1) == Garden.Stage.RIPE and "at its best" in GardenWords.plant_tip(garden, 1, day), "%s flowers before it loses quality" % id)
		garden.plants[1]["ripe_nights"] = species.keeps_days + 1
		_check(garden.has_bolted(1) and "sells for less" in GardenWords.plant_tip(garden, 1, day), "and goes on flowering after that")
		var usual := garden.yield_of(1)
		garden.use(species.harvest_tool, BED)
		_equal(garden.market.count_of(id), usual, "%s still gives its whole harvest" % id)
		_check(not garden.plants.has(1) or not garden.has_bolted(1), "and picking it ends the flowers")
	var patch := _prepared_garden()
	patch.market.levels["basket"] = 1
	for i in 3:
		_put_blooming(patch, i + 1, "onion", BED + Vector2(0.3 * i, 0))
		patch.plants[i + 1]["growth"] = Species.find("onion").days
	patch.plants[2]["ripe_nights"] = Species.find("onion").keeps_days + 1
	patch.use(Garden.Tool.BASKET, BED)
	_equal(patch.plants.keys(), [2], "a wide basket leaves the one in flower")
	patch = _put_pair("saved:lime_cloud", "saved:violet_cloud")
	patch.plants[2]["spot"] = BED + Vector2(0.5, 0)
	patch.market.levels["shears"] = 2
	patch.use(Garden.Tool.SHEARS, BED)
	_equal(patch.plants.keys(), [2], "and two kinds in flower are picked one at a time")
	for case: Array in [["saved:ruby_lamp", "green_onion", "walking_onion"], ["saved:purple_plume", "saved:garnet_globe", "curly_globe"],
			["broccoli", "saved:violet_cloud", "lime_cloud"], ["saved:lime_cloud", "saved:violet_cloud", "storm_cloud"]]:
		var cross := Cross.between(case[0], case[1])
		_check(cross != null and cross.gives.has(case[2]), "%s and %s give %s" % case)
		_check(cross.other_parent(case[0]) != cross.other_parent(case[1]) and cross in Cross.of(case[0]), "and each knows its partner")
	_check(Cross.between("saved:lime_cloud", "broccoli") == null and Cross.between("zucchini", "saved:milk_moon") == null, "but not every relative will do")
	var radish := _prepared_garden()
	_put_blooming(radish, 1, "radish", BED)
	radish.plants[1].merge({"growth": Species.find("radish").days, "ripe_nights": 90}, true)
	_check(not radish.has_bolted(1), "a forgotten radish is only old")


func _test_crossing_overnight() -> void:
	var bees := _put_pair("zucchini", "pumpkin")
	var packet := Cross.between("zucchini", "pumpkin").packet
	var days := 0
	for day in 400:
		_check(Cross.overnight(bees, day, false).is_empty(), "no bees, no cross")
		days += Cross.overnight(bees, day, true).size()
	_check(days > 60 and days < 140, "bees manage it one day in four, and did %d of 400" % days)
	bees.market.seeds[packet] = 1
	_check(range(40).all(func(day: int) -> bool: return Cross.overnight(bees, day, true).is_empty()), "but not while there are seeds to try")
	bees.market.seeds[packet] = 0
	bees.market.seeds["saved:harlequin_squash"] = 0
	_check(range(40).all(func(day: int) -> bool: return Cross.overnight(bees, day, true).is_empty()), "or once it is known")
	_check(Cross.possible(bees, 1, 2) != null, "a brush still can")
	var corn := _put_pair("corn", "saved:midnight_ear")
	var report := {}
	for night in 60:
		for id: int in corn.plants:
			corn.plants[id]["growth"] = Species.find("corn").days - 1.5
		report = corn.pass_night(_fine_day(), _fine_day())
		if not report["crossed"].is_empty():
			break
	_equal([corn.plants[1]["variety"], corn.plants[2]["variety"]], ["starlit_ear", "midnight_ear"], "the wind speckles the yellow ears")
	_check(GardenWords.cross_note(Cross.between("corn", "saved:midnight_ear")) in GardenWords.morning_notes(report, corn, _fine_day()), "corn makes the news")
	_check("Starlit Ear is growing" in "\n".join(GardenWords.arrival_notes(Place.here, corn, _fine_day())), "and is pointed out on coming back")
	var still := _put_pair("corn", "saved:midnight_ear")
	var nights := 0
	for night in 30:
		still.market.nights = night
		nights += Cross.overnight(still, night, false).size()
	_equal(nights, 10, "the wind never takes more than three nights")
	var bud := _put_pair("saved:red_velvet", "saved:snow_dragon")
	bud.plants[1]["growth"] = bud.species_of(1).days - bud.species_of(1).bloom_days() + 0.1
	_check(Cross.possible(bud, 1, 2) == null, "green buds have no pollen yet")
	_check("Starlit Ear" in "\n".join(GardenWords.morning_notes(report, corn, _fine_day())), "and the morning note says so")


func _test_several_varieties() -> void:
	var market := Market.new()
	var found: Array[String] = []
	for i in Variety.SURE_BY * 2:
		var variety := market.try_variety("snapdragon", i, Vector2i(i, 0))
		if variety != "":
			_check(not variety in found, "the varieties not seen yet come first")
			found.append(variety)
			market.seeds[Species.SAVED + variety] = 0
		if found.size() == 2:
			break
	for i in 200:
		_check(Market.new().try_variety("snapdragon", i, Vector2i(i, 0), ["red_velvet"] as Array[String]) != "red_velvet", "one still growing does not come up again")
	found.sort()
	_equal(found, ["red_velvet", "snow_dragon"] as Array[String], "both snapdragons turn up within sixteen plants")
	for variety in Variety.all():
		if variety.is_cross:
			continue
		market = Market.new()
		var tries := 1
		while market.try_variety(variety.species.id, 500 + tries, Vector2i.ZERO) == "" and tries < 50:
			tries += 1
		_check(tries <= variety.sure_by, variety.title + " is found in time")
		_check(ToolIcons.variety(variety.id) != ToolIcons.plant(variety.species), variety.title + " has its own picture")
		_check(not variety.marks.is_empty(), variety.title + " can be told from the ordinary plant")
	_check(Market.new().try_variety("spinach", 1, Vector2i.ZERO) == "", "a plant without varieties is always ordinary")
	var garden := _prepared_garden()
	garden.market.seeds["tulip"] = 1
	_sow(garden, BED, "tulip")
	var tulip: Dictionary = garden.plants[garden.plant_at(BED)]
	Garden.finish_year(Species.find("tulip"), tulip, 100)
	tulip["growth"] = Garden.JUST_PLANTED - 0.1
	garden.market.variety_wait["tulip"] = Variety.SURE_BY - 1
	garden.pass_night(DayWeather.usual(MILD_DAY), DayWeather.usual(MILD_DAY))
	_equal([tulip["variety"], garden.market.variety_wait["tulip"]], ["", Variety.SURE_BY - 1], "a bulb that has bloomed stays as it is")
	tulip["variety"] = "candle_flame"
	tulip["growth"] = Species.find("tulip").days
	garden.use(Species.find("tulip").harvest_tool, BED)
	_check(not garden.market.seeds.has("saved:candle_flame"), "only its first crop saves seeds")
	market = Market.new()
	market.coins = 1000
	var before := market.to_dictionary()
	market.trade("seeds", "saved:honey", 1)
	market.trade("seeds", "saved:tomato", 1)
	_equal(market.to_dictionary(), before, "Pip has no seeds of a variety nobody has grown")
	var honey_drop := Variety.find("tomato")
	market.seeds[honey_drop.packet] = 0
	market.trade("seeds", honey_drop.packet, 1)
	_equal(market.seeds[honey_drop.packet], honey_drop.species.packet_seeds, "Pip sells a variety that was grown before")
	_equal(market.coins, 1000 - honey_drop.species.packet_price * 2, "for twice the ordinary price")


func _test_favors() -> void:
	var market := Market.new()
	_check(market.pass_night(2, ["radish"]).is_empty(), "nobody asks for anything before the first harvest")
	market.put_in_basket(Species.find("radish"), 1, 1.0)
	for night in 4:
		_equal(market.pass_night(4 + night * 2, ["radish"]).size(), 1, "then one neighbor asks every other day")
	_check(market.pass_night(12, ["radish"]).is_empty() and market.requests.size() == 4, "until all four are waiting")
	_equal(market.trade("give", "pip", 1), "", "a favor needs the goods")
	var wanted: int = market.requests["pip"]["count"]
	market.put_in_basket(Species.find("radish"), wanted, 1.0)
	_check(market.requests["pip"]["coins"] > market.quote("radish", wanted), "and pays better than the stall")
	_equal(market.spare("radish"), 0, "what neighbors want is not sold with the rest")
	var before := market.coins
	_check(market.trade("give", "pip", 1) != "", "handing it over")
	_check(market.coins > before and market.favors["pip"] == 1 and not market.requests.has("pip"), "earns coins and a friend")
	market.favors["wren"] = Market.GIFT_EVERY - 1
	market.favors.merge({"bramble": 9, "burdock": 9, "pip": 9}, true)
	market.requests.clear()
	market.pass_night(14, ["radish"])
	_equal(market.requests["wren"]["gift"], "radish", "every third favor brings seeds too")
	market.pass_night(14 + Market.PATIENCE, ["radish"])
	_check(market.requests.has("wren"), "a favor within reach has no deadline")
	market.pass_night(15 + Market.PATIENCE, ["pea"])
	_check(not market.requests.has("wren"), "but nobody waits for what cannot be had")
	market.put_in_basket(Species.find("radish"), 20, 1.0)
	market.pickings = 20
	_check("tomato" in market.new_on_the_shelf() and market.new_on_the_shelf().is_empty(), "new seeds are announced once")
	market.pass_night(26, ["radish"])
	var broken := market.to_dictionary()
	broken["stores"] = {"radish": [3, NAN]}
	_equal(Market.from_dictionary(broken), null, "a purse that makes no sense is refused")
	broken["stores"] = {}
	broken["levels"] = {"shovel": 99}
	_equal(Market.from_dictionary(broken).level_of("shovel"), 2, "and odd levels are put right")
	var copy := Market.from_dictionary(bytes_to_var(var_to_bytes(market.to_dictionary())))
	_equal(copy.to_dictionary(), market.to_dictionary(), "the purse saves and travels whole")
	for neighbor in Neighbor.all():
		_check(Place.here.map().stalls.has(neighbor.id) and neighbor.hello != "" and neighbor.tips.size() > 1, "%s has a stall and something to say" % neighbor.title)
	for deal: String in ["sell", "seeds"]:
		_check(Neighbor.find(Market.dealer(deal, "radish")) != null, "someone handles %s" % deal)
	for upgrade in Upgrade.all():
		_check(Neighbor.find(upgrade.seller) != null, "someone sells the %s" % upgrade.title)


func _test_older_purse() -> void:
	var raw := _prepared_garden().to_dictionary()
	raw.erase("market")
	raw["stores"] = {"pea": [10, 9.0]}
	for id: int in raw["pieces"]:
		raw["pieces"][id].erase("paid")
	var garden := Garden.from_dictionary(raw)
	_check(garden != null and garden.market.count_of("pea") == 10, "a save from before the market keeps its basket")
	if garden:
		_check(garden.market.is_unlocked(Species.find("tomato")) and garden.market.seeds["tomato"] > 0, "and can grow all it could before")
		_equal(garden.refund_of(garden.layout.bed_at(FIRST)), 0, "what was free returns nothing")


func _test_permissions() -> void:
	Session.start_solo(GnomeProfile.create("Moss", 0))
	Session.guests_may_build = true
	Session.garden.market.coins = 5000
	var bed := Session.garden.layout.bed_at(FIRST)
	Session._apply_build(77, "basic_bed", Vector2i.ZERO, Vector2i.ONE)
	var own := Session.garden.layout.bed_at(Vector2i.ZERO)
	_check(own != 0, "guests can build when the host allows it")
	_check(Session.may_change(77, own) and not Session.may_change(77, bed), "and change only what they built")
	Session.build("gravel", Vector2i(0, 7), Vector2i(3, 7))
	Session._apply_build(77, "brick", Vector2i(0, 7), Vector2i(5, 7))
	_equal(Session.garden.layout.kind_of(Session.garden.layout.piece_at(PieceKind.Layer.GROUND, Vector2i(1, 7))).id, "gravel", "guests cannot pave over the host's path")
	Session._apply_build(77, "metal_bed", FIRST, FIRST)
	_equal(Session.garden.layout.kind_of(bed).id, "basic_bed", "or rebuild the host's bed")
	Session.let_guests(false, true)
	Session._apply_build(77, "stones", Vector2i(0, 5), Vector2i(0, 5))
	_equal(Session.garden.layout.piece_at(PieceKind.Layer.GROUND, Vector2i(0, 5)), 0, "but not when the host says no")
	Session.build("stones", Vector2i(0, 5), Vector2i(0, 5))
	_check(Session.garden.layout.piece_at(PieceKind.Layer.GROUND, Vector2i(0, 5)) != 0, "the host always can")
	Session.guests_may_build = true
	Session.leave()


func _test_saving() -> void:
	_remove_saves()
	var profile := GnomeProfile.create("Moss", 0)
	Session.start_solo(profile)
	_check(Session.keep_garden_at(SAVE_PATH), "a new garden opens")
	Session.use_tool(Garden.Tool.SHOVEL, BED + Vector2(2, 2) / 2.0)
	Session.garden.market.coins = 1000
	Session.build("metal_bed", Vector2i(0, 0), Vector2i(1, 2))
	Session.build("hail_net", Vector2i(0, 0), Vector2i(0, 0))
	Session.clock.day = 12
	Session.garden_changed.emit({"clover": "Clover found seeds.\nZen is purring."})
	Session.garden_changed.emit({"clover": "Zen is purring."})
	_equal(Session.garden.market.todays_notes.size(), 2, "companion news is filed once per note")
	var sky := Session.weather.garden_seed
	Session.leave()
	var second := GardenStore.slot_path(2, SAVE_PATH)
	_equal(GardenStore.slot_name(1, SAVE_PATH), "Garden 1", "old saves keep their numbered name")
	_equal(GardenStore.rename_slot(2, "  Rose Hill  ", SAVE_PATH), OK, "name before first play")
	_equal(GardenStore.slots(SAVE_PATH), [1, 2], "a named new slot can be selected again")
	_equal(GardenStore.slot_name(2, SAVE_PATH), "Rose Hill", "outer spaces are trimmed")
	Session.start_solo(profile)
	Session.keep_garden_at(second)
	_equal(Session.clock.day, 1, "a second slot starts fresh")
	Session.clock.day = 7
	Session.save_garden()
	Session.leave()
	_equal(GardenStore.slots(SAVE_PATH), [1, 2], "each garden appears once despite backups")
	_equal(GardenStore.rename_slot(2, "Lily / Pond", SAVE_PATH), OK, "rename an existing save")
	_equal(GardenStore.rename_slot(2, "   ", SAVE_PATH), ERR_INVALID_PARAMETER, "reject blank names")
	_equal(GardenStore.slot_name(2, SAVE_PATH), "Lily / Pond", "names never become paths")
	_equal(GardenStore.slot_name(1, SAVE_PATH), "Garden 1", "renaming leaves other labels alone")
	DirAccess.remove_absolute(second + ".name")
	DirAccess.remove_absolute(second)
	_equal(GardenStore.slots(SAVE_PATH), [1, 2], "a backup alone keeps a slot available")
	_equal(GardenStore.open(second).get("day"), 7, "the second garden has its own backup")
	Session.start_solo(profile)
	_equal(Session.garden.holes, {} as Dictionary[int, Vector2], "a garden is fresh until a save is opened")
	Session.keep_garden_at(SAVE_PATH)
	_equal(Session.garden.holes.values(), [BED + Vector2.ONE], "the garden comes back")
	_equal(Session.garden.layout.pieces.size(), 3, "with what was built")
	_equal(Session.clock.day, 12, "on the same day")
	_equal(Session.weather.garden_seed, sky, "under the same sky")
	_check(Session.garden.market.todays_notes.has("Zen is purring."), "Today keeps companion news across a reload")
	# A regular file cannot be the containing folder. Exercise an actual rejected write.
	Session._save_path = SAVE_PATH + "/garden.save"
	_check(Session.save_garden() != OK and Session.is_active(), "a failed final write is reported without leaving")
	_equal(Session.garden.holes.values(), [BED + Vector2.ONE], "the unsaved garden is still playable")
	Session._save_path = SAVE_PATH
	_equal(Session.save_garden(), OK, "retrying a save succeeds")
	var damaged := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	damaged.store_string("not a garden at all")
	damaged.close()
	_equal(GardenStore.open(SAVE_PATH).get("day"), 12, "a damaged save falls back to the older copy")
	Session.leave(false)

	Session.start_solo(profile)
	_check(Session.keep_garden_at(SAVE_PATH), "a backup opens for play")
	_equal(Session.garden_status, GardenStore.SlotStatus.RECOVERED, "the player can be told about recovery")
	var backup := SAVE_PATH + ".old"
	var previous := FileAccess.get_sha256(backup)
	Session.clock.day = 13
	_equal(Session.save_garden(), OK, "the recovered garden saves again")
	_equal(FileAccess.get_sha256(backup), previous, "the damaged primary never displaces the last good copy")
	_equal(GardenStore.open(backup).get("day"), 12, "the backup remains readable after recovery")
	_equal(GardenStore.open(SAVE_PATH).get("day"), 13, "the recovered garden has a fresh primary")
	Session.clock.day = 14
	_equal(Session.save_garden(), OK, "normal rotation resumes")
	_equal(GardenStore.open(backup).get("day"), 13, "the new primary becomes the next backup")

	# A second copy of the game saves to the same slot, within the same second.
	Session.clock.day = 15
	_equal(Session.save_copy(SAVE_PATH), OK, "another writer advances this save")
	Session.clock.day = 16
	_equal(Session.save_garden(), ERR_ALREADY_IN_USE, "a stale window cannot overwrite the newer garden")
	_equal(GardenStore.open(SAVE_PATH).get("day"), 15, "the other window's save survives")
	_equal(GardenStore.rename_slot(3, "Reserved", SAVE_PATH), OK, "a new garden already has its name")
	_equal(Session.save_as_new_slot(SAVE_PATH), 4, "save as skips the original, a backup-only slot and a named slot")
	var copy := GardenStore.slot_path(4, SAVE_PATH)
	_equal(GardenStore.open(copy).get("day"), 16, "the second garden keeps our progress")
	Session.clock.day = 17
	Session.leave()
	_equal(GardenStore.open(copy).get("day"), 17, "the final save goes to the new garden")
	_equal(GardenStore.open(SAVE_PATH).get("day"), 15, "the original never changes")

	var future := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	future.store_var({"version": GardenStore.VERSION + 1})
	future.close()
	previous = FileAccess.get_sha256(SAVE_PATH)
	Session.start_solo(profile)
	_check(not Session.keep_garden_at(SAVE_PATH), "a future version does not silently open the older backup")
	_equal(Session.garden_status, GardenStore.SlotStatus.NEWER, "a future version has its own explanation")
	_check(Session._save_path.is_empty() and GardenStore.open(SAVE_PATH).is_empty(), "no autosave or misleading preview")
	Session.leave()
	_equal(FileAccess.get_sha256(SAVE_PATH), previous, "the newer version stays intact")
	_equal(GardenStore.open(backup).get("day"), 14, "its backup stays intact too")

	for path: String in [SAVE_PATH, backup]:
		damaged = FileAccess.open(path, FileAccess.WRITE)
		damaged.store_string("torn")
		damaged.close()
	Session.start_solo(profile)
	_check(not Session.keep_garden_at(SAVE_PATH), "two unreadable copies block the visit")
	_equal(Session.garden_status, GardenStore.SlotStatus.UNREADABLE, "an unreadable garden is not a new slot")
	Session.leave()
	for path: String in [SAVE_PATH, backup]:
		_equal(FileAccess.get_file_as_string(path), "torn", "unreadable saves are left for recovery")
	_remove_saves()


func _remove_saves() -> void:
	for slot in range(1, 5):
		var path := GardenStore.slot_path(slot, SAVE_PATH)
		for file: String in [path, path + ".old", path + ".name"]:
			if FileAccess.file_exists(file):
				DirAccess.remove_absolute(file)


func _test_bedtime() -> void:
	Session.start_solo(GnomeProfile.create("Moss", 0))
	var mornings: Array[int] = []
	var listen := func(day: int, _notes: Array[String]) -> void: mornings.append(day)
	Session.day_started.connect(listen)
	Session.set_in_bed(true)
	_check(mornings == [2], "alone, going to bed brings the morning: %s" % [mornings])
	_check(not Session.is_in_bed(Session.own_id()), "and everyone wakes up")
	Session.day_started.disconnect(listen)
	Session.garden = _prepared_garden()
	_sow(Session.garden, BED, "radish", 1)
	_sow(Session.garden, BED + Vector2(4, 0) / 2.0, "radish", 77)
	_check(not Session.may_dig_up(77, 1), "guests cannot dig up the host's plants")
	_check(Session.may_dig_up(77, 2) and Session.may_dig_up(1, 2), "but can dig up their own, and the host any")
	Session.leave()


## Opens the plans in the cottage and puts a bench down off the grid, turned and against a wall.
func _decorate_room(gnome: Gnome, press: InputEventAction) -> void:
	gnome.stand_at(MapData.ROOM + Vector3(1.1, 0, 0.4))
	gnome.face(0.3)
	gnome.pitch = -0.6
	gnome.walk(Vector2.ZERO, false, 1.0 / 60)
	gnome.belt._look()
	await get_tree().physics_frame
	var builder := gnome.builder
	press.action = "build"
	builder._unhandled_input(press)
	_check(builder.is_open and builder.group == 6, "the plans open indoors, with decorations")
	_check(builder.options().all(func(kind: PieceKind) -> bool: return kind.goes_inside), "and only what suits a room")
	_check(not builder.is_offered(0) and builder.is_offered(5), "no beds in the cottage")
	builder._choices[6] = "bench"
	var turn := builder._turn
	press.action = "right_tool"
	builder._unhandled_input(press)
	_check(absf(angle_difference(builder._turn, turn + DecorSpots.TURN_STEP)) < 0.001, "the turn key turns it before it is placed")
	_equal(builder._reason, "", "there is room in front")
	press.action = "use_tool"
	builder._unhandled_input(press)
	var found := Session.garden.layout.pieces.values().filter(func(piece: Dictionary) -> bool: return piece.get("inside", false))
	_equal(found.size(), 1, "a press puts it down")
	if found.size() == 1:
		_check(found[0]["stand"].distance_to(builder._stand) < 0.01 and absf(found[0]["stand"].y) < 0.05, "right where the view points, on the floor")
	builder._aim()
	_check(builder.piece != 0 and builder.prompt_text().contains("Move the bench"), "looking at it offers to move it: " + builder.prompt_text())
	Session.take_back(Session.garden.layout.pieces.find_key(found[0]))
	builder._choices[6] = "picket_fence"
	builder._aim()
	var end := builder._stand
	Session.decorate("picket_fence", end + Vector3(DecorSpots.PANEL, 0, 0), end, 0.0, true)
	builder._aim()
	_check(builder._reason == "" and builder._fitting.size() == 1 and not builder.prompt_text().contains("Turn"), "the end of a fence offers the next panel: " + builder.prompt_text())
	var shown: Dictionary = builder._fitting[0].duplicate() if builder._fitting else {}
	builder._unhandled_input(press)
	var release := InputEventAction.new()
	release.action = "use_tool"
	builder._unhandled_input(release)
	var added := Session.garden.layout.pieces[Session.garden.layout.next_id - 1]
	_check(shown and added["stand"].distance_to(shown["stand"]) < 0.01 and absf(added["stand"].x - (end.x - DecorSpots.PANEL / 2.0)) < 0.01, "and one click puts down just what was shown")
	var count := Session.garden.layout.pieces.size()
	builder._aim()
	builder._unhandled_input(press)
	builder._unhandled_input(release)
	_equal(Session.garden.layout.pieces.size(), count, "a click where two panels meet buys nothing")
	_test_kept_options(builder)
	await _paper_room(gnome, press)
	_paint_room(gnome, press)
	builder.close()


## The plans ask what can be placed many times a frame, so the answer is kept until it changes.
func _test_kept_options(builder: Builder) -> void:
	var market := Session.garden.market
	var before := builder.options()
	_check(is_same(before, builder.options()), "the pieces to choose from are not sorted again and again")
	var new_kind: PieceKind = PieceKind.in_group("decor").filter(func(kind: PieceKind) -> bool:
		return kind.is_craft_only() and kind.goes_inside and not kind.has_choice() and market.has_plan(kind.id) and not kind in before)[0]
	market.store(new_kind.id, 1)
	_check(new_kind in builder.options(), "something just crafted can be chosen at once")
	var chosen := builder._choices[6]
	builder._choices[6] = new_kind.id
	_equal(builder.kind(), new_kind, "and is what goes down")
	market.store(new_kind.id, -1)
	_check(new_kind in builder.options(), "the last one placed stays chosen")
	builder._choices[6] = chosen
	_check(not new_kind in builder.options() and builder.kind() != new_kind, "until something else is")


func _paint_room(gnome: Gnome, press: InputEventAction) -> void:
	var builder := gnome.builder
	var garden := Session.garden
	var view := builder._view
	for id: int in garden.layout.pieces.keys():
		if garden.layout.pieces[id].get("inside", false):
			Session.take_back(id)
	garden.market.crafted["ladder_chair"] = 1
	var stand := gnome.position - MapData.ROOM - gnome.basis.z * 1.3
	stand.y = 0.0
	Session.decorate("ladder_chair", stand, stand, 0.0, true)
	var chair := garden.layout.free_at(stand, true)
	_check(chair != 0, "a chair to paint")
	garden.market.paints.assign(["paint_cream", "paint_red"])
	press.action = "tool_8"
	builder._unhandled_input(press)
	_check(builder.is_painting() and builder.color == "paint_cream" and builder.fence_color == "", "the eighth key opens the paints, at one that is brewed")
	gnome.pitch = -0.55
	gnome.walk(Vector2.ZERO, false, 1.0 / 60)
	builder.force_update_transform()
	builder._aim()
	_equal(builder.piece, chair, "the chair is looked at")
	_equal([builder.color, view._coats[chair], garden.paint_on(chair)], ["paint_cream", "paint_cream", ""], "a color is only held up at first")
	_check(builder.prompt_text().contains("Paint the") and builder.has_brewed(builder.color), "the prompt offers it: " + builder.prompt_text())
	press.action = "use_tool"
	builder._unhandled_input(press)
	_equal(garden.paint_on(chair), "paint_cream", "a click paints")
	press.action = "next_seed"
	builder._unhandled_input(press)
	builder._unhandled_input(press)
	_check(builder.color == "paint_butter" and not builder.has_brewed(builder.color) and builder.recipe() == "paint_butter" and view._coats[chair] == "paint_butter", "colors that are not brewed can be tried too")
	press.action = "use_tool"
	builder._unhandled_input(press)
	_equal(garden.paint_on(chair), "paint_cream", "but not used")
	_equal([builder.color_for(PieceKind.find("picket_fence")), builder.color_for(PieceKind.find("bench"))], ["", ""], "nor put on a new fence")
	builder.fence_color = "paint_red"
	_equal([builder.color_for(PieceKind.find("picket_fence")), builder.color_for(PieceKind.find("bench"))], ["paint_red", ""], "a new fence takes the last color")
	builder.close()
	_equal(view._coats[chair], "paint_cream", "putting the plans away puts the color back")
	builder.color = ""
	builder.fence_color = ""
	Session.take_back(chair)
	_equal([garden.market.packed_paint("ladder_chair"), builder.color_for(PieceKind.find("ladder_chair"))], ["paint_cream", "paint_cream"], "what was packed up painted comes out painted")
	Session.decorate("ladder_chair", stand, stand, 0.0, true)
	_equal([garden.paint_on(garden.layout.free_at(stand, true)), garden.market.packed_paint("ladder_chair")], ["paint_cream", ""], "once")


func _paper_room(gnome: Gnome, press: InputEventAction) -> void:
	var builder := gnome.builder
	var room := get_tree().get_first_node_in_group(&"papered_room")
	Session.garden.market.coins = 200
	press.action = "tool_9"
	builder._unhandled_input(press)
	_check(builder.is_papering(), "the ninth key opens the wallpapers")
	gnome.face(0.0)
	gnome.pitch = 0.15
	gnome.walk(Vector2.ZERO, false, 1.0 / 60)
	gnome.belt._look()
	await get_tree().physics_frame
	builder._aim()
	_equal(builder.wall, 0, "looking ahead finds the wall by the bed")
	_equal(room._tried[0], builder.paper.id, "a roll is held up against it")
	_check(builder.prompt_text().contains("whole room"), "the prompt offers all four walls: " + builder.prompt_text())
	press.action = "next_seed"
	builder._unhandled_input(press)
	_check(builder.paper == Wallpaper.all()[1] and room._tried[0] == builder.paper.id, "the next paper takes its place")
	press.action = "use_tool"
	builder._unhandled_input(press)
	_equal(Session.garden.paper_on(0), builder.paper.id, "a press hangs it")
	_equal(room._papers[0], builder.paper.id, "and the room shows it")
	builder._aim()
	_check(room._tried[0] == "" and builder.prompt_text().contains("Take down"), "then it can come down: " + builder.prompt_text())
	press.action = "right_tool"
	builder._unhandled_input(press)
	_equal(Session.garden.walls.size(), 4, "the turn key papers the whole room")
	Session.hang_paper("", 0)
	builder._aim()
	_equal(room._tried[0], "", "a wall that was just cleared stays bare for a look")
	Session.hang_paper("", Wallpaper.EVERY_WALL)
	_equal(Session.garden.market.coins, 200, "every coin comes back")
	press.action = "tool_9"
	builder._unhandled_input(press)
	builder._aim()
	_equal([builder.paper.sort, builder.wall, room._tried[4]], [Wallpaper.FLOORING, Wallpaper.FLOOR, builder.paper.id], "the ninth key again goes to the floors")
	_check(builder.prompt_text().contains("Lay") and not builder.prompt_text().contains("whole room"), "which are laid: " + builder.prompt_text())
	builder._unhandled_input(press)
	builder._aim()
	_equal([builder.paper.sort, builder.wall, room._tried[4], room._curtains[5].tried], [Wallpaper.CURTAINS, 5, "", builder.paper.id], "and then to the curtains")
	_check(builder.prompt_text().contains("every window"), "for one window or all of them: " + builder.prompt_text())
	Session.hang_paper("stars", 7)
	_equal(builder._words_for([5, 6] as Array[int]), "the 2 windows you can change", "or only those that a friend may change")
	Session.hang_paper("", 7)
	press.action = "right_tool"
	builder._unhandled_input(press)
	_equal([5, 6, 7].map(func(place: int) -> String: return room._curtains[place].hung), [builder.paper.id, builder.paper.id, builder.paper.id], "the turn key hangs them everywhere")
	for place: int in [5, 6, 7]:
		Session.hang_paper("", place)
	press.action = "tool_9"
	builder._unhandled_input(press)
	builder._aim()
	_equal(builder.paper.sort, Wallpaper.PAPER, "and round again to the paper")
	press.action = "right_tool"
	var told: Array[String] = []
	var listen := func(text: String) -> void: told.append(text)
	Session.told.connect(listen)
	Session.garden.market.coins = builder.paper.cost * 3
	builder._aim()
	_check(builder.prompt_text().contains("Hang") and builder.prompt_text().contains("the whole room costs"), "too few coins for the whole room is said: " + builder.prompt_text())
	builder._unhandled_input(press)
	_check(Session.garden.walls.is_empty() and told.size() == 1 and told[0].contains("the whole room costs"), "and said again when it is asked for: %s" % [told])
	Session.told.disconnect(listen)
	Session.garden.market.coins = 200
	press.action = "build"
	builder._unhandled_input(press)
	_check(not builder.is_open and room._tried.all(func(paper: String) -> bool: return paper == ""), "putting the plans away rolls the paper up")
	builder._unhandled_input(press)
	_check(builder.is_open and builder.is_papering(), "and the same key brings the walls back")
	press.action = "tool_7"
	builder._unhandled_input(press)
	_check(not builder.is_papering() and room._tried.all(func(paper: String) -> bool: return paper == ""), "another group rolls the paper up")


## Points at the bed and walks onto it the way a player does.
func _test_furnishings() -> void:
	var garden := Garden.new()
	var spot := Vector3(1.37, 0, 0.62)
	_check(garden.decorate("beehive", spot, spot, 0.0, true).is_empty() and garden.decorate("tap", spot, spot, 0.0, true).is_empty(), "only decorations go in the cottage")
	_check(garden.decorate("moon_lamp", spot, spot, 0.0, true).is_empty(), "the mooncap waits for fireflies")
	garden.market.coins = 14
	var patch := garden.decorate("bench", spot, spot, 2.1, true)
	_equal(garden.market.coins, 0, "bench paid for once")
	_check(garden.decorate("bench", -spot, -spot, 0.0, true).is_empty(), "no overdrafts")
	var guest := Garden.new()
	guest.apply_patch(patch)
	var bench := guest.layout.free_at(spot, true)
	_check(bench and not guest.layout.free_at(spot), "guest sees the bench indoors, and only there")
	_equal(guest.layout.place_of(bench), MapData.ROOM + spot, "it stands in the room")
	garden.market.fireflies = Market.ALL_LIGHTS
	_check(garden.decorate("moon_lamp", Vector3(3.8, 0, 0), Vector3.ZERO, 0.0, true).is_empty(), "nothing goes into the wall")
	_check(garden.decorate("moon_lamp", MapData.BED, MapData.BED, 0.0, true).is_empty(), "or on the bed")
	_check(garden.decorate("moon_lamp", Vector3(0, 0, 2.2), Vector3.ZERO, 0.0, true).is_empty(), "or in the way in")
	_check(garden.arrange(bench, Vector3(9, 0, 9), 0.0).is_empty(), "or out of the room")
	_check(not garden.arrange(bench, Vector3(-1.2, 0, -2.3), 0.0).is_empty(), "furniture can be moved around")
	_check(not garden.decorate("moon_lamp", spot, spot, 0.0, true).is_empty(), "and leaves room for something else")
	_equal(Garden.from_dictionary(garden.to_dictionary()).layout.pieces, garden.layout.pieces, "the room survives saving")
	garden.take_back(bench)
	_equal(garden.market.coins, 14, "returning the bench returns its price")
	var saved := garden.to_dictionary()
	saved["pieces"][99] = {"kind": "beehive", "stand": spot, "turn": 0.0, "inside": true, "by": 1, "paid": 0}
	_check(Garden.from_dictionary(saved) == null, "invalid furniture rejected")


## Favors, projects and keepsakes all count, wherever friendship is shown.
func _test_friendship() -> void:
	var garden := Garden.new()
	var market := garden.market
	var pip := Neighbor.find("pip")
	_equal(pip.bond_words(market), "New neighbors", "strangers")
	garden.project.completed["sun"] = 0
	market.stories["pip"] = Market.STORIES.RESTORED
	_equal(market.friendship("pip"), 2, "a project and a keepsake count once each")
	_equal(pip.bond_words(market), "Getting to know you", "not quite friends")
	_equal(market.lesson_from("pip"), "", "nothing to teach yet")
	market.favors["pip"] = 1
	_equal(pip.bond_words(market), "Old friends", "friends")
	_check(market.lesson_from("pip") != "", "and they teach like it")
	var copy := Garden.from_dictionary(garden.to_dictionary())
	_equal(copy.market.friendship("pip"), 3, "it lasts in a save")
	copy.apply_patch({"market": market.to_dictionary()})
	_equal(copy.market.friendship("pip"), 3, "and in co-op")


func _test_frost_outlook() -> void:
	var weather := Weather.new(3)
	for day in range(1, 225):
		var words := GardenWords.outlook(weather, day)
		var is_cold := false
		for ahead in range(1, Market.FORECAST_DAYS + 1):
			is_cold = is_cold or weather.on(day + ahead).has_frost()
		if is_cold:
			_check(not words.contains("Nothing but ordinary"), "Wren mentions frost on day %d" % day)


## A neighbor may teach several recipes on the same visit.
func _test_showpieces() -> void:
	for neighbor in Neighbor.all():
		_check(PieceKind.all().any(func(kind: PieceKind) -> bool: return kind.teacher == neighbor.id), "every neighbor has something to teach")
	for kind in PieceKind.all():
		if kind.teacher == "":
			continue
		var neighbor := Neighbor.find(kind.teacher)
		var garden := Garden.new()
		var market := garden.market
		market.materials = kind.craft.duplicate()
		market.favors[neighbor.id] = Neighbor.FRIEND_AFTER - 1
		_check(garden.craft(kind.id).is_empty() and not market.can_craft(kind), "a %s has to be learned" % kind.title)
		_equal(market.materials, kind.craft, "and nothing is used up")
		market.add_produce("radish", 2, 1.0)
		market.requests[neighbor.id] = {"species": "radish", "count": 2, "coins": 5, "gift": ""}
		var words := market._give(neighbor.id)
		_check(words.contains(kind.title), "%s shows it to a friend" % neighbor.title)
		var guest := Garden.from_dictionary(garden.to_dictionary())
		guest.apply_patch(garden.craft(kind.id))
		_equal(guest.market.crafted.get(kind.id), 1, "and then anybody can make a %s" % kind.title)
		market.add_produce("radish", 2, 1.0)
		market.requests[neighbor.id] = {"species": "radish", "count": 2, "coins": 5, "gift": ""}
		_check(not market._give(neighbor.id).contains(kind.title), "it is only shown once")


func _test_play_pieces() -> void:
	var garden := Garden.new()
	garden.market.materials = {"wood": 125, "willow": 60, "clay": 60, "pinecone": 10, "wool": 4, "stone": 1}
	for friend in ["burdock", "pip", "bramble", "wren"]:
		garden.market.favors[friend] = Neighbor.FRIEND_AFTER
	garden.market.add_produce("pansy", 3, 1.0)
	for id: String in ["hopping_round", "balance_branch", "photo_board", "peapod_seesaw", "pinecone_skittles",
			"checked_blanket", "lidded_hamper", "mug_tray", "boot_bench", "hat_pegs", "footprint_mat", "pressed_bloom/pansy",
			"bark_slide", "willow_lookout", "ring_toss", "seed_pairs", "bee_and_snail", "pie_safe", "jam_crocks", "bread_board",
			"copper_pans", "dough_trough", "pie_stand", "umbrella_crock", "snail_theatre", "play_stall", "wooden_scales",
			"crown_pegs", "thimble_planter/pansy", "twig_washline", "matchbox_cart", "mouse_gate", "walnut_porch",
			"boot_scraper", "patchwork_quilt", "bedside_crate"]:
		_check(not garden.craft(id).is_empty(), "can make " + id)
		var kind := PieceKind.find(id)
		var model := PieceModel.create(kind, kind.size)
		_check((model.get_child(0) as MeshInstance3D).mesh.get_aabb().size.length() > 0.1, "model for " + id)
		model.free()
	var high := Vector3(3.9, 1.55, -1.9)
	_check(not garden.decorate("pressed_bloom/pansy", high, high, -PI / 2, true).is_empty(), "pressed flower hangs on the wall")
	_check(Garden.from_dictionary(garden.to_dictionary()).layout.pieces.values().any(
		func(piece: Dictionary) -> bool: return piece.kind == "pressed_bloom/pansy"), "frame remembers its one flower")
	for species in Species.all():
		if species.picture == "flower":
			_check(PlantShapes.pressed(species.id).get_aabb().size.length() > 0.01, "press a " + species.title)
	var bench := Vector3(1.2, 0, -0.4)
	_check(not garden.decorate("footprint_mat", bench, bench, 0, true).is_empty(), "mat goes on the floor")
	_check(not garden.decorate("boot_bench", bench, bench, 0, true).is_empty(), "bench sits over mat")
	var top := bench + Vector3(0.59, 0.495, 0)
	_check(not garden.decorate("mug_tray", top, top, 0, true).is_empty(), "tray sits at the end of the bench")
	var safe := Vector3(3.56, 0, 1.84)
	_check(not garden.decorate("pie_safe", safe, safe, -PI / 2, true).is_empty(), "pie safe in the cottage")
	var jars := safe + Vector3.UP * 1.157
	_check(not garden.decorate("jam_crocks", jars, jars, -PI / 2, true).is_empty(), "crocks on the pie safe")
	var pans := Vector3(3.86, 1.66, 1.84)
	_check(not garden.decorate("copper_pans", pans, pans, -PI / 2, true).is_empty(), "pans hang above the jam")
	var crate := Vector3(-1.68, 0, 1.71)
	_check(not garden.decorate("bedside_crate", crate, crate, 0, true).is_empty(), "a crate in the cottage")
	var posy := crate + Vector3.UP * 0.569
	_check(not garden.decorate("thimble_planter/pansy", posy, posy, 0, true).is_empty(), "a thimble goes on a crate")
	_check(Garden.from_dictionary(garden.to_dictionary()).layout.pieces.values().any(
		func(piece: Dictionary) -> bool: return piece.kind == "thimble_planter/pansy"), "the thimble remembers its flowers")
	var hanging := Vector3(-3.87, 1.18, 1.82)
	_check(not garden.decorate("patchwork_quilt", hanging, hanging, PI / 2, true).is_empty(), "there is room to hang the quilt")
	var lane := Skittles.new()
	var feet := Vector3(0, 0, 2.2)
	_equal(Skittles.target(feet, Vector3(-0.686, 0.5, 1.32) - feet), Skittles.RESET, "look at the reset handle")
	_equal(Skittles.target(Vector3.ZERO, Vector3.FORWARD), Skittles.NONE, "only from the front")
	for groove in range(-2, 3):
		var forward := Vector3(Skittles.CENTER + groove * Skittles.STEP, 0, -0.75) - feet
		_equal(Skittles.target(feet, forward), groove, "can aim for groove %d" % groove)
		lane.begin(lane.pins, groove)
		_check(lane.busy() and lane.before != lane.pins, "only one ball, hit the chosen pins")
		_check(Skittles.ball_at(groove, Skittles.RETURN).is_equal_approx(Skittles.ball_at(0, 0)), "ball returns to the start")
	_equal(lane.pins, 0, "all six down")
	var late := Skittles.new()
	late.begin(lane.before, lane.aim, 1.7)
	_check(late.pins == 0 and late.busy() and late.can_play(Skittles.RESET), "a late joiner sees the same final roll")
	var corner := Vector3(-0.9, 0, 2.2)
	_equal(Skittles.target(corner, Vector3(-0.05, -0.6, -0.75) - corner), 0, "can aim past the handle from the left")
	lane.begin(lane.pins, Skittles.RESET)
	_equal(lane.pins, Skittles.ALL, "all six up")


func _test_minigames() -> void:
	var eyes := Vector3(0.3, 1.0, 1.6)
	var feet := eyes - Vector3.UP
	for kind: String in ["seed_pairs", "bee_and_snail"]:
		for i in (8 if kind == "seed_pairs" else 9):
			_equal(Minigame.target(kind, eyes, eyes.direction_to(Minigame.cell(kind, i)), feet), i, "can aim at each square of " + kind)
	var pairs := Minigame.new("seed_pairs")
	_check(pairs.play(0) and not pairs.play(1), "wait until the tile is turned")
	pairs.started -= 2000
	_check(not pairs.play(0), "a tile cannot match itself")
	var other := (pairs.deck[0] + 1) % 4
	_check(pairs.play(pairs.deck.find(other)), "another plant")
	var visitor := Minigame.from_host(pairs.snapshot())
	_check(visitor.deck == pairs.deck and visitor.face_up(0) and visitor.busy(), "a visitor sees the mismatch")
	visitor.started -= 2000
	_check(not visitor.face_up(0), "mismatch turns back over")
	for seed in 4:
		_check(visitor.play(visitor.deck.find(seed)), "turn up a seed")
		visitor.started -= 2000
		_check(visitor.play(visitor.deck.rfind(seed)), "turn up its match")
		visitor.started -= 2000
	_check(visitor.complete() and visitor.play(0) and visitor.deck.is_empty(), "clear the completed set for a fresh deal")
	var board := Minigame.new("bee_and_snail")
	for move in [0, 1, 4, 2, 8]:
		_check(board.play(move), "take turns on empty squares")
		board.started -= 500
	_check(board.complete() and board.line() == 273 and board.prompt(0).contains("Bees win"), "a diagonal wins")
	_check(board.play(4) and board.marks == 0 and board.snails == 0, "start again")
	for move in [4, 0, 2, 6, 3, 5, 1, 7, 8]:
		_check(board.play(move), "fill the board")
		board.started -= 500
	_check(board.complete() and not board.line(), "draw with nine counters")
	var rings := Minigame.new("ring_toss")
	_check(not rings.play(25) and rings.play(8) and rings.marks == 0, "a toss between pegs misses")
	for i in 3:
		var peg := Vector3((i - 1) * Minigame.PEG_GAP, 0.7, Minigame.PEG_Z)
		var aim := Minigame.target("ring_toss", eyes, eyes.direction_to(peg), feet)
		rings.started -= 2000
		_check(rings.play(aim) and Minigame.peg(aim) == i, "land a ring on peg %d" % i)
		if i < 2:
			rings.started -= 2000
			_check(not rings.play(aim), "leave landed rings in place")
	_check(rings.complete() and not rings.play(4), "wait for the last ring to land")


func _test_play_props() -> void:
	for kind: String in PlayProp.KINDS:
		var game := Minigame.new(kind)
		_check(not game.play(-1) and not game.play(99), "invalid cue ignored for " + kind)
		var home := Node3D.new()
		var pose := MovingDecor.create(PieceKind.find(kind))
		home.add_child(pose)
		pose.setup(0, {"kind": kind})
		# The boats of a bowl only come out when they sail.
		_check(pose.get_child_count() > 0 or kind == "boat_bowl", "a complete icon for " + kind)
		home.free()
	var stage := Minigame.new("snail_theatre")
	for side in [-1, 1]:
		var eye := Vector3(0, 1, side * 1.3)
		for i in 3:
			var cue := Vector3((i - 1) * 0.425, 0.69, 0)
			_equal(Minigame.target(stage.kind, eye, eye.direction_to(cue), eye - Vector3.UP), i, "work the stage from either side")
	_check(stage.play(0) and not stage.play(1), "wait for the snail to bow")
	stage.started -= 2000
	_check(stage.play(1), "close the curtains")
	var late := Minigame.from_host(stage.snapshot())
	late.started -= 2000
	_check(late.prop.step == 1 and not late.play(2), "a late arrival sees a closed theatre")
	_check(late.play(1), "reopen the curtain")
	late.started -= 1000
	_check(late.play(2), "fly the bee")
	var scale := Minigame.new("wooden_scales")
	for fruit in 3:
		_equal(scale.prop.fruit(), fruit, "next fruit on the pan")
		for count in fruit + 1:
			_check(not scale.prop.balanced() and scale.play(0), "add one apple")
			scale.started -= 1000
		_check(scale.prop.balanced() and scale.prompt(0).contains("Just level"), "balance the " + PlayProp.FRUIT[fruit])
		_check(scale.play(0) and not scale.prop.apples(), "clear the pan")
		scale.started -= 1000
	_equal(scale.prop.step, 0, "all three fruits weighed")
	for kind in ["play_stall", "mouse_gate", "matchbox_cart"]:
		var toy := Minigame.new(kind)
		var cycle := 3 if kind == "play_stall" else 2
		for i in cycle:
			_check(toy.play(0) and not toy.play(0), "only one cue at a time for " + kind)
			toy = Minigame.from_host(toy.snapshot())
			_equal(toy.prop.step, (i + 1) % cycle, "shared state for " + kind)
			toy.started -= 2000
	var rain := DayWeather.new()
	rain.kind = DayWeather.Kind.DRIZZLE
	rain.ends = 12.0
	_check(not BuildView.after_rain(rain, 11) and BuildView.after_rain(rain, 13), "mouse ventures out after rain")
	rain.kind = DayWeather.Kind.SUN
	_check(not BuildView.after_rain(rain, 14), "prints disappear on dry days")
	var lines := PackedVector3Array([Vector3.ZERO])
	var doors := PackedVector3Array([Vector3(6, 0, 2)])
	_check(BuildView.mouse_path(lines, doors, Place.here.map()).is_empty(), "no trail across the whole garden")
	doors.append(Vector3(1, 0, 2))
	var trail := BuildView.mouse_path(lines, doors, Place.here.map())
	_check(not trail.is_empty() and trail[-1].origin.distance_to(doors[1]) < 0.05, "tracks end on the nearest doorstep")


## Crops and flowers as ingredients, and vases that remember their flower.
func _test_ingredients() -> void:
	var garden := Garden.new()
	var guest := Garden.from_dictionary(garden.to_dictionary())
	garden.market.materials = {"wood": 5, "stone": 1, "willow": 1, "clay": 4}
	_check(garden.craft("barrow_planter").is_empty(), "a barrow needs marigolds")
	garden.market.add_produce("marigold", 5, 1.0)
	guest.apply_patch(garden.craft("barrow_planter"))
	_equal([guest.market.crafted, guest.market.count_of("marigold")], [{"barrow_planter": 1}, 2], "they come out of the basket, for guests too")
	_check(garden.craft("flower_vase").is_empty() and garden.craft("flower_vase/tomato").is_empty(), "a vase has to be for a flower")
	_check(garden.craft("flower_vase/marigold").is_empty(), "and takes three of them")
	garden.market.add_produce("marigold", 1, 1.0)
	guest.apply_patch(garden.craft("flower_vase/marigold"))
	var spot := Vector3(1.2, 0, 0.6)
	guest.apply_patch(garden.decorate("flower_vase/marigold", spot, spot, 0.0, true))
	var saved := Garden.from_dictionary(guest.to_dictionary())
	var vase := saved.layout.free_at(spot, true)
	_equal([saved.layout.pieces.get(vase, {}).get("kind"), saved.market.crafted], ["flower_vase/marigold", {"barrow_planter": 1}], "it keeps its flower after loading")
	saved.take_back(vase)
	_equal(saved.market.crafted.get("flower_vase/marigold"), 1, "and in the inventory")
	# A drying rack takes any herb, and only herbs.
	garden.market.materials = {"wood": 3, "willow": 1}
	garden.market.add_produce("thyme", 3, 1.0)
	garden.market.add_produce("marigold", 3, 1.0)
	_check(garden.craft("drying_rack").is_empty() and garden.craft("drying_rack/marigold").is_empty(), "marigolds are no herb")
	_check(PieceKind.find("flower_vase/thyme") == null and PieceKind.find("cone_owl/thyme") == null, "and herbs only go where they belong")
	guest.apply_patch(garden.craft("drying_rack/thyme"))
	_equal([guest.market.crafted.get("drying_rack/thyme"), guest.market.count_of("thyme")], [1, 0], "three bunches of thyme hang up")
	_equal(PieceKind.find("drying_rack/thyme").title, "rack of thyme", "and it is called that")
	for herb in PieceKind.HERBS:
		_check(Species.find(herb) != null and PlantShapes.bunch(Species.find(herb)).get_surface_count() > 0, "%s can be hung up" % herb)
	for kind in PieceKind.all():
		if kind.is_free():
			_check(PieceKind.SHELVES.has(kind.shelf), "%s has its place among the sorts" % kind.id)
			_check(kind.cost > 0 or not kind.craft.is_empty() or kind.shelf in ["keepsakes", "wildlife"], "%s can be had somehow" % kind.id)
	# What cannot be bought is limited to what was made.
	garden.market.materials = {"stone": 6}
	garden.craft("stone_wall")
	garden.craft("stone_wall")
	var from := MapData.area_middle(Rect2i(7, 7, 1, 1))
	garden.decorate("stone_wall", from, from + Vector3(6.4, 0, 0), 0.0, false)
	var walls := garden.layout.pieces.values().filter(func(piece: Dictionary) -> bool: return piece["kind"] == "stone_wall").size()
	_equal([walls, garden.market.crafted.has("stone_wall")], [2, false], "a drag puts down only the walls there are")


func _test_tops_and_walls() -> void:
	var garden := Garden.new()
	garden.market.crafted = {"picnic_table": 1, "cone_hedgehog": 2, "log_stool": 1, "flower_vase/tulip": 1, "willow_mat": 1, "cone_garland": 2, "bookcase": 1}
	var spot := MapData.area_middle(Rect2i(8, 8, 1, 1))
	garden.decorate("picnic_table", spot, spot, 0.5, false)
	var table := garden.layout.free_at(spot)
	var top := spot + Vector3.UP * PieceKind.find("picnic_table").top.y
	_check(not garden.decorate("flower_vase/tulip", top, top, 0.0, false).is_empty(), "a vase stands on the table")
	_check(garden.decorate("cone_hedgehog", top, top, 0.0, false).is_empty(), "not two things in one spot")
	_check(garden.decorate("cone_hedgehog", spot, spot, 0.0, false).is_empty(), "or inside the table")
	_check(garden.decorate("log_stool", top + Vector3(0.4, 0, -0.2), top, 0.0, false).is_empty(), "a stool is too big to go on it")
	var riders := DecorSpots.riders(garden.layout, table)
	_equal(riders.size(), 1, "the table knows what is on it")
	_check(garden.why_keep(table) != "" and garden.take_back(table).is_empty(), "and stays until it is cleared: " + garden.why_keep(table))
	var guest := Garden.from_dictionary(garden.to_dictionary())
	guest.apply_patch(garden.arrange(table, spot + Vector3(1.0, 0, 0.4), 1.5))
	_equal(DecorSpots.riders(guest.layout, table), riders, "moving the table takes the vase along")
	_check(garden.layout.pieces[riders[0]]["stand"].distance_to(top + Vector3(1.0, 0, 0.4)) < 0.05, "in its own place")
	garden.take_back(riders[0])
	_check(not garden.take_back(table).is_empty(), "an empty table can go")
	_test_top_on_a_slope()
	_test_furniture()
	# In the cottage, things go on rugs and on the walls.
	_check(garden.decorate("cone_hedgehog", Vector3(1.0, 0.8, 0.2), Vector3(1.0, 0.8, 0.2), 0.0, true).is_empty(), "nothing floats in the air")
	var middle := Vector3(1.0, 0, 0.2)
	garden.decorate("willow_mat", middle, middle, 0.0, true)
	_check(not garden.decorate("log_stool", middle, middle, 0.0, true).is_empty(), "a stool stands on the mat")
	var high := Vector3(3.9, 1.9, -1.9)
	_check(garden.decorate("cone_garland", spot, spot, 0.0, false).is_empty(), "a garland needs a wall")
	_check(garden.decorate("cone_garland", Vector3(3.9, 1.6, 0.1), high, -PI / 2, true).is_empty(), "that has no window in it")
	_check(garden.decorate("cone_garland", Vector3(3.9, 0.2, -1.9), high, -PI / 2, true).is_empty(), "and not down by the floor")
	guest = Garden.from_dictionary(garden.to_dictionary())
	guest.apply_patch(garden.decorate("cone_garland", high, high, -1.4, true))
	var hung := guest.layout.pieces.values().filter(func(piece: Dictionary) -> bool: return piece["kind"] == "cone_garland")
	_check(hung.size() == 1 and absf(hung[0]["stand"].x - 3.92) < 0.01 and is_equal_approx(hung[0]["turn"], -PI / 2), "it lies flat against the wall: %s" % [hung])
	var below := Vector3(3.5, 0, -1.9)
	_check(not garden.decorate("bookcase", below, below, -PI / 2, true).is_empty() or garden.why_not_decorate([DecorSpots.create(PieceKind.find("bookcase"), below, -PI / 2, true)]) == "", "with room for furniture beneath")
	_equal(Garden.from_dictionary(garden.to_dictionary()).layout.pieces, garden.layout.pieces, "all of it survives saving")


## Every piece of furniture looks right in the menus, can be sat on or filled, and stands on the wall side.
func _test_furniture() -> void:
	var furniture: Array[PieceKind] = PieceKind.all().filter(func(kind: PieceKind) -> bool: return kind.shelf in ["seats", "tables", "storage"])
	_check(furniture.size() >= 45, "there is plenty of furniture: %d" % furniture.size())
	for kind in furniture:
		_check(ResourceLoader.exists("res://assets/ui/items/%s.png" % kind.id), "%s has a picture" % kind.title)
		_check(kind.shelf != "seats" or not kind.seats.is_empty(), "%s can be sat on" % kind.title)
		for seat in kind.seats:
			_check(absf(seat.x) < kind.foot.x / 2.0 and seat.y > 0.1 and seat.y < 0.8, "and its seat is within it: %s" % seat)
		if kind.top != Vector3.ZERO:
			_check(kind.top.x <= kind.foot.x + 0.02 and kind.top.z <= kind.foot.y + 0.02, "nothing on %s hangs over the edge" % kind.title)
	for id in FurnitureSolids.BOXES:
		_check(PieceKind.find(id) != null, "%s is a piece" % id)
	# A shelf on the wall holds things, though they are closer to the wall than furniture may be.
	var garden := Garden.new()
	garden.market.crafted = {"wall_shelf": 1, "clay_snail": 1, "candle_cluster": 1}
	var high := Vector3(3.9, 1.3, -1.9)
	_check(not garden.decorate("wall_shelf", high, high, -PI / 2, true).is_empty(), "a shelf hangs on the wall: " + garden.why_not_decorate([DecorSpots.create(PieceKind.find("wall_shelf"), high, -PI / 2, true)]))
	var shelf: Dictionary = garden.layout.pieces.values().filter(func(piece: Dictionary) -> bool: return piece["kind"] == "wall_shelf")[0]
	var on_it: Vector3 = shelf["stand"] + Vector3(0.0, PieceKind.find("wall_shelf").top.y, PieceKind.find("wall_shelf").top_offset.y)
	for small: String in ["clay_snail", "candle_cluster"]:
		var piece := DecorSpots.create(PieceKind.find(small), on_it, -PI / 2, true)
		_check(DecorSpots.is_on_any(garden, piece), "%s is on it" % small)
		piece["stand"] = DecorSpots.slid_in(piece, DecorSpots.WALLS)
		_equal(garden.why_not_decorate([piece]), "", "%s fits on the shelf" % small)
	# Tall furniture goes in front of the flower box and the shelf of pots, low furniture under them.
	_equal(DecorSpots.past_shelves(PieceKind.find("wardrobe"), Vector3(0.5, 0, -3.0), 0.0), DecorSpots.PAST_CURTAINS, "a wardrobe stands in front of the curtains")
	_equal(DecorSpots.past_shelves(PieceKind.find("wardrobe"), Vector3(2.4, 0, -3.0), 0.0), DecorSpots.PAST_SHELF, "and of the shelf of pots")
	_equal(DecorSpots.past_shelves(PieceKind.find("hall_table"), Vector3(0.5, 0, -3.0), 0.0), 0.0, "a hall table goes under it")
	_equal(DecorSpots.past_shelves(PieceKind.find("tall_clock"), Vector3(4.0, 0, 1.6), -PI / 2.0), 0.0, "a clock goes right up to a bare wall")
	on_it.y = 0.0
	_check(garden.decorate("clay_snail", on_it, on_it, 0.0, true).is_empty(), "but not on the floor so near the wall")


## A wall climbs with the ground, and so does its top.
func _test_top_on_a_slope() -> void:
	var garden := Garden.new()
	garden.market.crafted = {"stone_wall": 1, "cone_hedgehog": 1}
	var map := Place.here.map()
	var steepest := 0.0
	var wall := {}
	for x in range(-21, 22):
		for z in range(-21, 22):
			var spot := map.on_ground(Vector2(x, z))
			var piece := DecorSpots.create(PieceKind.find("stone_wall"), spot, 0.0, false)
			var climb := absf(BuildView.pose_of(piece).basis.x.y)
			if climb > steepest and garden.why_not_decorate([piece]) == "":
				steepest = climb
				wall = piece
	_check(steepest > 0.08, "there is a slope to build on: %.2f" % steepest)
	garden.decorate("stone_wall", wall["stand"], wall["stand"], 0.0, false)
	var id := garden.layout.free_at(wall["stand"])
	var on_top := Vector3(0.6, PieceKind.find("stone_wall").top.y, 0)
	var stand := BuildView.pose_of(garden.layout.pieces[id]) * on_top
	_check(not garden.decorate("cone_hedgehog", stand, stand, 0.0, false).is_empty(), "a hedgehog stands at the high end of a sloped wall")
	var riders := DecorSpots.riders(garden.layout, id)
	_equal(riders.size(), 1, "and the wall knows about it")
	if riders.is_empty():
		return
	garden.arrange(id, wall["stand"], PI)
	var carried: Vector3 = BuildView.pose_of(garden.layout.pieces[id]).affine_inverse() * garden.layout.pieces[riders[0]]["stand"]
	_check(carried.distance_to(on_top) < 0.01, "turned around, it is still on its end: %s" % carried)


func _test_gates() -> void:
	var garden := Garden.new()
	garden.market.crafted = {"stone_wall": 2, "garden_gate": 1, "picket_fence": 2}
	var from := MapData.area_middle(Rect2i(7, 7, 1, 1))
	garden.decorate("stone_wall", from, from + Vector3(1.6, 0, 0), 0.0, false)
	var gate := DecorSpots.create(PieceKind.find("garden_gate"), from + Vector3(2.6, 0, 0.3), 0.3, false)
	gate = DecorSpots.gate_joined(garden, gate)
	_check(gate["stand"].distance_to(from + Vector3(2.4, 0, 0)) < 0.1 and absf(gate["turn"]) < 0.01, "a gate lines up with the end of a wall: %s" % [gate])
	_check(not garden.decorate("garden_gate", gate["stand"], gate["stand"], gate["turn"], false).is_empty(), "and stands there")
	var join := DecorSpots.joined(garden, from + Vector3(3.3, 0, 0.1), false)
	_check(join[1].x > 0.99, "the next fence leads on from the gate")
	_check(not garden.decorate("picket_fence", join[0], join[0] + Vector3(1.6, 0, 0), 0.0, false).is_empty(), "of any kind")


## Sits down on a bench in the cottage and gets up again.
func _sit_down(gnome: Gnome, press: InputEventAction) -> void:
	var spot := Vector3(1.2, 0, -0.4)
	Session.decorate("bench", spot, spot, 0.0, true)
	var bench := Session.garden.layout.free_at(spot, true)
	gnome.stand_at(MapData.ROOM + spot + Vector3(0.3, 0, 1.0))
	gnome.face(0.0)
	gnome.belt._look()
	_check(gnome.belt.seat_target.x == bench, "a bench can be sat on: %s" % gnome.belt.seat_target)
	press.action = "interact"
	gnome.belt._unhandled_input(press)
	_equal(Session.seated, {Session.own_id(): Vector2i(bench, gnome.belt.seat_target.y if gnome.belt.seat_target.x else 1)} as Dictionary[int, Vector2i], "E takes the seat")
	for i in 60:
		gnome._physics_process(1.0 / 60)
	_check(gnome.is_sitting and gnome.position.distance_to(MapData.ROOM + spot) < 0.75, "the gnome is on it, at %s" % (gnome.position - MapData.ROOM - spot))
	_check((-gnome.global_basis.z).dot(Vector3.BACK) > 0.99, "with its back against the back of the bench")
	Session.seated[99] = Vector2i(bench, 0)
	Session.take_back(bench)
	Session.seated.erase(99)
	_check(Session.garden.layout.pieces.has(bench), "nobody pulls it out from under a gnome")
	Input.action_press("move_forward")
	gnome._physics_process(1.0 / 60)
	Input.action_release("move_forward")
	gnome._physics_process(1.0 / 60)
	_check(not gnome.is_sitting and Session.seated.is_empty(), "walking off gets up")
	_check(gnome.position.distance_to(MapData.ROOM + spot + Vector3(0.3, 0, 1.0)) < 0.3, "back where the gnome stood")
	Session.take_back(bench)
	_check(not Session.garden.layout.pieces.has(bench), "and then the bench can go")


func _play_outdoors(gnome: Gnome, press: InputEventAction) -> void:
	var spot := MapData.area_middle(Rect2i(8, 8, 1, 1))
	var feet := spot + Vector3(0, 0, 2.24)
	gnome.stand_at(feet)
	gnome.face(0.0)
	Session.garden.market.store("pinecone_skittles", 1)
	Session.decorate("pinecone_skittles", spot, spot, 0.0, false)
	var lane := Session.garden.layout.free_at(spot)
	_check(lane != 0, "skittles fit the lawn")
	if not lane:
		return
	Session.play_skittles(lane, 2, feet + Vector3.BACK * 20)
	_check(Session.lanes.is_empty(), "a faraway player cannot take a turn")
	gnome.belt._look()
	_equal(Session.aiming, Vector2i(lane, 0), "looking along the lane aims at the middle")
	gnome.belt._unhandled_input(press)
	if not Session.lanes.has(lane):
		_check(false, "interact rolls the ball")
		return
	var game := Session.lanes[lane]
	_equal(game.pins, 46, "both middle cones fall")
	Session.play_skittles(lane, 2, feet)
	_equal(game.pins, 46, "the ball has to come back first")
	game.started -= 3000
	Session.play_skittles(lane, 2, feet)
	_equal(game.pins, 14, "the next roll leaves the first cones down")
	Session.play_skittles(lane, Skittles.RESET, feet)
	_equal(game.pins, Skittles.ALL, "the lever can reset a roll in progress")
	_check(gnome.belt.game_prompt().contains("Standing"), "the player can see the reset in progress")
	Session.arrange(lane, spot, PI)
	_check(not Session.lanes.has(lane), "turning the lane starts fresh")
	Session.take_back(lane)
	Session.garden.market.store("peapod_seesaw", 1)
	Session.decorate("peapod_seesaw", spot, spot, 0.0, false)
	var seesaw := Session.garden.layout.free_at(spot)
	var motion := MovingDecor.new()
	add_child(motion)
	motion.setup(seesaw, {"kind": "peapod_seesaw"})
	Session.sit(seesaw, 0)
	motion._process(0.6)
	_check(motion._pea.position.x > 0.95, "the pea balances one rider")
	Session._apply_seat(2, Vector2i(seesaw, 1))
	motion._process(0.6)
	_check(is_zero_approx(motion._pea.position.x), "the pea makes room for a second rider")
	Session._apply_seat(2, Session.NO_SEAT)
	Session.stand_up()
	Session.take_back(seesaw)
	motion.free()


func _play_market(gnome: Gnome, press: InputEventAction) -> void:
	var spot := MapData.area_middle(Rect2i(8, 8, 1, 1))
	var top := spot + Vector3(0.52, 0.75, 0)
	for kind in ["play_stall", "wooden_scales"]:
		Session.garden.market.store(kind, 1)
	Session.decorate("play_stall", spot, spot, 0.0, false)
	var stall := Session.garden.layout.free_at(spot)
	if not stall:
		_check(false, "the market stall fits the lawn")
		return
	var wrong := DecorSpots.create(PieceKind.find("wooden_scales"), spot + Vector3(-0.52, 0.75, 0), 0, false)
	_check(not DecorSpots.is_on(wrong, Session.garden.layout.pieces[stall]), "the produce box is reserved")
	Session.decorate("wooden_scales", top, top, 0.0, false)
	var scales := 0
	for id in Session.garden.layout.pieces:
		if Session.garden.layout.kind_of(id).id == "wooden_scales":
			scales = id
	_check(scales != 0, "room on the right for scales")
	var view := gnome.builder._view
	_equal(view.looked_at(top + Vector3(0, 0.28, 1.5), Vector3.FORWARD, 3.0), scales, "pick the scales under the canopy in build mode")
	_equal(view.looked_at(top + Vector3(-1.04, 0.28, 1.5), Vector3.FORWARD, 3.0), stall, "pick the stall over the produce tray")
	gnome.face(0.0)
	for id in [stall, scales]:
		gnome.stand_at(spot + Vector3(0.52 if id == scales else -0.52, 0, 1.54))
		gnome.belt._look()
		_equal(Session.aiming, Vector2i(id, 0), "aim at each half of the counter")
		gnome.belt._unhandled_input(press)
		_check(Session.games.has(id) and Session.games[id].prop.step == 1, "interact with the selected toy")
	if scales:
		Session.take_back(scales)
	Session.take_back(stall)
	gnome.stand_at(spot + Vector3(0, 0, 1.5))


func _ride_slide(gnome: Gnome) -> void:
	var spot := MapData.area_middle(Rect2i(8, 8, 1, 1))
	Session.garden.market.store("bark_slide", 1)
	Session.decorate("bark_slide", spot, spot, PI / 2, false)
	var slide := Session.garden.layout.free_at(spot)
	_check(slide != 0, "room for the slide")
	if not slide:
		return
	gnome.stand_at(spot + Vector3(0.24, 1.22, 0))
	for i in 55:
		await get_tree().physics_frame
		gnome.walk(Vector2.ZERO, false, 1.0 / 60)
	_check(gnome.position.x > spot.x + 1.7 and gnome.position.y < spot.y + 0.25,
		"slide carries a gnome down the turned chute, reached %s" % (gnome.position - spot))
	Session.take_back(slide)


func _play_inside(gnome: Gnome, press: InputEventAction) -> void:
	var spot := Vector3(1.1, 0, -0.7)
	var top := spot + Vector3.UP * 0.7
	Session.garden.market.store("picnic_table", 1)
	Session.decorate("picnic_table", spot, spot, 0, true)
	var table := Session.garden.layout.free_at(spot, true)
	Session.garden.market.store("seed_pairs", 1)
	Session.decorate("seed_pairs", top, top, PI, true)
	var board := 0
	for id in Session.garden.layout.pieces:
		if Session.garden.layout.kind_of(id).id == "seed_pairs":
			board = id
	_check(table != 0 and board != 0, "a board on the cottage table")
	if not board or not table:
		return
	Session.play_game(board, 2, spot)
	_check(not Session.games.has(board), "a player outside cannot turn a tile inside")
	gnome.stand_at(MapData.ROOM + spot + Vector3(0, 0, 1.2))
	Session.sit(table, 0)
	for i in 45:
		gnome._physics_process(1.0 / 60)
	var target := BuildView.pose_of(Session.garden.layout.pieces[board]) * Minigame.cell("seed_pairs", 2)
	var look := gnome.belt.global_position.direction_to(target)
	gnome.face(atan2(-look.x, -look.z))
	gnome.pitch = asin(look.y)
	gnome._physics_process(1.0 / 60)
	gnome.belt._look()
	_equal(Session.aiming, Vector2i(board, 2), "can aim at the turned board while sitting")
	_check(gnome.belt.room_prompt().contains("tile"), "prompt for the game")
	gnome.belt._unhandled_input(press)
	_check(Session.games.has(board) and Session.games[board].first == 2, "interact turns over a tile")
	if Session.games.has(board):
		var motion := MovingDecor.new()
		motion.setup(board, {"kind": "seed_pairs"})
		var tile := motion.get_child(2) as MeshInstance3D
		_check(tile.basis.y.y < -0.99, "visitors see the turned tile picture up")
		Session.games[board].started -= 1000
		Session._apply_game(Session.own_id(), board, 0, 3, gnome.position)
		_equal(Session.games[board].serial, 1, "a late press for the same turn is ignored")
		var deck := Session.games[board].deck
		Session.play_game(board, deck.find((deck[2] + 1) % 4), gnome.position)
		Session.games[board].started -= 2000
		for i in 20:
			motion._process(1.0 / 60)
		_check(tile.basis.y.y > 0.99, "an unmatched tile turns picture down again")
		motion.free()
	Session.stand_up()
	gnome._physics_process(1.0 / 60)
	Session.take_back(board)
	_check(not Session.games.has(board), "putting the game away clears the deal")
	Session.take_back(table)
	gnome.pitch = 0.0
	gnome._eyes.rotation.x = 0.0
	gnome.face(0.0)


func _test_using_tools() -> void:
	var world := World.new()
	add_child(world)
	Session.start_solo(GnomeProfile.create("Moss", 0))
	world.enter()
	var gnome := world.own_gnome()
	gnome.set_physics_process(false)
	var mode := Controls.mouse_mode
	Controls.mouse_mode = Input.MOUSE_MODE_CAPTURED
	var press := InputEventAction.new()
	press.pressed = true
	press.action = "interact"
	_play_outdoors(gnome, press)
	_play_market(gnome, press)
	await _ride_slide(gnome)
	gnome.stand_at(Place.here.map().on_ground(Place.here.map().door))
	gnome.belt._look()
	gnome.belt._unhandled_input(press)
	_check(gnome.belt.indoors(), "the cottage door leads inside")
	for i in 18:
		await get_tree().physics_frame
		gnome.walk(Vector2.ZERO, false, 1.0 / 60)
	_check(gnome.is_on_floor(), "room floor supports the player")
	_play_inside(gnome, press)
	await _sit_down(gnome, press)
	await _decorate_room(gnome, press)
	gnome.stand_at(MapData.ROOM + Vector3(-2.95, 0, -0.1))
	gnome.belt._look()
	_check(gnome.belt._at_bed, "sleep by the quilt")
	var hud := Hud.new()
	var showed_map := Settings.show_minimap
	Settings.show_minimap = true
	add_child(hud)
	hud.begin(gnome)
	_check(not hud._minimap.visible, "the outdoor map stays out of the cottage")
	gnome.stand_at(MapData.ROOM + Vector3(0, 0, 2))
	gnome.face(PI)
	gnome.belt._look()
	press.action = "interact"
	gnome.belt._unhandled_input(press)
	_check(not gnome.belt.indoors() and gnome.belt.is_at_door, "step back into the same garden")
	_check(hud._minimap.is_visible_in_tree(), "the minimap returns outside")
	gnome.builder.open_with("bench")
	_check(not hud._minimap.visible, "the minimap makes room for building")
	gnome.builder.close()
	_check(hud._minimap.visible, "the map returns after building")
	Settings.show_minimap = false
	Settings.changed.emit()
	_check(not hud._minimap.visible, "the minimap can be put away in View")
	Settings.show_minimap = showed_map
	Settings.changed.emit()
	Controls.mouse_mode = mode
	gnome.face(0)
	gnome.position = Vector3(0.0, 0.0, -7.6)
	var bed: GardenView = world.find_children("*", "GardenView", true, false)[0]
	var eyes := gnome.position + Vector3.UP * Gnome.EYE_HEIGHT
	for slot: Vector2 in [BED + Vector2(5, 0) / 2.0, BED + Vector2(7, 1) / 2.0, BED + Vector2(3, 0) / 2.0]:
		var seen := bed.look_at_soil(eyes, (MapData.spot_position(slot, 0.24) - eyes).normalized(), Garden.Tool.SHOVEL)
		_equal(slot.distance_to(seen.get("spot", Vector2.INF)) < 0.15, true, "looking at a spot finds it: %s" % seen.get("spot"))
	_check(bed.look_at_soil(eyes, Vector3.FORWARD).is_empty(), "looking away finds nothing")

	# Clay is dug with the shovel, but there is no soil in view then.
	hud.visible = false
	Session.garden.wilds.standing[9001] = {"kind": "clay", "at": Vector2.ZERO, "left": 2}
	gnome.belt._look()
	gnome.belt.target = {}
	gnome.belt.node_target = 9001
	for tool in Garden.TOOL_NAMES.size():
		gnome.belt.tool = tool as Garden.Tool
		gnome.belt.offer = Session.garden.offer_node(9001, gnome.belt.tool)
		_check(str(hud._prompt_text()).contains("lay patch"), "a clay patch has a prompt with the %s: %s" % [Garden.TOOL_NAMES[tool], hud._prompt_text()])
		_check(not gnome.belt.picks_dig_count(), "and no choice of holes")
	hud.free()
	Session.garden.wilds.standing.erase(9001)

	gnome.position = Vector3(0.0, 0.05, -8.4)
	gnome.face(PI)
	for step in 90:
		await get_tree().physics_frame
		gnome.walk(Vector2(0.0, -1.0), false, 1.0 / Engine.physics_ticks_per_second)
	_check(gnome.position.z > -5.5 and gnome.position.y > 0.15, "gnomes stroll onto the bed, reached %s" % gnome.position)
	Session.leave()
	world.queue_free()
