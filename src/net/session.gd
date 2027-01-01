extends Node
## Everything that crosses the network. Autoloaded as Session.
##
## The host owns the garden. Guests send requests to the host, the host checks them, and
## the result goes out to everyone. Solo play is a host with no guests, so game code never
## needs a separate single-player path. Each gnome's own movement is the one exception:
## players steer locally so walking feels instant, and the host only checks and relays it.

signal joined
signal join_failed(reason: String)
signal ended(reason: String)
signal roster_changed
signal pose_received(id: int, pose: Dictionary)
signal line_cast(id: int)
signal wave_received(id: int)
## Where the companions are and what they do, from the host.
signal pet_moved(id: String, state: Dictionary)
signal pet_stroked(id: String, by: int)
## A new morning, after the night's growth.
signal day_started(day: int, notes: Array[String])
## The whole garden was replaced, or only the parts in the patch changed.
signal garden_replaced
signal garden_changed(patch: Dictionary)
signal tool_used(id: int, tool: Garden.Tool, spot: Vector2)
## A line for this player alone, such as what they just picked.
signal told(text: String)
signal save_failed(error: Error)
signal sleepers_changed
signal seats_changed
signal permissions_changed
## Someone suggested a trip to another garden, someone answered, or it was called off.
signal trip_changed
## Everyone agreed. The garden changes TRIP_CURTAIN seconds later.
signal setting_out(place: Place)
## The group is somewhere else, and "garden", "weather" and "clock" belong to that place.
signal place_changed
signal arrived(place: Place)

enum Mode { NONE, SOLO, HOST, GUEST }

const MAX_PLAYERS := 4
const DEFAULT_PORT := 24560
## A stranger who connects and says nothing is shown out after this long.
const ENTRY_SECONDS := 10.0
## Strangers from one address who may stand at the door at once.
const MOST_WAITING := 2
## After this many wrong codes the door stays shut for a moment, so codes cannot be guessed.
const WRONG_CODES := 8
const SHUT_MSEC := 5000
## Time for the reason to arrive before a stranger is shown out.
const GOODBYE_SECONDS := 0.5
## Raise this whenever a message changes, so mismatched versions refuse politely.
const PROTOCOL := 75
const STORIES := preload("res://src/garden/neighbor_stories.gd")
const AWAY := preload("res://src/garden/away_growth.gd")
const DUET_WINDOW := 12.0
var _ringer := 0
var _echo_left := 0.0
# Flight is transient. Only the opened packet belongs in a save.
var trail_leader := 0
var trail_step := 0
var _host_feet := Vector2.INF
var _host_stand := Vector3.INF
var _departure_pending := false
const HOST_ID := 1
const NO_SEAT := Vector2i.ZERO
## How far a gnome can be from the seat it asks for.
const SEAT_REACH := 2.4
## A door_key that lets in friends who come by address, without a code.
const OPEN_DOOR := -1
const JOIN_TIMEOUT := 8.0
const CLOCK_SYNC_INTERVAL := 1.0
## Clock differences larger than this (in game hours) snap instead of easing.
const CLOCK_SNAP_HOURS := 0.25
const POSE_CHANNEL := 1
const PET_CHANNEL := 2
const WORLD_LIMIT := 80.0
const AUTOSAVE_SECONDS := 60.0
## The host allows guests this much further than their own reach, because their last known
## position is always a moment old.
const REACH_ALLOWANCE := 2.0
const TOOL_INTERVAL_MSEC := 100
## Building works from anywhere near the lawn.
const BUILD_REACH := 40.0
## Rain soaks in by steps of at least this much moisture, to keep messages few.
const RAIN_STEP := 0.05
## A suggestion to travel is dropped when someone has not answered by then.
const TRIP_PATIENCE := 60.0
## Time for everyone's curtain to close before the garden changes.
const TRIP_CURTAIN := 1.2
const NO_ANSWER := "No answer. Check the code or address, and that your friend's garden is still open."

var mode := Mode.NONE
var clock := DayClock.new()
## Peer id -> profile, only for players who have been let in.
var roster: Dictionary[int, Dictionary] = {}
var garden := Garden.new()
var weather := Weather.new()
## Players who have gone to bed. The night starts once everyone has.
var sleepers: Dictionary[int, bool] = {}
## The four-legged companions by name, as Pet.state() describes them. Missing before they have shown up.
var pets: Dictionary[String, Dictionary] = {}
## Only the host's world chooses where a companion can settle.
var companion_spot: Callable
## Player -> the piece and which of its seats they sit on.
var seated: Dictionary[int, Vector2i] = {}
## Like occupied seats, games in progress belong to this visit.
var lanes: Dictionary[int, Skittles] = {}
var games: Dictionary[int, Minigame] = {}
## The local player's aim, for game previews. Never sent as a pose.
var aiming := Vector2i.ZERO
## Whether friends may place, move and take back what is built. The host decides.
var guests_may_build := true
## Whether friends may buy, sell and hand things over at the market.
var guests_may_trade := true
## Time waits while a gnome who is alone stands talking at a stall.
var is_talking := false
## The other gardens the group has been to, each with "plants", "ready" and "find".
var visits: Dictionary[String, Dictionary] = {}
## The trip being talked over: "to", "by" and "agreed" (player -> true). Empty when there is none.
var trip := {}

## Opens the way for friends from the internet.
var doorway := Doorway.new()
## Host only: what an invite code from the internet has to match. 0 while closed.
var door_key := 0

var _join_time_left := 0.0
var _clock_sync_left := 0.0
var _own_profile := {}
var _own_key := 0
var _wrong_codes := 0
var _shut_until := 0
var _save_path := ""
var _save_revision := {}
var garden_status := GardenStore.SlotStatus.EMPTY
var _autosave_left := AUTOSAVE_SECONDS
enum FloatState { IDLE, WAITING, BITE }
var cork := FloatState.IDLE
var angler := 0
var _fish_left := 0.0
## Players facing the spot with a rod in hand, as seen by the host.
var _rods: Dictionary[int, bool] = {}
## Host only: where each guest was last seen, and when they last used a tool.
var _places: Dictionary[int, Vector3] = {}
var _last_use: Dictionary[int, int] = {}
## Host only: place id -> the "garden" and "weather" there. The clock is the same everywhere.
var _others: Dictionary[String, Dictionary] = {}
var _trip_left := 0.0
var _curtain_left := 0.0


func _ready() -> void:
	garden_changed.connect(_file_notes)
	garden_replaced.connect(func() -> void:
		aiming = Vector2i.ZERO
		lanes.clear()
		games.clear())
	multiplayer.connected_to_server.connect(_on_connected_to_host)
	multiplayer.connection_failed.connect(_fail_join.bind(NO_ANSWER))
	multiplayer.server_disconnected.connect(_on_host_left)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.peer_connected.connect(_expect_entry)
	add_child(doorway)
	Variety.names = func() -> Dictionary: return garden.market.names
	# Guests talk only to the host.
	(multiplayer as SceneMultiplayer).server_relay = false


func _process(delta: float) -> void:
	if _join_time_left > 0.0:
		_join_time_left -= delta
		if _join_time_left <= 0.0:
			_fail_join(NO_ANSWER)
	if mode == Mode.NONE:
		return
	if not is_host():
		# Guests keep time between updates but wait for the host to start a new day.
		clock.hour = minf(clock.hour + DayClock.hours_in(delta, garden.market.gardens.size()), DayClock.DAY_END_HOUR)
		return
	_echo_left = maxf(0.0, _echo_left - delta)
	if _curtain_left > 0.0:
		_curtain_left -= delta
		if _curtain_left <= 0.0:
			_travel()
		return
	if _trip_left > 0.0:
		_trip_left -= delta
		if _trip_left <= 0.0:
			_call_off_trip("Not everyone was ready to travel, so you stay for now.")
	if mode == Mode.SOLO and is_talking:
		return
	_tick_fishing(delta)
	if clock.advance(delta, garden.market.gardens.size()):
		_start_new_day()
	_let_it_rain()
	_autosave_left -= delta
	if _autosave_left <= 0.0:
		save_garden()
	_clock_sync_left -= delta
	if _clock_sync_left <= 0.0:
		_send_clock()


func is_active() -> bool:
	return mode != Mode.NONE


func is_host() -> bool:
	return mode == Mode.SOLO or mode == Mode.HOST


func own_id() -> int:
	return multiplayer.get_unique_id()


func today() -> DayWeather:
	return weather.on(clock.day)


func snow_depth() -> float:
	return weather.snow_depth(clock.day, clock.hour)


## The snow that will cover plants when tonight's frost comes.
func snow_tonight() -> float:
	return weather.snow_depth(clock.day, DayClock.DAY_END_HOUR)


func start_solo(profile: Dictionary) -> void:
	_reset()
	mode = Mode.SOLO
	weather = Weather.new(Weather.new_seed())
	roster[HOST_ID] = GnomeProfile.sanitize(profile)
	_scatter_nodes()


func start_host(profile: Dictionary, port := DEFAULT_PORT) -> Error:
	_reset()
	var peer := ENetMultiplayerPeer.new()
	# Spare connections let the host tell a fifth player the garden is full.
	var error := peer.create_server(port, MAX_PLAYERS * 2)
	if error != OK:
		return error
	multiplayer.multiplayer_peer = peer
	mode = Mode.HOST
	guests_may_build = Settings.guests_may_build
	guests_may_trade = Settings.guests_may_trade
	weather = Weather.new(Weather.new_seed())
	roster[HOST_ID] = GnomeProfile.sanitize(profile)
	_scatter_nodes()
	return OK


## Lets friends into the garden you are already in.
func open_to_friends(port := DEFAULT_PORT) -> Error:
	var peer := ENetMultiplayerPeer.new()
	var error := peer.create_server(port, MAX_PLAYERS * 2)
	if error != OK:
		return error
	multiplayer.multiplayer_peer = peer
	mode = Mode.HOST
	guests_may_build = Settings.guests_may_build
	guests_may_trade = Settings.guests_may_trade
	return OK


## Friends already here stay. The code stops working.
func stop_inviting() -> void:
	door_key = 0
	doorway.shut()


func join(address: String, profile: Dictionary, port := DEFAULT_PORT, key := 0) -> Error:
	_reset()
	_own_key = key
	var peer := ENetMultiplayerPeer.new()
	var error := peer.create_client(address, port)
	if error != OK:
		return error
	_own_profile = GnomeProfile.sanitize(profile)
	multiplayer.multiplayer_peer = peer
	_join_time_left = JOIN_TIMEOUT
	return OK


## A successful final write or an explicit discard has already settled the save.
func leave(save := true) -> void:
	_reset(save)


## Shares where this player's gnome is. Called often, so lost updates are fine.
func send_pose(pose: Dictionary) -> void:
	if is_host() and is_active():
		_host_stand = pose.position
		_host_feet = Vector2(pose.position.x, pose.position.z)
		_track_rod(own_id(), pose)
		_check_trails(own_id(), pose.position)
	match mode:
		Mode.HOST:
			_relay_pose_to_guests(HOST_ID, pose)
		Mode.GUEST:
			_submit_pose.rpc_id(HOST_ID, pose)


## Changes how this player looks, for everyone. Takes only the parts of the profile that change,
## so quick choices on a slow connection never undo each other. The name stays.
func change_look(changes: Dictionary) -> void:
	if is_host():
		_apply_look(own_id(), changes)
	elif mode == Mode.GUEST:
		_request_look.rpc_id(HOST_ID, changes)


## Whether a friend has this hat on.
func is_hat_taken(hat: int) -> bool:
	return not Garment.is_bare(hat) and roster.keys().any(func(id: int) -> bool: return id != own_id() and roster[id]["hat"] == hat)


func send_wave() -> void:
	if is_host():
		_spread_wave(own_id())
	elif mode == Mode.GUEST:
		_request_wave.rpc_id(HOST_ID)


