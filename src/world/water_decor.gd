class_name WaterDecor
extends SetDecor
## The moving parts of the water features: falling water, rings and drops where it lands, lilies
## that open for the day, goldfish, the handle of the pump, and the moon in the reflecting pool.
##
## All of it stands still under snow. The lips and spouts here agree with
## tools/models/water_features.py.

const FEATURES: Array[String] = ["tiered_fountain", "reflecting_pool", "water_channel", "lily_tub", "hand_pump", "clam_fountain",
	"spout_basin", "log_spring", "little_waterfall", "arched_bridge"]
## Snow this deep means that the water is frozen. shaders/small_water.gdshader has the same limit.
const FROZEN := 0.45
const RING_SECONDS := 1.7
const RINGS := 2
const CHANNEL_PART := 0.8
## Channels that meet at less than this angle need no pool between them. The cosine of it.
const STRAIGHT := 0.985
const MEETS := 0.2
## Where the handle of the pump turns, how far it swings, and how often in one go.
const PIVOT := Vector3(-0.54, 1.05, 0.115)
const PUMP_ANGLE := 0.55
const STROKES := 3
const PUMP_SECONDS := 2.4
## The trough with nothing in it, and filled.
const TROUGH_LOW := 0.185
const TROUGH_HIGH := 0.385
const PUMP_SPOUT := Vector3(-0.175, 0.785, 0.0)
const LILIES: Array[Vector4] = [Vector4(0.096, 0.4, 0.176, 1.0), Vector4(-0.21, 0.4, 0.135, 0.72)]
const POOL_HALF := Vector2(1.08, 0.43)
const FISH := 3
## The walk over the bridge, in as many flat pieces as it takes to feel round.
const SPAN := 2.3
const RISE := 0.4
const BRIDGE_PARTS := 8
const WAY_UP := 0.42
const STEEP := 0.55

static var _mirror_paint: ShaderMaterial
static var _fall_paint: ShaderMaterial
## All channels of this garden, and when they were last looked up.
static var _channels: Array[int] = []
static var _channels_at := -1.0
static var _pieces_then := -1

## Rings on the water: where, and how far they spread.
var _rings: Array[Vector4] = []
var _falls: Array[MeshInstance3D] = []
var _fish: Array[MeshInstance3D] = []
var _caps: Array[Node3D] = []
var _level := 0.0
var _strokes := 0
var _still := false


static func is_frozen() -> bool:
	return Session.is_active() and Session.snow_depth() > FROZEN


## How high the boards of the bridge are at a depth.
static func arch(z: float) -> float:
	return 0.067 + RISE * maxf(cos(PI * z / (SPAN + 0.12)), 0.0) ** 0.92


static func make_bridge(body: Node3D) -> void:
	var points := PackedVector3Array()
	for i in BRIDGE_PARTS + 1:
		var z := SPAN * (float(i) / BRIDGE_PARTS - 0.5)
		points.append(Vector3(0.0, arch(z), z))
	# Both ends reach into the ground, so that the first board is no step.
	var foot := Vector3(0.0, -WAY_UP * STEEP, WAY_UP)
	points.insert(0, points[0] + Vector3(0.0, foot.y, -foot.z))
	points.append(points[-1] + foot)
	for i in points.size() - 1:
		var a := points[i]
		var b := points[i + 1]
		var lean := Basis(Vector3.RIGHT, -atan2(b.y - a.y, b.z - a.z))
		Props.add_box(body, Vector3(0.86, 0.08, a.distance_to(b) + 0.03), (a + b) / 2.0 - lean.y * 0.04, lean)
		if i == 0 or i == points.size() - 2:
			continue
		for side: int in [-1, 1]:
			Props.add_box(body, Vector3(0.07, 0.5, a.distance_to(b)), (a + b) / 2.0 + Vector3(0.415 * side, 0.22, 0.0), lean)


# --- Building blocks -------------------------------------------------------------------------

static func _falling() -> ShaderMaterial:
	if not _fall_paint:
		_fall_paint = ShaderMaterial.new()
		_fall_paint.shader = preload("res://shaders/falling_water.gdshader")
	return _fall_paint


