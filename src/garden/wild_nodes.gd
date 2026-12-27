class_name WildNodes
extends RefCounted
## The resource nodes standing around one garden today. The host scatters a new set every
## morning, and whatever was left of the old one is gone.

## Every material turns up this often each day, and then so many more at random.
const OF_EACH := 2
const EXTRA := 5
## What only this garden has turns up this often as well.
const LOCAL := 3
const TRIES := 60
## How far from a node's middle a gnome can work on it.
const REACH := 2.7
## Clear ground around a node: to other nodes, to things to use or look at, and to scenery.
const APART := 5.0
const FROM_LANDMARKS := 2.6
const FROM_SCENERY := 2.0
const FROM_PATH := 1.5
const FROM_EDGE := 5.0
const STEEPEST := 0.3
## Above the reach of the highest tide.
const STRAND_LOW := 0.35

## Node id -> "kind" (a material), "at" and "left", the number still to be gathered.
var standing: Dictionary[int, Dictionary] = {}
## The day of this garden these were scattered on, or 0 before the first time.
var day := 0


## Sets out a new day's nodes. The seed decides where, so one day always looks the same.
## They keep clear of "taken", where decorations stand.
func scatter(map: MapData, today: int, seed_value: int, drift := 0, taken := PackedVector2Array()) -> void:
	day = today
	standing.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([seed_value, today])
	var kinds: Array[String] = []
	var common := RawMaterial.found_in("")
	for kind in common:
		for i in OF_EACH:
			kinds.append(kind.id)
	for i in EXTRA:
		kinds.append(common[rng.randi() % common.size()].id)
	for kind in RawMaterial.found_in(_garden_of(map)):
		if kind.garden != "":
			for i in LOCAL:
				kinds.append(kind.id)
	var landmarks := landmarks_of(map)
	landmarks.append_array(taken)
	for kind in kinds:
		# Shells lie where the sea left them.
		var at := _on_strand(map, landmarks, rng) if kind == "shells" else Vector2.INF
		if at == Vector2.INF:
			at = _open_spot(map, landmarks, rng)
		if at == Vector2.INF:
			continue
		var kind_of := RawMaterial.find(kind)
		# The day is part of the id, so a late request never hits a node of another day.
		# It is never 0, which stands for no node at all.
		standing[today * 100 + standing.size() + 1] = {"kind": kind, "at": at, "left": rng.randi_range(kind_of.least, kind_of.most)}
	for i in drift:
		var at := _on_strand(map, landmarks, rng)
		if at != Vector2.INF:
			standing[today * 100 + standing.size() + 1] = {"kind": "wood", "at": at, "left": rng.randi_range(1, 2), "drift": true}


static func _garden_of(map: MapData) -> String:
	for place in Place.all():
		if is_same(place.land, map.land):
			return place.id
	return ""


## Somewhere on the dry sand, where the last high water left things.
func _on_strand(map: MapData, landmarks: PackedVector2Array, rng: RandomNumberGenerator) -> Vector2:
	var beach: Dictionary = map.land["grounds"]["beach"]
	for i in TRIES:
		var angle := deg_to_rad(rng.randf_range(beach["from"] + 6.0, beach["to"] - 6.0))
		var at := Vector2.from_angle(angle) * rng.randf_range(MapData.SHAPE.BEACH_TOP + 1.0, MapData.SHAPE.BEACH_TOP + 9.0)
		var height := map.height_at(at.x, at.y) - map.sea
		if height < STRAND_LOW or height > MapData.BEACH + 0.1 or map.path_distance(at) < FROM_PATH:
			continue
		if Array(landmarks).all(func(spot: Vector2) -> bool: return at.distance_to(spot) >= FROM_LANDMARKS) and standing.values().all(
				func(other: Dictionary) -> bool: return at.distance_to(other["at"]) > APART):
			return at
	return Vector2.INF


func _open_spot(map: MapData, landmarks: PackedVector2Array, rng: RandomNumberGenerator) -> Vector2:
	for i in TRIES:
		var angle := rng.randf() * TAU
		# The square root spreads them evenly over the land, not bunched up near the middle.
		var at := Vector2.from_angle(angle) * sqrt(rng.randf()) * (minf(map.reach_towards(angle), MapData.EDGE_RADIUS if map.land.has("grounds") else map.edge) - FROM_EDGE)
		if is_open(map, landmarks, at) and standing.values().all(
				func(other: Dictionary) -> bool: return at.distance_to(other["at"]) > APART):
			return at
	return Vector2.INF


