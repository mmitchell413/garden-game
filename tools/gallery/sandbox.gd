extends RefCounted
## A pretend game for the gallery: a purse with one of everything and a garden full of plants.
## It is never saved, and it leaves the player's own garden and settings as they were.

const ForcedWeather := preload("res://tools/gallery/forced_weather.gd")
const PLENTY := 99
## Bed kind -> where it lies on the lawn.
const BEDS := {
	"raised_bed": Rect2i(0, 1, 5, 3), "metal_bed": Rect2i(13, 1, 5, 3), "pond": Rect2i(13, 8, 5, 3), "basic_bed": Rect2i(0, 8, 5, 3),
}
const PIECES := {
	"trellis": Vector2i(1, 2), "sprinkler": Vector2i(14, 5), "birdhouse": Vector2i(6, 9), "butterfly_dish": Vector2i(8, 9),
	"bee_hotel": Vector2i(10, 9), "ladybug_logs": Vector2i(6, 7), "beehive": Vector2i(8, 7), "bench": Vector2i(10, 7),
	"glow_post": Vector2i(6, 0), "fire_ring": Vector2i(12, 6), "scarecrow": Vector2i(11, 0), "stone_bath": Vector2i(6, 11),
	"snow_friend": Vector2i(11, 11), "sun_wheel": Vector2i(0, 6),
}
const PLANTED: Array[String] = ["tomato", "sunflower", "lettuce", "radish", "pea", "marigold", "carrot", "rose", "strawberry", "kale", "tulip", "dahlia"]
const IN_POND: Array[String] = ["lotus"]

var weather := ForcedWeather.new()
var _settings := {}
var _settings_file := PackedByteArray()
var _had_file := false


## Remembers how things were and starts the pretend game.
func open() -> void:
	for key in Settings._keys():
		var value: Variant = Settings.get(key)
		_settings[key] = value.duplicate() if value is Dictionary else value
	_had_file = FileAccess.file_exists(Settings.PATH)
	if _had_file:
		_settings_file = FileAccess.get_file_as_bytes(Settings.PATH)
	Session.start_solo(Settings.profile())
	Session.weather = weather
	fill_purse(Session.garden.market)
	fill_lawn(Session.garden)
	Session.garden_replaced.emit()


func close() -> void:
	Engine.time_scale = 1.0
	Session.leave()
	for key: String in _settings:
		Settings.set(key, _settings[key])
	if _had_file:
		var file := FileAccess.open(Settings.PATH, FileAccess.WRITE)
		if file:
			file.store_buffer(_settings_file)
			file.close()
	elif FileAccess.file_exists(Settings.PATH):
		DirAccess.remove_absolute(Settings.PATH)
	# Later, when nothing of the gallery is left to hear it.
	Settings.changed.emit.call_deferred()


## Goes to another garden, with the same purse and a full lawn there too.
func travel(place: Place) -> void:
	var garden := Garden.new()
	garden.market = Session.garden.market
	fill_lawn(garden)
	Session._stand_in(place, garden, weather)
	Session.garden_replaced.emit()


static func fill_purse(market: Market) -> void:
	market.coins = 12345
	market.earned = 99999
	market.compost = PLENTY
	market.nights = 200
	market.pickings = 5000
	for species in Species.all():
		market.seeds[species.id] = 12
		market.stocked[species.id] = true
		market.add_produce(species.id, 7, 0.95)
		market.harvested[species.id] = 40
		market.best[species.id] = 1.0
	for variety in Variety.all():
		market.seeds[variety.packet] = 12
	market.give_name("own.dahlia.f4c93e.d0302f.cactus", "Lantern Fox")
	market.give_name("own.rose.f0a3b4.7d1733.open", "Velvet Blush")
	for material in RawMaterial.all():
		market.materials[material.id] = PLENTY
	for kind in PieceKind.all():
		if not kind.craft.is_empty():
			market.crafted[kind.id] = 3
	for upgrade in Upgrade.all():
		market.levels[upgrade.id] = upgrade.steps.size()
	for id: String in Market.HONEY:
		market.jars[id] = 9
	for id: String in Market.RECIPES:
		market.picnic[id] = true
	for id: String in Market.VISITOR_NAMES:
		market.visits[id] = true
	for neighbor in Neighbor.all():
		market.favors[neighbor.id] = 12
	for place in Place.all():
		market.gardens[place.id] = true
		for ground: String in place.land.get("grounds", {}):
			market.grounds[Market.GROUNDS.key(place, ground)] = true
	for id: String in Market.LOCAL.FINDS:
		market.finds[id] = 3
	for i in Market.FISH.NAMES.size():
		market.fish_records[Market.FISH.IDS[i]] = Market.FISH.MAX_CM[i]
	market.butterflies = (1 << Market.WINGS.NAMES.size()) - 1
	market.birds = (1 << Market.WINGS.GUIDE.BIRD_NAMES.size()) - 1
	market.fireflies = Market.ALL_LIGHTS
	market.prizes = 0b1111
	market.clover_days = 60
	for id: String in market.post.LETTERS:
		market.post.letters.append({"id": id, "day": 3, "place": Place.HOME})


static func fill_lawn(garden: Garden) -> void:
	for id: String in BEDS:
		garden.build(id, BEDS[id].position, BEDS[id].end - Vector2i.ONE)
	for x in range(6, 12):
		garden.build("gravel", Vector2i(x, 5), Vector2i(x, 5))
	for id: String in PIECES:
		if PieceKind.find(id):
			garden.build(id, PIECES[id], PIECES[id])
	var next := 0
	for bed in garden.layout.beds():
		var area := garden.layout.area_of(bed)
		var kinds := IN_POND if garden.layout.kind_of(bed).is_pond else PLANTED
		for y in area.size.y:
			for x in range(0, area.size.x, 1 if kinds == PLANTED else 2):
				var species := Species.find(kinds[next % kinds.size()])
				next += 1
				if species.spacing > 1.5 and x % 2 == 1:
					species = Species.find("radish")
				# From half grown to ripe, so a bed is never all one size.
				var growth := species.days * (0.5 + 0.5 * fposmod(next * 0.618, 1.0)) if next % 3 == 0 else float(species.days)
				garden._put_plant(garden._next_id, {"species": species.id, "spot": Vector2(area.position) + Vector2(x + 0.5, y + 0.5),
					"growth": growth, "care": 20.0, "nights": 20, "settled": true}.merged(Garden.NEW_PLANT))
				garden._next_id += 1
		for square in Layout.squares_in(area):
			garden.soil[square]["moisture"] = 0.8
	garden.market.coins = 12345
