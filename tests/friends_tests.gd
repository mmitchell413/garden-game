extends Node
## How friendships with the companions grow, who helps today, Junior's arrival at the gate, Zen's stare and
## Junior's nose. Run with tests/run.sh, at a fixed frame rate. Name one of PARTS after "--" to run only
## that, so that run.sh can do them side by side.

const FPS := 60
const PARTS := ["nose", "pets", "pebble", "hazel", "puddle"]

var _checks := 0
var _failures := 0
var _world: World


func _check(ok: bool, what: String) -> void:
	_checks += 1
	if not ok:
		_failures += 1
		printerr("FAILED: ", what)


func _ready() -> void:
	var parts := Array(OS.get_cmdline_user_args())
	if parts.is_empty():
		parts = PARTS
	for part: String in parts:
		_check(part in PARTS, part + " is a part of these tests")
	if "nose" in parts:
		_test_friendship()
		_test_saves()
		await _test_nose()
	if "pets" in parts:
		await _test_arrival()
		await _test_gift()
		await _test_stare()
		_test_recipes()
		await _test_nests()
		await _test_rail()
	if "pebble" in parts:
		await _test_pebble_meeting()
		await _test_pebble_pace()
		await _test_pebble_post()
		await _test_pebble_nest()
		_test_next_need()
	if "hazel" in parts:
		await _test_hazel_meeting()
		await _test_hazel_stash()
		await _test_hazel_nest()
	if "puddle" in parts:
		_test_fish_sense()
		await _test_puddle_meeting()
		await _test_puddle_swim()
		await _test_puddle_fish()
		await _test_puddle_nest()
	print("%d checks, %d failed" % [_checks, _failures])
	get_tree().quit(1 if _failures else 0)


func _test_friendship() -> void:
	var market := Market.new()
	_check(not market.has_companion("zen") and not market.has_companion("junior"), "both friends wait to be met")
	var fresh := Market.new()
	fresh.restore_friends(market.to_dictionary().friends)
	_check(not fresh.has_companion("zen"), "saving does not skip the first meeting")
	_check(market.befriend("zen") != "" and market.bond("zen") == 1, "Zen joins on his first hello")
	_check(market.befriend("junior") != "" and market.bond("junior") == 1, "the first hello is a step")
	_check(market.befriend("junior") == "" and market.bonds.junior == 1, "a day counts once")
	market.befriend("zen")
	for day in 6:
		market.new_day_with_friends()
		market.befriend("zen")
		_check(market.bond("zen") == mini(day + 2, 5), "step %d after day %d" % [market.bond("zen"), day + 2])
	_check(market.helper() == "zen", "whoever trusts everybody helps")
	_check(not market.choose_helper("junior"), "a new friend cannot help yet")
	market.bonds.junior = 3
	_check(market.choose_helper("junior") and market.helper() == "junior", "the choice counts")
	market.companions["junior"] = {"mode": "away"}
	_check(market.helper() == "zen", "somebody put away cannot help")
	market.companions.clear()
	market.helped = "junior"
	_check(market.choose_helper("zen") and market.helper() == "junior", "after helping it is his day, and the choice waits")
	market.new_day_with_friends()
	_check(market.helper() == "zen", "a new morning brings a new choice")
	var before := market.materials.duplicate()
	var gift := market.bring_material("alpine")
	_check(market.materials[gift.kind] == before.get(gift.kind, 0) + 2, "a gift goes into the basket")


func _test_saves() -> void:
	var market := Market.new()
	market.bonds = {"zen": 4, "junior": 2}
	market.greeted["zen"] = true
	market.chosen_helper = "zen"
	market.helped = "zen"
	var again := Market.from_dictionary(market.to_dictionary())
	_check(again.bonds == market.bonds and again.greeted.has("zen") and again.chosen_helper == "zen" and again.helped == "zen", "friendship is saved")
	var fresh := Market.from_dictionary(Market.new().to_dictionary())
	_check(not fresh.has_companion("junior"), "saving does not bring Junior early")
	var older := market.to_dictionary()
	older.erase("friends")
	older["companions"] = {"junior": {"mode": "away"}}
	var kept := Market.from_dictionary(older)
	_check(kept.has_companion("junior") and kept.companion_mode("junior") == "away", "an older garden keeps Junior and his orders")
	older["friends"] = {"bonds": {"zen": 99, "junior": "much", "wolf": 3}, "chosen": 7, "helped": "wolf"}
	var odd := Market.from_dictionary(older)
	_check(odd.bonds == ({"zen": 5} as Dictionary[String, int]) and odd.chosen_helper == "" and odd.helped == "", "nonsense is left out")


func _begin(bonds: Dictionary[String, int]) -> void:
	Session.start_solo(GnomeProfile.create("Moss", 0))
	Session.garden.market.bonds = bonds
	# The same things to find every time.
	Session.weather = Weather.new(1)
	Session.garden.wilds.scatter(Place.here.map(), 1, 1)
	_world = World.new()
	add_child(_world)
	_world.enter()
	await get_tree().physics_frame


func _end() -> void:
	_world.leave()
	_world.queue_free()
	Session.leave()
	await get_tree().physics_frame


func _run(seconds: float, until := Callable()) -> void:
	for i in roundi(seconds * FPS):
		await get_tree().physics_frame
		if until.is_valid() and until.call():
			return


func _put(at: Vector2) -> void:
	_world.own_gnome().stand_at(Place.here.map().on_ground(at) + Vector3.UP * 0.05)


