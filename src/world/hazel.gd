class_name Hazel
extends Pet
## Hazel, the red squirrel: a dash, a stop, a look around. She comes for the pinecones on the old stump
## of Mossy Wood. Once she trusts somebody she buries seeds in the beds, and forgets where.

## How far from the stump she comes out of the trees.
const COMES_FROM: Array[float] = [7.0, 5.5, 4.0, 3.0]
const LOOK_SECONDS := 4.0
## How far she goes to find open soil, and how far her gnome may go before she gives up on it.
const ROUND := 13.0
const DIG_LEASH := 16.0
## How near a stash she walks before she turns to the side of the bed, and how close to that she stands, in squares.
const DIG_REACH := 1.6
const STANDS_OFF := 0.24
const DIG_SECONDS := 3.4
const FUSS_SECONDS := 1.6
const PEEK_SECONDS := 1.5

var _squirrel := HazelModel.new()
var _look_wait := 20.0
var _stash := Vector2.INF
var _seed: Species = null
var _is_digging := false
var _fuss_left := 0.0
var _nibble_wait := 3.0
var _way_to_stump := 0.0
var _was := PetModel.Pose.STAND
var _is_coming := false
## How much longer she looks round before the last dash to the stump, or -1 when she has.
var _peek_left := -1.0


func _init() -> void:
	id = "hazel"
	model = _squirrel
	size = 0.6
	leash = 4.0
	half_length = 0.24
	lie_after = 34.0
	sleep_after = 70.0
	side = 1.0
	too_close = 0.5
	paces = [2.2, 2.6, 4.4, 7.0]
	eyes_at = Vector3(0.0, 0.54, -0.24)
	nest_kind = "hollow_stump"
	nest_spot = Vector3(-0.09, 0.17, 0.02)
	nest_door = 1.0
	waits_in = PetModel.Pose.GROOM
	# Low enough for her, and high enough to pass over the doorstep of her nest.
	needs_open = [0.36, 0.55]


func rest() -> void:
	super()
	_forget_it()
	_is_coming = false


func call_over(who: int) -> void:
	_forget_it()
	_look_wait = maxf(_look_wait, 12.0)
	if _mode == Mode.LEAD:
		_mode = Mode.REST
	super(who)


func _answer() -> void:
	_fuss_left = FUSS_SECONDS
	Sounds.play_at("chatter", global_position + Vector3.UP * 0.4, -6.0)


func _enjoy() -> void:
	_fuss_left = 0.6
	Sounds.play_at("chatter", global_position + Vector3.UP * 0.4, -8.0)


## Somebody left pinecones: she comes down from the trees for them.
func live(gnomes: Dictionary[int, Gnome], map: MapData, delta: float, wait_at := Vector3.INF) -> void:
	var is_waiting := wait_at.is_finite() and not Session.garden.market.has_companion(id)
	sleep_after = INF if is_waiting else 70.0
	lie_after = INF if is_waiting else 34.0
	waits_in = PetModel.Pose.GROOM if is_waiting else PetModel.Pose.SIT
	if is_waiting and not _is_here:
		var from := _out_of_the_trees(wait_at, map)
		if from.is_finite():
			position = from
			rotation.y = _yaw_to(wait_at)
			_is_here = true
			_is_coming = true
			_peek_left = PEEK_SECONDS
			_way_to_stump = _flat(from, wait_at)
			_mode = Mode.STROLL
			_path.assign([wait_at])
			_stuck = 0.0
			model.snap()
			show()
	if _is_coming and is_waiting:
		if _peek_left > 0.0 and _flat(position, wait_at) < _way_to_stump * 0.55:
			_peek_left -= delta
			_speed = move_toward(_speed, 0.0, 14.0 * delta)
			model.pose = PetModel.Pose.SIT
			_finish(gnomes, delta)
			return
		_walk(delta, paces[2])
		if _mode == Mode.STROLL:
			_finish(gnomes, delta)
			return
		# Whatever stopped her, the pinecones are worth one more jump.
		if _flat(position, wait_at) > 0.3:
			position = wait_at
		_is_coming = false
		_settle(PetModel.Pose.GROOM, 6.0)
		_turn_to = _yaw_to(_nearest_to(gnomes, position))
	super(gnomes, map, delta, wait_at)


func _nearest_to(gnomes: Dictionary[int, Gnome], at: Vector3) -> Vector3:
	var found := at + Vector3.FORWARD
	var best := INF
	for gnome: Gnome in gnomes.values():
		if _flat(gnome.position, at) < best:
			best = _flat(gnome.position, at)
			found = gnome.position
	return found


## An open place on the side away from the garden.
func _out_of_the_trees(stump: Vector3, map: MapData) -> Vector3:
	var away := Vector3(stump.x, 0.0, stump.z).normalized()
	for reach: float in COMES_FROM:
		for angle: float in [0.0, 25.0, -25.0, 50.0, -50.0, 80.0, -80.0]:
			var spot := map.on_ground(Vector2(stump.x, stump.z) + Vector2(away.x, away.z).rotated(deg_to_rad(angle)) * reach)
			spot = _ground(spot, spot.y)
			if spot.is_finite() and _is_comfortable(spot, map) and can_walk(spot, stump, map):
				return spot
	return Vector3.INF


