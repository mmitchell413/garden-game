extends Node
## The animals that wander: who comes and how often, the whole day of each kind in the garden
## that is drawn, and their photographs. Run with tests/run.sh, or name some animals after "--"
## to walk only those. "models" checks the catalog and the models alone, and "garden=mossy" the
## days of one garden, so that run.sh can do them side by side.

const STEP := 0.4
## The fastest anything here flies, in gnome heights a second, with some room for a quick start.
const TOP_SPEED := 15.0

var _checks := 0
var _failures := 0
var _world: World


func _check(ok: bool, what: String) -> void:
	_checks += 1
	if not ok:
		_failures += 1
		printerr("FAILED: ", what)


func _ready() -> void:
	var part := ""
	for word in OS.get_cmdline_user_args():
		if word == "models" or word.begins_with("garden="):
			part = word
	var gardens := _places().filter(func(id: String) -> bool: return part in ["", "garden=" + id])
	_check(part == "models" or not gardens.is_empty(), "there are animals in " + part)
	if not part.begins_with("garden="):
		_test_catalog()
		_test_models()
	for place_id: String in gardens:
		_test_rarity(place_id)
	Session.start_solo(GnomeProfile.create("Moss", 0))
	for place_id: String in gardens:
		await _test_days(place_id)
	print("%d checks, %d failed" % [_checks, _failures])
	get_tree().quit(1 if _failures else 0)


func _test_catalog() -> void:
	var names := {}
	for id: String in Fauna.KINDS:
		var kind: Dictionary = Fauna.KINDS[id]
		_check(not names.has(kind["name"]) and Fauna.named(kind["name"]) == id, id + " has a name of its own")
		names[kind["name"]] = true
		for key: String in ["latin", "where", "clue", "fact", "more", "way", "tall"]:
			_check(kind.has(key) and str(kind[key]) != "", "%s says its %s" % [id, key])
		_check(not Market.LOCAL.FINDS.has(id), id + " is not a thing to press a button on any more")
		_check(kind.get("count", 1) <= Wildlife.FAMILY, id + " fits in its numbers")
		for place_id: String in kind["homes"]:
			_check(Place.find(place_id) != null, "%s lives somewhere real" % id)
	_check(Fauna.hours_text("rabbit") == "6 to 10:30 AM and 4:30 to 11 PM", "hours read well: " + Fauna.hours_text("rabbit"))


## Every garden that has animals of its own by now.
static func _places() -> Array:
	var found := {}
	for id: String in Fauna.KINDS:
		found.merge(Fauna.KINDS[id]["homes"])
	return found.keys()


static func _all_open(place_id: String) -> Dictionary:
	var open := {}
	for ground: String in Place.find(place_id).land["grounds"]:
		open["%s/%s" % [place_id, ground]] = true
	return open


func _test_rarity(place_id: String) -> void:
	var open := _all_open(place_id)
	var seen := {}
	var able := {}
	for day in range(1, 112 * 30 + 1):
		var today := Fauna.roster(place_id, day, open)
		_check(today.size() >= Fauna.FEWEST, "somebody is about on day %d" % day)
		for id: String in Fauna.KINDS.keys().filter(func(one: String) -> bool: return place_id in Fauna.places(one)):
			able[id] = able.get(id, 0) + int(Fauna.is_in_season(id, day))
			seen[id] = seen.get(id, 0) + int(id in today)
			if id in today:
				_check(Fauna.is_in_season(id, day), "%s keeps to its season" % id)
	for id: String in Fauna.KINDS.keys().filter(func(one: String) -> bool: return place_id in Fauna.places(one) and not Fauna.KINDS[one].get("comes", false)):
		var share: float = float(seen[id]) / float(able[id])
		var chance: float = Fauna.CHANCES[Fauna.KINDS[id]["rarity"]]
		_check(share > chance * 0.7 and share < chance * 1.35 + 0.01, "%s comes on %.3f of its days, for a chance of %.3f" % [id, share, chance])
	_check(Fauna.roster(place_id, 40, open) == Fauna.roster(place_id, 40, open), "everybody agrees on who is here")
	for day in range(1, 113):
		var rare := Fauna.roster(place_id, day, open).any(func(id: String) -> bool: return Fauna.KINDS[id]["rarity"] >= Fauna.Rarity.RARE)
		_check(rare == (Fauna.news(place_id, day, open, false, false) != ""), "a rare animal is always in the news, on day %d" % day)
	for id in Fauna.roster(place_id, 40, {}):
		_check(Fauna.haunts(id, place_id, {}).all(func(haunt: String) -> bool: return not Fauna.GATED.has(haunt) or Place.find(place_id).land["grounds"][Fauna.GATED[haunt]]["cost"] == 0), "nobody waits behind a shut gate")
	for day in range(1, 60):
		_check(Fauna.roster(place_id, day, open, true).all(func(id: String) -> bool: return not Fauna.KINDS[id]["group"] in [Fauna.BIRD, Fauna.BUG]), "nothing flies in a storm")


