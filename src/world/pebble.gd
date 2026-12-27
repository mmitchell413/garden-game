class_name Pebble
extends Pet
## Pebble, the ornate box turtle: slow, steady and never late. Nobody sees her hurry, but whoever stops
## to work soon finds her coming up behind. Once she trusts somebody she goes and rests beside the plant
## that will need them soonest.

## Farther off than this and out of sight, she takes a way of her own.
const LEFT_BEHIND := 12.0
## How far behind a gnome she comes out, too far back for the camera to see.
const COMES_OUT := [7.0, 6.0, 8.5, 5.0]
const TUCK_SECONDS := 2.8
const PEEK_SECONDS := 2.4
## How far from her gnome she looks for a plant, and how far that gnome may go before she leaves it.
const ROUND := 17.0
const POST_LEASH := 20.0
const LOOK_SECONDS := 4.0
## Between one plant and the next, and between two things she has to say.
const POST_WAIT := 25.0
const HUSH_BETWEEN := 60.0
## The squares of the map that she plans her way on.
const CELL := 0.5
## How far she stays from the edge of a bed.
const BERTH := 0.42
## How close to a plant she lies down.
const BESIDE := 2.6
const LEAF_FALLS := 1.4

var _turtle := TurtleModel.new()
var _pose_before := PetModel.Pose.STAND
var _look_wait := 6.0
var _speak_wait := 0.0
## The plant she is going to or resting by, or 0.
var _plant := 0
var _plant_at := Vector3.INF
var _is_posted := false
## Plants she could find no way to, and the ones she has told about, by the night before.
var _shut: Dictionary[int, float] = {}
var _told: Dictionary[int, int] = {}
var _munch_wait := 8.0
var _everybody: Dictionary[int, Gnome] = {}


func _init() -> void:
	id = "pebble"
	model = _turtle
	size = 1.0
	leash = 4.4
	half_length = 0.24
	lie_after = 16.0
	sleep_after = 48.0
	side = -1.0
	too_close = 0.5
	paces = [0.42, 0.55, 0.9, 1.15]
	eyes_at = Vector3(0.0, 0.30, -0.45)
	nest_kind = "flowerpot_hide"
	nest_spot = Vector3(0.0, 0.03, 0.02)
	nest_door = 1.25
	cuts_corners = 0.12
	# She never does that in plain view.
	lost_at = INF
	needs_open = [0.28, 0.55]


func rest() -> void:
	super()
	_leave_plant()
	# Plants in another garden have the same numbers.
	_shut.clear()
	_told.clear()


func call_over(who: int) -> void:
	_leave_plant()
	_look_wait = POST_WAIT
	if _mode == Mode.LEAD:
		_mode = Mode.REST
	super(who)


func _answer() -> void:
	Sounds.play_at("chirr", global_position + Vector3.UP * 0.3, -6.0)
	if Session.is_host() and _mode == Mode.REST and _friend_at.is_finite() and _flat(position, _friend_at) < leash and model.pose != PetModel.Pose.SLEEP:
		_settle(PetModel.Pose.STRETCH, PEEK_SECONDS)
		_turn_to = _yaw_to(_friend_at)


## A stranger's hand sends her into her shell. Then she peeks out again.
func stroke(who: int) -> void:
	super(who)
	var step := Session.garden.market.bond(id)
	if step == 1 and Session.garden.market.greeted.has(id):
		_pet_left = 0.0
		if Session.is_host() and model.pose != PetModel.Pose.TUCK:
			_settle(PetModel.Pose.TUCK, TUCK_SECONDS)
	elif step == 0 and Session.is_host():
		_settle(PetModel.Pose.STRETCH, PEEK_SECONDS)
	elif _is_posted and Session.is_host():
		# Whoever asks is told again.
		_speak_wait = 0.0
		_told.erase(_plant)
		_tell(who)