func command_companion(id: String, order: String) -> void:
	if is_host():
		_command_companion(own_id(), id, order)
	elif mode == Mode.GUEST:
		_request_companion.rpc_id(HOST_ID, id, order)


@rpc("any_peer", "call_remote", "reliable")
func _request_companion(id: String, order: String) -> void:
	var by := multiplayer.get_remote_sender_id()
	if mode == Mode.HOST and roster.has(by) and not _is_hurrying(by):
		_command_companion(by, id, order)


func _command_companion(by: int, id: String, order: String) -> void:
	var market := garden.market
	if sleepers.has(by) or _curtain_left > 0.0 or not market.has_companion(id) or order == market.companion_mode(id):
		return
	match order:
		"follow":
			market.companions.erase(id)
		"stay":
			if market.companion_mode(id) != "follow" or not companion_spot.is_valid():
				return
			var spot: Vector3 = companion_spot.call(id)
			if not spot.is_finite():
				return
			market.companions[id] = {"mode": "stay", "place": Place.here.id, "spot": spot}
		"away":
			market.companions[id] = {"mode": "away"}
		"help":
			if not market.choose_helper(id):
				return
			_spread_patch({"market": market.to_dictionary(), "companion": id, "by": by})
			for other: int in roster:
				if other != by:
					_say_to(other, "%s asked %s to help%s." % [roster[by]["name"], Market.COMPANIONS[id], "" if market.helper() == id else " tomorrow"])
			save_garden()
			return
		_:
			return
	if id == "clover" and trail_leader:
		_move_trail(0, 0)
	_spread_patch({"companions": market.companions.duplicate(true), "companion": id, "by": by})
	save_garden()


## Host only: passes on where an animal is. One who stays put is mentioned less often.
func share_pet(id: String, state: Dictionary) -> void:
	var arriving := not pets.has(id)
	pets[id] = state
	if mode == Mode.HOST:
		for guest in _guest_ids():
			if arriving:
				_introduce_pet.rpc_id(guest, id, state)
			else:
				_receive_pet.rpc_id(guest, id, state)


func stroke_pet(id: String) -> void:
	if is_host():
		_stroke_pet(id, own_id())
	elif mode == Mode.GUEST:
		_request_stroke.rpc_id(HOST_ID, id)


func _stroke_pet(id: String, by: int) -> void:
	if not pets.has(id) or sleepers.has(by) or _curtain_left > 0.0:
		return
	pet_stroked.emit(id, by)
	for guest in _guest_ids():
		_receive_stroke.rpc_id(guest, id, by)
	var market := garden.market
	if market.greeted.has(id) and market.last_petted == id:
		return
	market.last_petted = id
	var news := market.befriend(id)
	_spread_patch({"market": market.to_dictionary(), "clover": news})
	save_garden()


## Where a companion waits to be met in this garden: Junior at the gate, Pebble under her leaf,
## Hazel on the old stump, Puddle on her pond. Vector2.INF when it is not here.
func meeting_spot(id: String) -> Vector2:
	if garden.market.has_companion(id):
		return Vector2.INF
	if id == "zen" and Place.here.id == Place.HOME and garden.market.pickings > 0:
		return Market.ZEN_SPOT
	if id == "junior" and Place.here.id == Place.HOME and clock.day >= Market.JUNIOR_DAY:
		return Market.JUNIOR_SPOT
	if id == "pebble" and Place.here.id == Market.PEBBLE_PLACE and garden.market.prairie_picks >= Market.PEBBLE_PICKS:
		return Market.PEBBLE_SPOT
	if id == "hazel" and Place.here.id == Market.HAZEL_PLACE and garden.market.cones_left:
		return Market.HAZEL_SPOT
	if id == "puddle" and Place.here.id == Market.PUDDLE_PLACE and garden.market.is_duck_waiting():
		return Place.here.map().duck_spot()
	return Vector2.INF


## The host's animals found something for whoever they are with. Except for a gift, this makes it their day.
func pet_helped(id: String, friend: int, words: String, gift := false) -> void:
	var market := garden.market
	if not is_host() or market.helper() != id:
		return
	if not gift:
		market.helped = id
	else:
		var brought := market.bring_material(Place.here.id)
		words = words % [brought.count, RawMaterial.find(brought.kind).title]
	_spread_patch({"market": market.to_dictionary()})
	_say_to(friend, words)
	save_garden()


## A companion hints at something for whoever it is with. That is not their help for the day yet.
func pet_noticed(id: String, friend: int, words: String) -> void:
	if is_host() and garden.market.helper() == id:
		_say_to(friend, words)


## What Puddle senses in this pond today: a "new" kind of fish, one "bigger" than before, or "".
func fish_sense() -> String:
	var market := garden.market
	if garden.fished_on == clock.day:
		return ""
	var shown := market.fish_shown(Place.here.id, clock.day)
	if shown != "":
		return shown
	var is_best := market.bond("puddle") >= Market.BEST
	if not has_fish_point() and (not is_best or market.has_stirred_pond(clock.day)):
		return ""
	if not Market.FISH.unmet(market.fish_records, clock.day).is_empty():
		return "new"
	return "bigger" if is_best and not Market.FISH.outgrown(market.fish_records, clock.day).is_empty() else ""


## She has reached the fish. Whoever casts there today catches it.
func show_fish(friend: int) -> void:
	var kind := fish_sense()
	if not is_host() or kind == "":
		return
	var market := garden.market
	if market.fish_shown(Place.here.id, clock.day) == "":
		market.fish_found[Place.here.id] = {"day": clock.day, "kind": kind, "quiet": not has_fish_point()}
	pet_helped("puddle", friend, "Puddle has found a fish %s!\nCast your line beside her." % ("you've never caught" if kind == "new" else "bigger than your record"))


@rpc("any_peer", "call_remote", "reliable")
func _request_stroke(id: String) -> void:
	var by := multiplayer.get_remote_sender_id()
	if mode != Mode.HOST or not _places.has(by) or _is_hurrying(by) or not pets.has(id):
		return
	if _places[by].distance_to(pets[id].position) < Pet.REACH + REACH_ALLOWANCE:
		_stroke_pet(id, by)


## Preview control for looking at the light. Only the host can move time.
func skip_hours(hours: float) -> void:
	if not is_host():
		return
	if clock.advance_hours(hours):
		_start_new_day()
	_send_clock()


## Opens the garden saved at this path, or keeps the new one there if nothing is saved yet.
## A blocked slot stays untouched, even if the session closes or an autosave fires.
func keep_garden_at(path: String) -> bool:
	var slot := GardenStore.load_slot(path)
	garden_status = slot.status
	if garden_status in [GardenStore.SlotStatus.NEWER, GardenStore.SlotStatus.UNREADABLE]:
		_save_path = ""
		_save_revision = {}
		return false
	_save_path = path
	_save_revision = slot.revision
	var saved: Dictionary = slot.saved
	if saved.is_empty():
		return true
	show_saved(saved)
	if garden_status == GardenStore.SlotStatus.RECOVERED:
		told.emit.call_deferred("We opened your backup from %s. Your most recent changes may be missing." % GardenCalendar.label(clock.day))
	elif saved["caught_up"]:
		told.emit.call_deferred("All your gardens now share one calendar, so it is %s everywhere. If it is colder than you remember, tender plants may need a cover." % GardenCalendar.label(clock.day))
	return true


## Goes to the garden that was saved, as GardenStore.open returns it.
func show_saved(saved: Dictionary) -> void:
	_others.assign(saved["others"])
	for left: Dictionary in _others.values() + [saved]:
		var kept: Garden = left["garden"]
		# Whoever planted or built these, they are the host's to look after now.
		for id in kept.layout.pieces:
			kept.layout.pieces[id]["by"] = HOST_ID
		for id in kept.plants:
			kept.plants[id]["by"] = HOST_ID
		for wall in kept.walls:
			kept.walls[wall]["by"] = HOST_ID
		kept.current_day = saved["day"]
	clock.day = saved["day"]
	clock.hour = saved["hour"]
	_stand_in(saved["place"], saved["garden"], saved["weather"])
	if _others.has(Place.HOME):
		_select_outing(_others[Place.HOME]["garden"], _others[Place.HOME]["weather"])
	_sum_up_others()
	garden_replaced.emit()


## Makes this the garden everyone is in.
func _stand_in(place: Place, its_garden: Garden, its_weather: Weather) -> void:
	_clear_trail()
	_rods.clear()
	_sync_float(FloatState.IDLE, 0)
	_host_feet = Vector2.INF
	_host_stand = Vector3.INF
	_echo_left = 0.0
	garden = its_garden
	weather = its_weather
	if is_host() and place.id == Place.HOME:
		_select_outing(garden, weather)
	if place != Place.here:
		Place.here = place
		place_changed.emit()
	if is_host():
		_scatter_nodes()


## A garden gets new resource nodes on each day somebody comes, and keeps them while everyone is away.
func _scatter_nodes() -> void:
	if garden.wilds.day != clock.day:
		garden.wilds.scatter(Place.here.map(), clock.day, weather.garden_seed, Market.GROUNDS.drift(Place.here, weather, clock.day), garden.layout.decorated())


func _select_outing(hollow: Garden, its_weather: Weather) -> void:
	hollow.project.morning(clock.day)
	hollow.outing.choose(its_weather.on(clock.day), its_weather.garden_seed, garden.market, hollow.first_days.perch != "", clock.hour)


## What there is to find here today.
func outing_clue() -> String:
	if Place.here.id != Place.HOME:
		return Market.LOCAL.clue(Place.here, clock.day, garden.market)
	if clock.day < garden.outing.START or garden.outing.day != clock.day:
		return ""
	return garden.outing.clue(clock.hour, garden.market, garden.first_days.perch)


func is_outing_done() -> bool:
	return garden.outing.done if Place.here.id == Place.HOME else Market.LOCAL.is_found(garden.market, Place.here.id)


## One sleep brings the new morning to every garden.
func _wake_others() -> void:
	for id in _others:
		var left: Dictionary = _others[id]
		AWAY.grow(left["garden"], left["weather"].on(clock.day - 1), left["weather"].on(clock.day), garden.market.left_on.get(id, -1) == garden.market.nights - 1)
		if id == Place.HOME:
			_select_outing(left["garden"], left["weather"])


func _find_in(id: String, its_garden: Garden) -> String:
	if id != Place.HOME:
		return Market.LOCAL.news(Place.find(id), clock.day, garden.market)
	return its_garden.outing.clue(clock.hour, garden.market, its_garden.first_days.perch) if its_garden.outing.day == clock.day else ""


func _sum_up_others() -> void:
	visits.clear()
	garden.growing_elsewhere.clear()
	for id in _others:
		var left: Garden = _others[id]["garden"]
		var ready := left.plants.keys().filter(func(plant: int) -> bool: return left.is_ready(plant))
		visits[id] = {"plants": left.plants.size(), "ready": ready.size(), "find": _find_in(id, left)}
		garden.growing_elsewhere.append_array(left.nearly_ready())


## Guests and gardens without a local save have nothing to write.
func save_garden() -> Error:
	_autosave_left = AUTOSAVE_SECONDS
	if _save_path == "" or not is_host():
		return OK
	var error := GardenStore.save(_save_path, garden, clock, weather, Place.here, _others, _save_revision)
	if error != OK:
		push_warning("Could not save the garden: %s" % error_string(error))
		save_failed.emit(error)
	return error


## Another window has changed this garden. Keep both versions by committing
## ours to an unused slot, then redirect all future autosaves to that slot.
func save_as_new_slot(base := GardenStore.DEFAULT_PATH) -> int:
	if not is_host() or _save_path == "":
		save_failed.emit(ERR_UNCONFIGURED)
		return 0
	var occupied := GardenStore.slots(base)
	var slot := 1
	while true:
		var path := GardenStore.slot_path(slot, base)
		if path == _save_path or occupied.has(slot):
			slot += 1
			continue
		var revision := {}
		var error := GardenStore.save(path, garden, clock, weather, Place.here, _others, revision, true)
		if error == ERR_ALREADY_EXISTS:
			# Somebody took this slot after we listed the gardens.
			slot += 1
			continue
		if error != OK:
			save_failed.emit(error)
			return 0
		_save_path = path
		_save_revision = revision
		garden_status = GardenStore.SlotStatus.READY
		_autosave_left = AUTOSAVE_SECONDS
		return slot
	return 0