## A sheet of water that runs over a lip and falls. "at" is the middle of the lip and "outward" the
## way it goes, as long as it gets.
func _fall(at: Vector3, outward: Vector3, wide: float, drop: float, bulge := 0.0) -> MeshInstance3D:
	const ROWS := 12
	const COLUMNS := 6
	var way := outward.normalized()
	var side := Vector3.UP.cross(way)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in ROWS + 1:
		var share := (i / float(ROWS)) ** 1.5
		var middle := outward * sqrt(share) + Vector3.DOWN * drop * share
		var slope := (way * drop + Vector3.UP * outward.length() * 0.6 / maxf(sqrt(share), 0.12)).normalized()
		for k in COLUMNS + 1:
			var across := 2.0 * k / COLUMNS - 1.0
			tool.set_uv(Vector2(across, drop * share))
			tool.set_color(Color(share, wide, 0.0))
			tool.set_normal((slope + side * across * 0.45).normalized())
			tool.add_vertex(middle + side * across * wide / 2.0 * (1.0 - 0.12 * share) + way * bulge * (1.0 - across * across))
	for i in ROWS:
		for k in COLUMNS:
			var a := i * (COLUMNS + 1) + k
			for corner: int in [a, a + 1, a + COLUMNS + 1, a + 1, a + COLUMNS + 2, a + COLUMNS + 1]:
				tool.add_index(corner)
	var fall := MeshInstance3D.new()
	fall.mesh = tool.commit()
	fall.position = at
	fall.material_override = _falling()
	fall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(fall)
	_falls.append(fall)
	return fall


## A round thread of water from a spout.
func _stream(at: Vector3, outward: Vector3, drop: float, thick := 1.0) -> MeshInstance3D:
	var jet := _jet(at, outward / thick, drop)
	jet.scale = Vector3(thick, 1.0, thick)
	_falls.append(jet)
	return jet


## Rings that run out from here over the water.
func _ring(at: Vector3, reach: float) -> void:
	_rings.append(Vector4(at.x, at.y, at.z, reach))
	for i in RINGS:
		_ripples.append(_add("bubble_ripple", at))


func _splash(at: Vector3, reach: float, count: int, speed := 0.7, size := 0.009) -> void:
	_shower(at, Vector3.UP, count, 42.0, speed, size, 0.5)
	if reach > 0.0:
		_drops.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
		_drops.emission_ring_axis = Vector3.UP
		_drops.emission_ring_radius = reach + 0.04
		_drops.emission_ring_inner_radius = reach - 0.04
		_drops.emission_ring_height = 0.0


# --- What each is made of --------------------------------------------------------------------

func _dress() -> void:
	match _kind.base:
		"tiered_fountain":
			_water("tiered_fountain_water")
			for i in 8:
				var out := Vector3(cos(TAU * i / 8.0), 0.0, sin(TAU * i / 8.0))
				_fall(out * 0.535 + Vector3.UP * 0.912, out * 0.12, 0.15, 0.637, 0.012)
				_ring(out * 0.655 + Vector3.UP * 0.275, 0.75)
			for i in 6:
				var out := Vector3(cos(TAU * i / 6.0), 0.0, sin(TAU * i / 6.0))
				_fall(out * 0.288 + Vector3.UP * 1.345, out * 0.085, 0.11, 0.445, 0.01)
				_ring(out * 0.373 + Vector3.UP * 0.9, 0.5)
			_shower(Vector3.UP * 1.57, Vector3.UP, 20, 24.0, 0.85, 0.011, 0.62)
			_splash(Vector3.UP * 0.28, 0.66, 34)
		"reflecting_pool":
			if not _mirror_paint:
				_mirror_paint = ShaderMaterial.new()
				_mirror_paint.shader = preload("res://shaders/mirror_water.gdshader")
			_water("reflecting_pool_water").material_override = _mirror_paint
			for i in FISH:
				_fish.append(_add("goldfish", Vector3.UP * 0.109))
				_fish[i].cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		"water_channel":
			_dress_channel()
		"lily_tub":
			_water("lily_tub_water")
			for lily in LILIES:
				for name: String in ["open", "shut"]:
					var bloom := _add("lily_tub_" + name, Vector3(lily.x, lily.y, lily.z))
					bloom.rotation.y = lily.w * 3.0
					_parts.append(bloom)
		"hand_pump":
			_part = _add("hand_pump_handle", PIVOT)
			_water("hand_pump_water")
			_stream(PUMP_SPOUT, Vector3(0.05, 0.0, 0.0), 1.0, 1.5)
			_ring(PUMP_SPOUT, 1.1)
			_shower(PUMP_SPOUT, Vector3.UP, 14, 40.0, 0.7, 0.01, 0.5)
		"clam_fountain":
			_water("clam_fountain_water")
			for angle: float in [0.0, TAU / 5.0, -TAU / 5.0]:
				var out := Vector3(sin(angle), 0.0, 0.74 * cos(angle))
				_fall(out * 0.525 + Vector3(0, 0.318, 0.03), out.normalized() * 0.1, 0.2 if angle == 0.0 else 0.15, 0.27, 0.02)
			for angle: float in [0.5, 2.4, 4.1]:
				_ring(Vector3(0.17 * sin(angle), 0.314, 0.03 + 0.13 * cos(angle)), 0.8)
			_shower(Vector3(0, 0.06, 0.52), Vector3.UP, 10, 46.0, 0.55, 0.008, 0.4)
		"spout_basin":
			_water("spout_basin_water", Vector3(0.1, 0.375, 0.05))
			_stream(Vector3(0.03, 0.662, 0.027), Vector3(0.05, 0.0, 0.0), 0.287, 0.8)
			_ring(Vector3(0.078, 0.377, 0.03), 1.15)
			_shower(Vector3(0.078, 0.385, 0.03), Vector3.UP, 7, 40.0, 0.5, 0.008, 0.4)
		"log_spring":
			_water("log_spring_water")
			_stream(Vector3(-0.44, 0.83, 0.0), Vector3(0.07, 0.0, 0.0), 0.375, 1.25)
			_stream(Vector3(0.87, 0.438, 0.0), Vector3(0.06, 0.0, 0.0), 0.4, 1.3)
			_ring(Vector3(-0.37, 0.457, 0.0), 1.3)
			_shower(Vector3(-0.37, 0.465, 0.0), Vector3.UP, 10, 42.0, 0.6, 0.009, 0.45)
		"little_waterfall":
			_water("little_waterfall_water")
			_fall(Vector3(0, 1.004, -0.32), Vector3(0, 0, 0.16), 0.34, 0.4, 0.02)
			_fall(Vector3(0, 0.604, -0.05), Vector3(0, 0, 0.28), 0.52, 0.5, 0.03)
			for x: float in [-0.17, 0.0, 0.18]:
				_ring(Vector3(x, 0.107, 0.25), 1.1)
			_splash(Vector3(0, 0.12, 0.25), 0.0, 26, 0.75)
			_drops.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
			_drops.emission_box_extents = Vector3(0.24, 0.0, 0.03)