func _test_models() -> void:
	for id: String in Fauna.KINDS:
		var model := FaunaModel.of(id)
		add_child(model)
		var acts: Array = [&"look", &"preen", &"eat", &"sniff", &"walk"] + Fauna.KINDS[id].get("acts", [])
		for act: StringName in acts:
			for go: Array in [[0.0, 0.0], [1.0, 0.0], [0.0, 1.0]]:
				model.act = act
				model.speed = go[0]
				model.flying = go[1] if Fauna.KINDS[id]["group"] != Fauna.MAMMAL else 0.0
				for i in 5:
					model.time = i * 0.37
					model.since = i * 1.6
					model.snap()
					for bone in model._places:
						var at := model._places[bone]
						_check(at.is_finite() and at.length() < 4.5, "%s keeps its %s while it does %s" % [id, bone, act])
						_check(at.y > -0.12 * float(Fauna.KINDS[id]["tall"]) or model.flying > 0.0 or act == &"feel" or not (bone.begins_with("wrist") or bone.begins_with("foot")), "%s stands on the ground with its %s while it does %s: %.3f" % [id, bone, act, at.y])
		_test_motion(model)
		_test_contacts(model)
		if id == "rabbit" or id == "cottontail":
			_test_rabbit_paws(model)
		model.free()


func _test_rabbit_paws(model: FaunaModel) -> void:
	model.speed = 0.0
	model.act = &"look"
	model.snap()
	for act in [&"sit", &"look", &"nibble", &"groom", &"sit"]:
		model.act = act
		for frame in 30:
			model.time += 1.0 / 30.0
			model.animate(1.0 / 30.0)
			for side in FaunaModel.SIDES:
				var wrist := model._rig.get_bone_global_pose(model._index["wrist" + side])
				var elbow := model._rig.get_bone_global_pose(model._index["elbow" + side])
				var pose := "%s %s %s frame %d" % [model.id, act, side, frame]
				if model._of(&"groom") < 0.1:
					_check(wrist.origin.y < elbow.origin.y, pose + " lets the forepaw hang below the elbow")
					_check((wrist.basis * Vector3.FORWARD).y < 0.01, pose + " keeps the toes from curling upward")
				elif model._of(&"groom") > 0.98:
					_check(wrist.origin.y > model._places.chest.y and wrist.origin.z < elbow.origin.z, pose + " reaches in front of the chest to wash")


func _test_motion(model: FaunaModel) -> void:
	var stride := float(model.kind.get("stride", 0.5))
	model.speed = stride
	model.flying = 0.0
	model.act = &"walk"
	model.snap()
	var start := model._stride
	var airborne := model._index.has("wing_l") or model._index.has("fore_l") or model._index.has("sail_l")
	for frame in 60:
		model.time += 1.0 / 60.0
		model.leap = frame / 59.0
		model.flying = float(airborne and frame >= 12 and frame < 40)
		model.animate(1.0 / 60.0)
		for bone in model._places:
			_check(model._places[bone].is_finite() and model._turns[bone].is_finite(), "%s moves %s through frame %d" % [model.id, bone, frame])
	_check(is_equal_approx(model._stride - start, 1.0), model.id + " advances one stride")
	model.act = &"swim" if model.id == "otter" else &"look"
	model.speed = 0.0
	model.leap = -1.0
	for frame in 30:
		model.animate(1.0 / 30.0)
	_check(model._of(model.act) > 0.99 and model._of(&"walk") < 0.01, model.id + " settles into its next act")
	if model._index.has("fold_l"):
		model.flying = 1.0
		model.snap()
		var tucked := model._places.foot_l
		model.landing = 1.0
		model.snap()
		_check(tucked.z > model._places.foot_l.z, model.id + " brings its feet forward to land")
		_check(model._places.foot_l.is_equal_approx(model._rest.foot_l), model.id + " plants its feet before folding its wings")
		model.landing = 0.0
	elif model._index.has("throat") or model.kind.get("leaps", false):
		var foot := "foot" if model._index.has("throat") else "toe2"
		model.leap = 0.4
		model.snap()
		for side in FaunaModel.SIDES:
			var pad := foot + side
			_check(model._places[pad].z > model._rest[pad].z, model.id + " extends its hind legs for a leap")
			_check(model._places[pad].x * model._rest[pad].x > 0.0, model.id + " keeps its feet apart in the air")
		model.leap = -1.0