## Writes the garden as it is now to any file. A guest's copy has only the garden they are in.
func save_copy(path: String) -> Error:
	return GardenStore.save(path, garden, clock, weather, Place.here, _others)


## "count" is how many holes to dig at once.
func use_tool(tool: Garden.Tool, spot: Vector2, seed_id := "", count := 1) -> void:
	if is_host():
		_apply_tool(own_id(), tool, spot, seed_id, count)
	elif mode == Mode.GUEST:
		_request_tool.rpc_id(HOST_ID, tool, spot, seed_id, count)


## Guests can dig up finished plants and the ones they planted this visit. The rest are the
## host's to decide on.
func may_dig_up(player: int, plant: int) -> bool:
	return (player == HOST_ID or plant == 0 or garden.plants[plant]["by"] == player
		or garden.stage_of(plant) == Garden.Stage.SPENT)


func let_guests(may_build_now: bool, may_trade_now: bool) -> void:
	if not is_host() or (guests_may_build == may_build_now and guests_may_trade == may_trade_now):
		return
	guests_may_build = may_build_now
	guests_may_trade = may_trade_now
	permissions_changed.emit()
	for id in _guest_ids():
		_sync_permissions.rpc_id(id, guests_may_build, guests_may_trade)


func may_trade(player: int) -> bool:
	return player == HOST_ID or guests_may_trade


func _check_trails(id: int, at: Vector3) -> void:
	if sleepers.has(id) or _curtain_left > 0.0:
		return
	var feet := Vector2(at.x, at.z)
	if id == trail_leader:
		var route: Array = garden.first_days.ROUTE
		var distance := feet.distance_to(route[trail_step])
		if distance > 6.0:
			_move_trail(0, 0)
		elif distance < 1.65 and trail_step < route.size() - 1:
			_move_trail(id, trail_step + 1)
	var patch: Dictionary = {}
	if Place.here.id == Place.HOME and garden.outing.day == clock.day:
		patch = garden.outing.trail(feet, Place.here.map(), garden.market, clock.hour)
	patch.merge(garden.gather_light(feet, Place.here.map(), clock.hour))
	if patch.is_empty() and Place.here.id == Place.HOME and clock.day == 4:
		patch = garden.first_days.watch_pond(clock.day, feet, Place.here.map())
	if patch.is_empty() and GardenCalendar.festival_open(garden.current_day):
		patch = garden.visit_festival(feet, Place.here.map())
	if not patch.is_empty():
		_spread_patch(patch)
		save_garden()


func _clear_trail() -> void:
	trail_leader = 0
	trail_step = 0


@rpc("authority", "call_remote", "reliable")
func _receive_trail(id: int, step: int) -> void:
	trail_leader = id
	trail_step = step


func _move_trail(id: int, step: int) -> void:
	_receive_trail(id, step)
	for guest in _guest_ids():
		_receive_trail.rpc_id(guest, id, step)


func discover(action: String, feet: Vector2, shears := false) -> void:
	if is_host():
		_discover(own_id(), action, clock.day, feet, shears)
	elif mode == Mode.GUEST:
		_request_discovery.rpc_id(HOST_ID, action, clock.day, shears)


@rpc("any_peer", "call_remote", "reliable")
func _request_discovery(action: String, day: int, shears: bool) -> void:
	var id := multiplayer.get_remote_sender_id()
	if mode == Mode.HOST and _places.has(id) and not _is_hurrying(id):
		_discover(id, action, day, _flat(id), shears)


func _discover(id: int, action: String, day: int, feet: Vector2, shears: bool) -> void:
	if day != clock.day or sleepers.has(id) or _curtain_left > 0.0:
		return
	if action == "stump":
		if Place.here.id == Market.HAZEL_PLACE and feet.distance_to(Market.HAZEL_SPOT) <= OldStump.REACH and garden.market.leave_cones():
			_spread_patch({"market": garden.market.to_dictionary(), "stump": id})
			save_garden()
		return
	if Place.here.id != Place.HOME or action.begins_with("land/"):
		var found: Dictionary
		if action.begins_with("land/"):
			found = Market.GROUNDS.act(action, Place.here, day, clock.hour, garden.market, feet, may_trade(id))
			if found.is_empty() and action.begins_with("land/open/") and not may_trade(id):
				_say_to(id, "Only the host can spend coins in this garden for now.")
		else:
			found = Market.LOCAL.look(action, Place.here, day, garden.market, feet)
		if found.has("say"):
			# Words for one player alone, sometimes with a small change for everyone.
			_say_to(id, found["say"])
			found.erase("say")
			_spread_patch(found)
		elif not found.is_empty():
			_spread_patch(found)
			_pass_on_news()
			save_garden()
		return
	var first := garden.first_days
	if action in ["lead", "call"] and garden.market.companion_mode("clover") != "follow":
		return
	if action == "lead":
		if not trail_leader and garden.market.clover_days > 0 and first.nearby(day, feet, true) == action:
			_move_trail(id, 1)
		return
	var patch: Dictionary
	if action.begins_with("project/"):
		patch = garden.project.act(action, feet, Place.here.map(), day, clock.hour)
	elif action.begins_with("outing/") and garden.outing.day == day:
		patch = garden.outing.interact(action, feet, Place.here.map(), first, garden.market, clock.hour)
	elif action in first.TOASTS or action.begins_with("bring/"):
		patch = first.tea(action, day, feet, garden.market, may_trade(id))
	else:
		patch = first.take(action, day, feet, garden.market, shears)
	if patch.is_empty():
		return
	_add_lesson(patch)
	if action == "lift":
		_move_trail(0, 0)
	_spread_patch(patch)
	if patch.has("first_days") or patch.has("outing") or patch.has("project"):
		save_garden()



func story_action(who: String, stage: int, feet: Vector2) -> void:
	if is_host():
		_story_action(own_id(), who, stage, feet)
	elif mode == Mode.GUEST:
		_request_story.rpc_id(HOST_ID, who, stage)


@rpc("any_peer", "call_remote", "reliable")
func _request_story(who: String, stage: int) -> void:
	var id := multiplayer.get_remote_sender_id()
	if mode == Mode.HOST and _places.has(id) and not _is_hurrying(id):
		_story_action(id, who, stage, _flat(id))


func _pass_on_news() -> void:
	if garden.market.unheard == "":
		return
	for id: int in roster:
		_say_to(id, garden.market.unheard)
	garden.market.unheard = ""
	save_garden()


func _story_action(id: int, who: String, stage: int, feet: Vector2) -> void:
	if sleepers.has(id) or _curtain_left > 0.0:
		return
	var map := Place.here.map()
	var patch: Dictionary
	if who == "bell":
		if feet.distance_to(map.botanical) > STORIES.REACH:
			return
		var duet := _echo_left > 0.0 and id != _ringer
		_echo_left = 0.0 if duet else DUET_WINDOW
		_ringer = id
		patch = {"chime": id, "duet": duet}
		if duet and garden.market.duet_night != garden.market.nights:
			garden.market.duet_night = garden.market.nights
			garden.market.compost += 2
			patch.market = garden.market.to_dictionary()
	else:
		patch = STORIES.advance(garden.market, who, stage, feet, map)
		_add_lesson(patch)
	_spread_patch(patch)
	if patch.has("market"):
		save_garden()


## Wren's flag messages. See WindSignal.act.
func send_signal(what: String, feet: Vector2) -> void:
	if is_host():
		_send_signal(what, feet)
	elif mode == Mode.GUEST:
		_request_signal.rpc_id(HOST_ID, what)


func _send_signal(what: String, feet: Vector2) -> void:
	var was: String = garden.market.folk.first_flag
	var patch := WindSignal.act(garden.market, what, feet, Place.here.map())
	if patch.is_empty():
		return
	if was == "" and patch.has("flag") and garden.market.friendship("wren") == Neighbor.FRIEND_AFTER:
		patch["lesson"] = "Wren: “%s”" % garden.market.lesson_from("wren")
	_spread_patch(patch)
	save_garden()


@rpc("any_peer", "call_remote", "reliable")
func _request_signal(what: String) -> void:
	var id := multiplayer.get_remote_sender_id()
	if mode == Mode.HOST and _places.has(id) and not _is_hurrying(id):
		_send_signal(what, _flat(id))


## A winter evening in the cottage. "what" is "light", "kettle" or "pour" with the hearth, "sow", "water",
## "pick" or "clear" with the pot, "circle" with a plant from the catalog, or "tale". See WinterEvening.
func homely(what: String, which := "") -> void:
	if is_host():
		_homely(own_id(), what, which)
	elif mode == Mode.GUEST:
		_request_homely.rpc_id(HOST_ID, what, which)


func _homely(id: int, what: String, which: String) -> void:
	if sleepers.has(id) or _curtain_left > 0.0:
		return
	var folk := garden.market.folk
	var patch: Dictionary
	match what:
		"circle":
			patch = WinterEvening.circle(folk, which, clock.day)
		"tale":
			patch = WinterEvening.hear_tale(garden.market, Place.here.id, clock.day, clock.hour)
			_add_lesson(patch)
		"light", "kettle", "pour":
			patch = WinterEvening.act(garden, Place.here.id, which.to_int(), clock.day, clock.hour, id, what, weather, seated.values())
		_:
			patch = WinterEvening.tend(garden.market, which.to_int(), what, clock.day)
	if not patch.is_empty():
		patch["by"] = id
		_spread_patch(patch)
		save_garden()


@rpc("any_peer", "call_remote", "reliable")
func _request_homely(what: String, which: String) -> void:
	var id := multiplayer.get_remote_sender_id()
	if mode != Mode.HOST or not _places.has(id) or _is_hurrying(id):
		return
	if what != "circle" and (_places[id].y > -20.0 or MapData.resident_at(_places[id].y) != ""):
		return
	_homely(id, what, which.left(40))


## Rings in a festival evening ("begin"), or brings something to it. See FestivalEvening.
func celebrate(what: String, feet: Vector2) -> void:
	if is_host():
		_celebrate(own_id(), what, feet)
	elif mode == Mode.GUEST:
		_request_celebration.rpc_id(HOST_ID, what)


func _celebrate(id: int, what: String, feet: Vector2) -> void:
	if sleepers.has(id) or _curtain_left > 0.0:
		return
	var patch: Dictionary
	if what == "begin":
		if feet.distance_to(Place.here.map().botanical) > STORIES.REACH + REACH_ALLOWANCE:
			return
		patch = FestivalEvening.begin(garden.market, Place.here, clock.day, clock.hour)
	else:
		patch = FestivalEvening.add(garden.market, Place.here, clock.day, id, roster[id]["name"], what, feet)
	if not patch.is_empty():
		_spread_patch(patch)
		save_garden()


@rpc("any_peer", "call_remote", "reliable")
func _request_celebration(what: String) -> void:
	var id := multiplayer.get_remote_sender_id()
	if mode == Mode.HOST and _places.has(id) and not _is_hurrying(id):
		_celebrate(id, what, _flat(id))


## Remembers what a neighbor said, so that nobody hears it again for a while.
func hear(who: String, key: int) -> void:
	if is_host():
		_hear(who, key)
	elif mode == Mode.GUEST:
		_request_hear.rpc_id(HOST_ID, who, key)


func _hear(who: String, key: int) -> void:
	if Neighbor.find(who):
		garden.market.folk.note(who, key, garden.market.nights)
		_spread_patch({"folk": garden.market.folk.to_dictionary()})


