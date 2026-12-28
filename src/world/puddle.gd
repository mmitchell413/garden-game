class_name Puddle
extends Pet
## Puddle, the mallard hen. A pond is no obstacle to her: she swims across it, tips up to look for food,
## and comes out to shake herself dry. Once she trusts somebody she finds the spot where a fish is
## waiting that they have never caught.

const DRAFT := DuckModel.DRAFT
## Snow deeper than this brings ice to the pond.
const ICE := 0.12
## How near a pond has to be for a swim, how far her gnome may go before she comes out, and how long she stays in.
const POND_NEAR := 9.5
const SWIM_LEASH := 11.0
const SWIM_SECONDS := Vector2(24.0, 50.0)
const SWIM_WAIT := Vector2(35.0, 80.0)
## How near a gnome has to be to the pond before she goes to look for a fish.
const ROUND := 15.0
const LOOK_SECONDS := 3.0
## She floats this far to the side of the fish, where no line comes down.
const ASIDE := 1.05
const HINT_SECONDS := 4.5
## Seconds before she looks for a way to the fish again, if there was none.
const NO_WAY_SECONDS := 30.0
const SHAKE_SECONDS := 1.5
const FLAP_SECONDS := 1.7
## Rings on the water around her.
const RINGS := 6
const RING_SECONDS := 1.7

var _duck := DuckModel.new()
var _look_wait := 6.0
var _swim_wait := 12.0
var _swim_left := 0.0
var _is_bathing := false
## Set while she goes to a fish and stays beside it.
var _seeks_fish := false
var _is_posted := false
var _hint_left := 0.0
## The night before she last looked towards the pond for somebody far away from it.
var _hinted := -1
var _is_wet_through := false
## Whether whoever she is with has been told about this fish.
var _has_told := false
var _was := PetModel.Pose.STAND
var _was_afloat := false
var _mutter_wait := 5.0
var _cork := Session.FloatState.IDLE
var _rings: Array[MeshInstance3D] = []
var _ring_ages: Array[float] = []
var _ring_wait := 0.0
var _clock := 0.0
var _is_frozen := false
var _ice_check := 0.0


func _init() -> void:
	id = "puddle"
	model = _duck
	size = 0.62
	leash = 4.2
	half_length = 0.16
	lie_after = 30.0
	sleep_after = 62.0
	side = 1.0
	too_close = 0.5
	paces = [0.75, 1.1, 2.6, 5.4]
	eyes_at = Vector3(0.0, 0.50, -0.26)
	nest_kind = "reed_nest"
	nest_spot = Vector3(0.0, 0.085, 0.02)
	nest_door = 1.0
	waits_in = PetModel.Pose.STAND
	# From one side of the widest pond to the other.
	lost_at = 23.0
	needs_open = [0.32, 0.55]


func rest() -> void:
	super()
	_leave_water()
	_is_wet_through = false
	_look_wait = 6.0


func _leave_water() -> void:
	_is_bathing = false
	_seeks_fish = false
	_is_posted = false
	_has_told = false
	_hint_left = 0.0
	stare_at = Vector3.INF


func call_over(who: int) -> void:
	_leave_water()
	_look_wait = 14.0
	_swim_wait = maxf(_swim_wait, 20.0)
	if _mode == Mode.LEAD:
		_mode = Mode.REST
	super(who)


func _answer() -> void:
	_quack(-5.0)


func _enjoy() -> void:
	Sounds.play_at("mutter", global_position + Vector3.UP * 0.4, -7.0)


## Whoever asks beside the fish is told again.
func stroke(who: int) -> void:
	super(who)
	if _is_posted and Session.is_host():
		Session.show_fish(who)


func _quack(loud: float) -> void:
	_duck.chatter = 1.0
	Sounds.play_at("quack", global_position + Vector3.UP * 0.4, loud)


# --- Water -------------------------------------------------------------------------------------