func _test_arrival() -> void:
	await _begin({})
	var dog := _world._junior
	await _run(0.5)
	_check(not dog.visible and not _world._zen.visible, "nobody waits before the first harvest")
	Session.garden.market.put_in_basket(Species.find("radish"), 1, 1.0)
	await _run(0.5)
	_check(_world._zen.visible and Pet._flat(_world._zen.position, Place.here.map().on_ground(Market.ZEN_SPOT)) < 0.1, "Zen waits on the cottage path")
	_put(Market.ZEN_SPOT + Vector2(1.0, 0.0))
	await _run(0.3)
	Session.stroke_pet("zen")
	_check(Session.garden.market.bond("zen") == 1 and not Session.meeting_spot("zen").is_finite(), "Zen joins after a greeting")
	Session.clock.day = Market.JUNIOR_DAY
	await _run(0.5)
	_check(dog.visible and Pet._flat(dog.position, Place.here.map().on_ground(Market.JUNIOR_SPOT)) < 0.1, "he waits by the gate on day 3")
	Session.command_companion("junior", "away")
	_check(dog.visible, "a stranger takes no orders")
	_put(Market.JUNIOR_SPOT + Vector2(-1.2, -1.0))
	await _run(0.3)
	Session.stroke_pet("junior")
	await _run(5.0)
	_check(Session.garden.market.bond("junior") == 1 and dog.visible, "hello, and he is a friend")
	_put(Market.JUNIOR_SPOT + Vector2(-5.0, -3.0))
	await _run(6.0)
	_check(Pet._flat(dog.position, _world.own_gnome().position) < dog.leash + 0.6, "and he follows")
	# A gap beyond the old teleport threshold should leave both animals on foot.
	var before := [dog.position, _world._zen.position]
	_put(Vector2(17.0, -16.0))
	await _run(0.2)
	for pet: Pet in [dog, _world._zen]:
		_check(Pet._flat(pet.position, before.pop_front()) < 2.1, pet.id + " does not snap across the garden")
	await _end()


func _test_nose() -> void:
	for start: Vector2 in [Vector2(-6, -16), Vector2(8, 16), Vector2(20, 0)]:
		await _begin({"zen": 1, "junior": 3})
		var dog := _world._junior
		var gnome := _world.own_gnome()
		_put(start)
		dog._turn_up(gnome, Place.here.map())
		await _run(0.5)
		dog._scent_wait = 0.0
		await _run(8.0, func() -> bool: return dog._mode == Pet.Mode.LEAD)
		_check(dog._mode == Pet.Mode.LEAD, "he picks up a scent from %s" % start)
		_check(Session.garden.market.helped == "junior", "and that makes it his day")
		var goal := dog._goal
		# A gnome who dawdles is waited for.
		await _run(5.0)
		_check(dog._mode == Pet.Mode.LEAD and (dog._is_waiting or dog._is_there), "he waits for a slow friend")
		await _run(40.0, func() -> bool:
			# Close behind him, around whatever he goes around.
			if Pet._flat(dog.position, gnome.position) > 4.0:
				gnome.stand_at(dog.position + dog.basis.z * 1.6 + Vector3.UP * 0.1)
			return dog._mode != Pet.Mode.LEAD)
		_check(Pet._flat(dog.position, goal) < Junior.FOUND + 0.5 and dog.model.pose == PetModel.Pose.BOW, "he stops beside it, %.1f away, pose %d" % [Pet._flat(dog.position, goal), dog.model.pose])
		_check(dog._scent_wait > 30.0, "and then he gives it a rest")
		await _end()
	# A stroke and a wave both count for more than a scent.
	await _begin({"zen": 1, "junior": 3})
	_put(Vector2(-6, -16))
	_world._junior._turn_up(_world.own_gnome(), Place.here.map())
	await _run(0.5)
	_world._junior._scent_wait = 0.0
	await _run(8.0, func() -> bool: return _world._junior._mode == Pet.Mode.LEAD)
	Session.stroke_pet("junior")
	await _run(0.6)
	var stopped := _world._junior.position
	await _run(1.5)
	_check(_world._junior.position.distance_to(stopped) < 0.1 and _world._junior._mode == Pet.Mode.LEAD, "he stops to be petted")
	await _run(3.0)
	Session.send_wave()
	await _run(0.2)
	_check(_world._junior._mode != Pet.Mode.LEAD, "he comes back for a wave")
	await _end()
	# A new friend has not learned that yet, and nobody leads inside the fence.
	for case: Array in [[Vector2(20, 0), 1], [Vector2(3, 6), 3]]:
		await _begin({"zen": 1, "junior": case[1]})
		var dog := _world._junior
		_put(case[0])
		await _run(0.5)
		dog._scent_wait = 0.0
		var led := [false]
		await _run(14.0, func() -> bool:
			led[0] = led[0] or dog._mode == Pet.Mode.LEAD
			return led[0])
		_check(not led[0], "he stays put at %s with step %d" % case)
		await _end()


func _test_gift() -> void:
	await _begin({"zen": 1, "junior": 5})
	var dog := _world._junior
	var total := func() -> int:
		var sum := 0
		for id in Session.garden.market.materials:
			sum += Session.garden.market.materials[id]
		return sum
	var before: int = total.call()
	dog._scent_wait = 0.0
	await _run(20.0, func() -> bool: return total.call() > before)
	_check(total.call() == before + 2, "a best friend brings something")
	dog._scent_wait = 0.0
	await _run(12.0)
	_check(total.call() == before + 2, "once a day")
	await _end()


