extends Node
## One player in the automated co-op test. tests/run.sh starts a host, three guests and a
## fifth visitor who should be turned away, each as its own copy of the game.
##
## Arguments after "--": role=host|guest|extra  slot=0..3

const PORT := 24599
const ADDRESS := "127.0.0.1"
const GATHER_SECONDS := 25.0
const WALK_SECONDS := 2.0
const SETTLE_SECONDS := 1.5
const JOIN_TRIES := 20
const BED := Vector2(Layout.FIRST_BED.position) + Vector2.ONE * 0.25
const FAR_SLOT := BED + Vector2(5.5, 2.5)

var _role := "host"
var _slot := 0
var _world: World
var _refusal := ""
var _waves: Dictionary[int, bool] = {}
var _failures := 0


func _ready() -> void:
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("role="):
			_role = argument.trim_prefix("role=")
		elif argument.begins_with("slot="):
			_slot = argument.trim_prefix("slot=").to_int()
	Session.join_failed.connect(func(reason: String) -> void: _refusal = reason)
	Session.wave_received.connect(func(id: int) -> void: _waves[id] = true)
	if _role == "extra":
		await _run_extra()
	else:
		await _run_player()
	print("%s %d: %s" % [_role, _slot, "ok" if _failures == 0 else "FAILED"])
	get_tree().quit(1 if _failures > 0 else 0)


func _slot_of(id: int) -> int:
	return String(Session.roster[id]["name"]).trim_prefix("Gnome ").to_int()


func _run_player() -> void:
	_world = World.new()
	add_child(_world)
	var profile := GnomeProfile.create("Gnome %d" % _slot, 0)
	if _role == "host":
		_check(Session.start_host(profile, PORT) == OK, "host opens the garden")
		Session.weather = Weather.new(1)
		Session.clock.hour = 15.0
		Session.garden.market.coins = 1000
		Session.garden.market.bonds = {"zen": 3, "junior": 3}
		Session.garden.market.put_in_basket(Species.find("radish"), 10, 1.0)
		Session.garden.market.put_in_basket(Species.find("calendula"), 2, 1.0)
		Session.garden.market.put_in_basket(Species.find("marigold"), 1, 1.0)
	else:
		await _join(profile)
	_world.enter()
	if not await _wait_for(func() -> bool: return Session.roster.size() == Session.MAX_PLAYERS, GATHER_SECONDS):
		_check(false, "four players gather, saw %d" % Session.roster.size())
		return
	var names := Session.roster.values().map(func(player: Dictionary) -> String: return player["name"])
	names.sort()
	_check(names == ["Gnome 0", "Gnome 1", "Gnome 2", "Gnome 3"], "everyone's name arrives: %s" % [names])

	var hats := {}
	for player: Dictionary in Session.roster.values():
		hats[player["hat"]] = true
	_check(hats.size() == Session.MAX_PLAYERS, "everyone wears a different hat")

	# A guest changes clothes and asks for the host's hat, which stays where it is.
	if _slot == 1:
		var look: Dictionary = Session.roster[Session.own_id()].merged({"name": "Sneaky", "hat": Session.roster[Session.HOST_ID]["hat"], "gender": "woman", "top": "t_shirt", "shoes": "sandals"}, true)
		Session.change_look(look)
	var changed := func() -> bool: return Session.roster.values().any(func(player: Dictionary) -> bool:
		return player["name"] == "Gnome 1" and player["top"] == "t_shirt" and player["shoes"] == "sandals" and player["gender"] == "woman")
	_check(await _wait_for(changed, 5.0), "everyone sees the new clothes")
	var worn := {}
	for player: Dictionary in Session.roster.values():
		worn[player["hat"]] = true
	_check(worn.size() == Session.MAX_PLAYERS, "and nobody lost a hat")
	for id in Session.roster:
		_check(_world.gnome(id)._profile == Session.roster[id], "gnome %d is dressed as the roster says" % _slot_of(id))

	# Everyone heads to their own corner of the lawn, then waves.
	await _seconds(1.0)
	var own := _world.own_gnome()
	own.position = _corner(_slot) + Vector3.UP * 0.1
	var started := Time.get_ticks_msec()
	while Time.get_ticks_msec() - started < WALK_SECONDS * 1000.0:
		await get_tree().physics_frame
		own.rotation.y += 0.01
	Session.send_wave()
	await _seconds(SETTLE_SECONDS)
	for id in Session.roster:
		var slot := _slot_of(id)
		var gap := _world.gnome(id).position.distance_to(_corner(slot))
		_check(gap < 0.4, "gnome %d stands where they walked, off by %.2f" % [slot, gap])
	_check(await _wait_for(func() -> bool: return _waves.size() == Session.MAX_PLAYERS, 3.0), "everyone's wave arrives, saw %d" % _waves.size())

	# The host's cat is everybody's cat, and a guest can stroke him.
	var zen := _world._zen
	_check(await _wait_for(func() -> bool: return zen.visible and not Session.pets.is_empty(), 3.0), "everyone sees Zen")
	if _role == "guest" and _slot == 1:
		# A slower friend may still be checking where this gnome stands.
		await _seconds(2.5)
		own.position = zen.position + Vector3(0.9, 0.1, 0.0)
		await _seconds(0.4)
		Session.stroke_pet("zen")
	_check(await _wait_for(func() -> bool: return zen.is_petted(), 9.0), "everyone sees him being petted")
	_check(await _wait_for(func() -> bool: return _world._junior.visible and _world._junior.position.distance_to(Session.pets.junior.position) < 0.6, 3.0), "Junior is where the host has him")
	_check(await _wait_for(func() -> bool: return zen.position.distance_to(Session.pets.zen.position) < 0.4, 3.0), "Zen is where the host has him")
	if _role == "guest" and _slot == 1:
		own.position = _corner(_slot) + Vector3.UP * 0.1
	await _seconds(SETTLE_SECONDS)
	_check(Session.weather.garden_seed > 0, "the garden's weather arrives")
	_check(absf(Session.clock.hour - 15.0) < 1.0, "clocks agree, at %.2f" % Session.clock.hour)

	await _garden_together(own)
	await _check_mail(own)
	await _be_neighborly(own)
	await _choose_companions()
	await _follow_clover(own)
	await _fish_together(own)
	await _measure_together(own)
	if _role == "host":
		Session.build("beehive", Vector2i(7, 6), Vector2i(7, 6))
		Session.skip_hours(10.0 - Session.clock.hour)
	elif _slot == 1:
		var wild := _world.wildlife
		if await _wait_for(func() -> bool: return absf(wild.hour - 10.0) < 0.2 and wild.visible and not wild.birds, 3.0):
			var insect := wild.guests[0]
			var flower := insect.center()
			var spot := Vector2(flower.x, flower.z)
			own.stand_at(Place.here.map().on_ground(spot - spot.normalized() * 1.4) + Vector3.UP * 0.1)
			await _seconds(0.55)
			own.taking_photo = true
			own._place_camera(0.0)
			own._camera.look_at(insect.center())
			var mode := preload("res://src/ui/photo_mode.gd").new()
			add_child(mode)
			mode.album.path = "user://coop-test-portrait.dat"
			mode.setup(_world, null)
			var image := Image.create_empty(72, 48, false, Image.FORMAT_RGB8)
			mode._pages.open_newest(mode._keep(image, Session.clock.day, Place.here.id))
			_check(await _wait_for(func() -> bool: return "Added to Wildlife" in mode._pages._caption.text, 3.0),
				"the host confirms the guest's saved portrait")
			mode.album.remove(0)
			DirAccess.remove_absolute(mode.album.folder().path_join(mode.album.LIST))
			DirAccess.remove_absolute(mode.album.folder())
			mode.queue_free()
			own.taking_photo = false
		await _meet_an_animal(own)
	_check(await _wait_for(func() -> bool: return Session.garden.market.finds.keys().any(func(id: String) -> bool: return Fauna.KINDS.has(id)), 12.0),
		"a guest's picture of a wandering animal is in everyone's journal")
	_check(await _wait_for(func() -> bool: return Session.garden.market.has_plan("sanctuary"), 4.0),
		"a guest unlocks the sanctuary for everyone")
	if _role == "host":
		Session.skip_hours(21.0 - Session.clock.hour)
	else:
		var trails := Place.here.map()
		own.position = trails.on_ground(trails.mooncaps[_slot - 1]) + Vector3.UP * 0.1
	_check(await _wait_for(func() -> bool: return Session.garden.market.has_plan("moon_lamp"), 6.0),
		"three guests share their firefly lights")

	# The host skips past midnight, and every guest wakes to the same day.
	if _role == "host":
		await _seconds(1.0)
		Session.skip_hours(20.0)
	_check(await _wait_for(func() -> bool: return Session.clock.day == 3, 6.0), "the new day reaches everyone")
	# The third day brings rain, which has to wet everyone's soil alike.
	await _seconds(0.5)
	if _role == "host":
		Session.skip_hours(Session.today().ends - Session.clock.hour + 0.2)
	_check(await _wait_for(func() -> bool: return Session.garden.soil[Vector2i(11, 4)]["moisture"] > 0.6, 5.0),
		"rain waters the bed for everyone, at %.2f" % Session.garden.soil[Vector2i(11, 4)]["moisture"])
	if _role == "host":
		await _seconds(0.6)
		Session.skip_hours(24.0)
		Session.skip_hours(24.0)
	_check(await _wait_for(func() -> bool: return Session.clock.day == 5, 5.0), "Blossom Hop begins")
	var hive := Session.garden.layout.free_at(MapData.area_middle(Rect2i(7, 6, 1, 1)))
	if _slot in [1, 2]:
		own.position = MapData.area_middle(Rect2i(7, 6, 1, 1)) + Vector3(_slot - 1.5, 0.1, 1.2)
	await _seconds(0.6)
	if _role == "guest":
		Session.bottle_honey(hive, Vector2.ZERO)
	_check(await _wait_for(func() -> bool: return Session.garden.market.jars.get("clover", 0) == 1, 4.0),
		"two guests at the same tap share one jar")
	await _brush_together(own)
	if _role == "guest":
		var map := Place.here.map()
		own.position = map.on_ground(map.festival_stops[_slot - 1]) + Vector3.UP * 0.1
	_check(await _wait_for(func() -> bool: return Session.garden.market.has_plan("bloom_bunny"), 6.0),
		"three guests find a festival prize together")
	await _restore_together(own)
	await _weekend_together(own)
	await _outing_together(own)
	await _project_together(own)
	await _go_travelling(own)
	if _role == "host":
		_check(await _wait_for(func() -> bool: return Session.roster.size() == 1, 10.0), "leaving guests are noticed")
		await get_tree().process_frame
		_check(_world.find_children("*", "Gnome", true, false).size() == 1, "their gnomes go home")
		# Change permissions while nobody is connected. A returning gardener
		# needs a new snapshot of both the garden and their permissions.
		Session.let_guests(false, false)
		_check(await _wait_for(func() -> bool: return Session.roster.size() == 2, 15.0), "one friend can rejoin")
		_check(await _wait_for(func() -> bool: return Session.roster.size() == 1, 12.0), "the returning friend leaves cleanly")
	else:
		await _seconds(1.0)
		if _slot == 1:
			await _return_visit(profile)
	Session.leave()