static func _is_pond(at: Vector3, map: MapData) -> bool:
	return not _is_indoors(at) and map.pond_distance(Vector2(at.x, at.z)) < 0.3


## Whether the pond is open. Under snow it carries ice.
func _is_open_water() -> bool:
	if _clock >= _ice_check:
		_ice_check = _clock + 2.0
		_is_frozen = Session.weather.snow_depth(Session.clock.day, Session.clock.hour) >= ICE
	return not _is_frozen


## How high the water stands here, or far below her where there is none.
static func _water_at(at: Vector3, map: MapData) -> float:
	return -INF if _is_indoors(at) else MapData.WATER_LEVEL if _is_pond(at, map) else map.sea


## Where her feet are, or her belly when the water carries her. Ice carries her feet.
func _afloat(at: Vector3, map: MapData) -> Vector3:
	var is_ice := _is_pond(at, map) and not _is_open_water()
	return Vector3(at.x, maxf(at.y, _water_at(at, map) - (0.0 if is_ice else DRAFT * size)), at.z)


func _is_afloat() -> bool:
	var map := Place.here.map()
	if _is_pond(position, map) and not _is_open_water():
		return false
	return map.height_at(position.x, position.z) < _water_at(position, map) - DRAFT * size


func _ground(at: Vector3, height: float) -> Vector3:
	var spot := super(at, height)
	return _afloat(spot, Place.here.map()) if spot.is_finite() else spot


func _keeps_out(at: Vector3, map: MapData) -> bool:
	if _is_pond(at, map):
		# She can still get off a pond that has frozen under her.
		return not _is_open_water() and not _is_pond(position, map)
	return super(at, map) and map.height_at(at.x, at.z) > map.sea


## The deep part of a pond is closed to gnomes only.
func _open_to_it() -> Array[RID]:
	var walls: Array[RID] = []
	for wall: CollisionObject3D in get_tree().get_nodes_in_group(&"pond_deep"):
		walls.append(wall.get_rid())
	return walls


func can_walk(from: Vector3, to: Vector3, map: MapData) -> bool:
	return super(_afloat(from, map), _afloat(to, map), map)


func _walk(delta: float, pace: float) -> void:
	super(delta, minf(pace, 1.25) if _duck.swim > 0.5 else pace)


func _leash_now() -> float:
	return ROUND + 3.0 if _seeks_fish else SWIM_LEASH if _is_bathing else leash


## An open stretch of water that she can swim to without pushing through the lily pads.
func _find_water(gnome: Gnome, map: MapData) -> Vector3:
	var here := Vector2(position.x, position.z)
	for i in 14:
		var spot := map.pond + Vector2.from_angle(_dice.randf() * TAU) * sqrt(_dice.randf()) * (map.pond_radius - 1.7)
		if spot.distance_to(Vector2(gnome.position.x, gnome.position.z)) > SWIM_LEASH - 1.5 or spot.distance_to(here) < 1.2:
			continue
		if not Scenery.LILY_SPOTS.all(func(pad: Vector3) -> bool: return _off_line(map.pond + Vector2(pad.x, pad.z), here, spot) > 0.95):
			continue
		var at := _afloat(map.on_ground(spot), map)
		if can_walk(position, at, map):
			return at
	return Vector3.INF


static func _off_line(point: Vector2, from: Vector2, to: Vector2) -> float:
	return point.distance_to(Geometry2D.get_closest_point_to_segment(point, from, to))


func _go_swimming(gnome: Gnome, map: MapData) -> bool:
	if _is_indoors(position) or not _is_open_water() or map.pond_distance(Vector2(gnome.position.x, gnome.position.z)) > POND_NEAR - map.pond_radius * 0.5:
		return false
	var spot := _find_water(gnome, map)
	if not spot.is_finite():
		return false
	if not _is_bathing:
		_swim_left = _dice.randf_range(SWIM_SECONDS.x, SWIM_SECONDS.y)
	_is_bathing = true
	_nest_at = Vector3.INF
	_path.assign([spot])
	_stuck = 0.0
	_mode = Mode.LEAD
	return true