func _test_stare() -> void:
	await _begin({"zen": 3, "junior": 1})
	var zen := _world._zen
	Session.clock.hour = 21.0
	await _run(2.0)
	_check(not _world.wildlife.roamers.is_empty(), "there are animals about")
	# Bring one close, in the open, so that the wait for a real one is not part of the test.
	var watched: Roamer = null
	for hour: float in [21.0, 21.5, 22.0, 20.5, 22.5]:
		Session.clock.hour = hour
		await _run(0.5)
		for roamer: Roamer in _world.wildlife.roamers.values():
			if not roamer.is_here:
				continue
			var at := roamer.center()
			var map := Place.here.map()
			for way: Vector2 in [Vector2(9, 0), Vector2(-9, 0), Vector2(0, 9), Vector2(0, -9)]:
				var spot := Vector2(at.x, at.z) + way
				if watched == null and map.is_dry(spot) and spot.length() < 40.0 and _world.wildlife.clear_view(map.on_ground(spot) + Vector3.UP * 0.9, at, roamer.slack()):
					watched = roamer
					_put(spot)
		if watched:
			break
	_check(watched != null, "one of them can be seen")
	await _run(1.0)
	zen._look_wait = 0.0
	await _run(14.0, func() -> bool: return zen._watched != null)
	_check(zen._watched != null and zen.stare_at.is_finite(), "Zen notices an animal")
	_check(Session.garden.market.helped == "zen", "and that makes it his day")
	await _run(2.0)
	if zen._watched:
		_check(absf(angle_difference(zen.rotation.y, zen._yaw_to(zen._watched.center()))) < 0.9, "he faces it")
		Session.garden.market.finds[zen._watched.id] = 1
	await _run(12.0)
	_check(zen._watched == null and not zen.stare_at.is_finite(), "after a while he looks away")
	# Asleep in his own basket, he still opens an eye.
	Session.garden.market.finds.erase(watched.id)
	var basket := DecorSpots.create(PieceKind.find("willow_basket"), Place.here.map().on_ground(Vector2(zen.position.x, zen.position.z)), 0.0, false)
	Session.garden.layout.put(1001, basket)
	zen._nest_id = 1001
	zen._nest_at = zen._lying_on(basket)
	zen._nest_yaw = basket["turn"] + PI
	zen.position = zen._nest_at
	zen._settle(PetModel.Pose.SLEEP, 40.0)
	zen._look_wait = 0.0
	zen._seen.clear()
	await _run(8.0, func() -> bool: return zen._watched != null)
	_check(zen._watched != null or not watched.is_here, "he wakes in his basket to stare")
	Session.garden.layout.pieces.erase(1001)
	await _run(0.2)
	zen._stop_staring()
	Session.clock.hour = 13.0
	zen._look_wait = 0.0
	zen._seen.clear()
	await _run(10.0)
	_check(zen._watched == null, "by day he rests his eyes")
	await _end()


func _test_recipes() -> void:
	var market := Market.new()
	market.materials = {"wood": 20, "willow": 20, "clay": 20, "pinecone": 20}
	market.bonds = {"zen": 3}
	var basket := PieceKind.find("willow_basket")
	var cushion := PieceKind.find("dog_cushion")
	_check(market.is_discovered(basket) and not market.knows(basket) and not market.make(basket), "a basket takes a devoted cat")
	_check(not market.is_discovered(cushion), "nobody hears of a dog's cushion before the dog")
	market.bonds = {"zen": 4, "junior": 4}
	market.clover_days = 4
	for id: String in ["willow_basket", "dog_cushion", "landing_rail"]:
		_check(market.make(PieceKind.find(id)), "%s can be made at step 4" % id)
	for id: String in ["zen", "junior", "clover"]:
		_check(not market.knows(PieceKind.find(id + "_portrait")), "no portrait of %s yet" % id)
	market.bonds = {"zen": 5, "junior": 5}
	market.clover_days = 5
	for id: String in ["zen", "junior", "clover"]:
		_check(market.make(PieceKind.find(id + "_portrait")), "a portrait of %s at step 5" % id)
	_check(market.recipes_brought_by("willow").is_empty(), "plain willow brings no news")


func _own_place(kind: String, at: Vector2, turn := 0.0) -> int:
	var map := Place.here.map()
	var piece := DecorSpots.create(PieceKind.find(kind), map.on_ground(at), turn, false)
	_check(DecorSpots.why_not(Session.garden, piece, map, Session.garden.market) == "", "%s fits at %s" % [kind, at])
	var id := 1000 + Session.garden.layout.pieces.size()
	Session.garden.layout.put(id, piece)
	_world._built.refresh()
	return id


func _test_nests() -> void:
	await _begin({"zen": 4, "junior": 4})
	_put(Vector2(8, 16))
	var basket := _own_place("willow_basket", Vector2(11, 18), 0.6)
	_own_place("dog_cushion", Vector2(5.5, 18.5), -0.4)
	await _run(1.0)
	var pets: Array[Pet] = [_world._zen, _world._junior]
	await _run(150.0, func() -> bool: return pets.all(func(pet: Pet) -> bool: return pet._is_in_nest() and pet.model.pose == PetModel.Pose.SLEEP))
	for pet in pets:
		_check(pet._is_in_nest(), "%s lies in the right place" % pet.id)
		_check(absf(angle_difference(pet.rotation.y, pet._nest_yaw)) < 0.2, "%s faces the front of it" % pet.id)
		_check(pet.position.y > pet._ground(pet.position + Vector3(0, 1, 0), pet.position.y).y - 0.03, "%s lies on top of it" % pet.id)
	# A few steps away are no reason to get up, but leaving is.
	_put(Vector2(7, 12))
	await _run(3.0)
	_check(_world._zen._is_in_nest(), "Zen sleeps on while his gnome is close")
	Session.stroke_pet("zen")
	_world._zen.model.pose = PetModel.Pose.SIT
	_world._zen._left = 2.0
	_world._zen.rotation.y += 1.5
	await _run(22.0, func() -> bool: return _world._zen.model.pose == PetModel.Pose.LIE)
	_check(absf(angle_difference(_world._zen.rotation.y, _world._zen._nest_yaw)) < 0.25, "after a stroke from the side he turns round again")
	Session.garden.layout.pieces.erase(basket)
	_world._built.refresh()
	await _run(4.0)
	_check(not _world._zen._is_in_nest(), "Zen gets up when his basket is packed")
	Session.send_wave()
	await _run(5.0)
	_check(not _world._junior._is_in_nest(), "Junior comes when called")
	await _end()


