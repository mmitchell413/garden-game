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
const BASKET := "willow_basket"
const BASKET_SPOT := Vector3(-0.12, 0.0, -0.06)
## The bench he naps on by day, where he lies on it, and where he jumps up from.
const PERCH := "sunny_perch"
const PERCH_SPOT := Vector3(-0.145, 0.665, -0.01)
const HOP_SECONDS := 0.5
## Things of his own, and how far in front of them he stops.
const PLAYTHINGS: Dictionary[String, float] = {"scratching_log": 0.8, "felt_moth": 1.05}
const PLAY_REACH := 7.0
const MOTH := Vector3(0.0, 0.8, 0.42)
const BATS := 3

## The animals of today, which the world knows.
var wildlife: Wildlife
var _watched: Roamer
var _watch_left := 0.0
var _unseen := 0.0
var _look_wait := 0.0
var _seen: Dictionary[String, int] = {}
var _slow_blink := 0.0
## The piece he is on his way to, or busy with.
var _plaything := 0
var _bats_left := 0
var _bat_wait := 0.0
## Below 0 when he is not in the air.
var _hop := -1.0
var _hop_from := Vector3.ZERO
var _hop_to := Vector3.ZERO


func _init() -> void:
	id = "zen"
	can_sprint = true
	lost_at = MOST_CRUMBS * CRUMB
	model = ZenModel.new()
	# His shoulder comes up to a gnome's, as a small cat's would.
	size = 0.84
	nest_kind = BASKET
	nest_spot = BASKET_SPOT


func rest() -> void:
	super()
	_watched = null
	_plaything = 0
	_hop = -1.0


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
	if _hop >= 0.0:
		_fly(delta)
		return
	if _plaything and (_mode not in [Mode.REST, Mode.STROLL] or _pet_left > 0.0 or wait_at.is_finite()):
		_forget_plaything()
	if nest_kind == PERCH and not _is_in_nest():
		_nest_in(BASKET, BASKET_SPOT, PI)
	super(gnomes, map, delta, wait_at)


## He sees well in the dusk, and opens an eye in his basket. A best friend keeps watch all day.
func _notice(gnome: Gnome, _map: MapData, delta: float) -> bool:
	var market := Session.garden.market
	if _plaything:
		_play(delta)
		return true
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


func _nest_in(kind: String, spot: Vector3, turned: float) -> void:
	nest_kind = kind
	nest_spot = spot
	nest_turn = turned


## The closest piece of these kinds that he can walk up to, or 0. Sets off to it.
func _walk_up_to(kinds: Array, gnome: Gnome, map: MapData) -> bool:
	var pieces := Session.garden.layout.pieces
	var nearest := PLAY_REACH
	var way: Array[Vector3] = []
	for piece_id in pieces:
		var piece := pieces[piece_id]
		if piece["kind"] not in kinds or piece["inside"] != _is_indoors(position):
			continue
		var front := _ground(BuildView.pose_of(piece) * Vector3(0.0, 0.0, PLAYTHINGS.get(piece["kind"], 0.75)), position.y)
		if not front.is_finite() or _flat(front, gnome.position) >= nearest or others.any(func(other: Pet) -> bool: return other.visible and _flat(other.position, front) < 0.9):
			continue
		if can_walk(position, front, map):
			way.assign([front])
		elif can_walk(position, gnome.position, map) and can_walk(gnome.position, front, map):
			way.assign([gnome.position, front])
		else:
			continue
		nearest = _flat(front, gnome.position)
		_plaything = piece_id
	if way.is_empty():
		return false
	_nest_at = Vector3.INF
	_mode = Mode.STROLL
	_stuck = 0.0
	_path.assign(way)
	_bats_left = BATS
	_bat_wait = 0.7
	return true


func _forget_plaything() -> void:
	_plaything = 0
	if not _watched:
		stare_at = Vector3.INF


