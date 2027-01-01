extends Node
## The fairy garden and the other decoration sets: where each piece may stand, who moves into a
## fairy corner, everything that can be played, and how the pieces look through the year. Also what
## Zen does with his own things. Run with tests/run.sh, at a fixed frame rate.

const SHELVES: Array[String] = ["fairy", "music", "hobbies"]
const LAWN := Vector3(0.0, 0.0, 7.0)

var _checks := 0
var _failures := 0
var _world: World


func _check(ok: bool, what: String) -> void:
	_checks += 1
	if not ok:
		_failures += 1
		printerr("FAILED: ", what)


func _equal(actual: Variant, expected: Variant, what: String) -> void:
	_check(actual == expected, "%s: expected %s, got %s" % [what, expected, actual])


func _ready() -> void:
	_test_pieces()
	_test_places()
	_test_lights()
	_test_corners()
	_test_nights()
	_test_keeping()
	_test_packing()
	_test_styles()
	_test_buildings()
	_test_planters()
	_test_water()
	_test_seasons()
	_test_signs()
	Session.start_solo(GnomeProfile.create("Moss", 0))
	_world = World.new()
	add_child(_world)
	_world.enter()
	await _frames(4)
	await _test_walking_in()
	await _test_bridge()
	await _test_running_water()
	await _test_playing()
	await _test_every_season()
	await _test_zen()
	print("%d checks, %d failed" % [_checks, _failures])
	get_tree().quit(1 if _failures else 0)


func _frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame


func _put_down(garden: Garden, kind: String, at: Vector3, inside := false) -> int:
	garden.market.store(kind, 1)
	var problem := garden.why_not_decorate([DecorSpots.create(PieceKind.find(kind), at, 0.0, inside)])
	_equal(problem, "", "%s can stand at %s" % [kind, at])
	if problem != "":
		return 0
	garden.decorate(kind, at, at, 0.0, inside)
	return garden.layout.next_id - 1


func _on_lawn(x: float, z: float) -> Vector3:
	return Place.here.map().on_ground(Vector2(LAWN.x + x, LAWN.z + z))


## Paths, beds, fences, gates and edgings in five styles.
func _test_styles() -> void:
	const PATHS: Array[String] = ["flagstones", "clay_tiles", "boardwalk", "shell_path", "mossy_stones", "cobbles"]
	const BEDS: Array[String] = ["log_bed", "woven_bed", "stone_bed"]
	const FENCES: Array[String] = ["log_rails", "iron_railings", "rope_posts", "box_hedge", "bamboo_hoops", "river_stones"]
	const GATES: Array[String] = ["log_gate", "iron_gate", "driftwood_gate", "bamboo_gate", "stone_gate"]
	var garden := Garden.new()
	garden.market.coins = 2000
	for id: String in PATHS + BEDS + FENCES + GATES:
		var kind := PieceKind.find(id)
		_check(kind != null and kind.note != "", "%s is a piece" % id)
		_check(ResourceLoader.exists("res://assets/ui/items/%s.png" % id), "%s has a picture" % id)
		_check(kind.is_craft_only() != (kind.cost > 0), "%s is either crafted or bought" % id)
		_check(kind.tread != "" or not id in PATHS, "%s has a sound underfoot" % id)
		var model := PieceModel.create(kind, kind.size, 0.0)
		_check(not model.find_children("*", "MeshInstance3D", true, false).is_empty(), "%s has a model" % id)
		model.free()
	var pavings := {}
	for kind in PieceKind.all():
		if kind.paving > 1:
			_check(not pavings.has(kind.paving), "%s has a paving of its own" % kind.id)
			_check(PieceModel.PAVING.has(kind.id), "%s has stones to lay" % kind.id)
			pavings[kind.paving] = kind.id
	for i in PATHS.size():
		var before := garden.market.coins
		_check(not garden.build(PATHS[i], Vector2i(i, 7), Vector2i(i, 8)).is_empty(), "%s can be laid" % PATHS[i])
		_equal(before - garden.market.coins, 2 * PieceKind.find(PATHS[i]).cost, "two squares of %s are paid for" % PATHS[i])
	var walk := PieceKind.find("boardwalk")
	_check(not is_equal_approx(PieceModel.paving_turn(walk, Vector2i.ZERO, [Vector2i.DOWN]), PieceModel.paving_turn(walk, Vector2i.ZERO, [Vector2i.RIGHT])), "planks lie across the way you go")
	for i in BEDS.size():
		_check(not garden.build(BEDS[i], Vector2i(i * 4, 9), Vector2i(i * 4 + 2, 10)).is_empty(), "%s can be built" % BEDS[i])
		_check(garden.soil.has(Vector2i(i * 4 + 1, 10)), "%s has soil in it" % BEDS[i])
		var like := PieceKind.find("raised_bed" if BEDS[i] == "stone_bed" else "basic_bed")
		var bed := PieceKind.find(BEDS[i])
		_equal([bed.cost, bed.drains, bed.cool_gain, bed.drying, bed.height], [like.cost, like.drains, like.cool_gain, like.drying, like.height], "%s grows as its plain sister does" % BEDS[i])
	# A gate of every kind joins on to a fence of every kind.
	for fence in FENCES:
		for gate in GATES:
			var yard := Garden.new()
			yard.market.coins = 100
			_put_down(yard, fence, _on_lawn(0, 0))
			var half := (PieceKind.find(fence).foot.x + PieceKind.find(gate).foot.x) / 2.0
			var held := DecorSpots.create(PieceKind.find(gate), _on_lawn(half + 0.2, 0.15), 0.1, false)
			var joined := DecorSpots.gate_joined(yard, held)
			yard.market.store(gate, 1)
			_check(absf(joined["turn"]) < 0.01 and absf(joined["stand"].x - LAWN.x - half) < 0.06, "%s joins %s" % [gate, fence])
			_equal(yard.why_not_decorate([joined]), "", "%s fits beside %s" % [gate, fence])
	# Two months from young plants to a hedge, and it keeps its age when it is packed.
	var hedge := _put_down(garden, "box_hedge", _on_lawn(6, 4.4))
	garden.market.nights += 70
	_equal(garden.market.nights - int(garden.layout.pieces[hedge].get("since", -1)), 70, "a hedge remembers when it was planted")
	garden.take_back(hedge)
	hedge = _put_down(garden, "box_hedge", _on_lawn(6, 4.4))
	_equal(garden.market.nights - int(garden.layout.pieces[hedge].get("since", -1)), 70, "and still does after it was packed")