func _return_visit(profile: Dictionary) -> void:
	var day := Session.clock.day
	var coins := Session.garden.market.coins
	var projects := Session.garden.project.snapshot()
	var finds := Session.garden.market.finds.duplicate()
	Session.leave(false)
	_world.leave()
	await _seconds(2.0)
	await _join(profile)
	if not Session.is_active():
		return
	_world.enter()
	_check(Session.roster.size() == 2 and Session.clock.day == day and Place.here.id == Place.HOME, "return to the current garden and date")
	_check(not Session.guests_may_build and not Session.guests_may_trade, "the host's new permissions apply")
	_check(Session.garden.market.coins == coins and Session.garden.market.finds == finds, "no duplicate purchases or discoveries on rejoin")
	_check(Session.garden.project.snapshot() == projects, "completed projects survive a reconnect")
	await _seconds(1.0)


## Two guests brush the same flowers at once, and a third is too far away.
func _brush_together(own: Gnome) -> void:
	var spot := BED + Vector2(3, 1)
	if _role == "host":
		Session.garden._put_plant(900, {"species": "blueberry", "spot": spot, "growth": Species.find("blueberry").days - Species.find("blueberry").bloom_days() * 0.9, "luck": 0.0}.merged(Garden.NEW_PLANT))
		Session._spread_patch({"plants": {900: Session.garden.plants[900].duplicate()}})
	var is_flowering := await _wait_for(func() -> bool: return Session.garden.plants.has(900), 4.0)
	_check(is_flowering, "everyone sees the flowers")
	if not is_flowering:
		return
	if _slot == 3:
		own.position = Vector3(0.0, 0.3, 9.0)
	elif _role == "guest":
		own.position = MapData.spot_position(spot, 0.34) + Vector3(_slot - 1.5, 0.0, 0.8)
	var brushed: Array[int] = []
	var note := func(patch: Dictionary) -> void:
		if patch.has("brushed"):
			brushed.append(patch["brushed"]["by"])
	Session.garden_changed.connect(note)
	await _seconds(0.8)
	if _slot == 3:
		Session.brush(900)
	elif _role == "guest":
		await _seconds(0.3)
		Session.brush(900)
	_check(await _wait_for(func() -> bool: return Session.garden.plants[900]["pollinated"], 4.0), "everyone sees the brushed flowers")
	await _seconds(0.5)
	_check(brushed.size() == 1, "two brushes at once count once, saw %d" % brushed.size())
	_check(brushed.all(func(id: int) -> bool: return _slot_of(id) in [1, 2]), "nobody can brush from across the garden")
	Session.garden_changed.disconnect(note)
	await _name_together()