func _test_pebble_meeting() -> void:
	var market := Market.new()
	_check(market.pick_near_pebble(Place.HOME, 9) == "" and market.prairie_picks == 0, "crops of other gardens do not wake Pebble")
	_check(market.pick_near_pebble("prairie", 4) == "" and market.pick_near_pebble("prairie", 1) != "", "the fifth plant of Prairie Rise does")
	_check(market.pick_near_pebble("prairie", 1) == "", "and only once")
	var fresh := Market.new()
	fresh.restore_friends(market.to_dictionary().friends)
	_check(fresh.prairie_picks == 5 and not fresh.has_companion("pebble"), "the count is saved")
	fresh.restore_friends({"bonds": {}, "prairie_picks": "many"})
	_check(fresh.prairie_picks == 0, "a broken count starts over")
	Session.start_solo(GnomeProfile.create("Moss", 0))
	Place.here = Place.find("prairie")
	_world = World.new()
	add_child(_world)
	_world.enter()
	await get_tree().physics_frame
	var pebble := _world._pebble
	await _run(0.5)
	_check(not pebble.visible, "nobody is under the leaf yet")
	Session.garden.market.prairie_picks = 5
	_put(Market.PEBBLE_SPOT + Vector2(1.0, 0.8))
	await _run(2.0)
	_check(pebble.visible and pebble.model.pose == PetModel.Pose.SLEEP and pebble._turtle.leaf == 1.0, "Pebble sleeps under her leaf")
	_check(not Session.garden.layout.bed_at(MapData.square_at(pebble.position)), "and not in a bed")
	Session.stroke_pet("pebble")
	await _run(3.0)
	_check(Session.garden.market.bond("pebble") == 1 and pebble._turtle.leaf == 0.0, "she joins and the leaf slides off")
	Session.stroke_pet("pebble")
	await _run(0.3)
	_check(pebble.model.pose == PetModel.Pose.TUCK, "a new friend's hand sends her into her shell")
	await _run(6.0)
	_check(pebble.model.pose != PetModel.Pose.TUCK, "and she comes out again")
	await _end()


func _test_pebble_pace() -> void:
	await _begin({"zen": 1, "pebble": 2})
	Session.command_companion("zen", "away")
	var pebble := _world._pebble
	_put(Vector2(2, 6))
	await _run(2.0)
	var fastest := 0.0
	_put(Vector2(9, 16))
	var before := pebble.position
	for i in roundi(40 * FPS):
		await get_tree().physics_frame
		var step := pebble.position.distance_to(before)
		if step > 0.5:
			_check(pebble.position.distance_to(_world.own_gnome().position) > 4.5, "she comes out well behind her gnome")
		else:
			fastest = maxf(fastest, step * FPS)
		before = pebble.position
	_check(fastest < 1.6, "nobody sees her hurry: %.2f m a second" % fastest)
	_check(Pet._flat(pebble.position, _world.own_gnome().position) < pebble.leash + 1.5, "and still she is there")
	await _end()


func _test_pebble_post() -> void:
	await _begin({"zen": 1, "pebble": 5})
	Session.command_companion("zen", "away")
	var garden := Session.garden
	var pebble := _world._pebble
	var said: Array[String] = []
	var hear := func(words: String) -> void: said.append(words)
	Session.told.connect(hear)
	for plant: int in garden.plants.keys():
		garden._remove_plant(plant)
	var corner := Vector2(Layout.FIRST_BED.position)
	var spots: Array[Vector2] = [corner + Vector2(0.5, 0.5), corner + Vector2(2.5, 0.5)]
	garden._put_plant(1, {"species": "radish", "spot": spots[0], "growth": 1.0}.merged(Garden.NEW_PLANT))
	garden._put_plant(2, {"species": "radish", "spot": spots[1], "growth": 99.0}.merged(Garden.NEW_PLANT))
	var need := NextNeed.soonest(garden, Session.today(), spots[0], func(_plant: int) -> bool: return true)
	_check(need.get("nights", -1) == 0, "what is needed today comes first")
	var at := MapData.spot_position(garden.plants[need.id]["spot"])
	_put(Vector2(at.x, at.z) + Vector2(3.0, 5.0))
	await _run(1.0)
	await _run(75.0, func() -> bool: return pebble._is_posted)
	_check(pebble._is_posted and Pet._flat(pebble.position, MapData.spot_position(garden.plants[pebble._plant]["spot"])) < 3.1, "she settles beside a plant that needs somebody")
	_check(not garden.layout.bed_at(MapData.square_at(pebble.position)), "outside the bed")
	_check(garden.market.helped == "pebble", "and it is her day")
	_check(said.any(func(words: String) -> bool: return words.contains("ready to pick") or words.contains("thirsty")), "a best friend says what it needs: %s" % [said])
	said.clear()
	Session.stroke_pet("pebble")
	_check(said.size() == 1 and said[0].contains("radish"), "a stroke beside the plant repeats it: %s" % [said])
	Session.send_wave()
	await _run(1.0)
	_check(not pebble._is_posted, "a wave calls her away")
	Session.told.disconnect(hear)
	await _end()