@rpc("any_peer", "call_remote", "reliable")
func _request_hear(who: String, key: int) -> void:
	if mode == Mode.HOST and _places.has(multiplayer.get_remote_sender_id()):
		_hear(who, key)


## A project or a keepsake can make old friends as well as a favor, and then there is something to learn.
func _add_lesson(patch: Dictionary) -> void:
	var who := ""
	if patch.get("chapter") == STORIES.RESTORED:
		who = patch.story
	elif patch.get("find") == "project" and patch.has("finished"):
		who = patch.finished
	elif patch.has("tale"):
		who = patch.tale
	if who != "" and garden.market.friendship(who) == Neighbor.FRIEND_AFTER:
		patch["lesson"] = "%s: “%s”" % [Neighbor.find(who).title, garden.market.lesson_from(who)]


func bottle_honey(hive: int, feet: Vector2) -> void:
	if is_host():
		_bottle(own_id(), hive, feet)
	elif mode == Mode.GUEST:
		_request_honey.rpc_id(HOST_ID, hive)


@rpc("any_peer", "call_remote", "reliable")
func _request_honey(hive: int) -> void:
	var id := multiplayer.get_remote_sender_id()
	if mode == Mode.HOST and _places.has(id) and not _is_hurrying(id):
		_bottle(id, hive, _flat(id))


func _bottle(id: int, hive: int, feet: Vector2) -> void:
	if sleepers.has(id) or _curtain_left > 0.0:
		return
	var patch := garden.bottle_honey(hive, feet)
	if not patch.is_empty():
		_spread_patch(patch)
		save_garden()


## Brushes the flowers of a plant, to pollinate it by hand or cross it with the plant whose pollen is on the brush.
func brush(plant: int, from := 0) -> void:
	if is_host():
		_brush(own_id(), plant, from)
	elif mode == Mode.GUEST:
		_request_brush.rpc_id(HOST_ID, plant, from)


@rpc("any_peer", "call_remote", "reliable")
func _request_brush(plant: int, from: int) -> void:
	var id := multiplayer.get_remote_sender_id()
	if mode != Mode.HOST or not _places.has(id) or _is_hurrying(id) or not garden.plants.has(plant):
		return
	if _places[id].distance_to(MapData.spot_position(garden.plants[plant]["spot"])) < MapData.REACH + REACH_ALLOWANCE:
		_brush(id, plant, from)


func _brush(id: int, plant: int, from: int) -> void:
	if sleepers.has(id) or _curtain_left > 0.0:
		return
	var patch := garden.brush(plant, clock.hour, from)
	if not patch.is_empty():
		patch["brushed"]["by"] = id
		var say: String = patch.get("say", "")
		patch.erase("say")
		_say_to(id, say)
		_spread_patch(patch)


## Gives a flower that was bred here a name. "was" is the name that the player saw, so that two
## friends who name one at the same time do not overwrite each other.
func name_flower(variety: String, text: String, was := "") -> void:
	if is_host():
		_name_flower(own_id(), variety, text, was)
	elif mode == Mode.GUEST:
		_request_name_flower.rpc_id(HOST_ID, variety, text, was)


@rpc("any_peer", "call_remote", "reliable")
func _request_name_flower(variety: String, text: String, was: String) -> void:
	var id := multiplayer.get_remote_sender_id()
	if mode == Mode.HOST and _places.has(id) and not _is_hurrying(id):
		_name_flower(id, variety, text, was)


func _name_flower(id: int, variety: String, text: String, was: String) -> void:
	if OwnBloom.read(variety).is_empty() or sleepers.has(id) or _curtain_left > 0.0:
		return
	var market := garden.market
	if not market.names.has(variety) and not variety in garden.growing_varieties() and market.seeds.get(Species.SAVED + variety, 0) < 1:
		return
	if market.names.get(variety, "") != was:
		_say_to(id, "Somebody just named it %s." % market.names.get(variety, ""))
		return
	# Everyone reads the names, so changing one goes with the say over the shared purse.
	if was != "" and not may_trade(id):
		_say_to(id, "Only the host changes names here.")
		return
	var problem := market.name_problem(variety, text)
	if problem != "":
		_say_to(id, problem)
		return
	var say := market.give_name(variety, text)
	_spread_patch({"market": market.to_dictionary(), "named": {"by": id, "was": was, "name": market.names[variety]}})
	_say_to(id, say)
	save_garden()


## Works on a resource node with the tool in hand.
func gather(node: int, tool: Garden.Tool, feet: Vector2) -> void:
	if is_host():
		_gather(own_id(), node, tool, feet)
	elif mode == Mode.GUEST:
		_request_gather.rpc_id(HOST_ID, node, tool)


@rpc("any_peer", "call_remote", "reliable")
func _request_gather(node: int, tool: int) -> void:
	var id := multiplayer.get_remote_sender_id()
	if mode == Mode.HOST and _places.has(id) and not _is_hurrying(id) and tool >= 0 and tool < Garden.TOOL_NAMES.size():
		_gather(id, node, tool as Garden.Tool, _flat(id), REACH_ALLOWANCE)


func _gather(id: int, node: int, tool: Garden.Tool, feet: Vector2, allowance := 0.0) -> void:
	if sleepers.has(id) or _curtain_left > 0.0:
		return
	var patch := garden.gather(node, tool, feet, allowance)
	if not patch.is_empty():
		patch["gathered"]["by"] = id
		_spread_patch(patch)
		_pass_on_news()


## Crafting uses what everyone gathered, so it goes with the permission to build.
func craft(kind_id: String, use_requested := false) -> void:
	if is_host():
		_craft(own_id(), kind_id, use_requested)
	elif mode == Mode.GUEST:
		_request_craft.rpc_id(HOST_ID, kind_id, use_requested)


@rpc("any_peer", "call_remote", "reliable")
func _request_craft(kind_id: String, use_requested := false) -> void:
	var id := multiplayer.get_remote_sender_id()
	if mode == Mode.HOST and _places.has(id) and not _is_hurrying(id):
		_craft(id, kind_id, use_requested)


func _craft(id: int, kind_id: String, use_requested := false) -> void:
	if may_build(id) and not sleepers.has(id) and _curtain_left <= 0.0:
		# The last spare may have been taken between a guest's preview and the press.
		var kind := PieceKind.find(kind_id)
		if not use_requested and kind:
			for crop in kind.craft:
				if Species.find(crop) and garden.market.wanted(crop) and kind.craft[crop] > garden.market.spare(crop):
					_say_to(id, "A neighbor wants that crop. Check the recipe again.")
					return
		_spread_patch(garden.craft(kind_id))


## Only a saved close-up reaches here. Share the shutter pose, never the JPEG.
func wildlife_photo(guest: int, day: int, place: String, hour: float, eyes: Vector3, forward: Vector3) -> void:
	if is_host():
		_photograph(own_id(), guest, day, place, hour, eyes, forward)
	elif mode == Mode.GUEST:
		_request_photo.rpc_id(HOST_ID, guest, day, place, hour, eyes, forward)


@rpc("any_peer", "call_remote", "reliable")
func _request_photo(guest: int, day: int, place: String, hour: float, eyes: Vector3, forward: Vector3) -> void:
	var id := multiplayer.get_remote_sender_id()
	if mode == Mode.HOST and _places.has(id) and not _is_hurrying(id):
		_photograph(id, guest, day, place, hour, eyes, forward)


func _photograph(id: int, guest: int, day: int, place: String, hour: float, eyes: Vector3, forward: Vector3) -> void:
	if sleepers.has(id) or _curtain_left > 0.0 or not trip.is_empty() or day != clock.day or place != Place.here.id:
		return
	if not is_finite(hour) or absf(hour - clock.hour) > DayClock.hours_in(1.5, garden.market.gardens.size()):
		return
	if not eyes.is_finite() or not forward.is_normalized():
		return
	var stand := _host_stand if id == HOST_ID else _places[id]
	if eyes.distance_to(stand + Vector3.UP * Gnome.EYE_HEIGHT) > 0.8:
		return
	var wildlife := get_tree().get_first_node_in_group(Wildlife.GROUP) as Wildlife
	var visitor := wildlife.subject(guest) if wildlife else null
	if not visitor or not visitor.body.is_visible_in_tree():
		return
	var roamer := visitor as Roamer
	var center := visitor.center()
	if visitor.habitat == "":
		if not roamer and wildlife.day != day:
			return
		# Rewind the moving subject to the exposure, using the host's route.
		center = visitor.center_at(hour)
		if not center.is_finite():
			return
	if forward.dot(eyes.direction_to(center)) < 0.82 or not wildlife.clear_view(eyes, center, visitor.slack()):
		return
	var distance := eyes.distance_to(center)
	var patch := {}
	if roamer:
		patch = garden.photograph_wild(roamer.id, hour, distance, today().kind == DayWeather.Kind.STORM)
	elif visitor.habitat == "":
		patch = garden.photograph(visitor.species, visitor.bird, hour, distance)
	else:
		patch = garden.photograph_visitor(visitor.habitat, distance)
	if not patch.is_empty():
		_spread_patch(patch)
		save_garden()


func has_fish_point() -> bool:
	if garden.fished_on == clock.day:
		return false
	# Puddle finds one even when nobody else sees a bubble.
	return garden.market.fish_shown(Place.here.id, clock.day) != "" or Market.FISH.spawns(Place.here.id, clock.day, weather.garden_seed)


func _track_rod(id: int, pose: Dictionary) -> void:
	if pose.get("tool") == Garden.Tool.ROD and pose.position.y > -20.0:
		var feet := Vector2(pose.position.x, pose.position.z)
		var yaw: float = pose.yaw
		if Place.here.map().facing_fish_point(feet, Vector2(-sin(yaw), -cos(yaw))):
			_rods[id] = true
			return
	_rods.erase(id)
	if id == angler:
		_set_float(FloatState.IDLE, 0.0)


## One line at a time. A friend at the water with a rod can help reel it in.
func fish() -> void:
	if is_host():
		_use_rod(own_id(), cork)
	elif mode == Mode.GUEST:
		_request_rod.rpc_id(HOST_ID, cork, clock.day)


@rpc("any_peer", "call_remote", "reliable")
func _request_rod(expected: int, day: int) -> void:
	var id := multiplayer.get_remote_sender_id()
	if mode == Mode.HOST and day == clock.day and _places.has(id) and not _is_hurrying(id):
		_use_rod(id, expected)


func _use_rod(id: int, expected: int) -> void:
	if expected != cork or sleepers.has(id) or seated.has(id) or _curtain_left > 0.0:
		return
	if not _rods.has(id) or not has_fish_point():
		return
	if cork == FloatState.IDLE:
		_set_float(FloatState.WAITING, randf_range(1.8, 4.0), id)
	elif cork == FloatState.BITE:
		_set_float(FloatState.IDLE, 0.0)
		garden.fished_on = clock.day
		var was_waiting := garden.market.is_duck_waiting()
		var caught := Market.FISH.land(garden.market.fish_records, clock.day, garden.market.fish_shown(Place.here.id, clock.day))
		if garden.market.is_duck_waiting() and not was_waiting:
			garden.market.unheard = "A brown duck has been watching you fish. She has settled on the pond in Seaside Terrace."
		# The news first, so that the catch can be shown together with it.
		_pass_on_news()
		_spread_patch({"market": garden.market.to_dictionary(), "fish": caught, "fished_on": garden.fished_on})
		save_garden()


func _tick_fishing(delta: float) -> void:
	if cork == FloatState.IDLE:
		return
	if not _rods.has(angler) or seated.has(angler) or sleepers.has(angler) or not has_fish_point():
		_set_float(FloatState.IDLE, 0.0)
		return
	_fish_left -= delta
	if _fish_left <= 0.0:
		if cork == FloatState.WAITING:
			_set_float(FloatState.BITE, 4.5, angler)
		else:
			_set_float(FloatState.IDLE, 0.0)
			_spread_patch({"fish_escaped": true})


