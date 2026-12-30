class_name SeasonDecor
extends SetDecor
## The moving parts of the seasonal decorations: wreaths and garlands that change with the season,
## painted eggs, a kite on the wind, what is poured at the stand, and a crow that looks about.
##
## Where things hang agrees with tools/models/seasonal.py.

const THINGS: Array[String] = ["season_wreath", "season_garland", "egg_tree", "kite", "lemonade_stand", "corn_stook"]
const SEASONS: Array[String] = ["spring", "summer", "autumn", "winter"]
const EGGS: Array[Vector3] = [Vector3(-0.3, 0.75, 0.1), Vector3(0.31, 0.79, 0.06), Vector3(-0.13, 0.89, 0.2), Vector3(0.15, 0.71, 0.23), Vector3(0.02, 1.07, 0.05),
	Vector3(-0.24, 1.01, -0.1), Vector3(0.25, 1.03, -0.12), Vector3(-0.04, 0.79, -0.24), Vector3(0.4, 0.97, 0.16), Vector3(-0.4, 0.93, 0.02)]
const EGG_SORTS := 4
## Where the string leaves the reel.
const REEL := Vector3(0.0, 0.546, -0.06)
## How long the string of the kite is and how steeply it rises, in still air and in a gale.
const STRING_SHORT := 2.6
const STRING_LONG := 6.2
## In pictures the string is short enough to see all of it.
const STRING_SHOWN := 1.15
const LOW_FLIGHT := 0.75
const HIGH_FLIGHT := 1.1
const STRING_PARTS := 14
const BOWS := 5
const BOW_GAP := 0.2
## The lower corner of the kite, seen from where its string is tied.
const TAIL := Vector3(0.0, -0.62, -0.3)
## Where it steams: over the mugs, and from the spout of the pot.
const STEAM: Array[Vector3] = [Vector3(0.23, 0.95, 0.04), Vector3(0.09, 1.02, 0.02)]
const PERCH := Vector3(0.02, 1.1, 0.0)
const NECK := Vector3(0.0, 0.235, 0.09)
## The crow keeps an eye on gnomes who come this close.
const NOTICES := 5.0

static var _thread_paint: ShaderMaterial

var _season := -1
var _threads: MultiMeshInstance3D
var _bows: Array[MeshInstance3D] = []
var _flight := 0.0
var _looks_at := 0.0
var _hop := 0.0
var _until_look := 0.0


static func season_now() -> int:
	return GardenCalendar.season_of(Session.clock.day)


func _dress() -> void:
	match _kind.base:
		"egg_tree":
			for i in EGGS.size():
				_put("egg_tree_egg_%d" % (i % EGG_SORTS), EGGS[i])
		"kite":
			_part = _add("kite_sail", Vector3.ZERO)
			for i in BOWS:
				_bows.append(_add("kite_bow_%d" % (i % 2), Vector3.ZERO))
			_string_up()
			_flight = _pull()
		"corn_stook":
			_part = _add("corn_stook_crow", PERCH)
			_put("corn_stook_head", NECK, _part)
	_check()


## All the string of a kite, in short straight lengths.
func _string_up() -> void:
	if not _thread_paint:
		_thread_paint = Paint.toon(Color("f3e4c3"))
	var thread := CylinderMesh.new()
	thread.top_radius = 0.0045
	thread.bottom_radius = 0.0045
	thread.height = 1.0
	thread.radial_segments = 5
	thread.rings = 0
	_threads = MultiMeshInstance3D.new()
	_threads.multimesh = MultiMesh.new()
	_threads.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	_threads.multimesh.mesh = thread
	_threads.multimesh.instance_count = STRING_PARTS + BOWS
	_threads.material_override = _thread_paint
	_threads.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_threads.custom_aabb = AABB(Vector3(-3.0, 0.0, -7.0), Vector3(6.0, 8.0, 8.0))
	add_child(_threads)


func _check() -> void:
	var season := season_now()
	match _kind.base:
		"season_wreath", "season_garland":
			if season != _season:
				_clear_parts()
				var worn := _put("%s_%s" % [_kind.base, SEASONS[season]])
				if _piece.has("length"):
					worn.scale.x = _piece["length"] / DecorSpots.PANEL
		"lemonade_stand":
			var is_cold := season >= GardenCalendar.Season.AUTUMN
			if season != _season:
				_clear_parts()
				_put("lemonade_stand_cold" if is_cold else "lemonade_stand_warm")
				for i in STEAM.size() if is_cold and _id else 0:
					_parts.append(_puffs(STEAM[i], 0.19, 9, 2.2, 0.2))
			for part in _parts:
				if part is CPUParticles3D:
					part.emitting = not Settings.less_motion
	_season = season