## Buildings that people walk into, and what stands in them.
func _test_buildings() -> void:
	for id: String in Building.ROOFS:
		var kind := PieceKind.find(id)
		_check(kind.is_building and not kind.goes_inside, "%s is a garden building" % id)
		_check(ResourceLoader.exists("res://assets/ui/items/%s.png" % id), "%s has a picture" % id)
		var node := PieceModel.create(kind, kind.size)
		_check(node.has_node("Building"), "%s has a roof of its own" % id)
		_equal((node.get_child(0) as MeshInstance3D).get_aabb().size.x < kind.foot.x + 0.35, true, "%s fits its place" % id)
		if kind.takes_paint:
			PieceModel.coat(node, Color.RED)
			var roof := node.get_node("Building").get_child(0) as MeshInstance3D
			_equal(roof.get_instance_shader_parameter("coat"), Color.RED, "the roof of %s is painted along" % id)
		node.free()
		var garden := Garden.new()
		var middle := _on_lawn(0, 0)
		var house := _put_down(garden, id, middle)
		_check(garden.why_keep(house) == "", "an empty %s can be taken back" % id)
		_check(_why_not(garden, "log_stool", _on_lawn(kind.foot.x / 2.0 - 0.1, 0), false) != "", "nothing stands in the wall of %s" % id)
		for i in kind.seats.size():
			var seat := kind.seats[i]
			_check(absf(seat.x) < kind.foot.x / 2.0 and absf(seat.z) < kind.foot.y / 2.0 and seat.y > kind.floor_height, "seat %d of %s is in it" % [i, id])
		if not kind.open.has_area():
			continue
		var at: Vector3 = garden.layout.pieces[house]["stand"] + Vector3(kind.open.get_center().x, kind.floor_height, kind.open.get_center().y)
		var stool := _put_down(garden, "log_stool", at)
		_equal(DecorSpots.riders(garden.layout, house), [stool] as Array[int], "a stool in %s belongs to it" % id)
		_check(garden.why_keep(house) != "", "%s has to be cleared first" % id)
		_check(_why_not(garden, "log_stool", at + Vector3(0.1, 0, 0), false) != "", "two stools don't share a place in %s" % id)
		_check(_why_not(garden, "covered_bench", at, false) != "", "no building goes into %s" % id)
		# It takes along what stands in it, and turns it as well.
		var goal := _on_lawn(1.5, 1.0)
		_equal(garden.why_not_arrange(house, goal, PI / 2.0), "", "%s moves with its stool" % id)
		garden.arrange(house, goal, PI / 2.0)
		_check(DecorSpots.is_on(garden.layout.pieces[stool], garden.layout.pieces[house]), "and the stool is still in %s" % id)
		_equal(garden.take_back(stool).is_empty(), false, "the stool comes out")
	# The counter at the back of the shed.
	var yard := Garden.new()
	var shed := _put_down(yard, "potting_shed", _on_lawn(0, 0))
	var counter := PieceKind.find("potting_shed")
	var top: Vector3 = yard.layout.pieces[shed]["stand"] + Vector3(0.4, counter.top.y, counter.top_offset.y)
	_put_down(yard, "flower_box/tulip", top)
	_equal(DecorSpots.riders(yard.layout, shed).size(), 1, "a flower box stands on the counter")
	_check(_why_not(yard, "log_stool", top, false) != "", "a stool does not")
	# Rugs belong to the building whose floor they lie on, wherever on it that is.
	for id: String in ["potting_shed", "greenhouse", "beach_hut", "tea_house", "mountain_shelter", "gazebo", "pergola"]:
		var home := Garden.new()
		var house := _put_down(home, id, _on_lawn(0, 0))
		var rug := _put_down(home, "wool_rug", home.layout.pieces[house]["stand"] + Vector3(0, PieceKind.find(id).floor_height, 0))
		_equal(DecorSpots.riders(home.layout, house), [rug] as Array[int], "a rug on the floor of %s belongs to it" % id)
		_equal(home.why_not_arrange(house, _on_lawn(0.4, 0.2), 0.3), "", "%s moves a little with its rug" % id)
	# What comes along must not end up in what stands there.
	var full := Garden.new()
	_put_down(full, "round_table", _on_lawn(-3, 0))
	var arbor := _put_down(full, "pergola", _on_lawn(3, 0))
	_put_down(full, "round_table", _on_lawn(3, 0))
	_check(full.why_not_arrange(arbor, _on_lawn(-3, 0), 0.0) != "", "two tables don't end up in one place")
	_equal(full.why_not_arrange(arbor, _on_lawn(3, 1.0), 0.0), "", "but the pergola moves with its own")
	# A raised floor would swallow what stands on the lawn.
	for low: String in ["log_stool", "wool_rug"]:
		var taken := Garden.new()
		_put_down(taken, low, _on_lawn(0, 0))
		_check(_why_not(taken, "gazebo", _on_lawn(0, 0), false) != "", "no gazebo goes up over a %s" % low)
	# Benches are reached from inside.
	for id: String in ["mountain_shelter", "tea_house", "gazebo", "beach_hut"]:
		var kind := PieceKind.find(id)
		for i in kind.seats.size():
			var seat := DecorSpots.seat_of(kind, i).origin + Vector3.UP * 0.2
			_check(not Building.is_walled_off(id, Vector3(0, 1.3, 0.9 if id != "tea_house" else 1.0), seat), "seat %d of %s can be reached" % [i, id])
	_check(Building.is_walled_off("mountain_shelter", Vector3(0.6, 1.0, -2.0), Vector3(0.6, 0.7, -0.8)), "but not through the wall")
	# A pergola goes up around what is there already.
	var lawn := Garden.new()
	_put_down(lawn, "round_table", _on_lawn(0, 0))
	var pergola := _put_down(lawn, "pergola", _on_lawn(0, 0))
	_check(_why_not(lawn, "gazebo", _on_lawn(3.6, 0), false) != "", "two large buildings keep apart")
	_equal(_why_not(lawn, "gazebo", _on_lawn(4.7, 0), false), "", "but can stand side by side")
	_check(DecorSpots.is_over(lawn.layout.pieces[pergola], _on_lawn(2.05, 0)) and not DecorSpots.is_over(lawn.layout.pieces[pergola], _on_lawn(0.9, 0.6)), "nobody ends up in a post")