func _enjoy() -> void:
	if Session.garden.market.bond(id) != 1:
		Sounds.play_at("chirr", global_position + Vector3.UP * 0.3, -5.0)


func live(gnomes: Dictionary[int, Gnome], map: MapData, delta: float, wait_at := Vector3.INF) -> void:
	_speak_wait = maxf(_speak_wait - delta, 0.0)
	_everybody = gnomes
	# Under her leaf she sleeps until somebody finds her.
	sleep_after = 0.0 if wait_at.is_finite() and not Session.garden.market.has_companion(id) else 48.0
	if _is_here and not wait_at.is_finite() and _mode != Mode.NEST and not _is_in_nest():
		var gnome := _companion(gnomes)
		if gnome and _flat(position, gnome.position) > (POST_LEASH if _plant else LEFT_BEHIND) and not _is_watched(position):
			_turn_up(gnome, map)
	super(gnomes, map, delta, wait_at)


## Whether somebody might be looking at a place. Only she knows how she gets around.
func _is_watched(at: Vector3) -> bool:
	for gnome: Gnome in _everybody.values():
		if absf(gnome.position.y - at.y) > 5.0:
			continue
		var gap := _flat(at, gnome.position)
		if gap < 4.5 or (gap < 30.0 and (-gnome.global_basis.z).dot(gnome.position.direction_to(at)) > 0.25):
			return true
	return false


## She comes out behind her gnome and walks the rest.
func _turn_up(gnome: Gnome, map: MapData) -> void:
	_leave_plant()
	if not _is_here or _is_indoors(gnome.position):
		super(gnome, map)
		return
	for reach: float in COMES_OUT:
		for angle: float in [180.0, 155.0, -155.0, 130.0, -130.0]:
			var way := gnome.basis * Vector3.FORWARD.rotated(Vector3.UP, deg_to_rad(angle + _dice.randf_range(-8.0, 8.0)))
			var spot := _ground(gnome.position + way * reach, gnome.position.y)
			if spot.is_finite() and not _is_watched(spot) and _is_comfortable(spot, map) and can_walk(spot, gnome.position, map):
				position = spot
				rotation.y = _towards(gnome)
				_nest_at = Vector3.INF
				_path.clear()
				_speed = 0.0
				_settle(PetModel.Pose.STAND, 0.3)
				model.snap()
				return
	if absf(position.y - gnome.position.y) > 5.0:
		# Through a door she comes along like the others.
		super(gnome, map)


## Where another animal would appear out of nowhere, she waits until nobody is looking.
func _set_off(gnome: Gnome, map: MapData) -> void:
	_leave_plant()
	if _is_shut_in() or can_walk(position, gnome.position, map) or _knows_the_trail(gnome, map):
		super(gnome, map)
	else:
		_settle(PetModel.Pose.SIT, 3.0)


func _knows_the_trail(gnome: Gnome, map: MapData) -> bool:
	for point: Vector3 in _trails.get(gnome.peer_id, []):
		if _flat(position, point) < 7.0 and can_walk(position, point, map):
			return true
	return false


func _leash_now() -> float:
	return POST_LEASH if _is_posted else leash


func _stroll(gnome: Gnome, map: MapData) -> void:
	if _is_posted:
		_settle(PetModel.Pose.SIT, 4.0)
	else:
		super(gnome, map)


func _find_something(gnome: Gnome, map: MapData) -> void:
	var luck := _dice.randf()
	if model.pose == PetModel.Pose.TUCK:
		_settle(PetModel.Pose.SIT, PEEK_SECONDS)
		_turn_to = _towards(gnome)
	elif _is_posted:
		_tell(friend)
		_settle(PetModel.Pose.LIE if luck < 0.7 else PetModel.Pose.SIT, _dice.randf_range(6.0, 11.0))
	elif luck < 0.3:
		_settle(PetModel.Pose.SIT, _dice.randf_range(5.0, 10.0))
	elif luck < 0.6 and not _is_indoors(position):
		# There is always a bit of clover to nibble.
		_settle(PetModel.Pose.SNIFF, _dice.randf_range(4.0, 7.0))
	elif luck < 0.75:
		_settle(PetModel.Pose.LIE, _dice.randf_range(8.0, 14.0))
	else:
		_stroll(gnome, map)