## Everyone has a name for the same new flower, and the first one counts.
func _name_together() -> void:
	const FLOWER := "own.dahlia.f4c93e.d0302f.cactus"
	if Session.is_host():
		Session.garden._put_plant(901, {"species": "dahlia", "variety": FLOWER, "spot": BED + Vector2(4.6, 1.0), "growth": 1.0}.merged(Garden.NEW_PLANT))
		Session._spread_patch({"plants": {901: Session.garden.plants[901].duplicate()}})
	_check(await _wait_for(func() -> bool: return Session.garden.plants.has(901), 4.0), "everyone sees the new dahlia")
	await _seconds(0.5)
	Session.name_flower(FLOWER, "Dahlia of %d" % _slot)
	Session.name_flower("own.rose.f4d163.f4d163.open", "Never Seen")
	_check(await _wait_for(func() -> bool: return Session.garden.market.names.has(FLOWER), 4.0), "it gets a name")
	await _seconds(0.8)
	var market := Session.garden.market
	_check(market.names.size() == 1 and market.seeds.get("saved:" + FLOWER) == OwnBloom.STARTS, "one name and one pair of tubers, not one for each friend")
	_check(Variety.find(FLOWER).title.begins_with("Dahlia of "), "and everyone reads that name")


## Everyone plants a square of their own at the same time, then turns in one after another.
func _garden_together(own: Gnome) -> void:
	# Slower computers may still be checking where everyone stood.
	await _seconds(1.5)
	var plot := BED + Vector2(_slot * 1.37, 1.13)
	own.position = MapData.spot_position(plot, 0.34)
	await _seconds(0.6)
	for tool: Garden.Tool in [Garden.Tool.SHOVEL, Garden.Tool.TROWEL, Garden.Tool.CAN]:
		Session.use_tool(tool, plot, "radish")
		await _seconds(0.25)
	if _slot == 1:
		# Out of reach, so the host should ignore it.
		Session.use_tool(Garden.Tool.SHOVEL, FAR_SLOT)
	_check(await _wait_for(func() -> bool: return Session.garden.plants.size() == Session.MAX_PLAYERS, 5.0),
		"everyone's radish is planted, saw %d" % Session.garden.plants.size())
	await _seconds(0.25)
	_check(Session.garden.market.clover_days == 1, "four gardeners share one day with Clover")
	_check(_world._clover.visible, "Clover joins the gardening group")
	_check(_world._market._ribbons.first.visible, "everyone sees the shared harvest ribbon")
	# Everyone builds a small bed at the same time, and all of them see all four.
	Session.build("raised_bed", Vector2i(_slot * 4, 8), Vector2i(_slot * 4 + 1, 9))
	_check(await _wait_for(func() -> bool: return Session.garden.layout.beds().size() == 5, 5.0),
		"everyone's bed is built, saw %d" % Session.garden.layout.beds().size())
	await _seconds(0.5)
	_check(Session.garden.holes.is_empty(),
		"nobody can dig from across the garden, saw %s" % Session.garden.holes)

	await _gather_together(own)
	await _decorate_together(own)
	await _sit_together(own)
	await _play_together(own)

	# Once the host says no, a guest's request changes nothing.
	if _role == "host":
		Session.let_guests(false, true)
	_check(await _wait_for(func() -> bool: return not Session.guests_may_build, 4.0), "everyone hears who may build")
	if _role == "guest":
		Session.build("tap", Vector2i(_slot * 4, 11), Vector2i(_slot * 4, 11))
		Session.craft("log_stool")
	await _seconds(0.7)
	_check(Session.garden.layout.pieces.size() == 5, "and guests cannot build after that")
	_check(not Session.garden.market.crafted.has("log_stool"), "or craft")

	await _go_to_market(own)

	# The night starts only when the last gnome turns in.
	if _role == "guest":
		Session.set_in_bed(true)
	_check(await _wait_for(func() -> bool: return Session.sleepers.size() == 3, 4.0), "three are in bed")
	_check(Session.clock.day == 1, "and it is still today")
	if _role == "host":
		await _seconds(1.0)
		Session.set_in_bed(true)
	_check(await _wait_for(func() -> bool: return Session.clock.day == 2, 6.0), "everyone asleep brings the morning")
	_check(Session.sleepers.is_empty(), "and everyone wakes")
	for id in Session.garden.plants:
		_check(Session.garden.stage_of(id) == Garden.Stage.SPROUT, "every radish has sprouted")