## Track the rendered skeleton in world space as its root travels one stride
## over level ground. Count consecutive stationary samples, independent of
## when each species chooses to plant its feet.
func _test_contacts(model: FaunaModel) -> void:
	var pads: Dictionary[String, Vector3] = {}
	for side in FaunaModel.SIDES:
		if model._index.has("hips"):
			pads["wrist" + side] = model._rest["wrist" + side]
			pads["foot" + side] = model._rest["foot" + side]
		elif model._index.has("leg_l"):
			pads["foot" + side] = model._rest["foot" + side]
		elif model._index.has("toe0_l"):
			for i in 3:
				if (i == 0 and model.kind.get("arms", false)) or (i == 2 and model._index.has("ball")):
					continue
				var toe := "toe%d%s" % [i, side]
				pads[toe] = model._rest[toe]
		elif model._index.has("leg0_l"):
			var i := 1 if model.kind.get("claws", false) else 0
			while model._index.has("shin%d%s" % [i, side]):
				pads["shin%d%s" % [i, side]] = model._chain_foot(i, -1.0 if side == "_l" else 1.0)
				i += 1
	if pads.is_empty():
		return
	var stride := float(model.kind["stride"])
	model.act = &"walk"
	model.speed = model.kind.get("pace", stride)
	model.flying = 0.0
	model.sidestep = 1.0 if model.kind.get("sideways", false) else 0.0
	var travel := Vector3.RIGHT if model.sidestep else Vector3.FORWARD
	model.snap()
	var previous: Dictionary[String, Vector3] = {}
	var planted: Dictionary[String, int] = {}
	var highest: Dictionary[String, float] = {}
	for frame in 61:
		model._stride = frame / 60.0
		model.animate(0.0)
		for bone in pads:
			var pose := model._rig.get_bone_global_pose(model._index[bone])
			var offset := pads[bone] - model._rest[bone]
			var at := pose * offset + travel * stride * model._stride
			var clearance := (at.y - pads[bone].y) / model.height()
			_check(clearance > -0.005, "%s keeps %s above ground at frame %d" % [model.id, bone, frame])
			if frame > 0 and absf(clearance) < 0.001 and at.distance_to(previous[bone]) < stride * 0.001:
				planted[bone] = planted.get(bone, 0) + 1
			highest[bone] = maxf(highest.get(bone, 0.0), clearance)
			previous[bone] = at
	for bone in pads:
		_check(planted.get(bone, 0) >= 14, "%s plants %s for part of the stride (%d frames)" % [model.id, bone, planted.get(bone, 0)])
		_check(highest[bone] > 0.01, "%s clears the ground with %s on the return" % [model.id, bone])


func _test_days(place_id: String) -> void:
	var chosen := Array(OS.get_cmdline_user_args()).filter(func(word: String) -> bool: return not word.begins_with("garden="))
	var ids := Fauna.KINDS.keys().filter(func(id: String) -> bool: return Fauna.places(id).front() == place_id and (chosen.is_empty() or id in chosen))
	if ids.is_empty() and not "together" in chosen:
		return
	Place.here = Place.find(place_id)
	Session.garden.market.grounds.merge(_all_open(place_id), true)
	_world = World.new()
	add_child(_world)
	_world.enter()
	await get_tree().physics_frame
	await get_tree().physics_frame
	var wildlife := _world.wildlife
	wildlife.set_process(false)
	var map := Place.here.map()
	for id: String in ids:
		var kind: Dictionary = Fauna.KINDS[id]
		var day := 1
		while not Fauna.is_in_season(id, day):
			day += 28
		for round_of in 3:
			if kind["way"] == "pool":
				# On a day when the tide leaves it in a pool.
				Session.garden.market.nights += 1
				while Market.GROUNDS.SEASIDE.pool_hours(id, Session.garden.market.nights).is_empty():
					Session.garden.market.nights += 1
			_walk_day(wildlife, map, id, kind, day + round_of)
	if chosen.is_empty() or "together" in chosen:
		_test_together(wildlife)
	if place_id == Place.HOME:
		_test_perches(wildlife)
		_test_photograph(wildlife)
	_world.queue_free()
	await get_tree().process_frame