func _dress_channel() -> void:
	var length: float = _piece.get("length", DecorSpots.PANEL)
	var count := maxi(roundi(length / CHANNEL_PART), 1)
	# Water in neighbors runs the same way, whichever way round they were put down.
	var along := Vector2(cos(float(_piece["turn"])), -sin(float(_piece["turn"])))
	var flow := 0.22 if along.x + 0.4 * along.y > 0.0 else -0.22
	for i in count:
		_water("water_channel_water", Vector3((i + 0.5) * length / count - length / 2.0, 0, 0), flow).scale.x = length / count / CHANNEL_PART
	for side: int in [-1, 1]:
		var cap := Node3D.new()
		cap.position = Vector3(side * length / 2.0, 0.004, 0)
		add_child(cap)
		_put("water_channel_end", Vector3.ZERO, cap)
		_water("water_channel_end_water", Vector3.ZERO, 0.0, cap)
		_caps.append(cap)


# --- What is looked up twice a second --------------------------------------------------------

func _check() -> void:
	var frozen := _id != 0 and is_frozen()
	_still = frozen or Settings.less_motion or _id == 0
	match _kind.base:
		"water_channel":
			_find_ends()
		"reflecting_pool":
			var night := _night() if _id else 0.0
			_mirror_paint.set_shader_parameter("night", night)
			for fish in _fish:
				fish.visible = not frozen
		"lily_tub":
			_open_lilies()
	if _kind.base != "hand_pump":
		for part in get_children():
			if part is CPUParticles3D:
				part.emitting = not _still
	for ripple in _ripples:
		ripple.visible = not frozen
	for fall in _falls:
		# A thread of water would hang in the air. A sheet turns to ice where it is.
		if fall.material_override != _fall_paint:
			fall.visible = not frozen
	if _kind.base == "hand_pump":
		_until_sound = 0.0


## A channel ends in a small round pool, unless the next one goes straight on. Where channels meet
## at an angle the oldest one has the pool.
func _find_ends() -> void:
	if not _id:
		return
	var pieces := Session.garden.layout.pieces
	var now := Time.get_ticks_msec() / 1000.0
	if absf(now - _channels_at) > TICK * 0.8 or pieces.size() != _pieces_then:
		_pieces_then = pieces.size()
		_channels_at = now
		_channels.clear()
		for id in pieces:
			if pieces[id]["kind"] == "water_channel" and DecorSpots.is_free(pieces[id]):
				_channels.append(id)
	if not pieces.has(_id):
		return
	var ends := DecorSpots.ends_of(_piece)
	for i in 2:
		var onward: Vector3 = _piece["stand"].direction_to(ends[i])
		var is_shown := true
		for id in _channels:
			if id == _id or not pieces.has(id):
				continue
			for end in DecorSpots.ends_of(pieces[id]):
				if DecorSpots.flat(end).distance_to(DecorSpots.flat(ends[i])) < MEETS:
					if id < _id or end.direction_to(pieces[id]["stand"]).dot(onward) > STRAIGHT:
						is_shown = false
		_caps[i].visible = is_shown