## Each guest puts a lantern down beyond the lawn and a bench in the cottage, and takes them back.
func _decorate_together(own: Gnome) -> void:
	var map := Place.here.map()
	var before := Session.garden.layout.pieces.size()
	var coins := Session.garden.market.coins
	var angle := 0.4 + _slot * 1.1
	var spot := map.on_ground(Vector2.from_angle(angle) * 23.0)
	while Session.garden.why_not_decorate([DecorSpots.create(PieceKind.find("glow_post"), spot, 0.7, false)]) != "":
		angle += 0.05
		spot = map.on_ground(Vector2.from_angle(angle) * 23.0)
	var inside := Vector3(-2.4 + _slot * 1.4, 0, -1.0)
	var elsewhere := map.on_ground(Vector2(-spot.x, -spot.z) * 1.25) + Vector3.UP * 0.3
	own.position = elsewhere
	await _seconds(0.7)
	if _role == "host":
		Session.garden.market.paints.append("paint_red")
		Session._spread_patch({"market": Session.garden.market.to_dictionary()})
	if _role == "guest":
		Session.decorate("glow_post", spot, spot, 0.7, false)
		await _seconds(0.6)
		_check(Session.garden.layout.free_at(spot) == 0, "nobody decorates from across the garden")
		own.position = spot + Vector3(1.4, 0.3, 0.0)
		await _seconds(0.7)
		Session.decorate("glow_post", spot, spot, 0.7, false)
		await _seconds(0.7)
		var lantern := Session.garden.layout.free_at(spot)
		_check(lantern != 0, "a guest's lantern stands beyond the lawn")
		Session.arrange(lantern, spot, 1.9)
		own.position = MapData.ROOM + inside + Vector3(0, 0.1, 1.2)
		await _seconds(0.8)
		_check(lantern and is_equal_approx(Session.garden.layout.pieces[lantern]["turn"], 1.9), "and can be turned")
		Session.decorate("flower_sign", inside, inside, 0.3, true)
		await _wait_for(func() -> bool: return "paint_red" in Session.garden.market.paints, 5.0)
		await _seconds(0.3)
		Session.paint("paint_red", Session.garden.layout.free_at(inside, true))
		await _seconds(0.3)
		Session.hang_paper("picnic", _slot)
	_check(await _wait_for(func() -> bool: return Session.garden.layout.pieces.size() == before + 6, 8.0),
		"everyone sees three lanterns and three signs, saw %d" % (Session.garden.layout.pieces.size() - before))
	_check(await _wait_for(func() -> bool: return Session.garden.layout.pieces.values().filter(func(piece: Dictionary) -> bool: return piece.get("paint") == "paint_red").size() == 3, 5.0), "in the color that each guest painted theirs")
	_check(await _wait_for(func() -> bool: return [1, 2, 3].all(func(wall: int) -> bool: return Session.garden.paper_on(wall) == "picnic"), 5.0), "and the paper each guest hung on a wall")
	await _seconds(0.7)
	if _role == "guest":
		Session.take_back(Session.garden.layout.free_at(inside, true))
		await _seconds(0.3)
		Session.hang_paper("", Wallpaper.EVERY_WALL)
		await _seconds(0.7)
		own.position = spot + Vector3(1.4, 0.3, 0.0)
		await _seconds(0.7)
		Session.take_back(Session.garden.layout.free_at(spot))
	_check(await _wait_for(func() -> bool: return Session.garden.layout.pieces.size() == before, 5.0), "and all of them go back")
	_check(await _wait_for(func() -> bool: return Session.garden.walls.is_empty(), 5.0), "along with the wallpaper")
	await _seconds(0.3)
	_check(Session.garden.market.coins == coins, "for their full price")
	own.position = _corner(_slot) + Vector3.UP * 0.1
	await _seconds(0.7)


## All four sit down at one table. Two of them ask for the same seat, and one has to look for another.
func _sit_together(own: Gnome) -> void:
	var map := Place.here.map()
	var angle := 0.0
	var spot := map.on_ground(Vector2.from_angle(angle) * 21.0)
	Session.garden.market.store("picnic_table", 1)
	while Session.garden.why_not_decorate([DecorSpots.create(PieceKind.find("picnic_table"), spot, 0.0, false)]) != "":
		angle += 0.05
		spot = map.on_ground(Vector2.from_angle(angle) * 21.0)
	if _role == "host":
		own.position = spot + Vector3(1.6, 0.3, 0.3)
		await _seconds(0.5)
		Session.decorate("picnic_table", spot, spot, 0.0, false)
	_check(await _wait_for(func() -> bool: return Session.garden.layout.free_at(spot) != 0, 5.0), "there is a table for four")
	var table := Session.garden.layout.free_at(spot)
	own.position = spot + Vector3(1.6 if _slot % 2 else -1.6, 0.3, 0.3)
	await _seconds(0.7)
	Session.sit(table, 0 if _slot < 2 else _slot)
	await _seconds(0.6)
	if not Session.seated.has(Session.own_id()):
		Session.sit(table, 1)
	_check(await _wait_for(func() -> bool: return Session.seated.size() == 4, 5.0), "four gnomes sit at it, saw %s" % Session.seated)
	await _seconds(0.7)
	for id in Session.seated:
		var gnome := _world.gnome(id)
		var seat := DecorSpots.seat_of(PieceKind.find("picnic_table"), Session.seated[id].y).origin
		_check(gnome.is_sitting and gnome.position.distance_to(spot + seat) < 0.5, "everyone sees them there, off by %.2f" % gnome.position.distance_to(spot + seat))
	if _role == "guest":
		Session.take_back(table)
	await _seconds(0.7)
	_check(Session.garden.layout.pieces.has(table), "and the table stays while it is in use")
	Session.stand_up()
	_check(await _wait_for(func() -> bool: return Session.seated.is_empty(), 5.0), "then everyone gets up")
	await _seconds(0.5)
	if _role == "host":
		Session.take_back(table)
	_check(await _wait_for(func() -> bool: return not Session.garden.layout.pieces.has(table), 5.0), "and it goes away again")
	Session.garden.market.crafted.erase("picnic_table")
	own.position = _corner(_slot) + Vector3.UP * 0.1
	await _seconds(0.7)