func _test_planters() -> void:
	for id: String in PieceModel.PLANTED:
		var kind := PieceKind.find(id)
		_check(kind.has_choice() and kind.shelf == "pots", "%s is for any flower" % id)
		_check(ResourceLoader.exists("res://assets/ui/items/%s.png" % id), "%s has a picture" % id)
		_check(SetSolids.BOXES.has(id), "%s is solid" % id)
		for species: Species in Species.all():
			if species.picture != "flower":
				continue
			var filled := PieceKind.find("%s/%s" % [id, species.id])
			_check(filled != null and not filled.has_choice() and filled.title.contains("of "), "%s takes %s" % [id, species.id])
		var node := PieceModel.create(PieceKind.find(id + "/tulip"), Vector2i.ONE)
		_check(node.get_child_count() == 1 + PieceModel.PLANTED[id].size(), "%s is full of flowers" % id)
		node.free()
		_put_down(Garden.new(), id + "/tulip", _on_lawn(0, 0))


## In through the door of every building and up its step, and no further than its back wall.
## Ten water features, and the water channel that runs below a bridge.
## Ten decorations for the seasons. Some of them change by themselves.
func _test_seasons() -> void:
	for id: String in ["season_wreath", "season_garland", "bunting", "egg_tree", "kite", "lemonade_stand", "corn_stook", "harvest_cart", "trimmed_fir", "winter_sled"]:
		var kind := PieceKind.find(id)
		_check(kind and not kind.craft.is_empty() and kind.cost == 0 and kind.shelf == "seasons", id + " is made, whatever the season")
		_check(ToolIcons.item(id) != null, id + " has a picture")
	var day := Session.clock.day
	var worn := {}
	for season in 4:
		Session.clock.day = 1 + season * GardenCalendar.DAYS_PER_SEASON
		for id: String in ["season_wreath", "season_garland", "lemonade_stand"]:
			var decor := _seasonal(id)
			_equal(SeasonDecor.season_now(), season, "a day in each season")
			worn[id + str(season)] = decor._parts[0].mesh
			decor.free()
	Session.clock.day = day
	for id: String in ["season_wreath", "season_garland"]:
		for season in 4:
			_check(worn[id + str(season)] != worn[id + str((season + 1) % 4)], id + " changes with the season")
	_check(worn["lemonade_stand0"] == worn["lemonade_stand1"] and worn["lemonade_stand2"] == worn["lemonade_stand3"] and worn["lemonade_stand1"] != worn["lemonade_stand2"], "lemonade while it is warm, cocoa while it is cold")
	var tree := _seasonal("egg_tree")
	_equal(tree._parts.size(), SeasonDecor.EGGS.size(), "an egg on every twig")
	tree.free()
	var kite := _seasonal("kite")
	kite._id = 1
	kite._flight = 0.0
	kite._fly(0.0)
	var low: float = kite._part.position.y
	kite._flight = 1.0
	kite._fly(0.0)
	_check(kite._part.position.y > low + 2.0 and low > 1.5, "the kite climbs with the wind: %.1f to %.1f" % [low, kite._part.position.y])
	_check(kite._bows[SeasonDecor.BOWS - 1].position.y > 1.5, "its tail stays off the ground")
	kite.free()
	for id: String in ["gazebo", "greenhouse"]:
		var garden := Garden.new()
		_put_down(garden, id, _on_lawn(0, 0))
		_equal(_why_not(garden, "kite", _on_lawn(0, 0), false), "A kite needs open sky", "no kite through the roof of a " + id)
		var flown := Garden.new()
		_put_down(flown, "kite", _on_lawn(0, 0))
		_check(_why_not(flown, id, _on_lawn(0, 0), false) != "", "and no roof over a kite: " + id)


func _seasonal(id: String) -> SeasonDecor:
	var decor := MovingDecor.create(PieceKind.find(id)) as SeasonDecor
	add_child(decor)
	decor.setup(0, DecorSpots.create(PieceKind.find(id), Vector3.ZERO, 0.0, false))
	return decor


func _test_signs() -> void:
	for id: String in ["gnome_statue", "stone_cat", "carved_bear", "driftwood_whale", "stone_crane", "mountain_goat"] + SignDecor.SIGNS:
		var kind := PieceKind.find(id)
		_check(kind and not kind.craft.is_empty() and kind.cost == 0 and kind.shelf == "statues", id + " is made")
		_check(ToolIcons.item(id) != null, id + " has a picture")
		_check(SetSolids.BOXES.has(id), id + " is not walked through")
		_put_down(Garden.new(), id, _on_lawn(0, 0))
	for i in SignDecor.WEATHERS + SignDecor.CAPTIONS.size():
		_check(ResourceLoader.exists("res://assets/models/structures/chalk_%d.glb" % i), "chalk drawing %d" % i)
	_equal(SignDecor.WEATHERS, DayWeather.NAMES.size(), "a drawing for every weather")
	_equal(SignDecor.CAPTIONS.size() + 1, SetToys.CHALKINGS, "words below every drawing")
	for i in SetToys.SIGN_PICTURES:
		_check(ResourceLoader.exists("res://assets/models/structures/hanging_sign_picture_%d.glb" % i), "picture %d" % i)
	_equal(SignDecor.ARM_TURNS.size(), Place.all().size() - 1, "an arm for every other garden")
	var garden := Garden.new()
	garden.market.coins = 500
	var marker := _put_down(garden, "plant_marker", _on_lawn(0, 0))
	var piece: Dictionary = garden.layout.pieces[marker]
	_check(SetToys.why_not(garden, marker) != "", "nothing to show in an empty garden")
	_equal(SignDecor.beside(garden, piece), "", "and nothing beside it")
	var flat := DecorSpots.flat(piece["stand"])
	garden.plants[901] = {"species": "tomato", "spot": flat + Vector2(1.0, 0.0)}
	garden.plants[902] = {"species": "basil", "spot": flat + Vector2(0.5, 0.0)}
	garden.plants[903] = {"species": "carrot", "spot": flat + Vector2(9.0, 0.0)}
	_equal(SignDecor.beside(garden, piece), "basil", "it shows what grows nearest")
	_equal(SetToys.why_not(garden, marker), "", "it can show something else")
	var shown: Array[String] = []
	for i in 4:
		piece["shows"] = SignDecor.next_plant(garden, piece)
		shown.append(piece["shows"])
	_equal(shown, ["carrot", "tomato", "", "carrot"] as Array[String], "every other plant takes a turn, then its neighbor again")
	piece["shows"] = "tomato"
	garden.take_back(marker)
	garden.decorate("plant_marker", _on_lawn(0, 0), _on_lawn(0, 0), 0.0, false)
	_equal(garden.layout.pieces[garden.layout.next_id - 1].get("shows"), "tomato", "what was chosen is still on it when it is unpacked")
	garden.plants.clear()