## On a whole day in a garden no bird sits inside another.
func _test_together(wildlife: Wildlife) -> void:
	var inside := {}
	var pairs := 0
	for day: int in [12, 40, 68, 96]:
		Session.clock.day = day
		Session.garden.market.nights = day
		wildlife._call_roamers(true)
		var birds := wildlife.roamers.values().filter(func(roamer: Roamer) -> bool: return roamer.bird)
		for step in 170:
			var sitting: Array[Roamer] = []
			for roamer: Roamer in birds:
				roamer.at(6.0 + step * 0.1, 0.1)
				if roamer.body.visible and roamer._find_leg(step * 0.1 * roamer._seconds).go == Roamer.Go.REST:
					sitting.append(roamer)
			for i in sitting.size():
				for k in i:
					pairs += 1
					var room := minf(sitting[i].height, sitting[k].height) * 0.35
					if sitting[i].body.position.distance_to(sitting[k].body.position) < room:
						var names := "%s and %s on day %d" % [sitting[i].id, sitting[k].id, day]
						inside[names] = inside.get(names, 0) + 1
	# Two that meet for a moment on the ground are no harm.
	for names: String in inside.keys():
		if inside[names] <= 1:
			inside.erase(names)
	_check(inside.is_empty(), "every bird in %s has a perch of its own: %s of %d" % [Place.here.id, inside, pairs])


## Nothing of the tree itself where a bird sits, and nobody in the sluice.
func _test_perches(wildlife: Wildlife) -> void:
	for haunt: String in ["orchard", "wood"]:
		var seats := 0
		for wood in wildlife._haunts.trunks_in(haunt):
			for seat: Vector3 in wildlife._haunts.boughs(wood):
				_check(Haunts.has_room(wood, seat), "a bird fits on its bough in the %s" % haunt)
		for seat: Vector3 in wildlife._haunts.landings(haunt):
			seats += 1
			_check(wildlife._haunts.is_in_view(seat), "a bird on its bough in the %s is not lost in the leaves" % haunt)
		_check(seats >= 8, "there are boughs to choose from in the %s: %d" % [haunt, seats])


func _walk_day(wildlife: Wildlife, map: MapData, id: String, kind: Dictionary, day: int) -> void:
	var homes := Fauna.haunts(id, Place.here.id, Session.garden.market.grounds)
	var started := Time.get_ticks_usec()
	var one := Roamer.new()
	wildlife._haunts.booked.clear()
	one.plan(id, 0, wildlife._haunts, homes, day, 50.0, wildlife._wild)
	var took := (Time.get_ticks_usec() - started) / 1000.0
	var twin := Roamer.new()
	wildlife._haunts.booked.clear()
	twin.plan(id, 0, wildlife._haunts, homes, day, 50.0, wildlife._wild)
	_check(not one.legs.is_empty(), "%s has a day, on day %d" % [id, day])
	if one.legs.is_empty():
		one.leave()
		twin.leave()
		return
	var here := 0
	var samples := 0
	var resting := 0
	var moved := 0.0
	var before := Vector3.INF
	var worst := 0.0
	var off_ground := 0.0
	var seconds := 0.0
	var wet := 0
	var on_lawn := 0
	while seconds < 900.0:
		var hour := 6.0 + seconds / 50.0
		var at := one.at(hour, STEP)
		_check(at == twin.at(hour, STEP), "%s is in one place for everybody" % id)
		if one._spans().any(func(span: Array) -> bool: return hour >= span[0] and hour < span[1]):
			samples += 1
			here += int(one.is_here)
		if not one.is_here:
			before = Vector3.INF
			seconds += STEP
			continue
		_check(at.is_finite() and one.body.basis.is_finite(), "%s is somewhere" % id)
		if before.is_finite():
			worst = maxf(worst, at.distance_to(before) / STEP)
			moved += at.distance_to(before)
		before = at
		var leg := one._find_leg(seconds)
		resting += int(leg.go == Roamer.Go.REST)
		var gap := at.y - map.height_at(at.x, at.z)
		_check(leg.act != &"swim" or not wildlife._haunts.is_shut(Haunts.flat(at)), "%s does not swim through the sluice" % id)
		var flat := Vector2(at.x, at.z)
		if leg.go == Roamer.Go.WALK and leg.act != &"swim" and kind["group"] != Fauna.BUG and leg.size == Vector2.ONE:
			off_ground = maxf(off_ground, absf(gap))
			var ground := map.ground_at(flat)
			var is_dry := map.is_dry(flat) if not Haunts.SHORES.has(ground) else gap + map.height_at(at.x, at.z) > map.sea + float(Haunts.SHORES[ground])
			wet += int(not is_dry and kind["way"] not in ["wade", "swim", "shallows", "run", "cruise"])
			on_lawn += int(MapData.garden_distance(flat) < 0.5)
		elif leg.go == Roamer.Go.FLY:
			_check(gap > -0.25, "%s flies over the ground, not through it: %.2f" % [id, gap])
		seconds += STEP
	print("%-26s day %d: %d legs, planned in %.0f ms, here %.0f%%, resting %.0f%%, moved %.0f, fastest %.1f, off the ground %.2f" % [id, day, one.legs.size(), took, 100.0 * here / maxi(samples, 1), 100.0 * resting * STEP / 900.0, moved, worst, off_ground])
	_check(here > samples * 0.55, "%s is about at its hours: %d of %d" % [id, here, samples])
	var least := 1.0 if kind["group"] == Fauna.BUG or id in ["mole", "dormouse", "sloth", "mangrove_crab"] else 10.0
	if kind["way"] in ["pool", "cruise"]:
		least = float(kind["pace"]) * 5.0
	_check(moved >= least, "%s gets about: %.1f" % [id, moved])
	_check(worst < TOP_SPEED, "%s never jumps from one place to another: %.1f" % [id, worst])
	_check(off_ground < 0.35, "%s walks on the ground: %.2f" % [id, off_ground])
	_check(wet == 0 and on_lawn == 0, "%s keeps out of the water and off the lawn: %d and %d" % [id, wet, on_lawn])
	one.leave()
	twin.leave()