func _test_pebble_nest() -> void:
	await _begin({"zen": 1, "pebble": 4})
	Session.command_companion("zen", "away")
	var pebble := _world._pebble
	_put(Vector2(8, 16))
	var hide := _own_place("flowerpot_hide", Vector2(10.5, 18), 2.6)
	await _run(1.0)
	await _run(150.0, func() -> bool: return pebble._is_in_nest() and pebble.model.pose == PetModel.Pose.SLEEP)
	_check(pebble._is_in_nest(), "Pebble lies in her flowerpot")
	_check(absf(angle_difference(pebble.rotation.y, pebble._nest_yaw)) < 0.25, "and looks out of it")
	_check(absf(pebble.position.y - pebble._nest_at.y) < 0.08, "on the ground, not on the pot")
	var nest := pebble._nest_at
	var door := pebble._door_of(nest, pebble._nest_yaw)
	Session.send_wave()
	var nearest := INF
	for i in roundi(14 * FPS):
		await get_tree().physics_frame
		nearest = minf(nearest, Pet._flat(pebble.position, door))
	_check(not pebble._is_in_nest() and nearest < 0.4, "she leaves by the front when called")
	# Told to stay in there, she still knows the way out after a visit to another garden.
	pebble.position = nest
	pebble._mode = Pet.Mode.REST
	Session.command_companion("pebble", "stay")
	await _run(1.0)
	pebble.rest()
	await _run(1.0)
	Session.command_companion("pebble", "follow")
	_put(Vector2(5.5, 15))
	await _run(20.0)
	_check(Pet._flat(pebble.position, nest) > 1.0, "she comes out after an order to stay")
	Session.garden.layout.pieces.erase(hide)
	await _end()


func _test_hazel_meeting() -> void:
	var market := Market.new()
	for day in 4:
		market.note_pinecones()
		market.note_pinecones()
		market.nights += 1
	_check(market.cone_days == 4 and market.unheard == "" and not market.is_stump_bare(), "a day with pinecones counts once")
	market.note_pinecones()
	_check(market.unheard != "" and market.is_stump_bare(), "the fifth day is noticed")
	market.materials["pinecone"] = 2
	_check(not market.leave_cones() and market.materials.pinecone == 2, "two pinecones are not enough")
	market.materials["pinecone"] = 4
	_check(market.leave_cones() and market.materials.pinecone == 1 and not market.leave_cones(), "three are left, once")
	market.stashes["mossy"] = {"species": "pea", "spot": Vector2(1, 2), "night": 3}
	var fresh := Market.new()
	fresh.restore_friends(market.to_dictionary().friends)
	_check(fresh.cones_left and fresh.cone_days == 5 and fresh.stashes == market.stashes and not fresh.has_companion("hazel"), "all of it is saved")
	fresh.restore_friends({"bonds": {}, "cone_days": 1.5, "cones_left": "yes", "stashes": {"mossy": {"species": "unicorn"}, "moon": 4}})
	_check(fresh.cone_days == 0 and not fresh.cones_left and fresh.stashes.is_empty(), "nonsense is left out")
	Session.start_solo(GnomeProfile.create("Moss", 0))
	Place.here = Place.find("mossy")
	_world = World.new()
	add_child(_world)
	_world.enter()
	await get_tree().physics_frame
	var hazel := _world._hazel
	Session.garden.market.materials["pinecone"] = 3
	var feet := Market.HAZEL_SPOT + Vector2(-1.2, 0.6)
	_put(feet)
	Session.discover("stump", feet)
	await _run(0.5)
	_check(Session.garden.market.materials.pinecone == 3 and not hazel.visible, "nobody takes pinecones before the fifth day")
	Session.garden.market.cone_days = 5
	Session.discover("stump", Market.HAZEL_SPOT + Vector2(9, 0))
	_check(not Session.garden.market.cones_left, "nor from afar")
	Session.discover("stump", feet)
	await _run(0.1)
	_check(hazel.visible and Pet._flat(hazel.position, _map_spot(Market.HAZEL_SPOT)) > 2.0, "Hazel comes out of the trees")
	await _run(8.0)
	_check(Pet._flat(hazel.position, _map_spot(Market.HAZEL_SPOT)) < 0.3 and hazel.position.y - _map_spot(Market.HAZEL_SPOT).y > 0.2, "and hops onto the stump")
	_check(hazel.model.pose == PetModel.Pose.GROOM, "to nibble a pinecone")
	Session.stroke_pet("hazel")
	await _run(4.0)
	_check(Session.garden.market.bond("hazel") == 1, "she joins")
	_put(Vector2(0, 17))
	await _run(12.0)
	_check(Pet._flat(hazel.position, _world.own_gnome().position) < hazel.leash + 1.5, "and comes along")
	await _end()


func _map_spot(at: Vector2) -> Vector3:
	return Place.here.map().on_ground(at)