## Two players try for one ball. Everybody sees the same pins and a third player can reset them.
func _play_together(own: Gnome) -> void:
	var spot := MapData.area_middle(Rect2i(15, 5, 1, 1))
	if _role == "host":
		Session.garden.market.store("pinecone_skittles", 1)
		Session.decorate("pinecone_skittles", spot, spot, 0.0, false)
	if not await _wait_for(func() -> bool: return Session.garden.layout.free_at(spot) != 0, 5.0):
		_check(false, "skittles appear on the lawn")
		return
	var lane := Session.garden.layout.free_at(spot)
	own.stand_at(spot + Vector3(0.2 * _slot, 0.1, 2.35))
	await _seconds(0.7)
	if _slot in [1, 2]:
		Session.play_skittles(lane, _slot - 1, own.position)
	if not await _wait_for(func() -> bool: return Session.lanes.has(lane), 4.0):
		_check(false, "a guest rolled the ball")
		return
	await _seconds(0.48)
	_check(Session.lanes[lane].pins in [46, 59], "only one ball rolls at a time")
	await _seconds(2.5)
	if _slot == 3:
		Session.play_skittles(lane, Skittles.RESET, own.position)
	_check(await _wait_for(func() -> bool: return Session.lanes[lane].pins == Skittles.ALL, 4.0), "another friend resets the lane")
	await _seconds(0.7)
	if _role == "host":
		Session.take_back(lane)
	_check(await _wait_for(func() -> bool: return not Session.garden.layout.pieces.has(lane) and not Session.lanes.has(lane), 4.0),
		"packing the lane clears the game for everyone")
	Session.garden.market.crafted.erase("pinecone_skittles")
	if _role == "host":
		Session.garden.market.store("bee_and_snail", 1)
		Session.decorate("bee_and_snail", spot, spot, 0.0, false)
	if not await _wait_for(func() -> bool: return Session.garden.layout.free_at(spot) != 0, 5.0):
		_check(false, "the shared board appears")
		return
	var board := Session.garden.layout.free_at(spot)
	own.stand_at(spot + Vector3(0.2 * _slot, 0.1, 1.15))
	await _seconds(0.55)
	if _slot == 1:
		Session.play_game(board, 4, own.position)
	_check(await _wait_for(func() -> bool: return Session.games.has(board) and Session.games[board].marks == 16, 4.0),
		"one friend places the first bee")
	await _seconds(0.55)
	if _slot == 2:
		Session.play_game(board, 7, own.position)
	_check(await _wait_for(func() -> bool: return Session.games.has(board) and Session.games[board].snails == 128, 4.0),
		"everyone sees the second friend's snail")
	await _seconds(0.55)
	if _role == "host":
		Session.take_back(board)
	_check(await _wait_for(func() -> bool: return not Session.garden.layout.pieces.has(board) and not Session.games.has(board), 4.0),
		"packing the board puts away the counters for everyone")
	Session.garden.market.crafted.erase("bee_and_snail")
	if _role == "host":
		Session.garden.market.store("snail_theatre", 1)
		Session.decorate("snail_theatre", spot, spot, 0.0, false)
	if not await _wait_for(func() -> bool: return Session.garden.layout.free_at(spot) != 0, 5.0):
		_check(false, "the theatre appears")
		return
	var stage := Session.garden.layout.free_at(spot)
	# The puppeteer is backstage, and a second player is in the audience.
	if _slot == 2:
		own.stand_at(spot + Vector3(0, 0.1, -1.15))
	await _seconds(0.6)
	if _slot == 2:
		Session.play_game(stage, 1, own.position)
	_check(await _wait_for(func() -> bool: return Session.games.has(stage) and Session.games[stage].prop.step == 1, 4.0),
		"the puppeteer draws the curtains for everybody")
	await _seconds(0.95)
	if _slot == 3:
		Session.play_game(stage, 1, own.position)
	_check(await _wait_for(func() -> bool: return Session.games.has(stage) and Session.games[stage].serial == 2 and Session.games[stage].prop.step == 0, 4.0),
		"another player can open the curtains")
	await _seconds(0.5)
	if _role == "host":
		Session.take_back(stage)
	_check(await _wait_for(func() -> bool: return not Session.garden.layout.pieces.has(stage) and not Session.games.has(stage), 4.0),
		"packing the stage ends the show")
	Session.garden.market.crafted.erase("snail_theatre")
	own.stand_at(_corner(_slot) + Vector3.UP * 0.1)
	await _seconds(0.5)


## Everyone works on a node of their own, and what they gather is shared.
func _gather_together(own: Gnome) -> void:
	var wilds := Session.garden.wilds
	_check(wilds.standing.size() == 15, "today's nodes reach everyone, saw %d" % wilds.standing.size())
	var id: int = wilds.standing.keys()[_slot]
	var at: Vector2 = wilds.standing[id]["at"]
	own.position = Place.here.map().on_ground(at) + Vector3(1.3, 0.2, 0.0)
	await _seconds(0.7)
	while wilds.standing.has(id):
		Session.gather(id, RawMaterial.find(wilds.standing[id]["kind"]).tool, Vector2(own.position.x, own.position.z))
		await _seconds(0.2)
	_check(await _wait_for(func() -> bool: return wilds.standing.size() == 11, 5.0),
		"four nodes are gathered, saw %d left" % wilds.standing.size())
	if _role == "host":
		Session.garden.market.materials["wood"] = 5
		Session.garden.market.materials["willow"] = 1
	await _seconds(0.4)
	if _slot == 1:
		Session.craft("bench")
	_check(await _wait_for(func() -> bool: return Session.garden.market.crafted.get("bench", 0) == 1, 4.0),
		"a guest crafts a bench for everyone")


func _restore_together(own: Gnome) -> void:
	var map := Place.here.map()
	for stage in 3:
		if _slot == stage + 1:
			var point: Vector2 = map.keepsakes.pip if stage == 1 else map.stalls.pip
			own.position = map.on_ground(point) + Vector3.UP * 0.1
			await _seconds(0.55)
			Session.story_action("pip", stage, point)
		_check(await _wait_for(func() -> bool: return Session.garden.market.stories.get("pip", 0) >= stage + 1, 4.0),
			"friends take turns with Pip's story")
	var before := Session.garden.market.compost
	if _slot in [1, 2]:
		own.position = map.on_ground(map.botanical) + Vector3(_slot - 1.5, 0.15, 1.12)
		await _seconds(0.7)
		Session.story_action("bell", 0, map.botanical)
	_check(await _wait_for(func() -> bool: return Session.garden.market.compost == before + 2, 4.0),
		"a garden duet shares compost with everyone")


## Two different guests can give orders. Everybody sees the same perch and the same cat.
func _choose_companions() -> void:
	await _seconds(0.4)
	if _slot == 1:
		Session.command_companion("clover", "stay")
	if _slot == 3:
		Session.command_companion("junior", "help")
	_check(await _wait_for(func() -> bool: return Session.garden.market.helper() == "junior", 4.0), "a guest picks who helps today")
	_check(Session.garden.market.bond("zen") == 4, "and one day of friendship counts for everybody, step %d" % Session.garden.market.bond("zen"))
	if _slot == 2:
		Session.command_companion("zen", "away")
	var settled := func() -> bool:
		var market := Session.garden.market
		return market.companion_mode("clover") == "stay" and market.companion_mode("zen") == "away" \
			and _world._clover.position.is_equal_approx(market.companions.clover.spot) and not _world._zen.visible
	_check(await _wait_for(settled, 4.0), "the shared bird waits on the host's perch and the cat is put away")
	if _role == "host":
		await _seconds(0.6)
		Session.command_companion("clover", "follow")
		Session.command_companion("zen", "follow")
	_check(await _wait_for(func() -> bool: return Session.garden.market.companions.is_empty() and _world._zen.visible, 4.0),
		"everyone sees the recalled companions")