## How hard the wind pulls, from 0 to 1.
func _pull() -> float:
	return clampf((_wind() - 0.4) / 1.3, 0.0, 1.0) if _id else 0.3


func _move(delta: float) -> void:
	match _kind.base:
		"egg_tree":
			for i in _parts.size():
				_parts[i].rotation = _swayed(_time, i * 1.9) * 1.7
		"kite":
			_fly(delta)
		"corn_stook":
			_look_about(delta)


## It climbs as the wind picks up, and wanders about on the end of its string.
func _fly(delta: float) -> void:
	_flight = move_toward(_flight, _pull(), delta * 0.12)
	var time := 0.0 if Settings.less_motion else _time
	var length := lerpf(STRING_SHORT, STRING_LONG, _flight) if _piece.has("inside") else STRING_SHOWN
	var rise := lerpf(LOW_FLIGHT, HIGH_FLIGHT, _flight) + 0.07 * sin(time * 0.53)
	var aside := 0.2 * sin(time * 0.37) + 0.07 * sin(time * 1.13)
	var way := Vector3(sin(aside) * cos(rise), sin(rise), -cos(aside) * cos(rise))
	var tied := REEL + way * length
	# It faces down its string, and leans into its turns.
	var lean := 0.35 * cos(time * 0.37) + 0.12 * sin(time * 1.9)
	_part.transform = Transform3D(Basis.looking_at(way.lerp(Vector3.FORWARD, 0.35), Vector3.UP).rotated(way, -lean), tied)
	for i in STRING_PARTS:
		_span(i, _along(tied, i / float(STRING_PARTS), length), _along(tied, (i + 1) / float(STRING_PARTS), length))
	var from: Vector3 = _part.transform * TAIL
	var blown := lerpf(0.25, 0.9, _flight)
	for i in BOWS:
		var swing := 0.3 * sin(time * 2.6 - i * 0.9) + 0.2 * sin(time * 1.1 - i * 0.5)
		var to := from + Vector3(swing, -1.0, -blown).normalized() * BOW_GAP
		_span(STRING_PARTS + i, from, to)
		_bows[i].position = to
		_bows[i].rotation = Vector3(0.3 * blown, 0.3 * swing, PI / 2.0 + swing)
		from = to


## A place on the string, which sags less in a strong wind.
func _along(tied: Vector3, share: float, length: float) -> Vector3:
	return REEL.lerp(tied, share) + Vector3.DOWN * length * lerpf(0.16, 0.05, _flight) * 4.0 * share * (1.0 - share) * 0.5


func _span(i: int, from: Vector3, to: Vector3) -> void:
	var along := to - from
	var up := along.normalized()
	var side := up.cross(Vector3.BACK if absf(up.z) < 0.9 else Vector3.RIGHT).normalized()
	_threads.multimesh.set_instance_transform(i, Transform3D(Basis(side, along, side.cross(up)), (from + to) / 2.0))


## The crow turns its head in quick little jerks, looks at whoever comes near, and sleeps at night.
func _look_about(delta: float) -> void:
	var head := _parts[0]
	_until_look -= delta
	if _until_look <= 0.0 and _id:
		_until_look = randf_range(0.7, 2.6)
		_looks_at = 0.0 if Settings.less_motion else randf_range(-1.1, 1.1)
		var gnome := _nearest_gnome()
		if gnome != Vector3.INF and gnome.distance_to(global_position) < NOTICES:
			var there := to_local(gnome)
			_looks_at = clampf(atan2(there.x, there.z), -1.5, 1.5)
		elif randf() < 0.3 and not Settings.less_motion and _night() < 0.4:
			_hop = 1.0
	var is_asleep := _id != 0 and _night() > 0.6
	_hop = move_toward(_hop, 0.0, delta * 3.2)
	head.rotation.y = lerp_angle(head.rotation.y, 2.3 if is_asleep else _looks_at, 1.0 - exp((-3.0 if Settings.less_motion else -14.0) * delta))
	head.rotation.x = 0.35 if is_asleep else 0.06 * sin(_time * 2.0)
	_part.position.y = PERCH.y + 0.07 * sin(PI * _hop) - (0.015 if is_asleep else 0.0)
	_part.rotation.x = -0.12 * sin(PI * _hop)


func _nearest_gnome() -> Vector3:
	var nearest := Vector3.INF
	for gnome: Node3D in get_tree().get_nodes_in_group(&"gnomes"):
		if gnome.global_position.distance_to(global_position) < nearest.distance_to(global_position):
			nearest = gnome.global_position
	return nearest