## A chance to go where somebody will be needed next.
func _notice(gnome: Gnome, map: MapData, delta: float) -> bool:
	_look_wait -= delta
	var market := Session.garden.market
	if _look_wait > 0.0 or market.helper() != id or _is_indoors(position) or _is_in_nest() or model.pose == PetModel.Pose.TUCK:
		return false
	_look_wait = LOOK_SECONDS
	var garden := Session.garden
	var now := Time.get_ticks_msec() / 1000.0
	var around := Vector2(gnome.position.x, gnome.position.z)
	var need := NextNeed.soonest(garden, Session.today(), around, func(plant: int) -> bool:
		var at := MapData.spot_position(garden.plants[plant]["spot"])
		return around.distance_to(Vector2(at.x, at.z)) < ROUND and _shut.get(plant, 0.0) <= now)
	if need.is_empty():
		_leave_plant()
		return false
	if need.id == _plant:
		return false
	if _is_posted and garden.plants.has(_plant):
		# She only gets up again for something that is more pressing.
		var old := NextNeed.of(garden, _plant, Session.today())
		if not old.is_empty() and NextNeed.pressing(old) <= NextNeed.pressing(need):
			return false
	var line := _way_to_plant(MapData.spot_position(garden.plants[need.id]["spot"]), map)
	if line.is_empty():
		_shut[need.id] = now + 60.0
		return false
	_plant = need.id
	_plant_at = MapData.spot_position(garden.plants[_plant]["spot"])
	_is_posted = false
	_path.assign(line)
	_stuck = 0.0
	_mode = Mode.LEAD
	return true


## On her way to a plant.
func _lead(gnome: Gnome, map: MapData, away: float, delta: float) -> void:
	if away > POST_LEASH or not Session.garden.plants.has(_plant):
		_set_off(gnome, map)
		return
	if _pet_left > 0.0:
		_speed = move_toward(_speed, 0.0, 9.0 * delta)
		model.pose = PetModel.Pose.STAND
		return
	_walk(delta, paces[2])
	if _mode == Mode.LEAD:
		return
	if _flat(position, _plant_at) > BESIDE + 0.4:
		# Something new stood in the way.
		_shut[_plant] = Time.get_ticks_msec() / 1000.0 + 60.0
		_leave_plant()
		return
	_is_posted = true
	_look_wait = POST_WAIT
	_settle(PetModel.Pose.SIT, 7.0)
	_turn_to = _yaw_to(_plant_at) + 0.5
	stare_at = _plant_at + Vector3.UP * 0.3
	_tell(gnome.peer_id)


func _tell(who: int) -> void:
	var market := Session.garden.market
	if _speak_wait > 0.0 or _told.get(_plant, -1) == market.nights:
		return
	var need := NextNeed.of(Session.garden, _plant, Session.today())
	if need.is_empty():
		return
	_speak_wait = HUSH_BETWEEN
	_told[_plant] = market.nights
	var title := Session.garden.species_of(_plant).title.to_lower()
	var tip := NextNeed.words(need) if market.bond(id) >= Market.BEST else "It could use you today." if need.nights == 0 else "It will need you next."
	Session.pet_helped(id, who, "Pebble has settled down beside the %s. %s" % [title, tip])


func _leave_plant() -> void:
	_plant = 0
	_is_posted = false
	stare_at = Vector3.INF