func _leash_now() -> float:
	return DIG_LEASH if _is_digging else leash


func _find_something(gnome: Gnome, map: MapData) -> void:
	var luck := _dice.randf()
	var market := Session.garden.market
	if luck < 0.45:
		_stroll(gnome, map)
	elif luck < 0.7 and market.bond(id) >= 2:
		_settle(PetModel.Pose.GROOM, _dice.randf_range(7.0, 13.0))
		_turn_to = _towards(gnome) + _dice.randf_range(-0.7, 0.7)
	elif luck < 0.8 and not _is_indoors(position):
		_settle(PetModel.Pose.SNIFF, _dice.randf_range(1.5, 2.5))
	else:
		_settle(PetModel.Pose.SIT, _dice.randf_range(3.0, 7.0))


## A chance to hide a seed in open soil.
func _notice(gnome: Gnome, map: MapData, delta: float) -> bool:
	_look_wait -= delta
	var market := Session.garden.market
	if _is_digging:
		if _left <= 0.0:
			_bury(gnome)
		return true
	if _look_wait > 0.0 or market.helper() != id or _is_indoors(position) or _is_in_nest() or not ForgottenStash.is_due(market, Place.here.id):
		return false
	_look_wait = LOOK_SECONDS
	var species := ForgottenStash.pick_seed(market, Session.today().day, _dice)
	if not species:
		_look_wait = 60.0
		return false
	var spot := ForgottenStash.find_spot(Session.garden, species, Vector2(gnome.position.x, gnome.position.z), ROUND, _dice)
	if not spot.is_finite():
		return false
	var line := _way_beside(MapData.spot_position(spot), map, DIG_REACH, BERTH)
	var by_the_side := _beside_bed(spot, map)
	if line.is_empty() or _flat(gnome.position, by_the_side) > DIG_LEASH - 1.5 or not can_walk(line[-1], by_the_side, map):
		return false
	line.append(by_the_side)
	_seed = species
	_stash = spot
	_path.assign(line)
	_stuck = 0.0
	_mode = Mode.LEAD
	return true


## Outside the bed, at the side that is nearest to a spot in it.
func _beside_bed(spot: Vector2, map: MapData) -> Vector3:
	var area := Rect2(Session.garden.layout.area_of(Session.garden.bed_under(spot)))
	var best := INF
	var found := spot
	for side_of: Array in [[Vector2(area.position.x - STANDS_OFF, spot.y), spot.x - area.position.x], [Vector2(area.end.x + STANDS_OFF, spot.y), area.end.x - spot.x],
			[Vector2(spot.x, area.position.y - STANDS_OFF), spot.y - area.position.y], [Vector2(spot.x, area.end.y + STANDS_OFF), area.end.y - spot.y]]:
		if side_of[1] < best:
			best = side_of[1]
			found = side_of[0]
	var at := MapData.spot_position(found)
	return map.on_ground(Vector2(at.x, at.z))


## On her way to a bed.
func _lead(gnome: Gnome, map: MapData, away: float, delta: float) -> void:
	if away > DIG_LEASH or not _stash.is_finite():
		_forget_it()
		_set_off(gnome, map)
		return
	if _pet_left > 0.0:
		_speed = move_toward(_speed, 0.0, 9.0 * delta)
		model.pose = PetModel.Pose.SIT
		return
	_walk(delta, paces[1])
	if _mode == Mode.LEAD:
		return
	if _flat(position, MapData.spot_position(_stash)) > 1.2:
		_forget_it()
		return
	_is_digging = true
	_settle(PetModel.Pose.BOW, DIG_SECONDS)
	_turn_to = _yaw_to(MapData.spot_position(_stash))


## The seed is in the ground, and she pats it down.
func _bury(gnome: Gnome) -> void:
	var market := Session.garden.market
	var spot := _stash
	var species := _seed
	_forget_it()
	_settle(PetModel.Pose.SIT, 3.0)
	_turn_to = _towards(gnome)
	if market.helper() != id or not ForgottenStash.has_room(Session.garden, spot, species):
		return
	market.stashes[Place.here.id] = {"species": species.id, "spot": spot, "night": market.nights}
	market.stash_night = market.nights
	Session.pet_helped(id, gnome.peer_id, "Hazel has buried something in a bed. Will she remember where?")


func _set_off(gnome: Gnome, map: MapData) -> void:
	_forget_it()
	super(gnome, map)


func _forget_it() -> void:
	_stash = Vector2.INF
	_seed = null
	_is_digging = false


func _express(delta: float) -> void:
	_fuss_left = maxf(_fuss_left - delta, 0.0)
	_squirrel.fuss = 1.0 if _fuss_left > 0.0 else 0.0
	_nibble_wait -= delta
	if model.pose == PetModel.Pose.GROOM and _speed < 0.1 and _nibble_wait <= 0.0:
		_nibble_wait = 9.0
		Sounds.play_at("nibble", global_position + Vector3.UP * 0.3, -10.0)
	if model.pose != _was:
		_was = model.pose
		if _was in [PetModel.Pose.SNIFF, PetModel.Pose.BOW]:
			Sounds.play_at("scratch", global_position + Vector3.UP * 0.1, -8.0)
