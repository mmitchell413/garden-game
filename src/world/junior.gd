class_name Junior
extends Pet
## Junior, the golden retriever: always glad, always sniffing at something, and rarely far away. Once he
## trusts somebody he follows his nose to things worth finding, and waits for them to catch up.

## A second stroke within this many seconds turns him onto his back.
const BELLY_WAIT := 9.0
const BELLY_SECONDS := 6.5
const SHAKE_SECONDS := 1.6
const BOW_SECONDS := 2.2
## He pants aloud after running this long, and not again for a while.
const LONG_RUN := 4.0
const PANT_WAIT := 50.0
const SHAKE_WAIT := 80.0

## How far he smells something, and how close to it he stops.
const SCENT := 34.0
const FOUND := 1.7
## He looks back once his gnome is this far behind, and gives up on one who stays there.
const TOO_FAR := 6.5
const CAUGHT_UP := 4.2
const PATIENCE := 12.0
const SCENT_WAIT := 70.0
const BUSY := 10.0
const MOST_LEADS := 3
## A stranger calls out to whoever comes this close.
const HAIL := 13.0
const HAIL_WAIT := 14.0

## What the world knows about where an animal can walk.
var haunts: Haunts
var _goal := Vector3.INF
var _goal_key := ""
var _waited := 0.0
var _is_waiting := false
var _is_there := false
var _scent_wait := 12.0
## Where he has been today, by the night before.
var _led: Dictionary[String, int] = {}
var _leads := 0
var _led_on := -1
var _hail_wait := 0.0
var _dog := JuniorModel.new()
var _glad := 0.0
var _last_stroke := INF
var _pose_before := PetModel.Pose.STAND
var _ran := 0.0
var _pant_wait := 0.0
var _shake_wait := 0.0


func _init() -> void:
	id = "junior"
	can_sprint = true
	lost_at = MOST_CRUMBS * CRUMB
	model = _dog
	# His back comes up to a gnome's shoulder.
	size = 1.08
	leash = 3.4
	half_length = 0.42
	lie_after = 34.0
	sleep_after = 75.0
	side = 1.0
	too_close = 1.2
	nest_kind = "dog_cushion"
	nest_spot = Vector3(0.0, 0.0, -0.05)


func rest() -> void:
	super()
	_glad = 0.0
	_last_stroke = INF
	_goal = Vector3.INF


func call_over(who: int) -> void:
	if _mode == Mode.LEAD:
		# Whoever waves wants him here.
		_stop_leading()
		_mode = Mode.TRAIL
		_follows = 0
	super(who)
	if visible:
		_glad = 4.0


func _answer() -> void:
	Sounds.play_at("woof", global_position + Vector3.UP, -7.0)
	if Session.is_host() and _mode == Mode.REST and _friend_at.is_finite() and _flat(position, _friend_at) < leash:
		_settle(PetModel.Pose.BOW, BOW_SECONDS)


func stroke(who: int) -> void:
	super(who)
	# Trust first, then the belly.
	if Session.is_host() and _mode == Mode.REST and wants_belly_rub():
		_settle(PetModel.Pose.BELLY, BELLY_SECONDS)
	_last_stroke = 0.0


## Every computer keeps count, so everybody reads the same words.
func wants_belly_rub() -> bool:
	return Session.garden.market.bond(id) >= 2 and _last_stroke < BELLY_WAIT and model.pose != PetModel.Pose.SLEEP


func _enjoy() -> void:
	_glad = PET_SECONDS + 1.0
	Sounds.play_at("pant", global_position + Vector3.UP * 0.9, -5.0)


func _find_something(gnome: Gnome, map: MapData) -> void:
	var luck := _dice.randf()
	if model.pose == PetModel.Pose.BELLY:
		_settle(PetModel.Pose.SHAKE, SHAKE_SECONDS)
	elif model.pose != PetModel.Pose.SHAKE and _shake_wait <= 0.0 and not _is_indoors(position) and luck < (0.3 if _is_raining() else 0.04):
		_settle(PetModel.Pose.SHAKE, SHAKE_SECONDS)
	elif luck < 0.4 or model.pose == PetModel.Pose.SHAKE:
		_settle(PetModel.Pose.SIT, _dice.randf_range(6.0, 12.0))
	elif luck < 0.52:
		_settle(PetModel.Pose.LIE, _dice.randf_range(8.0, 14.0))
	elif luck < 0.76 and model.pose != PetModel.Pose.SNIFF:
		_settle(PetModel.Pose.SNIFF, _dice.randf_range(3.0, 5.5))
	else:
		_stroll(gnome, map)


