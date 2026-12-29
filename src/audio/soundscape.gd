class_name Soundscape
extends Node
## What the garden sounds like by itself: air, leaves, rain, water and fires as loops that swell
## and fade, with single birds, bees and frogs around the listener now and then.

const LOOPS: Array[String] = ["breeze", "wind", "rain", "hail", "crickets", "sea", "brook", "pond", "trickle", "fire", "hive"]
const EASE := 0.6
const SILENT := 0.004
## The rooms of the cottages lie below this.
const INDOORS := -20.0
## The sea is heard from this far away.
const SEA_REACH := 45.0
const BROOK_REACH := 16.0
const POND_REACH := 11.0
## Decorations that go on sounding: the loop, how loud it is up close, and how far it carries.
const HUMMING := {
	"fire_ring": ["fire", 0.9, 10.0], "clay_stove": ["fire", 0.6, 8.0], "cone_torch": ["fire", 0.4, 7.0],
	"bamboo_torch": ["fire", 0.35, 7.0], "frog_spout": ["trickle", 0.8, 9.0], "bubble_stone": ["trickle", 0.6, 9.0],
	"bamboo_tipper": ["trickle", 0.5, 8.0], "beehive": ["hive", 0.8, 7.0],
	"stone_hearth": ["fire", 0.55, 7.0],
	"tiered_fountain": ["trickle", 0.9, 11.0], "little_waterfall": ["trickle", 1.0, 12.0], "clam_fountain": ["trickle", 0.6, 8.0],
	"spout_basin": ["trickle", 0.5, 7.0], "log_spring": ["trickle", 0.7, 9.0], "water_channel": ["trickle", 0.25, 4.0],
}
## Seconds between looks at what stands nearby.
const LOOK_SECONDS := 0.25
## A small sound comes this often, in seconds.
const LEAST_WAIT := 4.0
const MOST_WAIT := 13.0
const THUNDER_LEAST := 25.0
const THUNDER_MOST := 60.0

var _players: Dictionary[String, AudioStreamPlayer] = {}
var _levels: Dictionary[String, float] = {}
var _wait := 3.0
var _thunder_wait := 8.0
var _look_wait := 0.0
var _near: Dictionary[String, float] = {}


func _ready() -> void:
	for sound in LOOPS:
		var player := AudioStreamPlayer.new()
		player.bus = "Nature"
		add_child(player)
		_players[sound] = player
		_levels[sound] = 0.0


## Called every frame with the hour and weather on screen, and where the listener is.
func listen(hour: float, today: DayWeather, view: WeatherView, map: MapData, at: Vector3, delta: float) -> void:
	var wanted := levels_for(hour, today, view, map, Vector2(at.x, at.z))
	if at.y < INDOORS:
		wanted["brook"] = 0.0
		wanted["pond"] = 0.0
	_look_wait -= delta
	if _look_wait <= 0.0:
		_look_wait = LOOK_SECONDS
		_near = near_levels(hour, today, Session.garden.layout, at)
	wanted.merge(_near)
	for sound in LOOPS:
		_levels[sound] = lerpf(_levels[sound], wanted[sound], 1.0 - exp(-EASE * delta))
		var player := _players[sound]
		if _levels[sound] < SILENT:
			if player.playing:
				player.stop()
			continue
		player.volume_linear = _levels[sound]
		if not player.playing:
			if player.stream == null:
				player.stream = Sounds.find_loop(sound)
			player.play(randf() * 15.0)
	_wait -= delta
	if _wait <= 0.0:
		_wait = randf_range(LEAST_WAIT, MOST_WAIT)
		_call_out(caller(hour, today, view, map), at)
	if today.kind == DayWeather.Kind.STORM and view.falling > 0.3:
		_thunder_wait -= delta
		if _thunder_wait <= 0.0:
			_thunder_wait = randf_range(THUNDER_LEAST, THUNDER_MOST)
			Sounds.play_at("thunder", at + Vector3(8.0, 6.0, 0.0).rotated(Vector3.UP, randf() * TAU), -4.0, "Nature", 0.9)