func _set_float(state: FloatState, duration: float, by := 0) -> void:
	_sync_float(state, by)
	_fish_left = duration
	for guest in _guest_ids():
		_sync_float.rpc_id(guest, state, by)


@rpc("authority", "call_remote", "reliable")
func _sync_float(state: FloatState, by: int) -> void:
	cork = state
	angler = by
	if state == FloatState.WAITING:
		line_cast.emit(by)


func collect_mail(night: int) -> void:
	if is_host():
		_collect_mail(own_id(), night)
	else:
		_request_mail.rpc_id(HOST_ID, night)


func _collect_mail(id: int, night: int) -> void:
	if not sleepers.has(id) and garden.market.collect_mail(night):
		_spread_patch({"market": garden.market.to_dictionary()})
		save_garden()


@rpc("any_peer", "call_remote", "reliable")
func _request_mail(night: int) -> void:
	var id := multiplayer.get_remote_sender_id()
	if mode != Mode.HOST or not _places.has(id) or _is_hurrying(id):
		return
	if _flat(id).distance_to(Place.here.map().mailbox) < MapData.MAIL_REACH + REACH_ALLOWANCE:
		_collect_mail(id, night)


## Something done with a letter: "read" the newest, "answer" one with its first or second reply, or
## "keep" one in the keepsake box or take it out again. A letter goes by its day.
func mind_letter(what: String, day := 0, choice := 0) -> void:
	if is_host():
		_mind_letter(what, day, choice)
	elif mode == Mode.GUEST:
		_request_letter.rpc_id(HOST_ID, what, day, choice)


func _mind_letter(what: String, day: int, choice: int) -> void:
	var post := garden.market.post
	var is_done := false
	match what:
		"read":
			is_done = post.is_unread
			post.is_unread = false
		"answer": is_done = post.answer(day, choice)
		"keep": is_done = post.keep(day)
	if is_done:
		_spread_patch({"post": post.to_dictionary()})
		save_garden()


@rpc("any_peer", "call_remote", "reliable")
func _request_letter(what: String, day: int, choice: int) -> void:
	if mode == Mode.HOST and _places.has(multiplayer.get_remote_sender_id()):
		_mind_letter(what, day, choice)


## Makes a deal at the market. See Market.trade.
func trade(deal: String, what: String, count := 1, use_requested := false) -> void:
	if is_host():
		_apply_trade(own_id(), deal, what, count, use_requested)
	elif mode == Mode.GUEST:
		_request_trade.rpc_id(HOST_ID, deal, what, count, use_requested)


func may_build(player: int) -> bool:
	return player == HOST_ID or guests_may_build


## Guests can move and take back only what they built this visit, so nobody's work goes missing.
func may_change(player: int, piece: int) -> bool:
	return may_build(player) and garden.layout.belongs_to(piece, player)


func build(kind_id: String, from: Vector2i, to: Vector2i) -> void:
	if is_host():
		_apply_build(own_id(), kind_id, from, to)
	elif mode == Mode.GUEST:
		_request_build.rpc_id(HOST_ID, kind_id, from, to)


## Puts a decoration down anywhere, or a fence from one point to another. See Garden.decorate.
func decorate(kind_id: String, from: Vector3, to: Vector3, turn: float, inside: bool, paint := "") -> void:
	if is_host():
		_apply_decor(own_id(), kind_id, from, to, turn, inside, paint)
	elif mode == Mode.GUEST:
		_request_decor.rpc_id(HOST_ID, kind_id, from, to, turn, inside, paint)


func arrange(piece: int, stand: Vector3, turn: float) -> void:
	if is_host():
		_apply_arrange(own_id(), piece, stand, turn)
	elif mode == Mode.GUEST:
		_request_arrange.rpc_id(HOST_ID, piece, stand, turn)


## Paints a piece, or the whole fence it is part of. "" brings back the finish it came with.
func paint(color: String, piece: int, whole_fence := false) -> void:
	if is_host():
		_apply_paint(own_id(), color, piece, whole_fence)
	elif mode == Mode.GUEST:
		_request_paint.rpc_id(HOST_ID, color, piece, whole_fence)


## Hangs a wallpaper in the cottage, or takes down what is there when it is "". The wall is
## counted as in Wallpaper, or Wallpaper.EVERY_WALL.
func hang_paper(paper: String, wall: int) -> void:
	if is_host():
		_apply_paper(own_id(), paper, wall)
	elif mode == Mode.GUEST:
		_request_paper.rpc_id(HOST_ID, paper, wall)


func move_piece(piece: int, corner: Vector2i, turns: int) -> void:
	if is_host():
		_apply_move(own_id(), piece, corner, turns)
	elif mode == Mode.GUEST:
		_request_move.rpc_id(HOST_ID, piece, corner, turns)


func take_back(piece: int) -> void:
	if is_host():
		_apply_take_back(own_id(), piece)
	elif mode == Mode.GUEST:
		_request_take_back.rpc_id(HOST_ID, piece)


## Suggests that everyone goes to another garden. Alone, that is all it takes.
func suggest_trip(to: String) -> void:
	if is_host():
		_apply_suggestion(own_id(), to)
	elif mode == Mode.GUEST:
		_request_trip.rpc_id(HOST_ID, to)


func answer_trip(is_yes: bool) -> void:
	if is_host():
		_apply_answer(own_id(), is_yes)
	elif mode == Mode.GUEST:
		_request_answer.rpc_id(HOST_ID, is_yes)


## Whether someone is waiting to hear if this player will come along.
func is_asked_along(id: int) -> bool:
	return not trip.is_empty() and not trip["agreed"].has(id)


func set_in_bed(in_bed: bool) -> void:
	if is_host():
		_put_to_bed(own_id(), in_bed)
	elif mode == Mode.GUEST:
		_request_bed.rpc_id(HOST_ID, in_bed)


func is_in_bed(id: int) -> bool:
	return sleepers.has(id)


func play_skittles(piece: int, aim: int, feet: Vector3) -> void:
	if is_host():
		_apply_skittles(own_id(), piece, aim, feet)
	elif mode == Mode.GUEST:
		_request_skittles.rpc_id(HOST_ID, piece, aim)


func _apply_skittles(id: int, piece: int, aim: int, feet: Vector3) -> void:
	if aim < Skittles.RESET or aim >= Skittles.NONE or not garden.layout.pieces.has(piece):
		return
	var lane := garden.layout.pieces[piece]
	if lane.kind != "pinecone_skittles" or sleepers.has(id) or seated.has(id) or _curtain_left > 0.0:
		return
	var local := BuildView.pose_of(lane).affine_inverse() * feet
	if not Skittles.in_reach(local, REACH_ALLOWANCE):
		return
	var game: Skittles = lanes.get_or_add(piece, Skittles.new())
	if not game.can_play(aim):
		return
	game.begin(game.pins, aim)
	for guest in _guest_ids():
		_sync_lane.rpc_id(guest, piece, game.before, aim, 0.0)


func play_game(piece: int, aim: int, feet: Vector3) -> void:
	if not garden.layout.pieces.has(piece):
		return
	if garden.layout.kind_of(piece).id == "pinecone_skittles":
		play_skittles(piece, aim, feet)
		return
	var turn := games[piece].serial if games.has(piece) else 0
	if is_host():
		_apply_game(own_id(), piece, turn, aim, feet)
	elif mode == Mode.GUEST:
		_request_game.rpc_id(HOST_ID, piece, turn, aim)


func _apply_game(id: int, piece: int, turn: int, aim: int, feet: Vector3) -> void:
	if not garden.layout.pieces.has(piece) or sleepers.has(id) or _curtain_left > 0.0:
		return
	var board := garden.layout.pieces[piece]
	if board.kind not in Minigame.KINDS or (seated.has(id) and board.kind not in Minigame.SEATED):
		return
	var local := BuildView.pose_of(board).affine_inverse() * feet
	if not Minigame.in_reach(board.kind, local, 0.0 if id == own_id() else REACH_ALLOWANCE):
		return
	if board.kind in SetToys.SEATED and seated.get(id, NO_SEAT).x != piece:
		return
	_say_to(id, _turn_game(piece, turn, aim))


## A companion that bats at a toy, on the host.
func pet_plays(piece: int) -> void:
	if is_host() and garden.layout.pieces.has(piece) and _curtain_left <= 0.0:
		_turn_game(piece, games[piece].serial if games.has(piece) else 0, 0)


## Plays one turn if the game allows it. Returns what to tell whoever did.
func _turn_game(piece: int, turn: int, aim: int) -> String:
	var board := garden.layout.pieces[piece]
	var is_set: bool = board.kind in SetToys.KINDS
	if is_set and SetToys.why_not(garden, piece) != "":
		return ""
	var game := games[piece] if games.has(piece) else Minigame.new(board.kind)
	if is_set and not games.has(piece):
		game.prop.step = SetToys.kept_step(board)
	if game.serial != turn or not game.play(aim):
		return ""
	games[piece] = game
	for guest in _guest_ids():
		_sync_game.rpc_id(guest, piece, game.snapshot())
	if not is_set:
		return ""
	var patch := SetToys.follow_up(garden, piece, game.prop.step)
	var say: String = patch.get("say", "")
	patch.erase("say")
	_spread_patch(patch)
	return say


func _clear_game(piece: int) -> void:
	if games.erase(piece):
		for guest in _guest_ids():
			_sync_game.rpc_id(guest, piece, {})
	if lanes.erase(piece):
		for guest in _guest_ids():
			_sync_lane.rpc_id(guest, piece, Skittles.ALL, Skittles.NONE, 0.0)


## Sits down on a seat of a piece, if nobody else got there first.
func sit(piece: int, seat: int) -> void:
	if is_host():
		_apply_seat(own_id(), Vector2i(piece, seat))
	elif mode == Mode.GUEST:
		_request_seat.rpc_id(HOST_ID, piece, seat)


func stand_up() -> void:
	if not seated.has(own_id()):
		return
	if is_host():
		_apply_seat(own_id(), NO_SEAT)
	elif mode == Mode.GUEST:
		# Your own gnome gets up at once, and the host hears about it.
		seated.erase(own_id())
		seats_changed.emit()
		_request_seat.rpc_id(HOST_ID, NO_SEAT.x, NO_SEAT.y)


## Whether anybody else sits on this piece.
func is_sat_on(piece: int, besides := 0) -> bool:
	return seated.keys().any(func(id: int) -> bool: return id != besides and seated[id].x == piece)


static func sanitize_pose(raw: Dictionary) -> Dictionary:
	if not raw.get("position") is Vector3:
		return {}
	var position: Vector3 = raw["position"]
	if not position.is_finite():
		return {}
	var limit := Vector3.ONE * WORLD_LIMIT
	return {
		"position": position.clamp(-limit, limit),
		"yaw": wrapf(_finite(raw.get("yaw")), -PI, PI),
		"pitch": clampf(_finite(raw.get("pitch")), -PI / 2.0, PI / 2.0),
		"tool": clampi(raw["tool"], 0, Garden.TOOL_NAMES.size() - 1) if raw.get("tool") is int else 0,
	}


static func _finite(value: Variant) -> float:
	return value if value is float and is_finite(value) else 0.0


func _reset(save := true) -> void:
	_host_feet = Vector2.INF
	_host_stand = Vector3.INF
	_departure_pending = false
	_clear_trail()
	_echo_left = 0.0
	_rods.clear()
	_sync_float(FloatState.IDLE, 0)
	if save:
		save_garden()
	_save_path = ""
	_save_revision = {}
	garden_status = GardenStore.SlotStatus.EMPTY
	is_talking = false
	doorway.shut()
	door_key = 0
	_others.clear()
	visits.clear()
	trip = {}
	_trip_left = 0.0
	_curtain_left = 0.0
	if Place.here.id != Place.HOME:
		Place.here = Place.find(Place.HOME)
		place_changed.emit()
	garden = Garden.new()
	weather = Weather.new()
	sleepers.clear()
	pets.clear()
	seated.clear()
	lanes.clear()
	games.clear()
	aiming = Vector2i.ZERO
	_places.clear()
	_last_use.clear()
	if multiplayer.multiplayer_peer is ENetMultiplayerPeer:
		multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	mode = Mode.NONE
	roster.clear()
	clock = DayClock.new()
	_join_time_left = 0.0
	_clock_sync_left = 0.0