func _test_hazel_stash() -> void:
	await _begin({"zen": 1, "hazel": 3})
	Session.command_companion("zen", "away")
	var garden := Session.garden
	var market := garden.market
	var hazel := _world._hazel
	for plant: int in garden.plants.keys():
		garden._remove_plant(plant)
	garden.holes.clear()
	# The bed lies between her gnome and the side where she may dig.
	_put(Vector2(-9.5, -15.0))
	await _run(1.0)
	hazel._look_wait = 1.0
	var last := [hazel.position, 0.0]
	var measure := func() -> void:
		last[1] = maxf(last[1], last[0].distance_to(hazel.position))
		last[0] = hazel.position
	await _run(45.0, func() -> bool:
		measure.call()
		return market.stashes.has(Place.HOME))
	_check(market.stashes.has(Place.HOME) and market.helped == "hazel", "Hazel buries a seed and it is her day")
	_check(not garden.layout.bed_at(MapData.square_at(hazel.position)), "from outside the bed")
	_check(not ForgottenStash.is_due(market, Place.HOME), "one at a time")
	await _run(12.0, func() -> bool:
		measure.call()
		return false)
	_check(last[1] < 0.5 and Pet._flat(hazel.position, _world.own_gnome().position) < 5.0, "she goes there and back on foot, %.1f m at most in one step" % last[1])
	var stash: Dictionary = market.stashes.get(Place.HOME, {"species": "pea", "spot": Vector2.ZERO})
	var report := garden.pass_night(Session.today(), Session.weather.on(2))
	_check(report.get("forgotten", []) == [stash.species] and garden.plants.size() == 1, "a seedling comes up in the morning")
	for id: int in garden.plants:
		_check(garden.plants[id]["species"] == stash.species and garden.stage_of(id) in [Garden.Stage.SPROUT, Garden.Stage.YOUNG], "of the seed she buried")
	_check(GardenWords.morning_notes(report, garden, Session.today()).any(func(note: String) -> bool: return note.contains("forgot")), "and the morning notes tell of it")
	_check(market.stashes.is_empty() and not ForgottenStash.is_due(market, Place.HOME), "then she takes a rest")
	market.nights = market.stash_night + ForgottenStash.PAUSE
	_check(ForgottenStash.is_due(market, Place.HOME), "for three nights")
	# Somebody planted in the same place first.
	market.stashes[Place.HOME] = {"species": "pea", "spot": stash.spot, "night": 1}
	var seeds: int = market.seeds.get("pea", 0)
	report = {}
	ForgottenStash.come_up(garden, Session.weather.on(2), report)
	_check(report.get("dug_up", []) == ["pea"] and market.seeds.pea == seeds + 1 and garden.plants.size() == 1, "without room the seed goes in the seed box")
	market.stashes[Place.HOME] = {"species": "pea", "spot": stash.spot, "night": 1}
	var frost := Session.weather.on(2)
	frost.low = -20.0
	report = {}
	ForgottenStash.come_up(garden, frost, report)
	_check(report.get("too_cold", []) == ["pea"] and market.seeds.pea == seeds + 2, "and before a hard frost too")
	var dice := RandomNumberGenerator.new()
	dice.seed = 4
	market.bonds["hazel"] = 5
	var tiers := {}
	for i in 60:
		var species := ForgottenStash.pick_seed(market, 6, dice)
		tiers[species.tier] = tiers.get(species.tier, 0) + 1
	_check(tiers.has("rare") and tiers.has("common"), "a best friend hides rare seeds too: %s" % tiers)
	_check(ForgottenStash.pick_seed(market, GardenCalendar.DAYS_PER_SEASON * 3 + 10, dice) == null, "nothing is sown in winter")
	await _end()


func _test_hazel_nest() -> void:
	await _begin({"zen": 1, "hazel": 4})
	Session.command_companion("zen", "away")
	Session.garden.market.stash_night = Session.garden.market.nights
	var hazel := _world._hazel
	_put(Vector2(8, 16))
	var nest := _own_place("hollow_stump", Vector2(10.5, 18), 2.6)
	await _run(1.0)
	await _run(150.0, func() -> bool: return hazel._is_in_nest() and hazel.model.pose == PetModel.Pose.SLEEP)
	_check(hazel._is_in_nest() and hazel.model.pose == PetModel.Pose.SLEEP, "Hazel sleeps in her stump")
	Session.send_wave()
	await _run(8.0)
	_check(not hazel._is_in_nest() and Pet._flat(hazel.position, _world.own_gnome().position) < 5.0, "and comes when called")
	Session.garden.layout.pieces.erase(nest)
	await _end()


func _test_fish_sense() -> void:
	var records: Dictionary[String, int] = {}
	var day := 3
	var kinds := Market.FISH.unmet(records, day)
	_check(kinds.size() > 1, "there are fish to find on day %d" % day)
	for i in kinds.slice(1):
		records[Market.FISH.IDS[i]] = Market.FISH.MIN_CM[i]
	for i in 8:
		var once := records.duplicate()
		_check(Market.FISH.land(once, day, "new").index == kinds[0], "the fish that Puddle shows is the one still missing")
	for i in 20:
		var before := records.duplicate()
		var caught := Market.FISH.land(before, day, "bigger")
		_check(caught.best and not caught.first and caught.cm <= Market.FISH.MAX_CM[caught.index], "or one bigger than the record")
	for i in kinds:
		records[Market.FISH.IDS[i]] = Market.FISH.MAX_CM[i]
	_check(Market.FISH.outgrown(records, day).is_empty() and Market.FISH.land(records, day, "bigger").cm > 0, "the largest of all is the end of that")
	var market := Market.new()
	market.fish_found = {"hollow": {"day": 4, "kind": "new", "quiet": true}}
	var fresh := Market.new()
	fresh.restore_friends(market.to_dictionary().friends)
	_check(fresh.fish_found == market.fish_found, "what she found is saved")
	_check(fresh.fish_shown("hollow", 4) == "new" and fresh.fish_shown("hollow", 5) == "" and fresh.fish_shown("alpine", 4) == "", "it counts in that garden on that day")
	_check(fresh.has_stirred_pond(4) and not fresh.has_stirred_pond(5), "one quiet pond a day")
	fresh.restore_friends({"bonds": {}, "fish_found": {"hollow": {"day": "x", "kind": "new"}, "alpine": 3}})
	_check(fresh.fish_found.is_empty(), "nonsense is left out")