## A walk around the beds to an open place beside a plant.
func _way_to_plant(at: Vector3, map: MapData) -> PackedVector3Array:
	var here := Vector2(position.x, position.z)
	var goal := Vector2(at.x, at.z)
	var area := Rect2(here, Vector2.ZERO).expand(goal).grow(4.0)
	var grid := AStarGrid2D.new()
	grid.region = Rect2i(Vector2i((area.position / CELL).floor()), Vector2i((area.size / CELL).ceil()) + Vector2i.ONE)
	grid.cell_size = Vector2.ONE * CELL
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	grid.update()
	var room := PhysicsShapeQueryParameters3D.new()
	room.shape = SphereShape3D.new()
	(room.shape as SphereShape3D).radius = 0.26
	room.collision_mask = Gnome.WORLD_LAYER
	var space := get_world_3d().direct_space_state
	for x in range(grid.region.position.x, grid.region.end.x):
		for y in range(grid.region.position.y, grid.region.end.y):
			var cell := Vector2i(x, y)
			var ground := map.on_ground(Vector2(cell) * CELL)
			var is_open := not _is_wet(ground, map) and not _is_planted(ground) and not _is_by_a_bed(ground)
			if is_open:
				room.transform.origin = ground + Vector3.UP * 0.5
				is_open = space.intersect_shape(room, 1).is_empty()
			grid.set_point_solid(cell, not is_open)
	var start := Vector2i((here / CELL).round())
	grid.set_point_solid(start, false)
	var places: Array[Vector2i] = []
	for x in range(-6, 7):
		for y in range(-6, 7):
			var cell := Vector2i((goal / CELL).round()) + Vector2i(x, y)
			if grid.is_in_boundsv(cell) and not grid.is_point_solid(cell) and goal.distance_to(Vector2(cell) * CELL) < BESIDE:
				places.append(cell)
	places.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return goal.distance_to(Vector2(a) * CELL) < goal.distance_to(Vector2(b) * CELL))
	for cell: Vector2i in places.slice(0, 6):
		var line := grid.get_point_path(start, cell)
		var way := PackedVector3Array()
		var from := position
		var i := 1
		while i < line.size():
			# As far ahead as she can go in a straight line.
			var next := mini(i + 9, line.size() - 1)
			while next > i and not (_is_clear(grid, from, line[next]) and can_walk(from, map.on_ground(line[next]), map)):
				next -= 1
			from = map.on_ground(line[next])
			way.append(from)
			i = next + 1
		if not way.is_empty() and can_walk(position, way[0], map):
			return way
	return PackedVector3Array()


static func _is_by_a_bed(at: Vector3) -> bool:
	for i in 8:
		if Session.garden.layout.bed_at(MapData.square_at(at + Vector3.FORWARD.rotated(Vector3.UP, i * TAU / 8.0) * BERTH)):
			return true
	return false


## Whether a straight line keeps to open squares.
static func _is_clear(grid: AStarGrid2D, from: Vector3, to: Vector2) -> bool:
	var start := Vector2(from.x, from.z)
	var steps := ceili(start.distance_to(to) / (CELL * 0.5))
	for i in range(2, steps + 1):
		var cell := Vector2i((start.lerp(to, float(i) / steps) / CELL).round())
		if grid.is_in_boundsv(cell) and grid.is_point_solid(cell):
			return false
	return true


func _express(delta: float) -> void:
	var is_met := Session.garden.market.has_companion(id)
	_turtle.leaf = move_toward(_turtle.leaf, 0.0, delta / LEAF_FALLS) if is_met else 1.0
	if _is_posted and _left < 1.0:
		# From then on she looks at whoever comes by.
		stare_at = Vector3.INF
	_munch_wait -= delta
	if model.pose == PetModel.Pose.SNIFF and _munch_wait <= 0.0:
		_munch_wait = 26.0
		Sounds.play_at("munch", global_position + Vector3.UP * 0.2, -9.0)
	if model.pose == _pose_before:
		return
	_pose_before = model.pose
	if model.pose == PetModel.Pose.TUCK:
		Sounds.play_at("huff", global_position + Vector3.UP * 0.2, -6.0)