## Keeps hats different, so friends can always tell each other apart. There is a hat for
## every player, and newcomers whose hat is taken get the next one along.
func _with_free_hat(profile: Dictionary) -> Dictionary:
	var taken := roster.values().map(func(player: Dictionary) -> int: return player["hat"])
	if Garment.is_bare(profile["hat"]):
		return profile
	while taken.has(profile["hat"]) or Garment.is_bare(profile["hat"]):
		profile["hat"] = (profile["hat"] + 1) % Garment.hats.size()
	return profile


## Host only. A hat that a friend has on already stays theirs.
func _apply_look(id: int, changes: Dictionary) -> void:
	var profile := GnomeProfile.sanitize(roster[id].merged(changes, true))
	profile["name"] = roster[id]["name"]
	if not Garment.is_bare(profile["hat"]) and roster.keys().any(func(other: int) -> bool: return other != id and roster[other]["hat"] == profile["hat"]):
		profile["hat"] = roster[id]["hat"]
	roster[id] = profile
	if mode == Mode.HOST:
		for guest in _guest_ids():
			_sync_roster.rpc_id(guest, roster)
	roster_changed.emit()


func _guest_ids() -> Array[int]:
	var ids: Array[int] = []
	for id in roster:
		if id != HOST_ID:
			ids.append(id)
	return ids


func _fail_join(reason: String) -> void:
	_reset()
	join_failed.emit(reason)


## Called once the clock has moved to the new day.
func _start_new_day() -> void:
	_clear_trail()
	_echo_left = 0.0
	_sync_float(FloatState.IDLE, 0)
	var yesterday := weather.on(clock.day - 1)
	var snow := weather.snow_depth(clock.day - 1, DayClock.DAY_END_HOUR)
	var report := garden.pass_night(yesterday, today(), snow)
	if Place.here.id == Place.HOME:
		_select_outing(garden, weather)
	_wake_others()
	_sum_up_others()
	_scatter_nodes()
	var notes := GardenWords.morning_notes(report, garden, today(), snow_tonight())
	notes.append_array(GardenWords.news_from_elsewhere(visits))
	if clock.day == Market.JUNIOR_DAY and not garden.market.has_companion("junior"):
		notes.push_front("A golden dog is sitting by the garden gate in Cottage Hollow. He seems to be waiting for somebody.")
	if garden.market.is_stump_bare():
		notes.push_front("Somebody small and red is watching the old stump by the gate of Mossy Wood. Leave %d pinecones there." % Market.HAZEL_CONES)
	if garden.market.is_duck_waiting() and garden.market.gardens.has(Market.PUDDLE_PLACE) and clock.day % 3 == 0:
		notes.push_front("A brown duck is waiting for somebody on the pond in Seaside Terrace.")
	var from_fairies := FairyCorner.pass_night(garden)
	if from_fairies != "":
		notes.append(from_fairies)
	sleepers.clear()
	_clock_sync_left = CLOCK_SYNC_INTERVAL
	for id in _guest_ids():
		_begin_day.rpc_id(id, clock.day, clock.hour, garden.to_dictionary(), notes, visits)
	save_garden()
	garden_replaced.emit()
	sleepers_changed.emit()
	day_started.emit(clock.day, notes)


## Wets the soil as rain falls, for everyone.
func _let_it_rain() -> void:
	var due := today().rainfall() * today().fallen_by(clock.hour) - garden.rained
	if due < RAIN_STEP and (due <= 0.001 or clock.hour < today().ends):
		return
	_spread_patch(garden.soak(due))


## Read the same events on both sides, after the new market has been applied.
func _file_notes(patch: Dictionary) -> void:
	var notes := garden.market.todays_notes
	var lines: Array[String] = []
	for key: String in ["discovery", "clover"]:
		if patch.get(key, "") != "":
			lines.append_array(patch[key].split("\n", false))
	var material := ""
	if patch.get("gathered", {}).get("first", false):
		material = patch.gathered.kind
	elif patch.get("first_wax", false):
		material = "beeswax"
	if material != "":
		var recipes := garden.market.recipes_brought_by(material)
		if not recipes.is_empty():
			var names: Array[String] = []
			for recipe in recipes:
				names.append(PieceKind.find(recipe).label())
			lines.append("New in Craft · " + ", ".join(names))
	for line in lines:
		if line not in notes:
			notes.push_front(line)


func _apply_tool(id: int, tool: Garden.Tool, spot: Vector2, seed_id: String, count := 1) -> void:
	if sleepers.has(id) or (tool == Garden.Tool.SHOVEL and not may_dig_up(id, garden.plant_at(spot))):
		return
	var patch := garden.use(tool, spot, seed_id, id, count)
	if patch.is_empty():
		return
	if tool in [Garden.Tool.CAN, Garden.Tool.TROWEL, Garden.Tool.SHEARS, Garden.Tool.BASKET] and not garden.market.tended_today:
		patch["clover"] = garden.market.tend_with_clover()
		for pet: String in Market.NEW_STEPS:
			if garden.market.has_companion(pet) and garden.market.companion_mode(pet) == "follow":
				var news := garden.market.befriend(pet)
				patch["clover"] += ("\n" if patch["clover"] != "" and news != "" else "") + news
		patch["market"] = garden.market.to_dictionary()
	var say: String = patch.get("say", "")
	patch.erase("say")
	if patch.has("record"):
		# The picker gets either a keepsake or a routine measurement, never both.
		patch.record["picking"] = say.get_slice("\n", 0)
		patch.record["report"] = say
		say = ""
	garden_changed.emit(patch)
	tool_used.emit(id, tool, spot)
	for guest in _guest_ids():
		_change_garden.rpc_id(guest, patch, id, tool, spot)
	_say_to(id, say)


func _say_to(id: int, say: String) -> void:
	if say == "":
		return
	if id == own_id():
		told.emit(say)
	else:
		_tell.rpc_id(id, say)


func _apply_trade(id: int, deal: String, what: String, count: int, use_requested := false) -> void:
	if not may_trade(id) or sleepers.has(id):
		return
	if deal == "sell" and not use_requested and garden.market.wanted(what) and count > garden.market.spare(what):
		_say_to(id, "A neighbor wants that crop. Check the basket again.")
		return
	var patch := garden.trade(deal, what, count)
	var say: String = patch.get("say", "")
	patch.erase("say")
	_spread_patch(patch)
	_say_to(id, say)


func _apply_build(id: int, kind_id: String, from: Vector2i, to: Vector2i) -> void:
	if may_build(id) and not sleepers.has(id):
		_spread_patch(garden.build(kind_id, from, to, id))


func _apply_move(id: int, piece: int, corner: Vector2i, turns: int) -> void:
	if turns < 0 or turns > 1:
		return
	if garden.layout.pieces.has(piece) and may_change(id, piece) and not sleepers.has(id):
		_spread_patch(garden.move_piece(piece, corner, turns == 1))


func _apply_decor(id: int, kind_id: String, from: Vector3, to: Vector3, turn: float, inside: bool, paint: String) -> void:
	var kind := PieceKind.find(kind_id)
	if not may_build(id) or sleepers.has(id) or kind == null or not kind.is_free() or not to.is_finite() or not is_finite(turn):
		return
	if DecorSpots.plan(kind, from, to, turn, inside, Place.here.map()).any(_is_on_somebody.bind(id)):
		_say_to(id, "Somebody is standing there.")
		return
	_spread_patch(garden.decorate(kind_id, from, to, turn, inside, id, paint))


func _apply_arrange(id: int, piece: int, stand: Vector3, turn: float) -> void:
	if not garden.layout.pieces.has(piece) or not may_change(id, piece) or sleepers.has(id) or not garden.layout.kind_of(piece).is_free():
		return
	if is_sat_on(piece, id):
		_say_to(id, "Somebody is sitting there.")
		return
	if _is_kept_for_tea(id, piece):
		return
	var coming: Array = [garden.moved_decor(piece, stand, turn)] + garden.moved_riders(piece, stand, turn).values()
	if coming.any(func(one: Dictionary) -> bool: return _is_on_somebody(one, id)):
		_say_to(id, "Somebody is standing there.")
		return
	var patch := garden.arrange(piece, stand, turn)
	if not patch.is_empty():
		_clear_game(piece)
	_spread_patch(patch)


func _apply_paint(id: int, color: String, piece: int, whole_fence: bool) -> void:
	if may_build(id) and not sleepers.has(id):
		_spread_patch(garden.paint(color, piece, whole_fence, id))


func _apply_paper(id: int, paper: String, wall: int) -> void:
	if may_build(id) and not sleepers.has(id):
		_spread_patch(garden.hang_paper(paper, wall, id))


## Anybody but the player who asks, whose own computer checks that while aiming.
func _is_on_somebody(piece: Dictionary, asked_by: int) -> bool:
	if asked_by != HOST_ID and _host_stand.is_finite() and DecorSpots.is_over(piece, _host_stand):
		return true
	return _places.keys().any(func(id: int) -> bool: return id != asked_by and DecorSpots.is_over(piece, _places[id]))


## The hearth and the chair of a neighbor who is in for tea stay where they are until they have gone.
func _is_kept_for_tea(id: int, piece: int) -> bool:
	var guest := WinterEvening.keeper(garden.market.folk, Place.here.id, piece, clock.day, clock.hour)
	if guest != "":
		_say_to(id, "%s is in for tea. That can wait until the mugs are empty." % Neighbor.find(guest).title)
	return guest != ""


func _apply_take_back(id: int, piece: int) -> void:
	if not garden.layout.pieces.has(piece) or not may_change(id, piece) or sleepers.has(id):
		return
	if is_sat_on(piece, id):
		_say_to(id, "Somebody is sitting there.")
		return
	if _is_kept_for_tea(id, piece):
		return
	_spread_patch(garden.take_back(piece))
	if not garden.layout.pieces.has(piece):
		_clear_game(piece)
	if seated.get(id, NO_SEAT).x == piece and not garden.layout.pieces.has(piece):
		_apply_seat(id, NO_SEAT)


## No seat means getting up.
func _apply_seat(id: int, place: Vector2i) -> void:
	if place == NO_SEAT:
		if seated.erase(id):
			_share_seats()
		return
	if sleepers.has(id) or _curtain_left > 0.0 or seated.values().has(place) or not has_seat(place) or is_guest_seat(place):
		return
	seated[id] = place
	_share_seats()


## Whether the neighbor who is in for tea today has this seat.
func is_guest_seat(place: Vector2i) -> bool:
	var folk := garden.market.folk
	return WinterEvening.is_lit(folk, Place.here.id, clock.day) and folk.fire["guest"] != "" and folk.fire["seat"] == place and clock.hour < WinterEvening.GUEST_LEAVES


## A seat on something in the garden or the cottage, or at a neighbor's.
func has_seat(place: Vector2i) -> bool:
	if garden.layout.pieces.has(place.x):
		return place.y >= 0 and place.y < garden.layout.kind_of(place.x).seats.size()
	return NeighborDay.has_seat(place)


func _share_seats() -> void:
	seats_changed.emit()
	for id in _guest_ids():
		_sync_seats.rpc_id(id, seated)


## Shares a change that no tool caused.
func _spread_patch(patch: Dictionary) -> void:
	if patch.is_empty():
		return
	garden_changed.emit(patch)
	for guest in _guest_ids():
		_receive_patch.rpc_id(guest, patch)


func _put_to_bed(id: int, in_bed: bool) -> void:
	if in_bed == sleepers.has(id):
		return
	if in_bed:
		_apply_seat(id, NO_SEAT)
		sleepers[id] = true
		if trail_leader == id:
			_move_trail(0, 0)
	else:
		sleepers.erase(id)
	_share_sleepers()


