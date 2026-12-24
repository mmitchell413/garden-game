extends RefCounted
## One shared outing per local day. History counts offers, even when everyone slept.
const START := 8
const IDS := ["packet", "rings", "frog", "ribbon", "bells", "wings", "tea", "feather", "lantern", "frame", "bath", "moths"]
const AREAS := ["cottage", "pond", "pond", "market", "road", "flowers", "market", "road", "night", "gate", "cottage", "night"]
const VERBS := ["find", "watch", "wave", "find", "listen", "net", "talk", "find", "walk", "watch", "fill", "wave"]
const BATH := Vector2(-8.4, -16.2)
const MOTHS := [Vector2(11.5, -12.4), Vector2(-6.5, 18.6), Vector2(18.1, -3.5)]
const PACKETS := ["radish", "lettuce", "pea", "spinach", "turnip"]
const LEAVES := [Vector2(-16.62, -19.52), Vector2(-4.35, -12.35), Vector2(-8.25, -13.06)]
const COLORS := ["sky blue", "copper", "cream"]
const SCENES := ["A snail runs a tiny mushroom inn.", "A ladybug guards the last berry.", "A frog is king of the lily pads."]
const FRAME := Vector2(2.45, 14.6)
const FROG := Vector2(20.85, 5.65)
const RIBBON := Vector2(-2.2, 15.55)
const BELLS := Vector2(9.7, -14.05)
const FEATHERS := [Vector2(9.8, -16.65), Vector2(-7.3, -12.6), Vector2(-6.1, 18.75)]
const REACH := 2.45
var day := 0
var id := ""
var recent: Array[String] = []
var offers := {}
var finished := {}
var stage := 0
var done := false
var variant := 0
var feather := -1
var story_crop := ""
var response := ""
var scenes := 0
var displayed := -1


func snapshot() -> Dictionary:
	return {"day": day, "id": id, "recent": recent.duplicate(), "offers": offers.duplicate(),
		"finished": finished.duplicate(), "stage": stage, "done": done, "variant": variant,
		"feather": feather, "crop": story_crop, "response": response, "scenes": scenes, "displayed": displayed}


func restore(raw: Variant) -> void:
	if not raw is Dictionary or raw.get("id") not in IDS or not raw.get("day") is int:
		return
	day = raw.day
	id = raw.id
	recent.clear()
	if raw.get("recent") is Array:
		for key in raw.recent.slice(-3):
			if key in IDS:
				recent.append(key)
	offers.clear()
	finished.clear()
	for key in IDS:
		for pair in [["offers", offers], ["finished", finished]]:
			var source: Variant = raw.get(pair[0])
			if source is Dictionary and source.get(key) is int and source[key] > 0:
				pair[1][key] = source[key]
	stage = clampi(raw.stage, 0, 1) if raw.get("stage") is int else 0
	done = is_same(raw.get("done"), true)
	variant = clampi(raw.variant, 0, 2) if raw.get("variant") is int else 0
	feather = clampi(raw.feather, -1, 2) if raw.get("feather") is int else -1
	story_crop = raw.crop if raw.get("crop") is String and Species.find(raw.crop) != null else ""
	response = raw.response if raw.get("response") is String else ""
	scenes = raw.scenes & 7 if raw.get("scenes") is int else 0
	displayed = raw.displayed if raw.get("displayed") in [0, 1, 2] and (scenes & (1 << raw.displayed)) else -1


func _eligible(key: String, today: DayWeather, has_perch: bool, hour: float) -> bool:
	match key:
		"bath": return GardenCalendar.season_of(today.day) == GardenCalendar.Season.SUMMER and today.high >= 70 and today.kind in [DayWeather.Kind.SUN, DayWeather.Kind.CLOUD, DayWeather.Kind.HEAT]
		"moths": return GardenCalendar.season_of(today.day) == GardenCalendar.Season.SUMMER and today.kind not in [DayWeather.Kind.STORM, DayWeather.Kind.HAIL]
		"frog": return today.kind in [DayWeather.Kind.RAIN, DayWeather.Kind.DRIZZLE]
		"ribbon": return today.kind == DayWeather.Kind.WIND and not finished.has(key)
		"bells": return today.kind == DayWeather.Kind.FOG
		"wings": return today.kind == DayWeather.Kind.SUN and today.high > 55 and hour < 18.0
		"feather": return has_perch
	return true