func _open_lilies() -> void:
	var hour := Session.clock.hour if _id else 12.0
	var share := smoothstep(6.0, 8.5, hour) * (1.0 - smoothstep(18.0, 20.0, hour))
	var is_winter := _id != 0 and (GardenCalendar.season_of(Session.clock.day) == GardenCalendar.Season.WINTER or is_frozen())
	for i in LILIES.size():
		var size := LILIES[i].w
		_parts[1 + i * 2].visible = share > 0.4 and not is_winter
		_parts[2 + i * 2].visible = share <= 0.4 and not is_winter
		_parts[1 + i * 2].scale = Vector3(lerpf(0.5, 1.0, share), lerpf(1.25, 1.0, share), lerpf(0.5, 1.0, share)) * size
		_parts[2 + i * 2].scale = Vector3.ONE * size * lerpf(1.0, 1.12, share)


# --- What moves every frame ------------------------------------------------------------------

func _move(delta: float) -> void:
	for i in _ripples.size():
		var ring := _rings[i / RINGS]
		var share := fposmod(_time / RING_SECONDS + float(i % RINGS) / RINGS + (i / RINGS) * 0.37, 1.0) if not _still else (i % RINGS + 0.6) / RINGS
		_ripples[i].scale = Vector3(lerpf(0.2, 1.0, share) * ring.w, 0.75 * (1.0 - share) + 0.04, lerpf(0.2, 1.0, share) * ring.w)
	match _kind.base:
		"reflecting_pool":
			for i in FISH:
				_swim(i)
		"hand_pump":
			_pump(delta)
		"lily_tub":
			for i in LILIES.size() * 2:
				_parts[1 + i].position.y = LILIES[i / 2].y + (0.0 if _still else 0.003 * sin(_time * 0.9 + i / 2))


## Slow loops that never quite repeat, and never leave the pool.
func _swim(i: int) -> void:
	var t := (_time * 0.8 if not _still else 0.0) + i * 41.0
	var at := _fish_at(i, t)
	var ahead := _fish_at(i, t + 0.12)
	_fish[i].position = Vector3(at.x, 0.109, at.y)
	_fish[i].rotation.y = atan2(ahead.x - at.x, ahead.y - at.y) + (0.0 if _still else 0.16 * sin(t * 5.0 + i))


func _fish_at(i: int, t: float) -> Vector2:
	return Vector2((POOL_HALF.x - 0.2) * sin(t * (0.21 + 0.03 * i) + i * 2.0) * (0.8 + 0.2 * sin(t * 0.09)),
			(POOL_HALF.y - 0.13) * sin(t * (0.33 - 0.04 * i) + i * 1.3))


## Three strokes. Water comes as the handle goes down, and the trough fills a little each time.
func _pump(delta: float) -> void:
	var game := _game_now()
	var seconds := game.seconds() if game and game.busy() else PUMP_SECONDS
	if _fresh_cue() >= 0:
		_strokes = 0
	var t := clampf(seconds / PUMP_SECONDS, 0.0, 1.0)
	var stroke := t * STROKES
	var lift := 0.5 - 0.5 * cos(TAU * stroke)
	_part.rotation.z = -PUMP_ANGLE * (lift * (0.5 if Settings.less_motion else 1.0) if t < 1.0 else 0.0)
	var runs := t < 1.0 and stroke > 0.45
	if runs and fposmod(stroke, 1.0) > 0.5 and floori(stroke) >= _strokes and _id and delta > 0.0:
		_strokes = floori(stroke) + 1
		Sounds.play_at("creak", global_transform * PIVOT, -8.0)
		Sounds.play_at("water", global_transform * PUMP_SPOUT, -6.0)
	var filled := float(clampi(_step(), 0, SetToys.TROUGH_FULL)) / SetToys.TROUGH_FULL if _id else 0.75
	_level = filled if delta == 0.0 else move_toward(_level, filled, delta * 0.16)
	var surface := lerpf(TROUGH_LOW, TROUGH_HIGH, _level)
	_parts[0].position.y = surface
	_falls[0].visible = runs
	_falls[0].scale.y = PUMP_SPOUT.y - surface
	for i in _ripples.size():
		_ripples[i].position = Vector3(PUMP_SPOUT.x + 0.05, surface + 0.002, 0.0)
		_ripples[i].visible = runs
	_drops.position = Vector3(PUMP_SPOUT.x + 0.05, surface + 0.01, 0.0)
	_drops.emitting = runs and not Settings.less_motion