func _follow_clover(own: Gnome) -> void:
	var first := Session.garden.first_days
	var map := Place.here.map()
	var before: int = Session.garden.market.seeds.get("pansy", 0)
	if _slot == 1:
		own.position = map.on_ground(first.ROUTE[0]) + Vector3.UP * 0.1
		await _seconds(0.7)
		Session.discover("lead", Vector2.ZERO)
	_check(await _wait_for(func() -> bool: return Session.trail_leader != 0, 4.0), "a guest invites Clover")
	if _slot in [1, 2]:
		own.position = map.on_ground(first.PACKET) + Vector3(_slot - 1.5, 0.1, 0)
	await _seconds(0.8)
	if _slot in [1, 2]:
		Session.discover("lift", Vector2.ZERO)
	_check(await _wait_for(func() -> bool: return Session.garden.first_days.found, 4.0), "all see the opened packet")
	_check(Session.trail_leader == 0 and Session.garden.market.seeds.get("pansy", 0) == before + 1,
		"two guests share one packet and Clover returns")


## Walks up to the wandering animals until the host agrees that one is well in view.
func _meet_an_animal(own: Gnome) -> void:
	var wild := _world.wildlife
	for number: int in wild.roamers:
		var roamer: Roamer = wild.roamers[number]
		for turn in 8:
			if not roamer.is_here or roamer.model.speed > 0.1 or roamer.model.flying > 0.1:
				break
			var center := roamer.center()
			var spot := Vector2(center.x, center.z) + Vector2.from_angle(turn * TAU / 8.0) * 2.0
			var feet := Place.here.map().on_ground(spot) + Vector3.UP * 0.1
			if not wild.clear_view(feet + Vector3.UP * Gnome.EYE_HEIGHT, center, roamer.slack()):
				continue
			own.stand_at(feet)
			await _seconds(0.55)
			var eyes := own.position + Vector3.UP * Gnome.EYE_HEIGHT
			Session.wildlife_photo(number, Session.clock.day, Place.here.id, Session.clock.hour, eyes, eyes.direction_to(roamer.center()))
			if await _wait_for(func() -> bool: return Session.garden.market.finds.has(roamer.id), 0.6):
				return


func _fish_together(own: Gnome) -> void:
	var map := Place.here.map()
	if _slot in [1, 2]:
		own.position = map.on_ground(map.fishing_bank) + Vector3(_slot - 1.5, 0.1, 0)
		var out := map.fish_point - Vector2(own.position.x, own.position.z)
		own.face(atan2(-out.x, -out.y))
		own.belt.choose(Garden.Tool.ROD)
	await _seconds(0.65)
	_check(Session.has_fish_point(), "everyone sees the same day's bubbles")
	if _slot == 1:
		Session.fish()
	_check(await _wait_for(func() -> bool: return Session.cork == Session.FloatState.BITE, 6.0),
		"everyone sees a bite on the guest's line")
	_check(Session.angler != 0 and _slot_of(Session.angler) == 1, "the line follows the guest who cast")
	if _slot == 2:
		await _seconds(0.35)
		Session.fish()
	_check(await _wait_for(func() -> bool: return Session.garden.market.fish_records.size() == 1, 4.0),
		"a friend reels in the catch and everyone gets the journal entry")
	_check(not Session.has_fish_point(), "one catch clears the spot for everyone")


## A guest picks a giant carrot, and everyone hears who did and gets the record.
func _measure_together(own: Gnome) -> void:
	var spot := BED + Vector2(3.0, 1.0)
	var heard: Array[Dictionary] = []
	var listen := func(patch: Dictionary) -> void:
		if patch.has("record"):
			heard.append(patch["record"])
	Session.garden_changed.connect(listen)
	if _role == "host":
		var carrot := {"species": "carrot", "spot": spot, "growth": Species.find("carrot").days, "care": 9.0, "nights": 10, "luck": 1.0}
		Session.garden._put_plant(7001, carrot.merged(Garden.NEW_PLANT))
		Session._spread_patch({"plants": {7001: Session.garden.plants[7001].duplicate()}})
	if _slot == 1:
		own.position = MapData.spot_position(spot) + Vector3(0.0, 0.3, 1.2)
	_check(await _wait_for(func() -> bool: return Session.garden.plants.has(7001), 4.0), "the carrot reaches everyone")
	_check(Session.garden.size_tier(7001) == CropSize.Tier.GOLD, "and is just as big for everyone")
	await _seconds(0.7)
	if _slot == 1:
		Session.use_tool(Garden.Tool.BASKET, spot)
	_check(await _wait_for(func() -> bool: return Session.garden.market.sizes.has("carrot"), 4.0), "the record reaches everyone's journal")
	_check(heard.size() == 1 and heard[0]["is_new_tier"] and Session.roster[heard[0]["by"]]["name"] == "Gnome 1", "with the name of who picked it: %s" % [heard])
	Session.garden_changed.disconnect(listen)


## A distant guest cannot collect. Two readers by the box collect just once.
func _check_mail(own: Gnome) -> void:
	var map := Place.here.map()
	var before := Session.garden.market.seeds.get("calendula", 0) as int
	var night := Session.garden.market.nights
	if _slot == 1:
		Session.collect_mail(night)
	elif _slot in [2, 3]:
		own.position = map.on_ground(map.mailbox) + Vector3(_slot - 2.5, 0.1, 1.0)
	await _seconds(0.6)
	_check(not Session.garden.market.post.pending.is_empty(), "mail stays put until a guest gets close")
	await _seconds(0.5)
	if _slot in [2, 3]:
		Session.collect_mail(night)
	_check(await _wait_for(func() -> bool: return Session.garden.market.post.pending.is_empty(), 4.0),
		"a guest collects for everyone")
	_check(Session.garden.market.seeds.get("calendula", 0) == before + 3, "one envelope pays out once")