func _test_puddle_meeting() -> void:
	Session.start_solo(GnomeProfile.create("Moss", 0))
	Place.here = Place.find("seaside")
	_world = World.new()
	add_child(_world)
	_world.enter()
	await get_tree().physics_frame
	var puddle := _world._puddle
	var market := Session.garden.market
	var map := Place.here.map()
	for i in 5:
		market.fish_records[Market.FISH.IDS[i]] = 10
	await _run(0.5)
	_check(not puddle.visible, "five kinds of fish are not enough")
	market.fish_records[Market.FISH.IDS[5]] = 10
	_put(map.duck_spot() + map.pond.direction_to(map.duck_spot()) * 1.4)
	await _run(1.5)
	_check(puddle.visible and puddle._duck.swim > 0.9 and puddle.position.y > MapData.WATER_LEVEL - 0.2, "with the sixth a duck floats on the pond")
	_check(Pet._flat(puddle.position, _world.own_gnome().position) < Pet.REACH, "near enough to reach from the bank")
	Session.stroke_pet("puddle")
	await _run(1.0)
	_check(market.bond("puddle") == 1 and Session.meeting_spot("puddle") == Vector2.INF, "she joins")
	_put(map.pond + map.pond.direction_to(map.fishing_bank) * (map.pond_radius + 8.0))
	await _run(12.0)
	_check(Pet._flat(puddle.position, _world.own_gnome().position) < puddle.leash + 1.5 and puddle._duck.swim < 0.1, "and comes ashore")
	await _end()


func _test_puddle_swim() -> void:
	await _begin({"zen": 1, "puddle": 2})
	Session.command_companion("zen", "away")
	var puddle := _world._puddle
	var map := Place.here.map()
	var out := map.pond.direction_to(map.fishing_bank)
	_put(map.pond + out * (map.pond_radius + 1.2))
	await _run(1.0)
	puddle._swim_wait = 0.5
	var last := [puddle.position, 0.0, 9.0, {}]
	var measure := func() -> bool:
		last[1] = maxf(last[1], last[0].distance_to(puddle.position))
		last[0] = puddle.position
		if puddle._duck.swim > 0.99:
			last[2] = minf(last[2], puddle.position.y)
			last[3][puddle.model.pose] = true
		return false
	await _run(60.0, measure)
	_check(last[1] < 0.3, "she gets everywhere on foot or afloat, %.2f m at most in one step" % last[1])
	_check(last[3].size() >= 2, "she has things to do in the water: %s" % [last[3].keys()])
	_check(last[2] > MapData.WATER_LEVEL - 0.25, "and never sinks, %.2f at the lowest" % last[2])
	# Straight over the pond to a gnome on the other side, between the boulders.
	var near := Vector3.INF
	var far := Vector3.INF
	for i in 24:
		var way := Vector2.from_angle(i * TAU / 24.0) * (map.pond_radius + 1.0)
		near = map.on_ground(map.pond + way)
		far = map.on_ground(map.pond - way)
		if puddle.can_walk(near, far, map) and puddle._is_comfortable(near, map):
			break
	puddle._leave_water()
	puddle._settle(PetModel.Pose.STAND, 1.0)
	puddle.position = near
	last[0] = near
	last[1] = 0.0
	puddle._swim_wait = 99.0
	_put(Vector2(far.x, far.z))
	var swam := [false]
	await _run(22.0, func() -> bool:
		measure.call()
		swam[0] = swam[0] or puddle._duck.swim > 0.9
		return Pet._flat(puddle.position, _world.own_gnome().position) < 2.5)
	_check(swam[0] and Pet._flat(puddle.position, _world.own_gnome().position) < 3.0 and last[1] < 0.3, "a pond in between is no obstacle")
	# Under ice she stays ashore, and gets off it if it freezes around her.
	puddle._leave_water()
	puddle.position = near
	puddle._is_frozen = true
	puddle._ice_check = INF
	_check(not puddle._go_swimming(_world.own_gnome(), map) and not puddle.can_walk(near, puddle._afloat(map.on_ground(map.pond), map), map), "ice keeps her out")
	_put(Vector2(near.x, near.z) + map.pond.direction_to(Vector2(near.x, near.z)) * 1.5)
	puddle.position = puddle._afloat(map.on_ground(map.pond.lerp(Vector2(near.x, near.z), 0.4)), map)
	last[0] = puddle.position
	last[1] = 0.0
	await _run(8.0, func() -> bool:
		last[1] = maxf(last[1], last[0].distance_to(puddle.position))
		last[0] = puddle.position
		return false)
	_check(last[1] < 0.3 and map.pond_distance(Vector2(puddle.position.x, puddle.position.z)) > 0.0, "and she walks off it, %.2f m at most in one step" % last[1])
	await _end()