func _share_sleepers() -> void:
	if not sleepers.is_empty() and sleepers.size() >= roster.size():
		clock.start_next_day()
		_start_new_day()
		return
	sleepers_changed.emit()
	for id in _guest_ids():
		_sync_sleepers.rpc_id(id, sleepers)


func _apply_suggestion(id: int, to: String) -> void:
	if not garden.market.gardens.has(to) or to == Place.here.id or sleepers.has(id) or _curtain_left > 0.0:
		return
	# Asking for the same place is just a yes.
	if trip.get("to") == to:
		_apply_answer(id, true)
		return
	trip = {"to": to, "by": id, "agreed": {id: true}}
	_trip_left = TRIP_PATIENCE
	_share_trip()


func _apply_answer(id: int, is_yes: bool) -> void:
	if trip.is_empty() or _curtain_left > 0.0:
		return
	if not is_yes:
		_call_off_trip("%s would rather stay a little longer." % roster[id]["name"])
		return
	# The host need not wait for someone who has stepped away.
	if id == HOST_ID and trip["agreed"].has(id):
		_set_out()
		return
	trip["agreed"][id] = true
	_share_trip()


func _call_off_trip(why: String) -> void:
	trip = {}
	_trip_left = 0.0
	_share_trip()
	for id in roster:
		_say_to(id, why)


func _share_trip() -> void:
	if not trip.is_empty() and trip["agreed"].size() >= roster.size():
		_set_out()
		return
	trip_changed.emit()
	for id in _guest_ids():
		_sync_trip.rpc_id(id, trip)


func _set_out() -> void:
	_trip_left = 0.0
	_curtain_left = TRIP_CURTAIN
	setting_out.emit(Place.find(trip["to"]))
	for id in _guest_ids():
		_see_off.rpc_id(id, trip["to"])


## Leaves this garden and goes to the other, at the same time of the same day.
func _travel() -> void:
	var to := Place.find(trip["to"])
	var market := garden.market
	market.left_on[Place.here.id] = market.nights
	_others[Place.here.id] = {"garden": garden, "weather": weather}
	var left: Dictionary = _others.get(to.id, {})
	if left.is_empty():
		left = {"garden": Garden.new(), "weather": Weather.new(Weather.new_seed(), to.climate)}
		if to.welcome != "":
			left["garden"].welcome(Species.find(to.welcome), left["weather"].on(clock.day))
	_others.erase(to.id)
	# One purse, basket and seed box come along everywhere.
	left["garden"].market = market
	left["garden"].current_day = clock.day
	_stand_in(to, left["garden"], left["weather"])
	_sum_up_others()
	_places.clear()
	for id in _guest_ids():
		_arrive.rpc_id(id, to.id, clock.day, clock.hour, garden.to_dictionary(), weather.garden_seed, visits)
	save_garden()
	_settle_in()


func _settle_in() -> void:
	trip = {}
	sleepers.clear()
	pets.clear()
	seated.clear()
	trip_changed.emit()
	garden_replaced.emit()
	sleepers_changed.emit()
	seats_changed.emit()
	arrived.emit(Place.here)


func _send_clock() -> void:
	_clock_sync_left = CLOCK_SYNC_INTERVAL
	# Some finds are only there by day.
	var before := visits.duplicate(true)
	_sum_up_others()
	if visits != before:
		for id in _guest_ids():
			_sync_visits.rpc_id(id, visits)
	for id in _guest_ids():
		_sync_clock.rpc_id(id, clock.day, clock.hour)


func _relay_pose_to_guests(about: int, pose: Dictionary) -> void:
	for id in _guest_ids():
		if id != about:
			_receive_pose.rpc_id(id, about, pose)


func _spread_wave(about: int) -> void:
	if Place.here.id == Place.HOME and garden.outing.day == clock.day and not sleepers.has(about) and _curtain_left <= 0.0:
		var feet := _host_feet if about == HOST_ID else (_flat(about) if _places.has(about) else Vector2.INF)
		var patch := garden.outing.wave(feet, clock.hour)
		if patch.is_empty():
			patch = garden.project.act("wave", feet, Place.here.map(), clock.day, clock.hour)
		if not patch.is_empty():
			_add_lesson(patch)
			_spread_patch(patch)
			save_garden()
	wave_received.emit(about)
	for id in _guest_ids():
		_receive_wave.rpc_id(id, about)


func _on_connected_to_host() -> void:
	_request_entry.rpc_id(HOST_ID, PROTOCOL, _own_profile, _own_key)


func _on_host_left() -> void:
	# While still joining, the refusal message or timeout explains what happened.
	if mode == Mode.GUEST:
		_reset()
		ended.emit("The host closed the garden.")
	elif _join_time_left > 0.0:
		_fail_join("The garden closed before you got in.")


func _on_peer_disconnected(id: int) -> void:
	if mode != Mode.HOST or not roster.erase(id):
		return
	if trail_leader == id:
		_clear_trail()
	if _ringer == id:
		_echo_left = 0.0
	_places.erase(id)
	_rods.erase(id)
	_last_use.erase(id)
	sleepers.erase(id)
	seated.erase(id)
	if not trip.is_empty():
		trip["agreed"].erase(id)
	roster_changed.emit()
	# ENet can retire several peers in one poll. Wait until their callbacks
	# have pruned the roster before sending to anyone still connected.
	if not _departure_pending:
		_departure_pending = true
		_share_departures.call_deferred()


func _share_departures() -> void:
	if mode != Mode.HOST or not _departure_pending:
		return
	_departure_pending = false
	for guest in _guest_ids():
		_sync_roster.rpc_id(guest, roster)
		_receive_trail.rpc_id(guest, trail_leader, trail_step)
	if not trip.is_empty() and _curtain_left <= 0.0:
		if trip["agreed"].is_empty():
			_call_off_trip("The trip is off, so you stay for now.")
		else:
			_share_trip()
	_share_seats()
	# The last one awake may have been the one who left.
	_share_sleepers()


func _address_of(id: int) -> String:
	var peer := (multiplayer.multiplayer_peer as ENetMultiplayerPeer).get_peer(id)
	return peer.get_remote_address().trim_prefix("::ffff:") if peer else ""


func _expect_entry(id: int) -> void:
	if mode != Mode.HOST:
		return
	var address := _address_of(id)
	var others := Array(multiplayer.get_peers()).filter(func(peer: int) -> bool: return not roster.has(peer) and _address_of(peer) == address)
	if not Invite.is_private(address) and others.size() > MOST_WAITING:
		# Someone is filling the doorway to keep friends out.
		multiplayer.multiplayer_peer.disconnect_peer(id)
		return
	await get_tree().create_timer(ENTRY_SECONDS).timeout
	if mode == Mode.HOST and not roster.has(id) and id in multiplayer.get_peers():
		multiplayer.multiplayer_peer.disconnect_peer(id)


## Why a newcomer has to stay outside, or "".
func _why_not_enter(protocol: int, key: int, is_from_home: bool) -> String:
	if protocol != PROTOCOL:
		return "Your game version does not match the host's."
	if not is_from_home and door_key != OPEN_DOOR:
		if Time.get_ticks_msec() < _shut_until:
			return "The door is busy just now. Wait a moment and try again."
		if door_key == 0 or key != door_key:
			_wrong_codes += 1
			if _wrong_codes % WRONG_CODES == 0:
				_shut_until = Time.get_ticks_msec() + SHUT_MSEC
			return "That invite has run out. Ask your friend for a new code."
	if roster.size() >= MAX_PLAYERS:
		return "That garden already has four gnomes."
	return ""


func _show_out(id: int) -> void:
	await get_tree().create_timer(GOODBYE_SECONDS).timeout
	if mode == Mode.HOST and id in multiplayer.get_peers():
		multiplayer.multiplayer_peer.disconnect_peer(id)


## Host only. The invite code changes too, so it takes a new one to come back.
func send_home(id: int) -> void:
	if mode != Mode.HOST or id == HOST_ID or not roster.has(id):
		return
	_say_goodbye.rpc_id(id)
	doorway.renew()
	_show_out(id)


# --- Guest to host ---------------------------------------------------------------------

@rpc("any_peer", "call_remote", "reliable")
func _request_entry(protocol: int, profile: Dictionary, key: int) -> void:
	var id := multiplayer.get_remote_sender_id()
	if mode != Mode.HOST or roster.has(id):
		return
	var reason := _why_not_enter(protocol, key, Invite.is_private(_address_of(id)))
	if reason != "":
		_refuse_entry.rpc_id(id, reason)
		_show_out(id)
		return
	roster[id] = _with_free_hat(GnomeProfile.sanitize(profile))
	_welcome.rpc_id(id, roster, clock.day, clock.hour, garden.to_dictionary(), sleepers, weather.garden_seed, guests_may_build, guests_may_trade, Place.here.id, visits, trip)
	for pet in pets:
		_introduce_pet.rpc_id(id, pet, pets[pet])
	if trail_leader:
		_receive_trail.rpc_id(id, trail_leader, trail_step)
	_sync_float.rpc_id(id, cork, angler)
	_sync_seats.rpc_id(id, seated)
	for piece in lanes:
		var game := lanes[piece]
		_sync_lane.rpc_id(id, piece, game.before, game.aim, game.seconds())
	for piece in games:
		_sync_game.rpc_id(id, piece, games[piece].snapshot())
	for guest in _guest_ids():
		if guest != id:
			_sync_roster.rpc_id(guest, roster)
	roster_changed.emit()


@rpc("any_peer", "call_remote", "unreliable_ordered", POSE_CHANNEL)
func _submit_pose(raw_pose: Dictionary) -> void:
	var id := multiplayer.get_remote_sender_id()
	if mode != Mode.HOST or not roster.has(id):
		return
	var pose := sanitize_pose(raw_pose)
	if pose.is_empty():
		return
	_places[id] = pose["position"]
	_track_rod(id, pose)
	_check_trails(id, pose.position)
	pose_received.emit(id, pose)
	_relay_pose_to_guests(id, pose)


@rpc("any_peer", "call_remote", "reliable")
func _request_wave() -> void:
	var id := multiplayer.get_remote_sender_id()
	if mode == Mode.HOST and roster.has(id):
		_spread_wave(id)


@rpc("any_peer", "call_remote", "reliable")
func _request_look(changes: Dictionary) -> void:
	var id := multiplayer.get_remote_sender_id()
	if mode == Mode.HOST and roster.has(id):
		_apply_look(id, changes)


@rpc("any_peer", "call_remote", "reliable")
func _request_tool(tool: int, spot: Vector2, seed_id: String, count: int) -> void:
	var id := multiplayer.get_remote_sender_id()
	if mode != Mode.HOST or not _places.has(id) or tool < 0 or tool >= Garden.TOOL_NAMES.size():
		return
	if _is_hurrying(id):
		return
	if garden.has_spot(spot) and _places[id].distance_to(MapData.spot_position(spot)) < MapData.REACH + REACH_ALLOWANCE:
		_apply_tool(id, tool as Garden.Tool, spot, seed_id, count)


## Nobody works this fast, so ignore it.
func _is_hurrying(id: int) -> bool:
	var now := Time.get_ticks_msec()
	if now - _last_use.get(id, -TOOL_INTERVAL_MSEC) < TOOL_INTERVAL_MSEC:
		return true
	_last_use[id] = now
	return false


func _can_reach_to_build(id: int, square: Vector2i) -> bool:
	return Layout.LAWN.has_point(square) and _can_reach_place(id, MapData.area_middle(Rect2i(square, Vector2i.ONE)))


## The cottage is far below the garden, so nobody reaches from one into the other.
func _can_reach_place(id: int, place: Vector3) -> bool:
	if mode != Mode.HOST or not _places.has(id) or _is_hurrying(id) or (_places[id].y < -20.0) != (place.y < -20.0):
		return false
	return _places[id].distance_to(place) < BUILD_REACH + REACH_ALLOWANCE and (place.y > -20.0 or MapData.resident_at(_places[id].y) == "")