## What one player says, keeps, lights and pours is there for everybody.
func _be_neighborly(own: Gnome) -> void:
	var market := func() -> Market: return Session.garden.market
	var letter: Dictionary = market.call().post.letters[0]
	if _slot == 1:
		Session.hear("pip", 0)
	elif _slot == 2:
		Session.mind_letter("keep", letter.day)
	_check(await _wait_for(func() -> bool: return market.call().folk.met.has("pip"), 4.0), "everyone knows Pip now")
	_check(await _wait_for(func() -> bool: return market.call().post.letters[0].has("keep") or market.call().post.is_keepsake(letter.id), 4.0), "a letter is kept for everyone")
	var spot := Vector3(2, 0, -2.4)
	if _role == "host":
		market.call().store(WinterEvening.HEARTH, 1)
		Session.decorate(WinterEvening.HEARTH, spot, spot, 0.0, true)
	var hearth := func() -> int:
		for id in Session.garden.layout.pieces:
			if Session.garden.layout.pieces[id]["kind"] == WinterEvening.HEARTH:
				return id
		return 0
	_check(await _wait_for(func() -> bool: return hearth.call() != 0, 5.0), "a hearth in the cottage")
	var which := str(hearth.call())
	# It is dark at six in the morning, so the fire burns by itself.
	if _slot == 3:
		Session.homely("kettle", which)
	await _seconds(0.7)
	_check(market.call().folk.fire.is_empty(), "nobody reaches it from the garden")
	own.position = MapData.ROOM + Vector3(-0.6 + _slot * 0.8, 0.1, 0.4)
	await _seconds(0.7)
	if _slot == 3:
		Session.homely("kettle", which)
	_check(await _wait_for(func() -> bool: return market.call().folk.fire.get("kettle", -1.0) > 0.0, 4.0), "a guest hangs the kettle")
	if _role == "host":
		market.call().folk.fire["kettle"] -= 1.0
	await _seconds(0.4)
	if _role == "guest":
		Session.homely("pour", which)
	_check(await _wait_for(func() -> bool: return market.call().folk.fire["cups"].size() == 3, 4.0), "three guests have tea")
	if _role == "host":
		Session.take_back(hearth.call())
	_check(await _wait_for(func() -> bool: return hearth.call() == 0, 5.0), "and the hearth is put away")
	market.call().crafted.erase(WinterEvening.HEARTH)
	own.position = _corner(_slot) + Vector3.UP * 0.1
	await _seconds(0.7)


## One guest sells at the stall, and another tries it from the garden. The purse is shared.
func _weekend_together(own: Gnome) -> void:
	var map := Place.here.map()
	if _role == "host":
		Session.skip_hours(24.0)
	_check(await _wait_for(func() -> bool: return Session.clock.day == 6, 5.0), "perch project begins")
	if _slot == 1:
		own.stand_at(map.on_ground(Session.garden.first_days.KIT) + Vector3.UP * 0.1)
		await _seconds(0.8)
		Session.discover("kit", Vector2.ZERO)
	_check(await _wait_for(func() -> bool: return Session.garden.first_days.kit, 5.0), "guest takes the kit")
	if _slot == 2:
		own.stand_at(map.on_ground(Session.garden.first_days.SITES.pond) + Vector3.UP * 0.1)
		await _seconds(0.8)
		Session.discover("pond", Vector2.ZERO)
	_check(await _wait_for(func() -> bool: return Session.garden.first_days.perch == "pond", 5.0), "another guest installs it")
	if _role == "host":
		await _seconds(0.4)
		Session.skip_hours(24.0)
	_check(await _wait_for(func() -> bool: return Session.clock.day == 7, 5.0), "tea begins")
	if _slot in [2, 3]:
		own.stand_at(map.on_ground(map.stalls.bramble) + Vector3(_slot - 2.5, 0.1, 0))
		await _seconds(0.8)
		Session.discover("friends" if _slot == 2 else "garden", Vector2.ZERO)
	_check(await _wait_for(func() -> bool: return Session.garden.first_days.toast != "", 5.0), "group shares one toast")


func _outing_together(own: Gnome) -> void:
	if _role == "host":
		await _seconds(0.5)
		Session.skip_hours(24.0)
	_check(await _wait_for(func() -> bool: return Session.clock.day == 8, 5.0), "spring 8 arrives")
	var outing := Session.garden.outing
	_check(outing.active("packet"), "everyone sees the same packet")
	var before: int = Session.garden.market.seeds.get("radish", 0)
	if _slot in [1, 2]:
		var spot: Vector2 = outing.LEAVES[outing.variant]
		own.stand_at(Place.here.map().on_ground(spot) + Vector3(_slot - 1.5, 0.1, 0))
		await _seconds(0.8)
		Session.discover(outing.token(), Vector2.ZERO)
	_check(await _wait_for(func() -> bool: return outing.done, 5.0), "friends share the discovery")
	_check(Session.garden.market.seeds.get("radish", 0) == before + 1, "two guests get one seed together")


func _project_together(own: Gnome) -> void:
	var map := Place.here.map()
	for day in range(9, 13):
		if _role == "host":
			await _seconds(0.55)
			Session.skip_hours(24.0)
		_check(await _wait_for(func() -> bool: return Session.clock.day == day, 5.0), "project day arrives")
		var book := Session.garden.project
		var meadow: Dictionary = book.PROJECTS.meadow
		match day:
			10:
				if _slot == 2:
					own.stand_at(map.on_ground(meadow.start) + Vector3.UP * 0.1)
					await _seconds(0.8)
					Session.discover(book.token(), Vector2.ZERO)
				_check(await _wait_for(func() -> bool: return book.found == 10, 5.0), "shared pod")
			11:
				if _slot in [1, 3]:
					own.stand_at(map.on_ground(map.stalls.pip) + Vector3(0.5, 0.1, _slot - 2))
					await _seconds(0.8)
					Session.discover(book.token(1 if _slot == 1 else 0), Vector2.ZERO)
				_check(await _wait_for(func() -> bool: return book.decided == 11, 5.0), "shared flower choice")
			12:
				var choice := book.choice
				if _slot == 3:
					own.stand_at(map.on_ground(meadow.end) + Vector3.UP * 0.1)
					await _seconds(0.8)
					Session.discover(book.token(), Vector2.ZERO)
				_check(await _wait_for(func() -> bool: return book.completed.get("meadow") == choice, 5.0), "another player finishes")


func _go_to_market(own: Gnome) -> void:
	var before := Session.garden.market.coins
	_check(before == 1000 - 4 * PieceKind.find("raised_bed").cost_for(4), "everyone sees the same purse, at %d" % before)
	if _slot == 2:
		own.position = Place.here.map().on_ground(Place.here.map().stalls["bramble"]) + Vector3.UP * 0.1
	await _seconds(0.7)
	if _slot in [1, 2]:
		Session.trade("sell", "radish", 4)
	_check(await _wait_for(func() -> bool: return Session.garden.market.count_of("radish") == 6, 5.0),
		"a sale reaches everyone, %d left" % Session.garden.market.count_of("radish"))
	await _seconds(0.7)
	_check(Session.garden.market.count_of("radish") == 6, "and nobody sells from across the garden")
	_check(Session.garden.market.coins > before, "the coins go in the shared purse")
	if _slot == 2:
		Session.trade("recipe", "posy")
	_check(await _wait_for(func() -> bool: return Session.garden.market.picnic.has("posy"), 4.0),
		"a guest can make a picnic for everyone")
	_check(Session.garden.market.count_of("calendula") == 0, "one posy used two calendulas")