func _test_water() -> void:
	_equal(WaterDecor.FEATURES.size(), 10, "ten water features")
	for id in WaterDecor.FEATURES:
		var kind := PieceKind.find(id)
		_check(kind and not kind.craft.is_empty() and kind.cost == 0 and not kind.goes_inside, id + " is made for the garden")
		_check(ToolIcons.item(id) != null, id + " has a picture")
		_put_down(Garden.new(), id, _on_lawn(0, 0))
	for bridge_first: bool in [true, false]:
		for turn: float in [0.0, 0.6]:
			var garden := Garden.new()
			for id: String in ["arched_bridge", "water_channel"] if bridge_first else ["water_channel", "arched_bridge"]:
				var piece := DecorSpots.create(PieceKind.find(id), _on_lawn(0, 0), turn, false)
				garden.market.store(id, 1)
				_equal(garden.why_not_decorate([piece]), "", "%s fits with a bridge over water, turned %.1f" % [id, turn])
				garden.decorate(id, piece["stand"], piece["stand"], turn, false)
	var crossed := Garden.new()
	_put_down(crossed, "arched_bridge", _on_lawn(0, 0))
	_check(_why_not(crossed, "water_channel", _on_lawn(0, 1.0), false) != "", "no channel through the foot of a bridge")
	_check(_why_not(crossed, "lily_tub", _on_lawn(0, 0), false) != "", "no tub below a bridge")


## A gnome goes up one side of the bridge and down the other.
func _test_bridge() -> void:
	var gnome := _world.own_gnome()
	var middle := _on_lawn(0, 1.0)
	for id: String in ["water_channel", "arched_bridge"]:
		Session.garden.market.store(id, 1)
		Session.decorate(id, middle, middle, 0.0, false)
	await _frames(3)
	gnome.stand_at(middle + Vector3(0.0, 0.05, 1.9))
	gnome.face(0.0)
	await _frames(4)
	var highest := 0.0
	Input.action_press("move_forward")
	for i in 110:
		await _frames(1)
		highest = maxf(highest, gnome.position.y - middle.y)
	Input.action_release("move_forward")
	_check(highest > 0.38 and highest < 0.62, "over the top of the bridge: %.2f" % highest)
	_check(gnome.position.z < middle.z - 1.2, "and off it on the other side: %.2f" % (gnome.position.z - middle.z))
	# Sideways across the channel, beside the bridge.
	gnome.stand_at(middle + Vector3(0.68, 0.05, 0.7))
	await _frames(4)
	Input.action_press("move_forward")
	await _frames(40)
	Input.action_release("move_forward")
	_check(gnome.position.z < middle.z - 0.3, "a step across the channel: %.2f" % (gnome.position.z - middle.z))
	gnome.stand_at(_on_lawn(-6, 0))
	for id in Session.garden.layout.pieces.keys():
		if Session.garden.layout.pieces[id]["kind"] in ["water_channel", "arched_bridge"]:
			Session.take_back(id)
	await _frames(3)


func _decor_of(id: int) -> WaterDecor:
	for one in _world.find_children("*", "", true, false):
		if one is WaterDecor and one._id == id:
			return one
	return null


## Lilies keep hours, channels end in one pool each, and the pump fills its trough.
func _test_running_water() -> void:
	var garden := Session.garden
	var was := Session.clock.hour
	var tub := _put_down(garden, "lily_tub", _on_lawn(0, 0))
	var first := _put_down(garden, "water_channel", _on_lawn(0, 2.0))
	var second := _put_down(garden, "water_channel", _on_lawn(1.6, 2.0))
	garden.market.store("water_channel", 1)
	var corner := _on_lawn(2.4, 2.8)
	garden.decorate("water_channel", corner, corner, PI / 2.0, false)
	var third := garden.layout.next_id - 1
	var pump := _put_down(garden, "hand_pump", _on_lawn(-2.4, 0))
	var pool := _put_down(garden, "reflecting_pool", _on_lawn(3.4, 0))
	Session.garden_replaced.emit()
	await _frames(3)
	for hour: float in [12.0, 23.0]:
		Session.clock.hour = hour
		var lilies := _decor_of(tub)
		lilies._check()
		_equal(lilies._parts[1].visible, hour < 18.0, "lilies are open at noon and not at night: %.0f" % hour)
		_equal(lilies._parts[2].visible, hour > 18.0, "and shut at night: %.0f" % hour)
	Session.clock.hour = was
	var pools := []
	for id: int in [first, second, third]:
		var channel := _decor_of(id)
		channel._check()
		pools.append([channel._laid[2][1], channel._laid[3][1]])
	_equal(pools, [[true, false], [false, true], [true, false]], "a pool at each end and one in the corner, but none in a straight run")
	_equal(_decor_of(second)._laid[3][2].size(), 2, "the pool in the corner has two mouths")
	_check(_why_not(garden, "water_channel", _on_lawn(0.4, 2.2), false) != "", "channels do not lie across each other")
	var before := garden.layout.next_id
	_put_down(garden, "twig_fence", _on_lawn(-1.0, 4.4))
	_equal(DecorSpots.joined(garden, _on_lawn(-0.1, 4.4), false, DecorSpots.JOIN_REACH, 0, true)[1], Vector3.ZERO, "water does not join a fence")
	Session.take_back(before)
	_check(WaterDecor.is_in_pool(_decor_of(pool).global_position) and not WaterDecor.is_in_pool(_on_lawn(0, 4.4)), "pets know where the pool is")
	for i in 5:
		_check(_play(pump), "the pump can be worked")
		_equal(garden.layout.pieces[pump].get("step"), mini(i + 1, SetToys.TROUGH_FULL + 1), "the trough fills, and then runs over: %d" % i)
		if i in [0, 4]:
			# Water comes with the strokes, and over the rim once it was full.
			Session.games[pump].started = Time.get_ticks_msec() - 1200
			var works := _decor_of(pump)
			works._pump(0.0)
			_equal([works._falls[0].visible, works._sheet.visible], [true, i == 4], "water runs from the pump: %d" % i)
		for k in 20:
			_skip_ahead()
	for id: int in [tub, first, second, third, pump, pool]:
		Session.take_back(id)
	Session.games.clear()
	await _frames(3)