func choose(today: DayWeather, seed_value: int, market: Market, has_perch: bool, hour := 6.0) -> void:
	if today.day < START or day == today.day:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([seed_value, Place.HOME, today.day, "outings"])
	var previous := IDS.find(id)
	var pool: Array[String] = []
	for i in IDS.size():
		var key: String = IDS[i]
		if key in recent or not _eligible(key, today, has_perch, hour):
			continue
		# At least five always-available activities, so three exclusions leave room.
		var weight := 2 if key in ["frog", "ribbon", "bells", "wings", "bath", "moths"] else 1
		if previous >= 0 and AREAS[previous] != AREAS[i]:
			weight *= 3
		if previous >= 0 and VERBS[previous] != VERBS[i]:
			weight *= 2
		if not offers.has(key):
			weight *= 3
		for j in weight:
			pool.append(key)
	id = pool[rng.randi_range(0, pool.size() - 1)]
	day = today.day
	done = false
	stage = 0
	response = ""
	story_crop = ""
	variant = (int(offers.get(id, 0)) + seed_value % 3) % 3
	offers[id] = int(offers.get(id, 0)) + 1
	recent.append(id)
	if recent.size() > 3:
		recent.pop_front()
	if id == "tea":
		var crops := market.harvested.keys()
		crops.sort()
		if not crops.is_empty():
			story_crop = crops[variant % crops.size()]
	if id == "wings":
		for offset in 3:
			var path := (variant + offset) % 3
			if not (market.butterflies & (1 << Market.WINGS.species(path, day, Place.HOME))):
				variant = path
				break
	if id == "lantern" and not market.has_plan("moon_lamp"):
		for path in 3:
			if not (market.fireflies & (1 << path)):
				variant = path
				break
	if id == "frame" or (id == "lantern" and market.has_plan("moon_lamp") and scenes != 7):
		for i in 3:
			var next := (variant + i) % 3
			if not (scenes & (1 << next)):
				variant = next
				break


func active(key: String) -> bool:
	return id == key and not done


func fish_index() -> int:
	return variant if variant < 2 else 2 + GardenCalendar.season_of(day)


func clue(hour: float, market: Market, site: String) -> String:
	if done:
		return response
	match id:
		"bath": return "Fill the dry birdbath by the cottage flowers for the thirsty birds."
		"moths": return "After 8 pm, wave by the moonflowers %s." % ["past Mole Road", "on the path to market", "at the bend before the pond"][variant]
		"packet": return "Something rustled under the leaves %s." % ["by the cottage barrel", "beside the garden gate", "between the cottage mushrooms and the fence"][variant]
		"rings": return "Three rings on the pond. Watch the water beside the bamboo rod."
		"frog": return "A frog is singing just past the rod. Wave beside its lily pad to answer."
		"ribbon": return "Bring the ribbon to Pip's seed stall." if stage else "Pip lost a ribbon. Follow the red scraps beyond the far gate to the market sign."
		"bells": return "Paired bells near the Mole Road. Follow the swaying blooms along the pond path."
		"wings":
			if hour >= 18.0:
				return "The insects have folded their wings for the evening."
			return "From 7 am to 6 pm, look for a %s over the %s flowers." % [Market.WINGS.NAMES[Market.WINGS.species(variant, day, Place.HOME)], Market.TRAILS[variant]]
		"tea": return "Bramble has a story to tell. Ask for a cup at his market stall."
		"feather":
			if stage:
				return "Tuck the %s feather into Clover's perch by the %s." % [COLORS[variant], site]
			return "Clover dropped a feather %s." % ["past the Mole Road door on the pond path", "beside the fence on the cottage path", "along the path to market"][variant]
		"lantern":
			if parade(market):
				return "After 8 pm, follow the fireflies from the %s mushrooms to the %s path." % [Market.TRAILS[variant], Market.TRAILS[(variant + 1) % 3]]
			if market.has_plan("moon_lamp"):
				return "After 8 pm, look through the lantern frame past the far gate."
			return "After 8 pm, find the glowing mushrooms on the %s path." % Market.TRAILS[variant]
		"frame": return "A little wooden frame stands beyond the far gate. Peer inside."
	return ""


func story() -> String:
	var crop := Species.find(story_crop).item if story_crop != "" else "radish"
	if GardenCalendar.season_of(day) == GardenCalendar.Season.SUMMER:
		return [
			"We floated a %s down the brook. A duck won the race by eating the boat.",
			"I left a %s on the sill to cool. Pip drew a face on it. Now I can't bear to cook it.",
			"We used a %s to hold down the picnic cloth. The wind took everything else."
		][variant] % crop
	return [
		"Mum used to save the smallest %s for the last grower home. She called it the moon's share.",
		"I once traded a %s for a cracked cup. A wren made her nest in it that spring.",
		"We held a %s show on this stump. Pip won a ribbon for the one shaped like a boot."
	][variant] % crop


func parade(market: Market) -> bool:
	# Collecting the last light or miniature today must not start a second event.
	return id == "lantern" and market.has_plan("moon_lamp") and scenes == 7 and (not done or stage == 1)


func point(map: MapData, first, market: Market) -> Vector2:
	match id:
		"bath": return BATH
		"moths": return MOTHS[variant]
		"packet": return LEAVES[variant]
		"rings": return map.rod
		"frog": return FROG
		"ribbon": return map.stalls.pip if stage else RIBBON
		"bells": return BELLS
		"wings": return map.nectar[variant]
		"tea": return map.stalls.bramble
		"feather": return first.spot("call") if stage else FEATHERS[variant]
		"lantern": return FRAME if market.has_plan("moon_lamp") and not parade(market) else map.mooncaps[(variant + stage) % 3]
		"frame": return FRAME
	return Vector2.INF