## Whether a node can stand here without being in the way of anything.
static func is_open(map: MapData, landmarks: PackedVector2Array, at: Vector2) -> bool:
	if (MapData.garden_distance(at) < FROM_LANDMARKS or map.path_distance(at) < FROM_PATH or map.pond_distance(at) < FROM_SCENERY
			or map.market_distance(at) < FROM_SCENERY or map.stream_distance(at) < FROM_SCENERY or not map.is_dry(at)
			or map.home_distance(at) < MapData.COTTAGE_RADIUS + 1.0 or at.distance_to(map.cottage) < MapData.COTTAGE_RADIUS + 1.0):
		return false
	var height := map.height_at(at.x, at.y)
	for side: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		if absf(map.height_at(at.x + side.x, at.y + side.y) - height) > STEEPEST:
			return false
	for spot in landmarks:
		if at.distance_to(spot) < FROM_LANDMARKS:
			return false
	for scenery: String in ["trees", "bushes", "boulders", "mushrooms"]:
		for entry: Array in map.land.get(scenery, []):
			if at.distance_to(MapData.point_of(entry)) < FROM_SCENERY:
				return false
	return true


static func landmarks_of(map: MapData) -> PackedVector2Array:
	var spots := PackedVector2Array([map.mailbox, map.spawn, map.tunnel, map.tunnel_stand, map.fishing_bank, map.ribbon_rack, map.botanical])
	for more: PackedVector2Array in [map.nectar, map.mooncaps, map.festival_stops, PackedVector2Array(map.keepsakes.values())]:
		spots.append_array(more)
	for thing: String in ["barrel", "barrow", "sign", "market_sign", "landmark"]:
		if map.land.has(thing):
			spots.append(MapData.point_of(map.land[thing]))
	for lantern: Array in map.land["lanterns"]:
		spots.append(MapData.point_of(lantern))
	if map.land == Place.find(Place.HOME).land:
		# Finds and projects that only turn up on some days.
		var first := preload("res://src/garden/first_days.gd")
		var finds := preload("res://src/garden/discoveries.gd")
		spots.append_array([first.PLANTER, first.POT, first.PACKET, first.KIT, finds.BATH, finds.FRAME, finds.FROG, finds.RIBBON, finds.BELLS])
		for group: Array in [first.ROUTE, first.SITES.values(), finds.MOTHS, finds.LEAVES, finds.FEATHERS]:
			spots.append_array(PackedVector2Array(group))
		for project: Dictionary in preload("res://src/garden/season_projects.gd").PROJECTS.values():
			spots.append_array([project["start"], project["end"]])
	else:
		for place in Place.all():
			if place.land == map.land:
				spots.append_array(Market.LOCAL.spots_of(place))
				if place.id == "prairie":
					spots.append_array(PackedVector2Array(MapData.BALES))
	return spots


## The node a gnome is looking at within reach, or 0.
func looked_at(feet: Vector2, ahead: Vector2) -> int:
	var best := 0
	var nearest := REACH
	for id in standing:
		var at: Vector2 = standing[id]["at"]
		var distance := feet.distance_to(at)
		if distance < nearest and (distance < 0.8 or ahead.dot(feet.direction_to(at)) > 0.75):
			best = id
			nearest = distance
	return best


## How many of each material are standing today.
func count_of(kind: String) -> int:
	return standing.values().filter(func(node: Dictionary) -> bool: return node["kind"] == kind).size()


func to_dictionary() -> Dictionary:
	return {"day": day, "standing": standing.duplicate(true)}


## Leaves out whatever does not add up, because tomorrow brings a new set anyway.
func restore(raw: Variant) -> void:
	standing.clear()
	day = 0
	if not raw is Dictionary or not raw.get("day") is int or not raw.get("standing") is Dictionary:
		return
	day = raw["day"]
	for id: Variant in raw["standing"]:
		var node: Variant = raw["standing"][id]
		if (id is int and id > 0 and node is Dictionary and node.get("kind") is String and RawMaterial.find(node["kind"]) and not RawMaterial.find(node["kind"]).is_from_hive
				and node.get("at") is Vector2 and node["at"].is_finite() and node.get("left") is int and node["left"] > 0):
			standing[id] = {"kind": node["kind"], "at": node["at"], "left": mini(node["left"], RawMaterial.find(node["kind"]).most)}
			if is_same(node.get("drift"), true):
				standing[id]["drift"] = true