## Everyone goes to another garden and home again. One guest asks, and all have to agree.
func _go_travelling(own: Gnome) -> void:
	if _role == "host":
		Session.garden.market.coins = 5000
		Session.trade("garden", "seaside")
	_check(await _wait_for(func() -> bool: return Session.garden.market.gardens.has("seaside"), 4.0), "everyone sees the new way open")
	var plants := Session.garden.plants.size()
	var day := Session.clock.day
	var saved_week := Session.garden.first_days.snapshot()
	var saved_outing := Session.garden.outing.snapshot()
	var saved_project := Session.garden.project.snapshot()
	if _slot == 1:
		# Leave Burdock's bundle by the tunnel before testing a distant request.
		own.stand_at(Vector3(0, 0.1, 0))
	await _seconds(0.7)
	if _slot == 1:
		Session.suggest_trip("seaside")
	await _seconds(0.5)
	_check(Session.trip.is_empty(), "nobody sets out from across the garden")
	if _slot == 1:
		own.stand_at(_at_tunnel())
		await _seconds(0.7)
		Session.suggest_trip("seaside")
	_check(await _wait_for(func() -> bool: return Session.trip.get("to") == "seaside", 5.0), "everyone is asked along")
	await _seconds(0.4)
	_check(Place.here.id == Place.HOME, "and nobody leaves before all agree")
	if _slot != 1:
		Session.answer_trip(true)
	_check(await _wait_for(func() -> bool: return Place.here.id == "seaside", 8.0), "then everyone travels together")
	_check(Session.garden.plants.size() == 3 and Session.clock.day == day, "to a new garden on the same day")
	_check(Session.garden.first_days.toast == "" and not Session.garden.first_days.kit, "week stays home")
	_check(Session.garden.market.picnic.has("posy"), "the picnic follows friends through the Mole Road")
	_check(Session.visits.get("hollow", {}).get("plants") == plants, "while the first one waits")
	_check(await _wait_for(func() -> bool: return Vector2(own.position.x, own.position.z).distance_to(Place.here.map().tunnel_stand) < 3.0, 4.0), "everyone steps out of the round door")
	await _find_together(own)
	await _seconds(0.7)
	if _role == "host":
		Session.suggest_trip(Place.HOME)
		await _seconds(0.3)
		# The host need not wait for the others.
		Session.answer_trip(true)
	_check(await _wait_for(func() -> bool: return Place.here.id == Place.HOME, 8.0), "the host can bring everyone home")
	_check(Session.garden.plants.size() == plants and Session.clock.day == day, "where nothing has changed")
	_check(Session.garden.first_days.snapshot() == saved_week, "perch and toast survive the trip")
	_check(Session.garden.outing.snapshot() == saved_outing, "discovery survives travel without a reroll")
	_check(Session.garden.project.snapshot() == saved_project, "shared project survives travel: %s, was %s" % [Session.garden.project.snapshot(), saved_project])
	await _seconds(0.5)


## Two guests reach for the same find by the sea, and one seed comes of it.
func _find_together(own: Gnome) -> void:
	var market := Session.garden.market
	var finds := Market.LOCAL
	var id := finds.on("seaside", Session.clock.day, market.nights)
	var token := finds.token(id, market.nights)
	_check(Session.outing_clue() != "" and not Session.is_outing_done(), "everyone has something to look for")
	if _slot == 3:
		Session.discover(token, Vector2.ZERO)
		await _seconds(0.3)
	var seeds: int = market.seeds.values().reduce(func(sum: int, count: int) -> int: return sum + count, 0)
	if _slot in [1, 2]:
		# Measure the ground on each side, because the beach slopes.
		own.stand_at(Place.here.map().on_ground(finds.spot(Place.here, id, market.nights) + Vector2(_slot - 1.5, 0)) + Vector3.UP * 0.1)
		# Slower computers look at the clue first.
		await _seconds(2.5)
		Session.discover(token, Vector2.ZERO)
	# The land is large, and five copies of the game may share one computer.
	_check(await _wait_for(func() -> bool: return Session.is_outing_done(), 14.0), "a find is shared")
	market = Session.garden.market
	_check(market.finds.get(id, 0) == 1, "and counts once in everyone's journal")
	_check(market.seeds.values().reduce(func(sum: int, count: int) -> int: return sum + count, 0) == seeds + 1, "with one seed")
	await _open_together(own)


## Two guests open the same gate at the same moment. It costs once and opens for everybody.
func _open_together(own: Gnome) -> void:
	var grounds := Market.GROUNDS
	var place := Place.here
	var price: int = place.land["grounds"]["pools"]["cost"]
	if Session.is_host():
		Session.garden.market.coins += 2 * price
	var purse := Session.garden.market.coins
	if _slot in [1, 2]:
		own.stand_at(place.map().on_ground(grounds.gate(place, "pools") * 0.95) + Vector3.UP * 0.1)
		await _seconds(1.0)
		Session.discover("land/open/pools", Vector2.ZERO)
	_check(await _wait_for(func() -> bool: return grounds.is_open(place, "pools", Session.garden.market), 12.0), "a gate opens for everyone")
	await _seconds(0.5)
	if Session.is_host():
		_check(Session.garden.market.coins == purse - price, "and is paid for once")


func _at_tunnel() -> Vector3:
	return Place.here.map().on_ground(Place.here.map().tunnel_stand) + Vector3.UP * 0.1


## Arrives once the garden is full and expects a friendly refusal.
func _run_extra() -> void:
	# The four who belong here build their garden first, which takes them a while.
	await _seconds(20.0)
	Session.join(ADDRESS, GnomeProfile.create("Fifth", 0), PORT)
	await _wait_for(func() -> bool: return _refusal != "" or Session.is_active(), 10.0)
	_check(_refusal.contains("four gnomes"), "a fifth player is told the garden is full: '%s'" % _refusal)


func _join(profile: Dictionary) -> void:
	# The host may still be starting up.
	for attempt in JOIN_TRIES:
		_refusal = ""
		Session.join(ADDRESS, profile, PORT)
		await _wait_for(func() -> bool: return _refusal != "" or Session.is_active(), 10.0)
		if Session.is_active():
			return
		await _seconds(0.5)
	_check(false, "guest gets in: '%s'" % _refusal)


func _corner(slot: int) -> Vector3:
	return Vector3(-6.0 + 4.0 * slot, 0.0, 3.0)


func _seconds(amount: float) -> void:
	await get_tree().create_timer(amount).timeout


func _wait_for(condition: Callable, seconds: float) -> bool:
	var deadline := Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < deadline:
		if condition.call():
			return true
		await get_tree().process_frame
	return condition.call()


func _check(passed: bool, what: String) -> void:
	if not passed:
		_failures += 1
		printerr("FAILED (%s %d): %s" % [_role, _slot, what])