## What he came for, once he stands in front of it.
func _play(delta: float) -> void:
	var piece: Dictionary = Session.garden.layout.pieces.get(_plaything, {})
	if piece.is_empty() or _flat(BuildView.pose_of(piece).origin, position) > 1.4:
		_forget_plaything()
		return
	var pose := BuildView.pose_of(piece)
	_turn_to = _yaw_to(pose.origin)
	_bat_wait -= delta
	if absf(angle_difference(rotation.y, _turn_to)) > 0.12 or _bat_wait > 0.0:
		return
	match piece["kind"]:
		PERCH:
			_nest_id = _plaything
			_forget_plaything()
			_leap(pose * PERCH_SPOT)
		"scratching_log":
			_forget_plaything()
			_settle(PetModel.Pose.STRETCH, STRETCH_SECONDS)
			Sounds.play_at("scratch", pose * Vector3(0.0, 0.65, 0.14), -7.0)
		"felt_moth":
			stare_at = pose * MOTH
			if _bats_left == 0:
				_forget_plaything()
				_settle(PetModel.Pose.SIT, 4.0)
				return
			_bats_left -= 1
			_bat_wait = _dice.randf_range(1.3, 2.4)
			_settle(PetModel.Pose.SIT, 4.0)
			Session.pet_plays(_plaything)


func _leap(to: Vector3) -> void:
	_hop = 0.0
	_hop_from = position
	_hop_to = to
	_mode = Mode.REST
	_path.clear()
	model.pose = PetModel.Pose.STAND


func _fly(delta: float) -> void:
	_hop = minf(_hop + delta / HOP_SECONDS, 1.0)
	position = _hop_from.lerp(_hop_to, smoothstep(0.0, 1.0, _hop)) + Vector3.UP * 0.3 * sin(PI * _hop)
	model.rotation.x = 0.5 * cos(PI * _hop) * signf(_hop_to.y - _hop_from.y + 0.01)
	_animate(delta)
	if _hop < 1.0:
		return
	_hop = -1.0
	if _hop_to.y > _hop_from.y + 0.3:
		_nest_in(PERCH, PERCH_SPOT, PI / 2.0)
		_nest_at = _hop_to
		_nest_yaw = Session.garden.layout.pieces.get(_nest_id, {}).get("turn", 0.0) + nest_turn
		_turn_to = _nest_yaw
		_settle(PetModel.Pose.SIT, 2.2)
	else:
		_nest_in(BASKET, BASKET_SPOT, PI)
		_nest_at = Vector3.INF
		_settle(PetModel.Pose.STAND, 0.3)


## Down from the bench before he goes anywhere else.
func _jump_down() -> bool:
	if nest_kind != PERCH or not _is_in_nest():
		return false
	var piece: Dictionary = Session.garden.layout.pieces.get(_nest_id, {})
	var floor_at := _ground(BuildView.pose_of(piece) * Vector3(-0.145, 0.0, 0.8), position.y - PERCH_SPOT.y) if piece.get("kind") == PERCH else Vector3.INF
	if not floor_at.is_finite():
		return false
	_turn_to = NAN
	rotation.y = _yaw_to(floor_at)
	_leap(floor_at)
	return true


func _set_off(gnome: Gnome, map: MapData) -> void:
	if not _jump_down():
		super(gnome, map)


func _stroll(gnome: Gnome, map: MapData) -> void:
	if not _jump_down():
		super(gnome, map)


## The bench by day, and his basket when it is dark or there is no bench.
func _head_for_nest(gnome: Gnome, map: MapData) -> bool:
	if SkyRig.darkness(Session.clock.hour) < DUSK and _walk_up_to([PERCH], gnome, map):
		return true
	return super(gnome, map)


func _find_something(gnome: Gnome, map: MapData) -> void:
	if _dice.randf() < 0.3 and _walk_up_to(PLAYTHINGS.keys(), gnome, map):
		return
	var luck := _dice.randf()
	if luck < 0.3 or model.pose == PetModel.Pose.STAND:
		_settle(PetModel.Pose.SIT, _dice.randf_range(6.0, 12.0))
	elif luck < 0.55:
		_settle(PetModel.Pose.GROOM, _dice.randf_range(4.0, 7.0))
	elif luck < 0.7:
		_settle(PetModel.Pose.LIE, _dice.randf_range(8.0, 14.0))
	else:
		_stroll(gnome, map)