# --- What she does -----------------------------------------------------------------------------

func live(gnomes: Dictionary[int, Gnome], map: MapData, delta: float, wait_at := Vector3.INF) -> void:
	if wait_at.is_finite() and not Session.garden.market.has_companion(id):
		# A stranger preens on the water and keeps an eye on whoever fishes.
		lie_after = INF
		sleep_after = INF
		waits_in = PetModel.Pose.GROOM if fposmod(_clock, 17.0) < 5.0 else PetModel.Pose.STAND
	else:
		# Beside a fish she stays awake and watches the cork.
		lie_after = INF if _is_posted else 30.0
		sleep_after = INF if _is_posted else 62.0
		waits_in = PetModel.Pose.SIT
	super(gnomes, map, delta, _afloat(wait_at, map) if wait_at.is_finite() else wait_at)


func _set_off(gnome: Gnome, map: MapData) -> void:
	if _is_posted:
		# She has shown it, and now her gnome has other plans.
		_look_wait = 45.0
	_leave_water()
	_swim_wait = maxf(_swim_wait, 8.0)
	super(gnome, map)


func _arrive(gnome: Gnome, map: MapData) -> void:
	if _is_wet_through and _duck.swim < 0.1:
		_is_wet_through = false
		_settle(PetModel.Pose.SHAKE, SHAKE_SECONDS)
		return
	super(gnome, map)


func _find_something(gnome: Gnome, map: MapData) -> void:
	var step := Session.garden.market.bond(id)
	var luck := _dice.randf()
	if _is_posted:
		_wait_by_fish(gnome, luck, step)
	elif _is_bathing or _is_afloat():
		_bathe(gnome, map, luck, step)
	elif _is_wet_through:
		_is_wet_through = false
		_settle(PetModel.Pose.SHAKE, SHAKE_SECONDS)
	elif _swim_wait <= 0.0 and _go_swimming(gnome, map):
		return
	elif luck < 0.28:
		_stroll(gnome, map)
	elif luck < 0.50:
		_settle(PetModel.Pose.GROOM, _dice.randf_range(4.0, 8.0))
	elif luck < 0.68 and not _is_indoors(position):
		_settle(PetModel.Pose.SNIFF, _dice.randf_range(3.0, 6.0))
	elif luck < 0.76 and _calm < 12.0 and _duck.pose in [PetModel.Pose.STAND, PetModel.Pose.GROOM, PetModel.Pose.SHAKE]:
		_settle(PetModel.Pose.STRETCH, FLAP_SECONDS)
	else:
		_settle(PetModel.Pose.SIT, _dice.randf_range(5.0, 10.0))


## In the water: a few strokes, a look for food, and some preening.
func _bathe(gnome: Gnome, map: MapData, luck: float, step: int) -> void:
	if _swim_left <= 0.0 or not _is_open_water():
		_swim_wait = _dice.randf_range(SWIM_WAIT.x, SWIM_WAIT.y)
		_set_off(gnome, map)
	elif luck < 0.34 and step >= 2:
		_settle(PetModel.Pose.BOW, _dice.randf_range(3.0, 5.0))
	elif luck < 0.50:
		_settle(PetModel.Pose.SNIFF, _dice.randf_range(3.0, 5.0))
	elif luck < 0.64:
		_settle(PetModel.Pose.GROOM, _dice.randf_range(4.0, 7.0))
	elif not _go_swimming(gnome, map):
		_settle(PetModel.Pose.STAND, _dice.randf_range(2.0, 4.0))