func _test_walking_in() -> void:
	var gnome := _world.own_gnome()
	Controls.simulate_mouse = true
	Controls.mouse_mode = Input.MOUSE_MODE_CAPTURED
	for id: String in Building.ROOFS:
		if id == "covered_bench":
			continue
		var kind := PieceKind.find(id)
		var middle := _on_lawn(0, 1.0)
		Session.garden.market.store(id, 1)
		Session.decorate(id, middle, middle, 0.0, false)
		await _frames(3)
		var house: int = Session.garden.layout.next_id - 1
		_equal(Session.garden.layout.pieces.get(house, {}).get("kind"), id, "%s stands" % id)
		gnome.stand_at(middle + Vector3(0.45 if id == "pergola" else 0.0, 0.05, kind.foot.y / 2.0 + 0.8))
		gnome.face(0.0)
		await _frames(4)
		Input.action_press("move_forward")
		await _frames(45)
		Input.action_release("move_forward")
		await _frames(10)
		var inside: Vector3 = BuildView.pose_of(Session.garden.layout.pieces[house]).affine_inverse() * gnome.position
		_check(inside.z < kind.foot.y / 2.0 - 0.8, "a gnome walks into %s: %s" % [id, inside])
		_check(absf(inside.y - kind.floor_height) < 0.08, "and stands on the floor of %s: %.2f" % [id, inside.y])
		if id != "pergola":
			Input.action_press("move_forward")
			await _frames(60)
			Input.action_release("move_forward")
			inside = BuildView.pose_of(Session.garden.layout.pieces[house]).affine_inverse() * gnome.position
			_check(inside.z > -kind.foot.y / 2.0, "but not out through the back of %s: %s" % [id, inside])
		gnome.stand_at(_on_lawn(-6, 0))
		Session.take_back(house)
		await _frames(3)
	await _test_doors_on_slopes(gnome)


## Where the lawn falls away in front of a door, the way in is still a walk and not a jump.
func _test_doors_on_slopes(gnome: Gnome) -> void:
	var map := Place.here.map()
	for id: String in ["potting_shed", "greenhouse", "mountain_shelter", "beach_hut", "tea_house", "gazebo"]:
		var kind := PieceKind.find(id)
		var best := {}
		var steepest := 0.0
		for x in range(-26, 27, 2):
			for z in range(-26, 27, 2):
				if absf(absi(z) - 11.6) < 3.2 or absf(absi(x) - 15.6) < 3.2:
					# The builder keeps buildings out of the paling fence.
					continue
				for quarter in 4:
					var turn := quarter * PI / 2.0
					var piece := DecorSpots.create(kind, Vector3(x, map.height_at(x, z), z), turn, false)
					var out := Vector3(sin(turn), 0, cos(turn))
					var before: Vector3 = piece["stand"] + out * (kind.foot.y / 2.0 + 0.25)
					var fall: float = piece["stand"].y - map.height_at(before.x, before.z)
					if fall > steepest and fall < 0.16 and DecorSpots.why_not(Session.garden, piece, map, Session.garden.market) == "":
						steepest = fall
						best = piece
		_check(steepest > 0.05, "there is a slope for %s: %.2f" % [id, steepest])
		if best.is_empty():
			continue
		var turned: float = best["turn"]
		var from: Vector3 = best["stand"] + Vector3(sin(turned), 0, cos(turned)) * (kind.foot.y / 2.0 + 0.8)
		gnome.stand_at(Vector3(from.x, map.height_at(from.x, from.z) + 0.05, from.z))
		gnome.face(turned)
		# Out of its own way first.
		Session.garden.market.store(id, 1)
		Session.decorate(id, best["stand"], best["stand"], turned, false)
		await _frames(3)
		var house: int = Session.garden.layout.next_id - 1
		_equal(Session.garden.layout.pieces.get(house, {}).get("kind"), id, "%s stands on the slope" % id)
		if not Session.garden.layout.pieces.has(house):
			continue
		Input.action_press("move_forward")
		await _frames(50)
		Input.action_release("move_forward")
		var inside: Vector3 = BuildView.pose_of(Session.garden.layout.pieces[house]).affine_inverse() * gnome.position
		_check(inside.z < kind.foot.y / 2.0 - 0.8 and inside.y > kind.floor_height - 0.05, "a gnome walks up into %s from %.2f below: %s" % [id, steepest, inside])
		gnome.stand_at(_on_lawn(-6, 0))
		Session.take_back(house)
		await _frames(3)


func _test_pieces() -> void:
	for shelf in SHELVES:
		_check(PieceKind.all().any(func(kind: PieceKind) -> bool: return kind.shelf == shelf), "the %s shelf has something on it" % shelf)
	_equal(PieceKind.all().filter(func(kind: PieceKind) -> bool: return kind.is_fairy).size(), 24, "pieces for the fairy garden")
	for id: String in SetDecor.KINDS + Array(SetToys.KINDS):
		var kind := PieceKind.find(id)
		_check(kind != null, "%s is a piece" % id)
		_check(kind and ResourceLoader.exists("res://assets/ui/items/%s.png" % id), "%s has a picture" % id)
	for id: String in SetToys.KINDS:
		_check(SetToys.TARGETS.has(id), "%s can be aimed at" % id)
		var foot := PieceKind.find(id).foot / 2.0
		for box: AABB in SetToys.TARGETS[id]:
			_check(absf(box.get_center().x) <= foot.x + 0.1 and box.get_center().y <= PieceKind.find(id).tall, "and where it is touched is within %s" % id)
	for id: String in SetToys.TUNES:
		for i in SetToys.TUNES[id].size():
			var seconds := SetToys.tune_seconds(id, i + 1)
			_check(seconds > 3.0 and seconds < 14.0, "tune %d of %s is short: %.1f s" % [i, id, seconds])
	for id in SetSolids.BOXES:
		_check(PieceKind.find(id) != null, "%s is a piece" % id)