## After a good run he sometimes asks for more.
func _arrive(gnome: Gnome, map: MapData) -> void:
	if _speed > 3.0 and _dice.randf() < 0.3:
		_settle(PetModel.Pose.BOW, BOW_SECONDS)
		_turn_to = _towards(gnome)
	else:
		_stroll(gnome, map)


## He comes in out of the rain, and everybody knows what happens next.
func _turn_up(gnome: Gnome, map: MapData) -> void:
	super(gnome, map)
	if _is_indoors(position) and _is_raining():
		_settle(PetModel.Pose.SHAKE, SHAKE_SECONDS)


func _notice(gnome: Gnome, map: MapData, delta: float) -> bool:
	_scent_wait -= delta
	var market := Session.garden.market
	if market.helper() != id or _is_indoors(position) or _is_in_nest() or model.pose in [PetModel.Pose.SLEEP, PetModel.Pose.BELLY, PetModel.Pose.SHAKE]:
		return false
	if market.bond(id) >= Market.BEST and market.gift_night != market.nights and _calm > 2.0:
		_scent_wait = maxf(_scent_wait, 15.0)
		_glad = 4.0
		_settle(PetModel.Pose.BOW, BOW_SECONDS)
		_turn_to = _towards(gnome)
		Session.pet_helped(id, gnome.peer_id, "Junior found something for you: %d %s!", true)
		return true
	# Somebody who stands still is busy with something.
	if _scent_wait > 0.0 or _calm > BUSY:
		return false
	_scent_wait = 5.0
	return _pick_up_scent(gnome, map)


## Looks for a way to the day's find, or else to something to gather.
func _pick_up_scent(gnome: Gnome, map: MapData) -> bool:
	var nights := Session.garden.market.nights
	if _led_on != nights:
		_led_on = nights
		_leads = 0
	var here := Vector2(position.x, position.z)
	# Inside the fence there is gardening to do.
	if not haunts or haunts.map != map or _leads >= MOST_LEADS or MapData.garden_distance(here) < 1.0:
		return false
	var smells := _smells(here, map)
	if smells.is_empty():
		return false
	var grid := haunts.paths_around(here, SCENT + 2.0, map.ground_at(here))
	for smell: Array in smells.slice(0, 4):
		var line := haunts.walk(grid, here, smell[1])
		if line.is_empty() or Vector2(line[-1].x, line[-1].z).distance_to(smell[1]) > 3.2 or not _is_open(line, map):
			continue
		_led[smell[0]] = nights
		_leads += 1
		_scent_wait = SCENT_WAIT
		_goal_key = smell[0]
		_goal = map.on_ground(smell[1])
		_path.assign(line)
		_mode = Mode.LEAD
		_waited = 0.0
		_is_waiting = false
		_is_there = false
		_stuck = 0.0
		_glad = 3.0
		Sounds.play_at("sniff", global_position + Vector3.UP * 0.3, -6.0)
		Session.pet_helped(id, gnome.peer_id, "Junior has picked up a scent. Follow him!")
		return true
	_scent_wait = SCENT_WAIT * 0.5
	return false


func _is_open(line: PackedVector3Array, map: MapData) -> bool:
	var from := position
	for point in line:
		if _flat(from, point) > 0.05 and not can_walk(from, point, map):
			return false
		from = point
	return true


## What there is to smell from here, the best first: a name and a place for each.
func _smells(here: Vector2, map: MapData) -> Array:
	var garden := Session.garden
	var nights := garden.market.nights
	var found: Array = []
	var find := _todays_find(map)
	if find.is_finite() and _led.get("find " + Place.here.id, -1) != nights and here.distance_to(find) < SCENT and here.distance_to(find) > 4.0:
		found.append(["find " + Place.here.id, find])
	var nodes: Array = []
	for node: int in garden.wilds.standing:
		var at: Vector2 = garden.wilds.standing[node]["at"]
		var key := "node %d" % node
		if _led.get(key, -1) != nights and here.distance_to(at) < SCENT and here.distance_to(at) > 5.0:
			nodes.append([key, at])
	nodes.sort_custom(func(a: Array, b: Array) -> bool: return here.distance_to(a[1]) < here.distance_to(b[1]))
	found.append_array(nodes)
	return found


## Where today's discovery waits, while it can be made.
static func _todays_find(map: MapData) -> Vector2:
	var market := Session.garden.market
	if Session.is_outing_done():
		return Vector2.INF
	if Place.here.id != Place.HOME:
		var local := Market.LOCAL.on(Place.here.id, Session.clock.day, market.nights)
		return Market.LOCAL.spot(Place.here, local, market.nights) if local != "" else Vector2.INF
	var outing := Session.garden.outing
	if outing.day != Session.clock.day or outing.action(Session.clock.hour, market) == "":
		return Vector2.INF
	return outing.point(map, Session.garden.first_days, market)


