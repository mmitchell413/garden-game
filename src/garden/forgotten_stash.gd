class_name ForgottenStash
## The seeds that Hazel buries in open soil and forgets. A stash stays in the market book until the
## next morning in the same garden, and then a seedling comes up where it was.

## Nights between one stash and the next, and how many of a best friend's are rare.
const PAUSE := 3
const PAUSE_OF_A_FRIEND := 2
const RARE_SHARE := 0.4
## The most days she puts up with, so that the surprise is ready before the season is over.
const LONGEST := 24.0
const LONGEST_RARE := 45.0
const TRIES := 60
## How near the edge of a bed she digs.
const FROM_EDGE := 0.3
const CORNER := 0.6


static func is_due(market: Market, place_id: String) -> bool:
	return not market.stashes.has(place_id) and market.nights - market.stash_night >= (PAUSE_OF_A_FRIEND if market.bond("hazel") >= Market.BEST else PAUSE)


## A seed to hide today, or null. In winter there is nothing to sow outdoors.
static func pick_seed(market: Market, day: int, dice: RandomNumberGenerator) -> Species:
	var is_rare := market.bond("hazel") >= Market.BEST and dice.randf() < RARE_SHARE
	for tier: String in ["rare", "common"] if is_rare else ["common"]:
		var pool := Species.all().filter(func(species: Species) -> bool:
			return species.tier == tier and species.start == "seed" and (is_rare or not species.is_yearly) and not species.is_pond_plant() and not species.wants_glass \
				and species.days <= (LONGEST_RARE if tier == "rare" else LONGEST) and Climate.here().night_low(day) - Climate.COLD_SPELL >= species.hardy_to and GardenWords.is_worth_planting(species, day))
		# Where one rare plant is all there is, it should not come up every other time.
		if not pool.is_empty() and (tier == "common" or dice.randf() * 3.0 < pool.size()):
			return pool[dice.randi() % pool.size()]
	return null


## An open spot by the edge of a bed with room for this plant when it is grown, or Vector2.INF.
static func find_spot(garden: Garden, species: Species, around: Vector2, reach: float, dice: RandomNumberGenerator) -> Vector2:
	var beds: Dictionary[int, bool] = {}
	for square in garden.soil:
		if around.distance_to(_on_map(Vector2(square) + Vector2.ONE * 0.5)) < reach:
			beds[garden.layout.bed_at(square)] = true
	var open := beds.keys().filter(func(bed: int) -> bool: return not garden.layout.kind_of(bed).is_pond)
	if open.is_empty():
		return Vector2.INF
	for i in TRIES:
		var area := Rect2(garden.layout.area_of(open[dice.randi() % open.size()]))
		# Away from the corners, where the posts are.
		var room := area.grow(-minf(CORNER, minf(area.size.x, area.size.y) / 2.0))
		var spot := room.position + Vector2(dice.randf(), dice.randf()) * room.size
		match dice.randi() % 4:
			0: spot.x = area.position.x + FROM_EDGE
			1: spot.x = area.end.x - FROM_EDGE
			2: spot.y = area.position.y + FROM_EDGE
			3: spot.y = area.end.y - FROM_EDGE
		if around.distance_to(_on_map(spot)) < reach and has_room(garden, spot, species):
			return garden.inside_bed(spot)
	return Vector2.INF


static func _on_map(spot: Vector2) -> Vector2:
	var at := MapData.spot_position(spot)
	return Vector2(at.x, at.z)


static func has_room(garden: Garden, spot: Vector2, species: Species) -> bool:
	return garden.has_spot(spot) and not garden.layout.piece_at(PieceKind.Layer.COVER, Vector2i(spot.floor())) and not garden.layout.kind_of(garden.bed_under(spot)).is_pond and garden._is_free(garden.inside_bed(spot)) \
		and not garden.is_hole_cramped(garden.inside_bed(spot), species) and garden._bed_room(species, garden.bed_under(spot)) >= 1.0


## The morning after: a seedling where there is still room, or else the seed goes in the seed box.
static func come_up(garden: Garden, tomorrow: DayWeather, report: Dictionary) -> void:
	var market := garden.market
	var stash: Dictionary = market.stashes.get(Place.here.id, {})
	if stash.is_empty():
		return
	market.stashes.erase(Place.here.id)
	var species := Species.find(stash.species)
	var is_too_cold := tomorrow.low < species.hardy_to
	if is_too_cold or not has_room(garden, stash.spot, species):
		market.seeds[species.id] = market.seeds.get(species.id, 0) + 1
		report["too_cold" if is_too_cold else "dug_up"] = [species.id]
		return
	garden._put_plant(garden._next_id, {"species": species.id, "spot": garden.inside_bed(stash.spot), "growth": species.sprout_days, "luck": randf()}.merged(Garden.NEW_PLANT))
	garden._next_id += 1
	report["forgotten"] = [species.id]