func _why_not(garden: Garden, kind: String, at: Vector3, inside: bool) -> String:
	garden.market.store(kind, 1)
	return garden.why_not_decorate([DecorSpots.create(PieceKind.find(kind), at, 0.0, inside)])


func _test_places() -> void:
	var garden := Garden.new()
	for kind in PieceKind.all():
		if kind.is_ceiling:
			_check(DecorSpots.create(kind, Vector3(1.3, 0.0, 0.3), 0.0, true)["stand"].y > 2.9, "%s goes up instead of on the floor" % kind.id)
			var up := DecorSpots.under_ceiling(Vector3(0.8, 0.0, 0.3))
			_equal(_why_not(garden, kind.id, up, true), "", "%s hangs from the ceiling" % kind.id)
			_check(_why_not(garden, kind.id, _on_lawn(0, 0), false) != "", "%s needs a ceiling" % kind.id)
			_check(_why_not(garden, kind.id, DecorSpots.under_ceiling(Vector3(2.1, 0.0, 0.1)), true) != "", "%s stays clear of the lantern" % kind.id)
	var under := DecorSpots.under_ceiling(Vector3(0.05, 1.0, 0.0))
	_check(under.y < DecorSpots.CEILING, "a lamp hangs from the beam that is there")
	_put_down(garden, "ceiling_lamp", DecorSpots.under_ceiling(Vector3(1.3, 0.0, 0.3)), true)
	_check(_why_not(garden, "dried_hoop", DecorSpots.under_ceiling(Vector3(1.4, 0.0, 0.3)), true) != "", "two things don't hang in the same place")
	_equal(_why_not(garden, "hall_table", Vector3(1.3, 0.0, 0.3), true), "", "a table goes under the lamp")
	# Along the edge of the pond.
	garden.market.grounds["hollow/meadow"] = true
	var map := Place.here.map()
	var edge := DecorSpots.flat(Vector3(map.pond.x, 0, map.pond.y + map.pond_radius - 0.7))
	for id: String in ["jetty", "driftwood_heron", "pond_steps", "lily_lamp"]:
		var kind := PieceKind.find(id)
		_check(kind.wades, "%s stands in water" % id)
		var stand := DecorSpots.waded(kind, map.on_ground(edge))
		_equal(_why_not(garden, id, stand, false), "", "%s stands in the edge of the pond" % id)
		_check(_why_not(garden, id, map.on_ground(map.pond), false) != "", "%s does not stand in the middle" % id)
	_check(_why_not(garden, "log_drum", map.on_ground(edge), false) != "", "a drum does not stand in the pond")


## Everything that lights up does so from somewhere, and has a flame or a pane to show for it.
func _test_lights() -> void:
	var lights := PieceKind.all().filter(func(kind: PieceKind) -> bool: return kind.shelf == "lights")
	_equal(lights.size(), 38, "lights to choose from")
	for kind: PieceKind in lights:
		var glows := PieceModel.PANES.has(kind.id) or PieceModel.FIRES.has(kind.id) or kind.base in SetDecor.KINDS
		_check(glows, "%s glows" % kind.id)
		_check(kind.id == "glow_post" or BuildView.LIGHT_HEIGHTS.has(kind.id), "%s lights up what is around it" % kind.id)
		_check(ResourceLoader.exists("res://assets/ui/items/%s.png" % kind.id), "%s has a picture" % kind.id)
		_check(not kind.craft.is_empty(), "%s can be made" % kind.id)
		var node := PieceModel.create(kind, kind.size)
		if PieceModel.PANES.has(kind.id):
			PieceModel.add_glass(node, {"kind": kind.id})
		for part: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
			var box := part.transform * part.get_aabb()
			_check(box.size.x <= kind.foot.x + 0.25 and box.size.z <= kind.foot.y + 0.25, "%s fits its place: %s" % [kind.id, box.size])
		node.free()
	for id: String in BuildView.LIGHT_POWER:
		_check(id in BuildView.SMALL_LIGHTS or PieceKind.find(id).is_ceiling, "%s is a small light" % id)
	# Of many lamps the nearest shine, and a row of them leaves light for those beside it.
	var view := BuildView.new()
	for i in 20:
		var lamp := Node3D.new()
		view.add_child(lamp)
		lamp.position = Vector3(i, 0.0, 0.0)
		view._lanterns[i + 1] = lamp
	add_child(view)
	_equal(view._shining_near(Vector3.ZERO), [1, 2, 3, 4, 5, 6, 7, 8] as Array[int], "the nearest eight shine")
	for i in 10:
		view._lanterns[i + 1].set_meta(&"row", "fern_light")
	_equal(view._shining_near(Vector3.ZERO), [1, 3, 5, 11, 12, 13, 14, 15] as Array[int], "three of a row are enough")
	view.queue_free()