func _lead(gnome: Gnome, map: MapData, away: float, delta: float) -> void:
	if _pet_left > 0.0:
		# There is always time for this.
		_speed = move_toward(_speed, 0.0, 9.0 * delta)
		model.pose = PetModel.Pose.SIT
		_waited = 0.0
		return
	if away > SCENT * 0.45 or (_goal_key.begins_with("find") and Session.is_outing_done()):
		_stop_leading()
		_set_off(gnome, map)
		return
	if _is_there:
		# He points it out until his gnome comes to see.
		_waited += delta
		_speed = move_toward(_speed, 0.0, 9.0 * delta)
		_turn(delta)
		if away < 2.8 or _waited > PATIENCE:
			_stop_leading()
			_settle(PetModel.Pose.BOW, 2.5)
		return
	if _flat(position, _goal) < FOUND or (_path.size() <= 1 and (_path.is_empty() or _flat(position, _path[0]) < 0.4)):
		_is_there = true
		_waited = 0.0
		_glad = 5.0
		_path.clear()
		model.pose = PetModel.Pose.BOW
		_turn_to = _towards(gnome)
		Sounds.play_at("woof", global_position + Vector3.UP, -7.0)
		return
	if away > (CAUGHT_UP if _is_waiting else TOO_FAR):
		if not _is_waiting:
			_is_waiting = true
			_waited = 0.0
		_waited += delta
		_speed = move_toward(_speed, 0.0, 9.0 * delta)
		model.pose = PetModel.Pose.STAND
		rotation.y = rotate_toward(rotation.y, _towards(gnome), 2.4 * delta)
		if _waited > PATIENCE:
			# A find is worth another try later.
			if _goal_key.begins_with("find"):
				_led.erase(_goal_key)
			_stop_leading()
			_set_off(gnome, map)
		return
	_is_waiting = false
	_walk(delta, 3.0)
	if _mode != Mode.LEAD:
		# He met something that was not there before.
		_stop_leading()


func _stop_leading() -> void:
	_goal = Vector3.INF
	_goal_key = ""
	_is_there = false
	_scent_wait = SCENT_WAIT


static func _is_raining() -> bool:
	return Session.today().is_wet() and Session.today().strength_at(Session.clock.hour) > 0.0


## A stranger at the gate, hoping to be noticed.
func _hail(delta: float) -> void:
	_hail_wait = maxf(_hail_wait - delta, 0.0)
	_calm = 0.0
	var gnome := (get_parent() as World).own_gnome()
	if Session.is_host() and is_nan(_turn_to):
		var door := Place.here.map().door
		_turn_to = _towards(gnome) if gnome and gnome.position.distance_to(position) < HAIL else _yaw_to(Vector3(door.x, 0.0, door.y))
	if not gnome or gnome.position.distance_to(position) > HAIL:
		return
	_glad = maxf(_glad, 0.5)
	if _hail_wait <= 0.0:
		_hail_wait = HAIL_WAIT
		Sounds.play_at("woof", global_position + Vector3.UP, -7.0)


func _express(delta: float) -> void:
	if not Session.garden.market.has_companion(id):
		_hail(delta)
	_glad = maxf(_glad - delta, 0.0)
	_last_stroke += delta
	_dog.delight = 1.0 if _glad > 0.0 else 0.35 if _speed > 2.0 else 0.0
	_pant_wait = maxf(_pant_wait - delta, 0.0)
	_shake_wait = maxf(_shake_wait - delta, 0.0)
	if _speed > 3.0:
		_ran += delta
	elif _speed < 1.5:
		if _ran > LONG_RUN and _pant_wait <= 0.0:
			_pant_wait = PANT_WAIT
			Sounds.play_at("pant", global_position + Vector3.UP * 0.9, -8.0)
		_ran = 0.0
	if model.pose == _pose_before:
		return
	_pose_before = model.pose
	match model.pose:
		PetModel.Pose.SLEEP:
			Sounds.play_at("sigh", global_position + Vector3.UP * 0.4, -5.0)
		PetModel.Pose.SNIFF:
			Sounds.play_at("sniff", global_position + Vector3.UP * 0.3, -6.0)
		PetModel.Pose.SHAKE:
			_shake_wait = SHAKE_WAIT
			Sounds.play_at("shake", global_position + Vector3.UP * 0.8, -6.0)