func _test_puddle_fish() -> void:
	await _begin({"zen": 1, "puddle": 3})
	Session.command_companion("zen", "away")
	var puddle := _world._puddle
	var market := Session.garden.market
	var map := Place.here.map()
	var out := map.pond.direction_to(map.fishing_bank)
	Session.clock.day = 4
	while Market.FISH.spawns(Place.here.id, Session.clock.day, Session.weather.garden_seed) or Session.weather.snow_depth(Session.clock.day, 12.0) > 0.0:
		Session.clock.day += 1
	_check(Session.fish_sense() == "", "on a quiet day a trusted friend finds nothing")
	market.bonds["puddle"] = 5
	_check(Session.fish_sense() == "new" and not Session.has_fish_point(), "a best friend does")
	_put(map.pond + out * (map.pond_radius + 16.0))
	await _run(8.0)
	_check(not puddle._is_posted and market.helped == "" and puddle._hinted == market.nights, "from afar she only looks that way")
	puddle._hinted = -1
	_put(Vector2(map.fish_point.x - signf(map.fish_point.x) * 11.0, map.fish_point.y))
	await _run(1.0)
	puddle._look_wait = 0.5
	await _run(15.0, func() -> bool: return puddle._hinted == market.nights or puddle._seeks_fish)
	_check(puddle._hinted == market.nights or puddle._seeks_fish, "from inside the fence she does one or the other")
	_put(map.pond + out * (map.pond_radius + 1.0))
	await _run(1.0)
	puddle._look_wait = 0.5
	await _run(25.0, func() -> bool: return puddle._is_posted)
	_check(puddle._is_posted and Pet._flat(puddle.position, puddle._fish_at()) < 1.6, "she paddles to the fish")
	_check(market.helped == "puddle" and Session.has_fish_point(), "it is her day, and there are bubbles now")
	_check(market.has_stirred_pond(Session.clock.day), "one quiet pond is all for today")
	var told: Array[String] = []
	var listen := func(words: String) -> void: told.append(words)
	Session.told.connect(listen)
	await _run(75.0)
	Session.told.disconnect(listen)
	_check(puddle._is_posted and puddle.model.pose not in [PetModel.Pose.LIE, PetModel.Pose.SLEEP], "she waits beside it, wide awake")
	_check(told.is_empty(), "and says it only once: %s" % [told])
	for i in Market.FISH.unmet(market.fish_records, Session.clock.day).slice(1):
		market.fish_records[Market.FISH.IDS[i]] = 5
	var known := market.fish_records.size()
	Session._rods[Session.own_id()] = true
	Session.cork = Session.FloatState.BITE
	Session._use_rod(Session.own_id(), Session.FloatState.BITE)
	_check(market.fish_records.size() == known + 1 and Session.fish_sense() == "" and not Session.has_fish_point(), "and the line catches what she found")
	await _run(6.0)
	_check(not puddle._is_posted, "then she is free again")
	await _end()


func _test_puddle_nest() -> void:
	await _begin({"zen": 1, "puddle": 4})
	Session.command_companion("zen", "away")
	var puddle := _world._puddle
	puddle._hinted = Session.garden.market.nights
	_put(Vector2(8, 16))
	var nest := _own_place("reed_nest", Vector2(10.5, 18), 2.6)
	await _run(1.0)
	await _run(150.0, func() -> bool: return puddle._is_in_nest() and puddle.model.pose == PetModel.Pose.SLEEP)
	_check(puddle._is_in_nest() and puddle.model.pose == PetModel.Pose.SLEEP, "Puddle sleeps in her nest")
	Session.send_wave()
	await _run(8.0)
	_check(not puddle._is_in_nest() and Pet._flat(puddle.position, _world.own_gnome().position) < 5.0, "and comes when called")
	Session.garden.layout.pieces.erase(nest)
	await _end()


func _test_next_need() -> void:
	Session.start_solo(GnomeProfile.create("Moss", 0))
	Session.weather = Weather.new(1)
	var garden := Session.garden
	for plant: int in garden.plants.keys():
		garden._remove_plant(plant)
	var corner := Vector2(Layout.FIRST_BED.position)
	garden._put_plant(1, {"species": "marigold", "spot": corner + Vector2(0.5, 0.5), "growth": 99.0}.merged(Garden.NEW_PLANT))
	garden._put_plant(2, {"species": "radish", "spot": corner + Vector2(2.5, 0.5), "growth": 1.0}.merged(Garden.NEW_PLANT))
	var anybody := func(_plant: int) -> bool: return true
	for square: Vector2i in garden.soil:
		garden.soil[square]["moisture"] = 0.8
	_check(NextNeed.soonest(garden, Session.today(), corner, anybody).get("id") == 1, "a new flower is worth a look")
	garden.plants[1]["ripe_nights"] = 1
	_check(NextNeed.of(garden, 1, Session.today()).get("kind") != NextNeed.Kind.PICK, "a flower that was left standing is not")
	garden.plants[1]["ripe_nights"] = 0
	for square: Vector2i in garden.soil:
		garden.soil[square]["moisture"] = 0.0
	Session.garden.rained = 9.0
	var need := NextNeed.soonest(garden, Session.today(), corner, anybody)
	_check(need.kind == NextNeed.Kind.WATER and need.nights == 0, "thirst comes before a harvest")
	Session.leave()


func _test_rail() -> void:
	await _begin({"zen": 1})
	Session.garden.market.clover_days = 4
	_put(Vector2(8, 16))
	_own_place("landing_rail", Vector2(10.5, 17.5))
	await _run(4.0)
	var clover: Node3D = _world._clover
	var rail := Place.here.map().on_ground(Vector2(10.5, 17.5)) + Vector3.UP * World.RAIL_HEIGHT
	_check(clover.position.distance_to(rail) < 0.1, "Clover sits on her rail")
	_put(Vector2(8, 26))
	await _run(4.0)
	_check(clover.position.distance_to(rail) > 1.0, "and comes along when her gnome goes on")
	# Nobody hovers where a rail used to be.
	_put(Vector2(8, 16))
	await _run(4.0)
	Session.command_companion("clover", "stay")
	await _run(1.0)
	_check(clover.position.distance_to(rail) < 0.1, "she stays on her rail")
	for id: int in Session.garden.layout.pieces.keys():
		Session.garden.layout.pieces.erase(id)
	_world._built.refresh()
	await _run(2.0)
	_check(clover.position.y < rail.y - 0.8, "and sits on the ground once it is packed")
	_own_place("landing_rail", Vector2(10.5, 17.5))
	Session.command_companion("clover", "follow")
	await _run(4.0)
	Session.garden.layout.pieces.clear()
	await _run(4.0)
	_check(clover.position.y < Place.here.map().height_at(clover.position.x, clover.position.z) + 0.6, "following, she comes down too")
	await _end()