func _test_corners() -> void:
	var garden := Garden.new()
	var door := _put_down(garden, "toadstool_house", _on_lawn(0, 0))
	_equal(FairyCorner.size_at(garden.layout.pieces, door), 1, "a house on its own")
	_put_down(garden, "firefly_jar", _on_lawn(1.4, 0))
	_put_down(garden, "firefly_jar", _on_lawn(2.4, 0))
	_equal(FairyCorner.size_at(garden.layout.pieces, door), 2, "two of the same count once")
	_put_down(garden, "leaf_swing", _on_lawn(-1.4, 0))
	_put_down(garden, "stump_stair", _on_lawn(-6.0, 0))
	_equal(FairyCorner.size_at(garden.layout.pieces, door), 3, "and what is far off does not")
	_check(FairyCorner.trails(garden.layout.pieces, Place.here.map()).is_empty(), "nobody walks about in a small corner")
	for spot: Array in [["fairy_table", -1.4, 1.2], ["snowdrop_lamps", 0.0, 1.5], ["foxfire_log", 1.4, 1.4]]:
		_put_down(garden, spot[0], _on_lawn(spot[1], spot[2]))
	_equal(FairyCorner.size_at(garden.layout.pieces, door), 6, "a lively corner")
	var prints := FairyCorner.trails(garden.layout.pieces, Place.here.map())
	_check(prints.size() > 3, "with footprints: %d" % prints.size())
	for foot in prints:
		_check(absf(foot.origin.y - Place.here.map().height_at(foot.origin.x, foot.origin.z)) < 0.05, "which are on the ground")
	garden.market.nights = 3
	_check(FairyCorner.pass_night(garden).contains("giggling"), "somebody is heard")
	_equal(FairyCorner.pass_night(garden), "", "once, but there are no parcels yet")
	for spot: Array in [["acorn_house", -2.6, 0.2], ["twig_fence", 0.4, 2.6], ["wishing_branch", 2.6, 1.2]]:
		_put_down(garden, spot[0], _on_lawn(spot[1], spot[2]))
	_check(FairyCorner.pass_night(garden) != "", "nine pieces bring a parcel")
	var gifts := garden.layout.pieces.values().filter(func(piece: Dictionary) -> bool: return piece.get("gift", false))
	_equal(gifts.size(), 1, "one parcel")
	garden.market.nights = 4
	FairyCorner.pass_night(garden)
	_equal(garden.layout.pieces.values().filter(func(piece: Dictionary) -> bool: return piece.get("gift", false)).size(), 1, "and not one every night")
	var had := _stock(garden)
	var patch := FairyCorner.call_at(garden, garden.layout.pieces.find_key(gifts[0]))
	_check(patch.has("say") and not gifts[0].has("gift"), "it is opened once")
	var has := _stock(garden)
	_equal(has, had + 2, "and holds two of something")


## Seeds and materials together.
func _stock(garden: Garden) -> int:
	var sum := 0
	for count: int in garden.market.seeds.values() + garden.market.materials.values():
		sum += count
	return sum


func _test_nights() -> void:
	var garden := Garden.new()
	var door := _put_down(garden, "acorn_house", _on_lawn(0, 0))
	_check(FairyCorner.call_at(garden, door).keys() == ["say"], "with no flowers to spare it is only a knock")
	garden.market.stores["marigold"] = [3, 3 * 0.8]
	_equal(FairyCorner.flower_to_leave(garden), "marigold", "a flower to leave")
	FairyCorner.call_at(garden, door)
	_equal(garden.layout.pieces[door].get("left"), "marigold", "it is on the doorstep")
	_equal(garden.market.count_of("marigold"), 2, "and no longer in the basket")
	_check(not FairyCorner.call_at(garden, door).has("market"), "one flower is enough")
	garden.market.nights += 1
	_check(FairyCorner.pass_night(garden) != "", "somebody has found it")
	_check(garden.layout.pieces[door].get("gift", false) and not garden.layout.pieces[door].has("left"), "and left something in return")


func _test_keeping() -> void:
	var garden := Garden.new()
	garden.market.nights = 12
	var hedge := _put_down(garden, "topiary_hare", _on_lawn(0, 0))
	var tree := _put_down(garden, "wishing_branch", _on_lawn(2, 0))
	_put_down(garden, "ceiling_lamp", DecorSpots.under_ceiling(Vector3(1.3, 0.0, 0.3)), true)
	garden.layout.pieces[tree]["step"] = 5
	garden.layout.pieces[tree]["wished"] = 12
	garden.layout.pieces[hedge]["gift"] = true
	_equal(garden.layout.pieces[hedge].get("since"), 12, "a hedge knows when it was planted")
	var again := Garden.from_dictionary(bytes_to_var(var_to_bytes(garden.to_dictionary())))
	_equal(again.layout.pieces.size(), garden.layout.pieces.size(), "every piece is still there")
	for id: int in [hedge, tree]:
		_equal(again.layout.pieces[id], garden.layout.pieces[id], "what is remembered about a piece is kept")


func _test_packing() -> void:
	var garden := Garden.new()
	garden.market.nights = 60
	for id: String in ["topiary_hare", "wishing_branch", "chalkboard", "hanging_sign"]:
		var piece := _put_down(garden, id, _on_lawn(0, 0))
		garden.layout.pieces[piece]["step"] = 0 if id == "topiary_hare" else 4
		if id == "topiary_hare":
			garden.layout.pieces[piece]["since"] = 10
		garden.take_back(piece)
		_check(garden.market.packed.has(id), "%s remembers when it is packed" % id)
		garden = Garden.from_dictionary(bytes_to_var(var_to_bytes(garden.to_dictionary())))
		garden.market.nights = 65
		garden.decorate(id, _on_lawn(1, 0), _on_lawn(1, 0), 0.0, false)
		var again := garden.layout.pieces[garden.layout.next_id - 1]
		_equal(again.get("step", 0), 0 if id == "topiary_hare" else 4, "%s has what hung on it" % id)
		if id == "topiary_hare":
			_equal(65 - again["since"], 50, "and is as old as before")
		_check(not garden.market.packed.has(id), "which is only used once")
		garden.market.nights = 60
		garden.layout.drop(garden.layout.next_id - 1)


func _play(id: int, choice := 0) -> bool:
	var piece := Session.garden.layout.pieces[id]
	var turn := Session.games[id].serial if Session.games.has(id) else 0
	Session.play_game(id, choice, BuildView.pose_of(piece) * Vector3(0.0, 0.0, PieceKind.find(piece["kind"]).foot.y / 2.0 + 0.4))
	return Session.games.has(id) and Session.games[id].serial != turn


## Toys go by the real clock, which is slower than these tests.
func _skip_ahead() -> void:
	for game: Minigame in Session.games.values():
		game.started -= 1000 if game.seconds() < 20.0 else 0