## A picture counts once a day, of an animal that is close, in view and out at this hour.
func _test_photograph(wildlife: Wildlife) -> void:
	var market := Session.garden.market
	var day := 1
	while not "rabbit" in Fauna.roster("hollow", day, market.grounds) or Session.weather.on(day).kind == DayWeather.Kind.STORM:
		day += 1
	Session.garden.current_day = day
	Session.clock.day = day
	wildlife._call_roamers(true)
	var number: int = wildlife.roamers.find_key(wildlife.roamers.values().filter(func(one: Roamer) -> bool: return one.id == "rabbit")[0])
	var rabbit: Roamer = wildlife.roamers[number]
	# Look for a moment when it sits in the open, and for a place with a clear view of it.
	var shot := {}
	for i in 200:
		var hour := 6.2 + i * 0.02
		rabbit.at(hour, STEP)
		if not rabbit.is_here:
			continue
		var center := rabbit.center_at(hour)
		for turn in 8:
			var spot := Vector2(center.x, center.z) + Vector2.from_angle(turn * TAU / 8.0) * 3.0
			var eyes := Place.here.map().on_ground(spot) + Vector3.UP * Gnome.EYE_HEIGHT
			if wildlife.clear_view(eyes, center, rabbit.slack()):
				shot = {"hour": hour, "eyes": eyes, "way": eyes.direction_to(center)}
				break
		if not shot.is_empty():
			break
	_check(not shot.is_empty(), "the rabbit shows itself in the morning")
	if shot.is_empty():
		return
	rabbit.body.visible = true
	Session.clock.hour = shot["hour"]
	Session._host_stand = shot["eyes"] - Vector3.UP * Gnome.EYE_HEIGHT
	var shoot := func(way: Vector3) -> int:
		Session.wildlife_photo(number, day, "hollow", shot["hour"], shot["eyes"], way)
		return market.finds.get("rabbit", 0)
	_check(shoot.call(-shot["way"]) == 0, "a picture of something else does not count")
	_check(shoot.call(shot["way"]) == 1, "a clear picture puts the rabbit in the journal")
	_check(shoot.call(shot["way"]) == 1, "a second picture on the same day changes nothing")
	market.nights += 1
	_check(shoot.call(shot["way"]) == 2, "it counts again the next day")
	var saved := Market.from_dictionary(market.to_dictionary())
	_check(saved.finds.get("rabbit", 0) == 2, "the journal is saved")
	market.nights += 1
	_check(Session.garden.photograph_wild("rabbit", shot["hour"], Fauna.photo_range("rabbit") + 0.5).is_empty(), "too far away is too far")
	_check(Session.garden.photograph_wild("rabbit", 13.0, 2.0).is_empty(), "nobody meets a rabbit at noon")
