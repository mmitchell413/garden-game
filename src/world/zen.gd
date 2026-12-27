class_name Zen
extends Pet
## Zen, the tuxedo cat: unhurried, tidy, and asleep before anybody else. Once he trusts somebody he
## watches for animals that the journal is missing.

## How far off he notices an animal, and how long he stares at it.
const SIGHT := 26.0
const STARE_SECONDS := 9.0
const LOOK_SECONDS := 2.0
## Between one animal and the next.
const STARE_WAIT := 45.0
const DUSK := 0.35
## He loses interest in an animal that stays behind something this long.
const LOST_SIGHT := 3.0
## An animal of this height can be noticed from as far as he sees. Smaller ones have to be closer.
const EASY_TO_SEE := 0.5
const BLINK_SECONDS := 2.4

## The animals of today, which the world knows.
var wildlife: Wildlife
var _watched: Roamer
var _watch_left := 0.0
var _unseen := 0.0
var _look_wait := 0.0
var _seen: Dictionary[String, int] = {}
var _slow_blink := 0.0


func _init() -> void:
	id = "zen"
	model = ZenModel.new()
	# His shoulder comes up to a gnome's, as a small cat's would.
	size = 0.84
	nest_kind = "willow_basket"
	nest_spot = Vector3(-0.12, 0.0, -0.06)


func rest() -> void:
	super()
	_watched = null


func _answer() -> void:
	Sounds.play_at("meow", global_position + Vector3.UP, -8.0)
	if Session.garden.market.bond(id) >= 2:
		_slow_blink = BLINK_SECONDS


func _enjoy() -> void:
	Sounds.play_at("purr", global_position + Vector3.UP * 0.8, -5.0)


func _express(delta: float) -> void:
	_slow_blink = maxf(_slow_blink - delta, 0.0)
	model.drowse = sin(PI * clampf(_slow_blink / (BLINK_SECONDS - 0.6), 0.0, 1.0)) * 0.9


func live(gnomes: Dictionary[int, Gnome], map: MapData, delta: float, wait_at := Vector3.INF) -> void:
	# Whatever ends his rest ends the stare as well.
	if _watched and (_mode != Mode.REST or _pet_left > 0.0 or wait_at.is_finite() or not is_instance_valid(_watched.body)):
		_stop_staring()
	super(gnomes, map, delta, wait_at)


## He sees well in the dusk, and opens an eye in his basket. A best friend keeps watch all day.
func _notice(gnome: Gnome, _map: MapData, delta: float) -> bool:
	var market := Session.garden.market
	if _watched:
		_watch_left -= delta
		var is_there := is_instance_valid(_watched.body) and _watched.is_here
		_unseen = 0.0 if is_there and _can_see(_watched, SIGHT + 6.0) else _unseen + delta
		if _watch_left <= 0.0 or not is_there or _unseen > LOST_SIGHT:
			_stop_staring()
			return false
		stare_at = _watched.center()
		if absf(angle_difference(rotation.y, _yaw_to(stare_at))) > 0.5:
			_turn_to = _yaw_to(stare_at)
		return true
	_look_wait -= delta
	if _look_wait > 0.0 or not wildlife or market.helper() != id or (model.pose == PetModel.Pose.SLEEP and not _is_in_nest()) or _is_indoors(position):
		return false
	_look_wait = LOOK_SECONDS
	if market.bond(id) < Market.BEST and SkyRig.darkness(Session.clock.hour) < DUSK:
		return false
	var nearest := SIGHT
	for roamer: Roamer in wildlife.roamers.values():
		var gap := position.distance_to(roamer.center()) if roamer.is_here else INF
		if gap < nearest and not roamer.recorded() and _seen.get(roamer.id, -1) != market.nights and _can_see(roamer, SIGHT * clampf(roamer.height / EASY_TO_SEE, 0.3, 1.0)):
			nearest = gap
			_watched = roamer
	if not _watched:
		return false
	_seen[_watched.id] = market.nights
	_watch_left = STARE_SECONDS
	_unseen = 0.0
	_look_wait = STARE_WAIT
	stare_at = _watched.center()
	_turn_to = _yaw_to(stare_at)
	_settle(PetModel.Pose.SIT, STARE_SECONDS + 2.0)
	Session.pet_helped(id, gnome.peer_id, "Zen is staring at something. An animal your journal is missing?")
	return true


func _can_see(roamer: Roamer, reach: float) -> bool:
	return roamer.is_here and position.distance_to(roamer.center()) < reach and wildlife.clear_view(position + Vector3.UP * 0.9, roamer.center(), roamer.slack())


func _stop_staring() -> void:
	_watched = null
	stare_at = Vector3.INF
	_look_wait = STARE_WAIT


func _find_something(gnome: Gnome, map: MapData) -> void:
	var luck := _dice.randf()
	if luck < 0.3 or model.pose == PetModel.Pose.STAND:
		_settle(PetModel.Pose.SIT, _dice.randf_range(6.0, 12.0))
	elif luck < 0.55:
		_settle(PetModel.Pose.GROOM, _dice.randf_range(4.0, 7.0))
	elif luck < 0.7:
		_settle(PetModel.Pose.LIE, _dice.randf_range(8.0, 14.0))
	else:
		_stroll(gnome, map)