func action(hour: float, market: Market) -> String:
	if done:
		return ""
	match id:
		"bath": return "Fill the birdbath"
		"packet": return "Lift the leaves"
		"ribbon": return "" if stage else "Untangle Pip's ribbon"
		"bells": return "Listen to the flowers"
		"feather": return "Tuck in the feather" if stage else "Pick up the feather"
		"frame": return "Look through the frame"
		"lantern":
			if hour >= Market.FIREFLY_HOUR and market.has_plan("moon_lamp") and not parade(market):
				return "Look through the lantern frame"
	return ""


func token() -> String:
	return "outing/%s/%d" % [id, stage]


func awaiting_frame(hour: float, market: Market) -> bool:
	return active("frame") or (active("lantern") and hour >= Market.FIREFLY_HOUR and market.has_plan("moon_lamp") and not parade(market))


func next_scene() -> int:
	for i in [1, 2]:
		var next: int = (displayed + i) % 3
		if scenes & (1 << next):
			return next
	return -1


func display_token() -> String:
	return "outing/display/%d" % displayed


func _change(text: String, complete := true) -> Dictionary:
	done = complete
	if done:
		finished[id] = int(finished.get(id, 0)) + 1
		response = text
	else:
		stage = 1
	return {"outing": snapshot(), "discovery": text, "find": id}


## World interactions, including the two stalls. Other triggers use the existing
## validated wave, net and trail paths instead of accepting arbitrary actions.
func interact(request: String, feet: Vector2, map: MapData, first, market: Market, hour: float) -> Dictionary:
	if request == display_token() and next_scene() >= 0 and not awaiting_frame(hour, market) and feet.distance_to(FRAME) <= REACH:
		displayed = next_scene()
		return {"outing": snapshot(), "find": "display", "discovery": SCENES[displayed]}
	if done or request != token():
		return {}
	if id == "tea" or (id == "ribbon" and stage):
		if map.neighbor_near(feet) != ("bramble" if id == "tea" else "pip"):
			return {}
	elif action(hour, market) == "" or feet.distance_to(point(map, first, market)) > REACH:
		return {}
	match id:
		"bath": return _change(["A robin takes the first dip.", "Two robins splash in the shallows.", "Three tiny bathers line up."][variant])
		"packet":
			var crop: String = PACKETS[maxi(0, int(offers.get(id, 1)) - 1) % PACKETS.size()]
			market.seeds[crop] = market.seeds.get(crop, 0) + 1
			var patch := _change("One %s tucked into the seed box." % Species.find(crop).starts_name(1))
			patch.market = market.to_dictionary()
			return patch
		"ribbon":
			return _change("Pip tied your ribbon to the seed stall.") if stage else _change("A red ribbon! Take it to Pip at the market.", false)
		"bells": return _change(["Two high notes and a low one.", "A low note, then a silver echo.", "Three notes like drops of rain."][variant])
		"tea": return _change(story())
		"feather":
			if not stage:
				return _change("A %s feather! Take it to Clover's perch." % COLORS[variant], false)
			feather = variant
			return _change("Clover's inspecting her new %s feather." % COLORS[variant])
		"frame", "lantern":
			displayed = variant
			scenes |= 1 << variant
			return _change(SCENES[variant])
	return {}


func wave(feet: Vector2, hour: float) -> Dictionary:
	if active("moths") and hour >= Market.FIREFLY_HOUR and feet.distance_to(MOTHS[variant]) <= REACH:
		return _change("Silver moths rise out of the moonflowers.")
	if active("frog") and feet.distance_to(FROG) <= REACH:
		return _change(["Two croaks answer your wave.", "A long trill rolls across the water.", "Three little croaks, then a splash."][variant])
	return {}


func trail(feet: Vector2, map: MapData, market: Market, hour: float) -> Dictionary:
	if active("lantern") and parade(market) and hour >= Market.FIREFLY_HOUR:
		if feet.distance_to(map.mooncaps[(variant + stage) % 3]) <= 2.25:
			if stage == 0:
				return _change("The fireflies drift toward the %s mushrooms." % Market.TRAILS[(variant + 1) % 3], false)
			return _change("The fireflies gather for a midnight dance.")
	if active("rings") and feet.distance_to(map.rod) <= MapData.FISH_REACH:
		var patch := _change("A %s leapt by the reeds. Try the rod or let it swim." % Market.FISH.NAMES[fish_index()])
		patch.leap = fish_index()
		return patch
	if active("lantern") and hour >= Market.FIREFLY_HOUR and not market.has_plan("moon_lamp") and feet.distance_to(map.mooncaps[variant]) <= 2.25:
		return _change("A little light for the garden. The Mooncaps will remember.")
	return {}


func sweep(path: int, feet: Vector2, map: MapData, hour: float) -> Dictionary:
	if active("wings") and path == variant and Market.WINGS.flying(hour) and feet.distance_to(map.nectar[path]) <= Market.WINGS.REACH:
		return _change("The %s flutters free." % Market.WINGS.NAMES[Market.WINGS.species(path, day, Place.HOME)])
	return {}