## How loud each loop should be, from 0 to 1.
static func levels_for(hour: float, today: DayWeather, view: WeatherView, map: MapData, at: Vector2) -> Dictionary[String, float]:
	var night := SkyRig.darkness(hour)
	var is_snow := today.kind == DayWeather.Kind.SNOW
	var is_hail := today.kind == DayWeather.Kind.HAIL
	var gusts := clampf(inverse_lerp(0.4, 1.0, view.breeze), 0.0, 1.0)
	var shore := 0.0
	if map.land.has("sea"):
		var angle := at.angle() if at.length() > 1.0 else 0.0
		shore = clampf(1.0 - (map.reach_towards(angle) - at.length()) / SEA_REACH, 0.25, 1.0)
	return {
		"breeze": 0.5 * (1.0 - gusts) * (0.6 if is_snow else 1.0),
		"wind": 0.9 * gusts,
		"rain": 0.0 if is_snow or is_hail else 0.9 * view.falling,
		"hail": 0.8 * view.falling if is_hail else 0.0,
		"crickets": 0.7 * night * clampf(inverse_lerp(56.0, 68.0, today.high), 0.0, 1.0) * (1.0 - view.falling),
		"sea": 0.7 * shore,
		"brook": 0.8 * _nearness(map.water_distance(at, true), BROOK_REACH),
		"pond": 0.7 * _nearness(map.water_distance(at, false), POND_REACH),
	}


## Somebody can light the hearth in the cottage before dusk.
static func _is_lit(id: int) -> bool:
	return Session.garden != null and Session.clock != null and WinterEvening.burns(Session.garden, Place.here.id, id, Session.clock.day, Session.clock.hour)


## The same for fires, trickling water and beehives, by the closest of each.
static func near_levels(hour: float, today: DayWeather, layout: Layout, at: Vector3) -> Dictionary[String, float]:
	var levels: Dictionary[String, float] = {"fire": 0.0, "trickle": 0.0, "hive": 0.0}
	var burns := SkyRig.darkness(hour) > BuildView.FIRE_LIT
	var flies := hour >= 7.0 and hour < 18.0 and Garden.insects_fly(today)
	for id in layout.pieces:
		var humming: Array = HUMMING.get(layout.pieces[id]["kind"], [])
		if WaterDecor.FEATURES.has(layout.pieces[id]["kind"]) and WaterDecor.is_frozen():
			continue
		if humming.is_empty() or (humming[0] == "fire" and not burns and not _is_lit(id)) or (humming[0] == "hive" and not flies):
			continue
		var level: float = humming[1] * _nearness(layout.place_of(id).distance_to(at), humming[2])
		levels[humming[0]] = maxf(levels[humming[0]], level)
	return levels


## From 1 beside something to 0 where it can no longer be heard.
static func _nearness(distance: float, reach: float) -> float:
	return clampf(1.0 - distance / reach, 0.0, 1.0) ** 2


## The bird, bee or frog that suits the hour and the weather, or "".
static func caller(hour: float, today: DayWeather, view: WeatherView, map: MapData) -> String:
	if view.falling > 0.25 or today.kind in [DayWeather.Kind.STORM, DayWeather.Kind.HAIL]:
		return ""
	var is_dark := SkyRig.darkness(hour) > 0.5
	var choices: Array[String] = []
	if is_dark:
		choices = ["owl", "", ""]
		if today.high > 60.0:
			choices.append("frog")
	else:
		choices = ["robin", "dove"]
		if today.high > 45.0:
			choices.append_array(["songbird", "songbird", "robin"])
		if today.high > 60.0 and today.kind != DayWeather.Kind.WIND:
			choices.append("bee")
		if map.land.has("sea"):
			choices.append_array(["gull", "gull"])
		if today.high <= 45.0:
			# Winter is nearly silent.
			choices.append_array(["", "", ""])
	return choices.pick_random()


func _call_out(who: String, at: Vector3) -> void:
	if who == "":
		return
	var is_near := who in ["bee", "frog"]
	var way := Vector3(randf_range(3.0, 5.0) if is_near else randf_range(9.0, 17.0), 0.4 if is_near else randf_range(3.0, 6.0), 0.0)
	Sounds.play_at(who, at + way.rotated(Vector3.UP, randf() * TAU), -2.0, "Nature")
