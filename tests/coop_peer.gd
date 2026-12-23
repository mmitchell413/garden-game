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
const BED := Layout.FIRST_BED.position * Garden.SLOTS_PER_SQUARE
const FAR_SLOT := BED + Vector2i(11, 5)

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


func _run_player() -> void:
	_world = World.new()
	add_child(_world)
	var profile := GnomeProfile.create("Gnome %d" % _slot, 0, _slot)
	if _role == "host":
		_check(Session.start_host(profile, PORT) == OK, "host opens the garden")
		Session.clock.hour = 15.0
		Session.garden.market.coins = 1000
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
		var slot: int = Session.roster[id]["coat"]
		var gap := _world.gnome(id).position.distance_to(_corner(slot))
		_check(gap < 0.4, "gnome %d stands where they walked, off by %.2f" % [slot, gap])
	_check(await _wait_for(func() -> bool: return _waves.size() == Session.MAX_PLAYERS, 3.0), "everyone's wave arrives, saw %d" % _waves.size())
	_check(Session.weather.garden_seed > 0, "the garden's weather arrives")
	_check(absf(Session.clock.hour - 15.0) < 1.0, "clocks agree, at %.2f" % Session.clock.hour)

	await _garden_together(own)
	await _check_mail(own)
	await _fish_together(own)
	if _role == "host":
		Session.build("beehive", Vector2i(7, 6), Vector2i(7, 6))
		Session.skip_hours(10.0 - Session.clock.hour)
	elif _slot == 1:
		var patch := Place.here.map().nectar[0]
		own.position = Place.here.map().on_ground(patch) + Vector3.UP * 0.1
		await _seconds(0.7)
		Session.swing_net(patch, 0)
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
	var hive := Session.garden.layout.piece_at(PieceKind.Layer.GROUND, Vector2i(7, 6))
	if _slot in [1, 2]:
		own.position = MapData.area_middle(Rect2i(7, 6, 1, 1)) + Vector3(_slot - 1.5, 0.1, 1.2)
	await _seconds(0.6)
	if _role == "guest":
		Session.bottle_honey(hive, Vector2.ZERO)
	_check(await _wait_for(func() -> bool: return Session.garden.market.jars.get("clover", 0) == 1, 4.0),
		"two guests at the same tap share one jar")
	if _role == "guest":
		var map := Place.here.map()
		own.position = map.on_ground(map.festival_stops[_slot - 1]) + Vector3.UP * 0.1
	_check(await _wait_for(func() -> bool: return Session.garden.market.has_plan("bloom_bunny"), 6.0),
		"three guests find a festival prize together")
	await _go_travelling(own)
	if _role == "host":
		_check(await _wait_for(func() -> bool: return Session.roster.size() == 1, 10.0), "leaving guests are noticed")
		await get_tree().process_frame
		_check(_world.find_children("*", "Gnome", true, false).size() == 1, "their gnomes go home")
	else:
		await _seconds(1.0)
	Session.leave()


## Everyone plants a square of their own at the same time, then turns in one after another.
func _garden_together(own: Gnome) -> void:
	# Slower computers may still be checking where everyone stood.
	await _seconds(1.5)
	var plot := BED + Vector2i(_slot * 3, 2)
	own.position = MapData.slot_position(plot, 0.34)
	await _seconds(0.6)
	for tool: Garden.Tool in [Garden.Tool.SHOVEL, Garden.Tool.HOE, Garden.Tool.TROWEL, Garden.Tool.CAN]:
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
	_check(Session.garden.soil[Garden.square_of(FAR_SLOT)]["ground"] == Garden.Ground.ROUGH,
		"nobody can dig from across the garden")

	# Once the host says no, a guest's request changes nothing.
	if _role == "host":
		Session.let_guests(false, true)
	_check(await _wait_for(func() -> bool: return not Session.guests_may_build, 4.0), "everyone hears who may build")
	if _role == "guest":
		Session.build("tap", Vector2i(_slot * 4, 11), Vector2i(_slot * 4, 11))
	await _seconds(0.7)
	_check(Session.garden.layout.pieces.size() == 5, "and guests cannot build after that")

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


func _fish_together(own: Gnome) -> void:
	var map := Place.here.map()
	if _slot in [1, 2]:
		own.position = map.on_ground(map.rod) + Vector3(_slot - 1.5, 0.1, 0)
	await _seconds(0.65)
	if _slot == 1:
		Session.fish(map.rod)
	_check(await _wait_for(func() -> bool: return Session.cork == Session.FloatState.BITE, 6.0),
		"everyone sees a bite on the guest's line")
	if _slot == 2:
		await _seconds(0.35)
		Session.fish(map.rod)
	_check(await _wait_for(func() -> bool: return Session.garden.market.fish_records.size() == 1, 4.0),
		"a friend reels in the catch and everyone gets the journal entry")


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


## One guest sells at the stall, and another tries it from the garden. The purse is shared.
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
	if _slot == 1:
		# From the lawn, so the host should ignore it.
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
	_check(Session.garden.plants.size() == 3 and Session.clock.day == 1, "to a garden with a date of its own")
	_check(Session.garden.market.picnic.has("posy"), "the picnic follows friends through the Mole Road")
	_check(Session.visits.get("hollow", {}).get("plants") == plants, "while the first one waits")
	_check(await _wait_for(func() -> bool: return Vector2(own.position.x, own.position.z).distance_to(Place.here.map().tunnel_stand) < 3.0, 4.0), "everyone steps out of the round door")
	await _seconds(0.7)
	if _role == "host":
		Session.suggest_trip(Place.HOME)
		await _seconds(0.3)
		# The host need not wait for the others.
		Session.answer_trip(true)
	_check(await _wait_for(func() -> bool: return Place.here.id == Place.HOME, 8.0), "the host can bring everyone home")
	_check(Session.garden.plants.size() == plants and Session.clock.day == day, "where nothing has changed")
	await _seconds(0.5)


func _at_tunnel() -> Vector3:
	return Place.here.map().on_ground(Place.here.map().tunnel_stand) + Vector3.UP * 0.1


## Arrives once the garden is full and expects a friendly refusal.
func _run_extra() -> void:
	await _seconds(6.0)
	Session.join(ADDRESS, GnomeProfile.create("Fifth", 0, 0), PORT)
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