func _test_playing() -> void:
	var garden := Session.garden
	garden.market.stores["marigold"] = [2, 2 * 0.8]
	for id: String in SetToys.KINDS:
		var kind := PieceKind.find(id)
		var is_inside: bool = kind.goes_inside
		var at := Vector3(0.8, 0.0, 0.4) if is_inside else _on_lawn(0, 0)
		if kind.is_backed and is_inside:
			at = Vector3(0.6, 0.0, 0.4)
		garden.market.finds.clear()
		var piece := _put_down(garden, id, at, is_inside)
		if not piece:
			continue
		Session.garden_replaced.emit()
		await _frames(3)
		if id == "finds_case":
			_check(not _play(piece), "an empty case has no more to show")
			for find: String in preload("res://src/garden/local_finds.gd").FINDS.keys().slice(0, 14):
				garden.market.finds[find] = 1
		if id == "boat_bowl":
			_check(not _play(piece), "boats need water")
			garden.layout.pieces.erase(piece)
			garden.market.grounds["%s/meadow" % Place.here.id] = true
			var map := Place.here.map()
			piece = _put_down(garden, id, map.on_ground(map.pond + Vector2(-0.6, map.pond_radius + 1.6)))
			_equal(SetToys.water_near(garden, garden.layout.pieces[piece]).size(), 1, "the pond is near")
			Session.garden_replaced.emit()
			await _frames(3)
		if id == "plant_marker":
			_check(not _play(piece), "nothing grows here to show")
			var bed := Vector2(Layout.FIRST_BED.position) + Vector2(1.5, 1.5)
			garden.market.seeds["tomato"] = 1
			garden.use(Garden.Tool.SHOVEL, bed)
			garden.use(Garden.Tool.TROWEL, bed, "tomato")
		if id in SetToys.SEATED:
			_check(not _play(piece), "%s is not played standing" % id)
			Session.sit(piece, 0)
			await _frames(2)
			_check(Session.seated.has(Session.own_id()), "there is a seat at %s" % id)
		for choice in SetToys.TARGETS[id].size():
			_check(_play(piece, choice), "%s can be played: %d" % [id, choice])
			_check(not _play(piece, choice) or SetToys.duration(id, 0) < 0.1, "but not twice at once")
			await _frames(20)
			for i in 20:
				_skip_ahead()
		if id in SetToys.KEEPS:
			_equal(garden.layout.pieces[piece].get("step"), 1, "%s stays as it was left" % id)
		_check(SetToys.prompt(garden, piece, 0, 0) != "", "%s says what it does" % id)
		if id == "wishing_branch":
			_check(not _play(piece), "one wish a day")
		if id == "acorn_house" or id == "toadstool_house":
			_check(garden.layout.pieces.values().any(func(one: Dictionary) -> bool: return one.has("left")), "a flower is on a doorstep")
		Session.stand_up()
		Session.take_back(piece)
		Session.games.clear()
		await _frames(2)


## Every moving part, in every season, at noon and at night, in the dry and in the rain.
func _test_every_season() -> void:
	var garden := Session.garden
	garden.market.sizes["pumpkin"] = 30.0
	for id: String in SetDecor.KINDS:
		var kind := PieceKind.find(id)
		var piece: int = garden.layout.pieces.keys().max() + 1 if not garden.layout.pieces.is_empty() else 1
		garden.layout.pieces[piece] = DecorSpots.create(kind, Vector3(1.0, 0.0, 0.4) if kind.goes_inside else _on_lawn(0, 0), 0.0, kind.goes_inside)
		var home := PieceModel.create(kind, Vector2i.ONE)
		add_child(home)
		var parts := MovingDecor.create(kind)
		_check(parts is SetDecor, "%s moves" % id)
		home.add_child(parts)
		parts.setup(piece, garden.layout.pieces[piece])
		for day: int in [3, 40, 70, 100]:
			Session.clock.day = day
			for hour: float in [9.5, 21.5]:
				Session.clock.hour = hour
				garden.layout.pieces[piece]["since"] = garden.market.nights - day
				garden.layout.pieces[piece]["step"] = 1
				for i in 40:
					parts._process(0.05)
				_check(parts.find_children("*", "MeshInstance3D", true, false).all(func(part: MeshInstance3D) -> bool:
					return part.transform.is_finite() and part.position.length() < 60.0), "%s is in one piece on day %d" % [id, day])
		home.free()
		garden.layout.pieces.erase(piece)
	Session.clock.day = 3
	Session.clock.hour = 11.0


func _test_zen() -> void:
	Session.garden.market.bonds["zen"] = 1
	var zen: Zen = _world._zen
	var gnome := _world.own_gnome()
	var garden := Session.garden
	Session.clock.hour = 11.0
	gnome.stand_at(_on_lawn(0, 1.5) + Vector3.UP * 0.05)
	var log_post := _put_down(garden, "scratching_log", _on_lawn(-2.0, 0.4))
	var moth := _put_down(garden, "felt_moth", _on_lawn(2.2, 0.4))
	var bench := _put_down(garden, "sunny_perch", _on_lawn(0, -1.0))
	Session.garden_replaced.emit()
	await _frames(240)
	_check(zen._walk_up_to(["felt_moth"], gnome, _world._map), "Zen finds his way to the moth")
	for i in 600:
		await get_tree().physics_frame
		_skip_ahead()
	_check(Session.games.has(moth) and Session.games[moth].serial >= 2, "and bats at it, from %.2f away" % Pet._flat(zen.position, garden.layout.pieces[moth]["stand"]))
	zen._settle(PetModel.Pose.SIT, 5.0)
	_check(zen._walk_up_to(["scratching_log"], gnome, _world._map), "he finds his way to the log")
	var has_scratched := false
	for i in 400:
		await get_tree().physics_frame
		has_scratched = has_scratched or (zen.model.pose == PetModel.Pose.STRETCH and Pet._flat(zen.position, garden.layout.pieces[log_post]["stand"]) < 1.3)
	_check(has_scratched, "and has a good stretch at it")
	zen._settle(PetModel.Pose.SIT, 5.0)
	_check(zen._head_for_nest(gnome, _world._map), "by day he heads for the bench")
	await _frames(500)
	var top: float = garden.layout.pieces[bench]["stand"].y + Zen.PERCH_SPOT.y
	_check(zen.nest_kind == Zen.PERCH and absf(zen.position.y - top) < 0.12, "and lies on it, at %.2f of %.2f" % [zen.position.y, top])
	await _frames(1200)
	_check(zen.model.pose in [PetModel.Pose.LIE, PetModel.Pose.SLEEP], "where he settles down, pose %d" % zen.model.pose)
	gnome.stand_at(_on_lawn(0, 13.0) + Vector3.UP * 0.05)
	await _frames(700)
	_check(zen.nest_kind == Zen.BASKET and Pet._flat(zen.position, gnome.position) < 5.0, "and he comes down when his gnome walks away: %.1f" % Pet._flat(zen.position, gnome.position))