## Beside the fish: she looks at it, then at her gnome, and puts her head under.
func _wait_by_fish(gnome: Gnome, luck: float, step: int) -> void:
	if _duck.swim < 0.5:
		_settle(PetModel.Pose.STAND if luck < 0.6 else PetModel.Pose.SIT, 5.0)
	elif luck < 0.4:
		_settle(PetModel.Pose.SNIFF, _dice.randf_range(2.5, 4.0))
	elif luck < 0.65 and step >= 2:
		_settle(PetModel.Pose.BOW, _dice.randf_range(2.5, 4.0))
	else:
		_settle(PetModel.Pose.STAND, _dice.randf_range(3.0, 5.0))
	_turn_to = _yaw_to(_fish_at())


func _fish_at() -> Vector3:
	var map := Place.here.map()
	return Vector3(map.fish_point.x, MapData.WATER_LEVEL, map.fish_point.y)


## A chance to show somebody a fish.
func _notice(gnome: Gnome, map: MapData, delta: float) -> bool:
	_swim_wait -= delta
	_swim_left -= delta
	_look_wait -= delta
	if _hint_left > 0.0:
		_hint_left -= delta
		if _hint_left <= 0.0:
			stare_at = Vector3.INF
	if _is_posted and Session.cork != _cork:
		_cork = Session.cork
		if _cork == Session.FloatState.BITE:
			# She sees the cork go under.
			_duck.chatter = 1.0
			_settle(PetModel.Pose.STAND, 4.0)
			_turn_to = _yaw_to(_fish_at())
			_quack(-7.0)
			return true
	var market := Session.garden.market
	if _is_posted and (Session.fish_sense() == "" or not (_is_open_water() or _is_on_bank(map))):
		_leave_water()
		_is_bathing = _is_afloat()
		_swim_left = 14.0
		if Session.garden.fished_on != Session.clock.day:
			# The day is over, or the pond has frozen.
			return false
		# Somebody has caught it, so she claps her wings.
		_quack(-4.0)
		_settle(PetModel.Pose.STRETCH if _duck.swim < 0.5 else PetModel.Pose.SHAKE, FLAP_SECONDS)
		return true
	if _look_wait > 0.0 or _seeks_fish or market.helper() != id or _is_indoors(position) or _is_in_nest():
		return false
	_look_wait = LOOK_SECONDS
	if Session.fish_sense() == "":
		return false
	var around := map.fish_point.distance_to(Vector2(gnome.position.x, gnome.position.z))
	if around > ROUND:
		return around < 60.0 and _hint(gnome)
	var spot := _beside_fish(map)
	var way: Array[Vector3] = []
	if can_walk(position, spot, map):
		way.assign([spot])
	else:
		way.assign(_way_beside(spot, map, 0.8, BERTH))
	if way.is_empty():
		# A fence or a gate is in between.
		_look_wait = NO_WAY_SECONDS
		return _hint(gnome)
	_seeks_fish = true
	_is_bathing = false
	_path.assign(way)
	_stuck = 0.0
	_mode = Mode.LEAD
	_quack(-6.0)
	return true


## Once a day she looks towards a pond that she cannot get to from here.
func _hint(gnome: Gnome) -> bool:
	var market := Session.garden.market
	if _hinted == market.nights:
		return false
	_hinted = market.nights
	_hint_left = HINT_SECONDS
	var way := (_fish_at() - position).normalized() * 6.0
	stare_at = position + Vector3(way.x, 0.6, way.z)
	_settle(PetModel.Pose.STAND, HINT_SECONDS)
	_turn_to = _yaw_to(_fish_at())
	_quack(-5.0)
	Session.pet_noticed(id, gnome.peer_id, "Puddle keeps looking towards the pond. Something is waiting there.")
	return true


func _is_on_bank(map: MapData) -> bool:
	return not _is_pond(position, map)


## To one side of the fish, or on the bank across from it when there is ice.
func _beside_fish(map: MapData) -> Vector3:
	var out := map.pond.direction_to(map.fish_point)
	if _is_open_water():
		return _afloat(map.on_ground(map.fish_point + out.orthogonal() * ASIDE - out * 0.25), map)
	return map.on_ground(map.pond + out.rotated(0.24) * (map.pond_radius + 0.5))