@rpc("any_peer", "call_remote", "reliable")
func _request_decor(kind_id: String, from: Vector3, to: Vector3, turn: float, inside: bool, paint: String) -> void:
	var id := multiplayer.get_remote_sender_id()
	var origin := MapData.ROOM if inside else Vector3.ZERO
	if from.is_finite() and _can_reach_place(id, origin + from):
		_apply_decor(id, kind_id, from, to, turn, inside, paint)


@rpc("any_peer", "call_remote", "reliable")
func _request_paint(color: String, piece: int, whole_fence: bool) -> void:
	var id := multiplayer.get_remote_sender_id()
	if garden.layout.pieces.has(piece) and _can_reach_place(id, garden.layout.place_of(piece)):
		_apply_paint(id, color, piece, whole_fence)


@rpc("any_peer", "call_remote", "reliable")
func _request_paper(paper: String, wall: int) -> void:
	var id := multiplayer.get_remote_sender_id()
	if _can_reach_place(id, MapData.ROOM):
		_apply_paper(id, paper, wall)


@rpc("any_peer", "call_remote", "reliable")
func _request_game(piece: int, turn: int, aim: int) -> void:
	var id := multiplayer.get_remote_sender_id()
	if mode == Mode.HOST and _places.has(id) and not _is_hurrying(id):
		_apply_game(id, piece, turn, aim, _places[id])


@rpc("authority", "call_remote", "reliable")
func _sync_game(piece: int, state: Dictionary) -> void:
	if mode != Mode.GUEST:
		return
	if state.is_empty():
		games.erase(piece)
	else:
		games[piece] = Minigame.from_host(state)


@rpc("any_peer", "call_remote", "reliable")
func _request_skittles(piece: int, aim: int) -> void:
	var id := multiplayer.get_remote_sender_id()
	if mode == Mode.HOST and _places.has(id) and not _is_hurrying(id):
		_apply_skittles(id, piece, aim, _places[id])


@rpc("authority", "call_remote", "reliable")
func _sync_lane(piece: int, before: int, aim: int, elapsed: float) -> void:
	if mode != Mode.GUEST:
		return
	if aim == Skittles.NONE:
		lanes.erase(piece)
	else:
		var game := Skittles.new()
		game.begin(before, aim, elapsed)
		lanes[piece] = game


@rpc("any_peer", "call_remote", "reliable")
func _request_seat(piece: int, seat: int) -> void:
	var id := multiplayer.get_remote_sender_id()
	if mode != Mode.HOST or not _places.has(id):
		return
	var place := Vector2i(piece, seat)
	if place == NO_SEAT:
		_apply_seat(id, place)
	elif garden.layout.pieces.has(piece) and _places[id].distance_to(garden.layout.place_of(piece)) < SEAT_REACH + REACH_ALLOWANCE:
		_apply_seat(id, place)


@rpc("any_peer", "call_remote", "reliable")
func _request_arrange(piece: int, stand: Vector3, turn: float) -> void:
	var id := multiplayer.get_remote_sender_id()
	if garden.layout.pieces.has(piece) and stand.is_finite():
		var origin := MapData.ROOM if garden.layout.pieces[piece].get("inside", false) else Vector3.ZERO
		if _can_reach_place(id, origin + stand):
			_apply_arrange(id, piece, stand, turn)


@rpc("any_peer", "call_remote", "reliable")
func _request_build(kind_id: String, from: Vector2i, to: Vector2i) -> void:
	var id := multiplayer.get_remote_sender_id()
	if _can_reach_to_build(id, to):
		_apply_build(id, kind_id, from, to)


@rpc("any_peer", "call_remote", "reliable")
func _request_move(piece: int, corner: Vector2i, turns: int) -> void:
	var id := multiplayer.get_remote_sender_id()
	if _can_reach_to_build(id, corner):
		_apply_move(id, piece, corner, turns)


@rpc("any_peer", "call_remote", "reliable")
func _request_take_back(piece: int) -> void:
	var id := multiplayer.get_remote_sender_id()
	if garden.layout.pieces.has(piece) and _can_reach_place(id, garden.layout.place_of(piece)):
		_apply_take_back(id, piece)


@rpc("any_peer", "call_remote", "reliable")
func _request_trade(deal: String, what: String, count: int, use_requested := false) -> void:
	var id := multiplayer.get_remote_sender_id()
	var dealer := Market.dealer(deal, what)
	if mode != Mode.HOST or not _places.has(id) or _is_hurrying(id):
		return
	var map := Place.here.map()
	if deal == "garden":
		if _is_at_tunnel(id):
			_apply_trade(id, deal, what, count, use_requested)
	elif map.stalls.has(dealer) and _flat(id).distance_to(map.stalls[dealer]) < MapData.TALK_DISTANCE + REACH_ALLOWANCE:
		_apply_trade(id, deal, what, count, use_requested)


func _flat(id: int) -> Vector2:
	return Vector2(_places[id].x, _places[id].z)


func _is_at_tunnel(id: int) -> bool:
	return _places.has(id) and _flat(id).distance_to(Place.here.map().tunnel_stand) < MapData.TALK_DISTANCE + REACH_ALLOWANCE


@rpc("any_peer", "call_remote", "reliable")
func _request_trip(to: String) -> void:
	var id := multiplayer.get_remote_sender_id()
	if mode == Mode.HOST and roster.has(id) and _is_at_tunnel(id):
		_apply_suggestion(id, to)


@rpc("any_peer", "call_remote", "reliable")
func _request_answer(is_yes: bool) -> void:
	var id := multiplayer.get_remote_sender_id()
	if mode == Mode.HOST and roster.has(id):
		_apply_answer(id, is_yes)


@rpc("any_peer", "call_remote", "reliable")
func _request_bed(in_bed: bool) -> void:
	var id := multiplayer.get_remote_sender_id()
	if mode == Mode.HOST and roster.has(id):
		_put_to_bed(id, in_bed)


# --- Host to guests --------------------------------------------------------------------

@rpc("authority", "call_remote", "reliable")
func _welcome(players: Dictionary, day: int, hour: float, raw_garden: Dictionary, in_bed: Dictionary, weather_seed: int, may_guests_build: bool, may_guests_trade: bool, place_id: String, other_gardens: Dictionary, trip_now: Dictionary) -> void:
	var received := Garden.from_dictionary(raw_garden)
	if received == null or Place.find(place_id) == null:
		_fail_join("The garden did not arrive in one piece. Please try again.")
		return
	clock.day = day
	clock.hour = hour
	_stand_in(Place.find(place_id), received, Weather.new(weather_seed, Place.find(place_id).climate))
	visits.assign(other_gardens)
	trip = trip_now
	guests_may_build = may_guests_build
	guests_may_trade = may_guests_trade
	sleepers.assign(in_bed)
	_join_time_left = 0.0
	mode = Mode.GUEST
	roster.assign(players)
	joined.emit()


@rpc("authority", "call_remote", "reliable")
func _refuse_entry(reason: String) -> void:
	_fail_join(reason)


@rpc("authority", "call_remote", "reliable")
func _say_goodbye() -> void:
	_reset()
	ended.emit("The host has said goodbye for today.")


@rpc("authority", "call_remote", "reliable")
func _sync_roster(players: Dictionary) -> void:
	roster.assign(players)
	roster_changed.emit()


@rpc("authority", "call_remote", "reliable")
func _sync_clock(day: int, hour: float) -> void:
	if mode != Mode.GUEST:
		return
	if day != clock.day or absf(hour - clock.hour) > CLOCK_SNAP_HOURS:
		clock.hour = hour
	else:
		clock.hour = lerpf(clock.hour, hour, 0.3)
	clock.day = day


@rpc("authority", "call_remote", "reliable")
func _sync_visits(other_gardens: Dictionary) -> void:
	if mode == Mode.GUEST:
		visits.assign(other_gardens)


@rpc("authority", "call_remote", "reliable")
func _begin_day(day: int, hour: float, raw_garden: Dictionary, notes: Array, other_gardens: Dictionary) -> void:
	_clear_trail()
	_sync_float(FloatState.IDLE, 0)
	var received := Garden.from_dictionary(raw_garden)
	if mode != Mode.GUEST or received == null:
		return
	garden = received
	visits.assign(other_gardens)
	clock.day = day
	clock.hour = hour
	sleepers.clear()
	garden_replaced.emit()
	sleepers_changed.emit()
	var lines: Array[String] = []
	lines.assign(notes)
	day_started.emit(day, lines)


@rpc("authority", "call_remote", "reliable")
func _sync_trip(trip_now: Dictionary) -> void:
	if mode == Mode.GUEST:
		trip = trip_now
		trip_changed.emit()


@rpc("authority", "call_remote", "reliable")
func _see_off(to: String) -> void:
	if mode == Mode.GUEST and Place.find(to):
		setting_out.emit(Place.find(to))


@rpc("authority", "call_remote", "reliable")
func _arrive(place_id: String, day: int, hour: float, raw_garden: Dictionary, weather_seed: int, other_gardens: Dictionary) -> void:
	var received := Garden.from_dictionary(raw_garden)
	var place := Place.find(place_id)
	if mode != Mode.GUEST or received == null or place == null:
		return
	clock.day = day
	clock.hour = hour
	_stand_in(place, received, Weather.new(weather_seed, place.climate))
	visits.assign(other_gardens)
	_settle_in()


@rpc("authority", "call_remote", "reliable")
func _change_garden(patch: Dictionary, id: int, tool: int, spot: Vector2) -> void:
	if mode != Mode.GUEST:
		return
	garden.apply_patch(patch)
	garden_changed.emit(patch)
	tool_used.emit(id, tool as Garden.Tool, spot)


@rpc("authority", "call_remote", "reliable")
func _receive_patch(patch: Dictionary) -> void:
	if mode == Mode.GUEST:
		garden.apply_patch(patch)
		garden_changed.emit(patch)


@rpc("authority", "call_remote", "reliable")
func _sync_permissions(may_guests_build: bool, may_guests_trade: bool) -> void:
	if mode == Mode.GUEST:
		guests_may_build = may_guests_build
		guests_may_trade = may_guests_trade
		permissions_changed.emit()


@rpc("authority", "call_remote", "reliable")
func _tell(text: String) -> void:
	told.emit(text)


@rpc("authority", "call_remote", "reliable")
func _sync_sleepers(in_bed: Dictionary) -> void:
	if mode == Mode.GUEST:
		sleepers.assign(in_bed)
		sleepers_changed.emit()


@rpc("authority", "call_remote", "reliable")
func _sync_seats(taken: Dictionary) -> void:
	if mode == Mode.GUEST:
		seated.assign(taken)
		seats_changed.emit()


@rpc("authority", "call_remote", "unreliable_ordered", POSE_CHANNEL)
func _receive_pose(id: int, pose: Dictionary) -> void:
	if mode == Mode.GUEST and roster.has(id):
		pose_received.emit(id, pose)


## Send the first pose in order with the welcome or recall. Otherwise it can arrive while the
## animal is still put away, and one who sits might not move again for a while.
@rpc("authority", "call_remote", "reliable")
func _introduce_pet(id: String, state: Dictionary) -> void:
	_receive_pet(id, state)


@rpc("authority", "call_remote", "unreliable_ordered", PET_CHANNEL)
func _receive_pet(id: String, state: Dictionary) -> void:
	if mode == Mode.GUEST and garden.market.companion_here(id):
		pets[id] = state
		pet_moved.emit(id, state)


@rpc("authority", "call_remote", "reliable")
func _receive_stroke(id: String, by: int) -> void:
	if mode == Mode.GUEST and roster.has(by):
		pet_stroked.emit(id, by)


@rpc("authority", "call_remote", "reliable")
func _receive_wave(id: int) -> void:
	if roster.has(id):
		wave_received.emit(id)