## On her way to a fish, or to another part of the pond.
func _lead(gnome: Gnome, map: MapData, away: float, delta: float) -> void:
	_swim_left -= delta
	if away > ROUND + 3.0 or (_is_bathing and away > SWIM_LEASH):
		_set_off(gnome, map)
		return
	if _pet_left > 0.0:
		_speed = move_toward(_speed, 0.0, 9.0 * delta)
		model.pose = PetModel.Pose.STAND
		return
	_walk(delta, paces[2] if _seeks_fish else paces[1])
	if _mode == Mode.LEAD or not _seeks_fish:
		return
	if _flat(position, _beside_fish(map)) > 1.0:
		_leave_water()
		_look_wait = 12.0
		return
	_is_posted = true
	stare_at = _fish_at()
	_settle(PetModel.Pose.STAND, 3.0)
	_turn_to = _yaw_to(stare_at)
	_cork = Session.cork
	if not _has_told:
		_has_told = true
		Session.show_fish(gnome.peer_id)


# --- What everybody sees and hears ---------------------------------------------------------------

func _express(delta: float) -> void:
	_clock += delta
	var floats := _is_afloat()
	_duck.swim = move_toward(_duck.swim, 1.0 if floats else 0.0, 3.6 * delta)
	if floats != _was_afloat:
		_was_afloat = floats
		if floats:
			_is_wet_through = true
			Sounds.play_at("plop", global_position + Vector3.UP * 0.1, -12.0)
	_ripple(delta, floats)
	_mutter_wait -= delta
	if _mutter_wait <= 0.0 and _speed < 0.2 and model.pose in [PetModel.Pose.SNIFF, PetModel.Pose.GROOM]:
		_mutter_wait = 19.0
		Sounds.play_at("mutter", global_position + Vector3.UP * 0.3, -11.0)
	if model.pose == _was:
		return
	_was = model.pose
	if _was in [PetModel.Pose.STRETCH, PetModel.Pose.SHAKE]:
		Sounds.play_at("flap", global_position + Vector3.UP * 0.4, -9.0)
	elif _was == PetModel.Pose.BOW and floats:
		Sounds.play_at("plop", global_position + Vector3.UP * 0.1, -10.0)
		_ring_wait = 0.0


## Rings run out over the water behind her.
func _ripple(delta: float, floats: bool) -> void:
	_ring_wait -= delta
	if floats and _ring_wait <= 0.0 and not Settings.less_motion:
		_ring_wait = 0.42 if _speed > 0.25 or model.pose == PetModel.Pose.BOW else 2.6
		if _rings.size() < RINGS:
			var torus := TorusMesh.new()
			torus.inner_radius = 0.965
			torus.outer_radius = 1.0
			torus.rings = 30
			torus.ring_segments = 5
			var ring := Paint.part(self, torus, Color("e4faf6"))
			var gleam := StandardMaterial3D.new()
			gleam.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			ring.material_override = gleam
			ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			ring.top_level = true
			_rings.append(ring)
			_ring_ages.append(INF)
		var oldest := 0
		for i in _rings.size():
			if _ring_ages[i] > _ring_ages[oldest]:
				oldest = i
		_ring_ages[oldest] = 0.0
		_rings[oldest].global_position = Vector3(global_position.x, _water_at(global_position, Place.here.map()) + 0.02, global_position.z)
	for i in _rings.size():
		_ring_ages[i] += delta
		var share := _ring_ages[i] / RING_SECONDS
		_rings[i].visible = share < 1.0 and is_visible_in_tree()
		if share < 1.0:
			var wide := 0.17 + 0.42 * sqrt(share)
			(_rings[i].material_override as StandardMaterial3D).albedo_color = Color(0.78, 0.93, 0.92, 0.5 * (1.0 - share))
			_rings[i].scale = Vector3(wide, wide * 0.35 * (1.0 - share) + 0.005, wide)
