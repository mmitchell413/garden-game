class_name SetDecor
extends MovingDecor
## The moving parts of the fairy garden and the other decoration sets, and everything about them
## that comes and goes: lit windows, water in the rain, hedges that grow, tunes, foam and steam.
##
## Like MovingDecor, everybody works these out for themselves. What somebody has set going comes
## from the shared cue of its toy, see SetToys.

## The finish of windows that are lit in the evening, in PieceModel.glass_of.
const HOME := "fairy_home"
const KINDS: Array[String] = ["toadstool_house", "acorn_house", "teapot_house", "birch_tower", "root_door", "stump_stair", "firefly_jar",
	"fairy_ring", "puddle_pond", "leaf_swing", "fairy_table", "wishing_branch", "skirting_door", "jar_garden", "fairy_dollhouse",
	"petal_mobile", "book_stairs", "boat_bowl", "log_drum", "acorn_xylophone", "gourd_rattles", "reed_pipes", "camp_kettle",
	"rain_gutter", "bucket_wheel", "drip_cups", "overflow_barrel", "topiary_snail", "topiary_hare", "topiary_teapot", "topiary_spiral", "box_hedge",
	"ribbon_pole", "sprinkler_flower", "leaf_pile", "snow_lantern", "painting_easel", "model_cottage", "potters_wheel", "finds_case",
	"record_stand", "fiddle_stand", "music_box", "pump_organ", "barrel_tub", "clay_oven", "cooling_rack", "cookie_crock",
	"paper_birds", "felt_moth"]

## Where each tiny door hangs, how far it opens, and where a parcel or a flower lies in front.
const DOORS: Dictionary[String, Vector3] = {"toadstool_house": Vector3(-0.076, 0.045, 0.292), "acorn_house": Vector3(-0.076, 0.3, 0.26),
	"teapot_house": Vector3(-0.118, 0.125, 0.322), "birch_tower": Vector3(-0.071, 0.04, 0.27), "root_door": Vector3(-0.081, 0.055, 0.05),
	"skirting_door": Vector3(-0.072, 0.0, -0.012)}
const OPENS: Dictionary[String, float] = {"acorn_house": 1.2, "root_door": 1.25}
const STEPS: Dictionary[String, Vector3] = {"toadstool_house": Vector3(0.13, 0.0, 0.5), "acorn_house": Vector3(-0.16, 0.0, 0.5),
	"teapot_house": Vector3(0.18, 0.0, 0.5), "birch_tower": Vector3(-0.12, 0.0, 0.5), "root_door": Vector3(0.12, 0.0, 0.3),
	"skirting_door": Vector3(0.05, 0.0, 0.12)}
const CHIMNEYS: Dictionary[String, Vector3] = {"toadstool_house": Vector3(-0.162, 1.07, -0.14), "acorn_house": Vector3(0.05, 0.98, -0.012),
	"birch_tower": Vector3(0.13, 1.36, -0.114), "teapot_house": Vector3(0.439, 0.57, 0.0)}
const AJAR := 0.42
## Hours between the windows of one floor of the tower and the next.
const NEXT_FLOOR := 0.35
const DARK := Color("4c5258")
const TICK := 0.5

const GOURDS: Array[Vector3] = [Vector3(-0.115, 1.143, 0.0), Vector3(0.135, 1.163, 0.0), Vector3(0.365, 1.1, 0.0)]
const TONGUES: Array[Vector3] = [Vector3(-0.17, 0.485, -0.067), Vector3(-0.06, 0.485, -0.067), Vector3(0.04, 0.5, 0.0),
	Vector3(0.16, 0.5, 0.0), Vector3(-0.09, 0.485, 0.067), Vector3(0.03, 0.485, 0.067)]
const MALLETS: Array[Vector3] = [Vector3(-0.46, 0.353, 0.2035), Vector3(0.46, 0.353, 0.2035)]
const BAR_GAP := 0.265
const BAR_HEIGHT := 0.075
## Bars that are stepped on faster than this stay silent, so that a walk along them is a tune.
const BAR_REST := 0.15
const TWIGS: Array[Vector3] = [Vector3(0.357, 1.02, 0.035), Vector3(0.277, 1.266, -0.169), Vector3(0.13, 1.145, -0.294), Vector3(0.012, 0.898, -0.316),
	Vector3(-0.162, 1.087, -0.191), Vector3(-0.342, 1.0, -0.118), Vector3(-0.322, 1.134, -0.035), Vector3(-0.25, 1.303, 0.151),
	Vector3(-0.139, 1.125, 0.329), Vector3(-0.039, 0.87, 0.31), Vector3(0.17, 1.123, 0.238), Vector3(0.32, 1.029, 0.141)]
const RIBBONS: Array[Color] = [Color("e0503c"), Color("ffd05a"), Color("7fa9b8"), Color("8c79b0"), Color("7f9f63"), Color("e39aa0"), Color("f0ead8"), Color("4f8f8c")]
const LAMPS: Array[Vector3] = [Vector3(0.33, -0.14, 0.0), Vector3(-0.33, -0.2, 0.0), Vector3(0.0, -0.17, 0.33), Vector3(0.0, -0.27, -0.33),
	Vector3(0.15, -0.31, 0.0), Vector3(0.0, -0.15, -0.14)]
const RAIN_KINDS: Array[String] = ["rain_gutter", "bucket_wheel", "drip_cups", "overflow_barrel"]
## Pieces of a rain run whose edges come this close pass the water on.
const RUN_GAP := 0.45
const SPILL := Vector3(0.5, 0.803, 0.0)
## How high the water stands in a gutter.
const TROUGH := 0.636
const HALF_GROWN := 28
const GROWN := 56
const SPRAY_WAY := Vector3(0.0, 0.8192, 0.5736)
const CASE_X: Array[float] = [-0.3855, -0.1285, 0.1285, 0.3855]
const CASE_Y: Array[float] = [0.904, 0.62, 0.336]
const TREADLES: Array[Vector3] = [Vector3(0.165, 0.075, -0.27), Vector3(-0.165, 0.075, -0.27)]

static var _water_paint: Dictionary[float, ShaderMaterial] = {}
static var _glass_paint: ShaderMaterial
static var _tints: Dictionary[Color, ShaderMaterial] = {}
static var _album: PhotoBook.ALBUM
static var _album_read := -1
## Piece ids of the rain run that water runs through now, and when that was last worked out.
static var _running: Dictionary[int, bool] = {}
static var _run_checked := -1.0

var _piece: Dictionary
var _parts: Array[Node3D] = []
var _panes: Array[MeshInstance3D] = []
var _until_check := 0.0
var _corner := 0
var _is_lit := false
var _shown_state := ""
var _last_serial := -1
var _next_note := 0
var _note_at := 0.0
var _gift: Node3D
var _on: Dictionary[int, bool] = {}
var _flames: Node3D
var _bodies: Array[float] = []


static func has_photos() -> bool:
	_read_album()
	return not _album.pictures.is_empty()


## The album of this player. Nobody else sees these pictures.
static func _read_album() -> void:
	if not _album:
		_album = PhotoBook.ALBUM.new()
	# Reading the list again now and then is enough to notice new pictures.
	var now := floori(Time.get_ticks_msec() / 5000.0)
	if now != _album_read:
		_album_read = now
		_album.read()


func setup(id: int, piece: Dictionary) -> void:
	_id = id
	_kind = PieceKind.find(piece["kind"])
	_piece = piece
	_time = id * 1.7
	_until_check = fposmod(id * 0.13, TICK)
	_dress()
	set_process(id != 0)
	_check()
	_move(0.0)


func _process(delta: float) -> void:
	_time += delta
	# The dictionary is replaced when the garden changes.
	_piece = Session.garden.layout.pieces.get(_id, _piece)
	_until_check -= delta
	if _until_check <= 0.0:
		_until_check = TICK
		_check()
	_move(delta)


# --- Building blocks -------------------------------------------------------------------------

func _put(model: String, at := Vector3.ZERO, parent: Node3D = self) -> MeshInstance3D:
	var part := _add(model, at, parent)
	_parts.append(part)
	return part


## Water that lies still, or runs along X.
func _water(model: String, at := Vector3.ZERO, flow := 0.0, parent: Node3D = self) -> MeshInstance3D:
	var part := _put(model, at, parent)
	if not _water_paint.has(flow):
		_water_paint[flow] = ShaderMaterial.new()
		_water_paint[flow].shader = preload("res://shaders/small_water.gdshader")
		_water_paint[flow].set_shader_parameter("flow", flow)
	part.material_override = _water_paint[flow]
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return part


func _glass(model: String) -> void:
	if not _glass_paint:
		_glass_paint = ShaderMaterial.new()
		_glass_paint.shader = preload("res://shaders/small_glass.gdshader")
	var part := _add(model, Vector3.ZERO)
	part.material_override = _glass_paint
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Windows, dark until _light() is called.
func _pane(model: String) -> void:
	var part := _add(model, Vector3.ZERO)
	part.material_override = Paint.toon(DARK)
	_panes.append(part)


func _light(pane: int, is_on: bool) -> void:
	_panes[pane].material_override = PieceModel.glass_of(_kind.id if _kind.id == "snow_lantern" else HOME) if is_on else Paint.toon(DARK)


## The painted finish in another color, for ribbons that are modelled in white.
static func _tinted(color: Color) -> ShaderMaterial:
	if not _tints.has(color):
		_tints[color] = PieceModel.painted_finish().duplicate()
		_tints[color].set_shader_parameter("tint", color)
	return _tints[color]


func _night() -> float:
	return SkyRig.darkness(Session.clock.hour)


func _is_outside() -> bool:
	return not _piece.get("inside", false)


## Tells BuildView whether a real light should stand here.
func _shine(is_on: bool) -> void:
	_is_lit = is_on
	if get_parent():
		get_parent().set_meta(&"unlit", not is_on)


func _is_raining() -> bool:
	return Session.is_active() and Session.today().is_wet() and Session.today().kind != DayWeather.Kind.SNOW and Session.today().strength_at(Session.clock.hour) > 0.15


func _puffs(at: Vector3, size: float, count: int, seconds: float, speed := 0.16) -> CPUParticles3D:
	_make_smoke()
	var plume := _smoke
	plume.position = at
	plume.amount = count
	plume.lifetime = seconds
	plume.initial_velocity_min = speed * 0.7
	plume.initial_velocity_max = speed
	(plume.mesh as QuadMesh).size = Vector2.ONE * size
	plume.emitting = false
	return plume


## Tiny drifting lights: dust over a fairy corner, or fireflies.
func _sparks(at: Vector3, reach: Vector3, count: int, color: Color, size := 0.012, seconds := 4.0) -> CPUParticles3D:
	var sparks := CPUParticles3D.new()
	var dot := Paint.ball(size)
	dot.radial_segments = 6
	dot.rings = 3
	dot.material = Paint.toon(color, color, 0.9)
	sparks.mesh = dot
	sparks.amount = count
	sparks.lifetime = seconds
	sparks.position = at
	sparks.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	sparks.emission_box_extents = reach
	sparks.direction = Vector3.UP
	sparks.spread = 180.0
	sparks.gravity = Vector3.UP * 0.012
	sparks.initial_velocity_min = 0.015
	sparks.initial_velocity_max = 0.05
	var come_and_go := Curve.new()
	for point: Vector2 in [Vector2(0.0, 0.0), Vector2(0.2, 1.0), Vector2(0.45, 0.35), Vector2(0.7, 1.0), Vector2(1.0, 0.0)]:
		come_and_go.add_point(point)
	sparks.scale_amount_curve = come_and_go
	sparks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sparks.emitting = false
	add_child(sparks)
	return sparks


## Drops thrown in one direction, which fall back down.
func _shower(at: Vector3, way: Vector3, count: int, spread: float, speed: float, size := 0.014, seconds := 0.9) -> CPUParticles3D:
	_add_drops(at, count, size, speed)
	_drops.direction = way
	_drops.mesh.material = _drop_finish()
	(_drops.mesh as SphereMesh).height = size * 3.4
	_drops.particle_flag_align_y = true
	_drops.spread = spread
	_drops.lifetime = seconds
	_drops.initial_velocity_min = speed * 0.75
	_drops.initial_velocity_max = speed
	_drops.emitting = false
	return _drops


static var _drop_paint: StandardMaterial3D

## Clear drops, which thin out right in front of somebody's eyes.
static func _drop_finish() -> StandardMaterial3D:
	if not _drop_paint:
		_drop_paint = StandardMaterial3D.new()
		_drop_paint.albedo_color = Color("b4dae3", 0.55)
		_drop_paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_drop_paint.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
		_drop_paint.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
		_drop_paint.distance_fade_min_distance = 0.4
		_drop_paint.distance_fade_max_distance = 1.3
	return _drop_paint


func _game_now() -> Minigame:
	return Session.games.get(_id) if _id else null


func _is_playing() -> bool:
	var game := _game_now()
	return game != null and game.busy()


## The choice of a cue that has just been given, or -1. Each is reported once, and only when it
## began a moment ago.
func _fresh_cue() -> int:
	var game := _game_now()
	if not game or game.serial == _last_serial:
		return -1
	_last_serial = game.serial
	return game.last if game.seconds() < 1.5 else -1


func _step() -> int:
	return SetToys.step_of(_id, _piece) if _id else 0


## Runs through the notes of a tune in time with the shared cue. The notes of a bow or bellows
## are held for as long as they are written, and others ring on.
func _play_tune(sound: String, at: Vector3, louder: float, is_held := false) -> bool:
	var game := _game_now()
	if not game or not game.busy():
		_next_note = 0
		_note_at = 0.0
		return false
	var tunes: Array = SetToys.TUNES[_kind.id]
	var tune: Array = tunes[posmod(game.prop.step - 1, tunes.size())]
	var notes: Array = tune[1]
	var heard := false
	while _next_note < notes.size() and game.seconds() >= _note_at:
		var late := game.seconds() - _note_at
		if notes[_next_note] != SetToys.REST and late < 0.3:
			var lasts := float(notes[_next_note + 1]) * float(tune[0]) if is_held else 0.0
			Sounds.play_note(sound, global_transform * at, notes[_next_note], louder, lasts)
			heard = true
		_note_at += notes[_next_note + 1] * float(tune[0])
		_next_note += 2
	if heard:
		_swing = 1.0
	return true


# --- What each is made of --------------------------------------------------------------------

func _dress() -> void:
	var kind := _kind.base
	if DOORS.has(kind):
		_part = _add(kind + "_door", DOORS[kind])
		if kind == "birch_tower":
			for i in 3:
				_pane("birch_tower_%d_pane" % i)
		else:
			_pane(kind + "_pane")
		if CHIMNEYS.has(kind):
			_puffs(CHIMNEYS[kind], 0.09, 7, 2.4, 0.1)
		_drops = _sparks(Vector3(0, _kind.tall * 0.55, 0.1), Vector3(0.6, _kind.tall * 0.4, 0.6), 9, Color("f5cf7a"), 0.008, 5.0)
		return
	match kind:
		"stump_stair", "book_stairs", "fairy_dollhouse":
			_pane(kind + "_pane")
		"firefly_jar", "jar_garden":
			_glass(kind + "_glass")
			var is_open := kind == "firefly_jar"
			_drops = _sparks(Vector3(0.05, 0.24, 0.02) if is_open else Vector3(0, 0.32, 0.01), Vector3(0.17, 0.06, 0.07) if is_open else Vector3(0.06, 0.08, 0.06),
				9 if is_open else 5, Color("d3e24a"), 0.013, 3.6)
		"puddle_pond":
			_water("puddle_pond_water")
			for i in 2:
				_parts.append(_add("leaf_boat_%d" % i, Vector3.UP * 0.05))
		"leaf_swing":
			_part = _add("leaf_swing_seat", Vector3(0.02, 0.765, 0))
		"petal_mobile":
			_part = _add("petal_mobile_ring", Vector3(0, -0.15, 0))
		"log_drum":
			_put("log_drum_mallet", MALLETS[0])
			_put("log_drum_mallet", MALLETS[1]).rotation.y = PI
		"acorn_xylophone":
			for i in SetToys.BARS.size():
				_put("acorn_xylophone_key", Vector3((i - 3.5) * BAR_GAP, BAR_HEIGHT, 0)).scale.z = 0.58 + 0.06 * i
				_bodies.append(0.0)
		"gourd_rattles":
			for i in 3:
				_put("gourd_rattle_%d" % i, GOURDS[i])
				_bodies.append(0.0)
		"reed_pipes":
			_puffs(Vector3(0, 1.2, 0), 0.07, 5, 0.9, 0.3)
		"camp_kettle":
			_part = _add("camp_kettle_pot", Vector3(0, 0.715, 0))
			_puffs(Vector3(0.25, 0.52, 0), 0.12, 9, 1.8, 0.22)
		"rain_gutter":
			_dress_gutter()
		"bucket_wheel":
			_part = _add("bucket_wheel_wheel", Vector3(0.03, 0.67, 0))
			_water("bucket_wheel_water", Vector3.ZERO, 0.0)
			_shower(Vector3(0.297, 0.09, 0), Vector3.UP, 10, 40.0, 0.7, 0.011, 0.5)
		"drip_cups":
			_water("drip_cups_water")
			_shower(Vector3(0.211, 0.1, 0), Vector3.UP, 7, 40.0, 0.6, 0.01, 0.45)
		"overflow_barrel":
			_water("overflow_barrel_water")
			_parts.append(_jet(Vector3(0, 0.236, 0.464), Vector3.ZERO))
			_parts.append(_jet(SPILL, Vector3(0.07, 0, 0)))
			_shower(Vector3(0, 0.03, 0.47), Vector3.UP, 12, 48.0, 0.7, 0.006, 0.17)
		"ribbon_pole":
			for i in RIBBONS.size():
				var ribbon := _put("ribbon_pole_ribbon", Vector3.UP * 2.2)
				ribbon.material_override = _tinted(RIBBONS[i])
				ribbon.rotation.y = i * PI / 4.0
		"sprinkler_flower":
			_part = _add("sprinkler_flower_head", Vector3(0, 1.03, 0.11))
			_shower(Vector3(0, 1.12, 0.18), SPRAY_WAY, 170, 34.0, 3.6, 0.009, 1.25)
		"leaf_pile":
			_parts.append(_leaf_burst("loose_leaf_0"))
			_parts.append(_leaf_burst("loose_leaf_1"))
		"snow_lantern":
			_put("snow_lantern_snow")
			_pane("snow_lantern_pane")
			_pane("snow_lantern_flame_pane")
		"painting_easel":
			_part = MeshInstance3D.new()
			_part.mesh = QuadMesh.new()
			_part.mesh.size = Vector2(0.6, 0.445)
			_part.position = Vector3(0, 0.9343, -0.071)
			_part.rotation.x = -0.1396
			_part.visible = false
			add_child(_part)
		"potters_wheel":
			_part = _add("potters_wheel_disc", Vector3(0, 0.56, -0.13))
			for i in SetToys.POTS:
				_put("clay_stage_%d" % i, Vector3.ZERO, _part)
		"fiddle_stand":
			_part = _add("fiddle_stand_bow", Vector3(0.178, 0.222, -0.052))
		"music_box":
			_part = _add("music_box_crank", Vector3(0.1276, 0.0862, -0.0264))
			_put("music_box_dancer", Vector3(-0.0774, 0.0805, 0))
		"pump_organ":
			for at in TREADLES:
				_put("pump_organ_treadle", at).rotation.x = -0.24
		"barrel_tub":
			_water("barrel_tub_water")
			_part = _add("barrel_tub_foam", Vector3(0, 0.45, -0.095))
			_puffs(Vector3(0, 0.52, -0.095), 0.22, 8, 2.6, 0.17)
		"clay_oven":
			_flames = Node3D.new()
			add_child(_flames)
			for at: Vector4 in [Vector4(-0.05, 0.62, 0.05, 0.2), Vector4(0.06, 0.62, 0.02, 0.17)]:
				var flame := Paint.part(_flames, GardenKit.mesh(PieceModel.FLAME), Color.WHITE, Vector3(at.x, at.y, at.z))
				flame.scale = Vector3.ONE * at.w
				flame.set_meta(&"size", at.w)
				flame.material_override = _fire_paint()
			_puffs(Vector3(0.02, 1.35, -0.05), 0.2, 10, 2.8, 0.26)
		"cooling_rack":
			_puffs(Vector3(-0.1, 0.2, 0), 0.1, 5, 1.8, 0.12)
		"cookie_crock":
			_part = _add("cookie_crock_lid", Vector3(0, 0.262, 0))
		"paper_birds":
			for at in LAMPS:
				_put("paper_bird", at)
		"felt_moth":
			_part = _add("felt_moth_toy", Vector3(0, 1.262, 0.43))


static var _fire_finish: ShaderMaterial

static func _fire_paint() -> ShaderMaterial:
	if not _fire_finish:
		_fire_finish = PieceModel.fire_finish()
		_fire_finish.set_shader_parameter("glow_strength", 0.7)
	return _fire_finish


func _dress_gutter() -> void:
	var length: float = _piece.get("length", DecorSpots.PANEL)
	var count := maxi(roundi(length / 0.8), 1)
	for i in count:
		var water := _water("rain_gutter_water", Vector3((i + 0.5) * length / count - length / 2.0, 0, 0), 0.5)
		water.scale.x = length / count / 0.8


## A thread of falling water. It leaves its spout sideways and thins out on the way down.
func _jet(at: Vector3, outward: Vector3, drop := at.y) -> MeshInstance3D:
	const RINGS := 9
	const SIDES := 7
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in RINGS:
		var share := i / float(RINGS - 1)
		var middle := outward * share + Vector3.DOWN * drop * share * share
		var wide := lerpf(0.017, 0.009, share) * (1.0 + 0.16 * sin(i * 2.3))
		for k in SIDES:
			var way := Vector3(cos(TAU * k / SIDES), 0.0, sin(TAU * k / SIDES))
			tool.set_normal(way)
			tool.add_vertex(middle + way * wide)
	for i in RINGS - 1:
		for k in SIDES:
			var next := (k + 1) % SIDES
			for corner: int in [i * SIDES + k, i * SIDES + next, (i + 1) * SIDES + k, i * SIDES + next, (i + 1) * SIDES + next, (i + 1) * SIDES + k]:
				tool.add_index(corner)
	var jet := MeshInstance3D.new()
	jet.mesh = tool.commit()
	jet.position = at
	jet.material_override = _water_paint[0.0]
	jet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(jet)
	return jet


func _leaf_burst(model: String) -> CPUParticles3D:
	var burst := CPUParticles3D.new()
	burst.mesh = GardenKit.mesh(load(PART % model)).duplicate()
	burst.mesh.surface_set_material(0, _leaf_finish())
	burst.amount = 16
	burst.lifetime = 2.2
	burst.one_shot = true
	burst.explosiveness = 0.92
	burst.position = Vector3(0, 0.4, 0)
	burst.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	burst.emission_sphere_radius = 0.35
	burst.direction = Vector3.UP
	burst.spread = 62.0
	burst.initial_velocity_min = 1.6
	burst.initial_velocity_max = 3.1
	burst.gravity = Vector3.DOWN * 3.2
	burst.damping_min = 0.6
	burst.damping_max = 1.2
	burst.particle_flag_rotate_y = true
	burst.angle_max = 360.0
	burst.angular_velocity_min = -190.0
	burst.angular_velocity_max = 190.0
	burst.emitting = false
	add_child(burst)
	return burst


# --- What is looked up twice a second --------------------------------------------------------

func _check() -> void:
	var hour := Session.clock.hour
	var night := _night() if _id else 0.0
	var kind := _kind.base
	if _kind.is_fairy and _id:
		_corner = FairyCorner.size_at(Session.garden.layout.pieces, _id)
	if DOORS.has(kind):
		_check_home(hour, night)
		return
	match kind:
		"stump_stair":
			_light(0, _corner >= FairyCorner.LIT and _is_evening(hour, 0.2))
			_shine(_corner >= FairyCorner.LIT and _is_evening(hour, 0.2))
		"book_stairs", "fairy_dollhouse":
			_light(0, night > 0.3)
			_shine(night > 0.3)
			if kind == "fairy_dollhouse":
				_rearrange()
		"firefly_jar", "jar_garden":
			var is_there := _id != 0 and night > 0.4 and not (kind == "firefly_jar" and _is_outside() and _is_raining())
			_drops.emitting = is_there
			_shine(is_there)
		"fairy_ring":
			_grow_ring()
		"fairy_table":
			_lay_table()
		"wishing_branch":
			_hang_wishes()
		"camp_kettle":
			_smoke.emitting = _id != 0 and night > BuildView.FIRE_LIT and not Settings.less_motion
		"topiary_snail", "topiary_hare", "topiary_teapot", "topiary_spiral", "box_hedge":
			_grow_hedge()
		"model_cottage":
			_build_on()
		"snow_lantern":
			_show_snow(night)
		"painting_easel":
			_show_photo()
		"finds_case":
			_fill_case()
		"record_stand":
			_show_record()
		"cooling_rack":
			_bake_for(GardenCalendar.season_of(Session.clock.day))
			_smoke.emitting = _id != 0 and hour > 9.0 and hour < 12.0 and not Settings.less_motion
		"rain_gutter", "bucket_wheel", "drip_cups", "overflow_barrel":
			_find_runs()
			if kind == "overflow_barrel":
				_aim_spill()


static func _is_evening(hour: float, later := 0.0) -> bool:
	return hour >= FairyCorner.EVENING + later


func _check_home(hour: float, night: float) -> void:
	var is_home := _corner >= FairyCorner.LIT
	for i in _panes.size():
		_light(i, is_home and _is_evening(hour, NEXT_FLOOR * i))
	_shine(is_home and _is_evening(hour))
	_drops.emitting = is_home and _is_evening(hour) and not Settings.less_motion
	if _smoke:
		# The teapot steams on cold mornings, and the others have supper to cook.
		var is_cold := Session.today().low < 45.0 and hour < 10.0
		_smoke.emitting = _id != 0 and is_home and not Settings.less_motion and (is_cold if _kind.id == "teapot_house" else night > 0.5)
	var state := "%s %s" % [_piece.get("gift", false), _piece.get("left", "")]
	if state != _shown_state:
		_shown_state = state
		if _gift:
			_gift.queue_free()
			_gift = null
		if _piece.get("gift", false):
			_gift = _add("fairy_parcel", STEPS[_kind.id])
			_gift.rotation.y = 0.4
			_gift.scale = Vector3.ONE * 1.25
		elif _piece.get("left") is String and Species.find(_piece["left"]):
			var bloom := MeshInstance3D.new()
			bloom.mesh = PlantShapes.pressed(_piece["left"])
			var box := bloom.mesh.get_aabb()
			var fit := 0.17 / maxf(box.size.x, box.size.y)
			bloom.scale = Vector3.ONE * fit
			bloom.rotation = Vector3(-1.2, 0.3, 0)
			bloom.position = STEPS[_kind.id] + Vector3(0, 0.05, 0)
			_gift = bloom
			add_child(bloom)


## Which of a few places something stands in tonight. The same for everybody.
func _nightly(salt: int, choices: int) -> int:
	return posmod(hash("%d %d %d" % [_id, Session.clock.day, salt]), choices)


func _clear_parts() -> void:
	for part in _parts:
		part.queue_free()
	_parts.clear()


## Whether what a check shows has to be laid out again.
func _is_new(state: String) -> bool:
	if state == _shown_state:
		return false
	_shown_state = state
	return true


func _lay_table() -> void:
	if not _is_new(str(Session.clock.day if _id else 0)):
		return
	_clear_parts()
	var cups: Array[Vector3] = [Vector3(-0.12, 0.298, 0.03), Vector3(0.12, 0.298, 0.02), Vector3(-0.09, 0.298, -0.09), Vector3(0.1, 0.298, 0.1), Vector3(-0.1, 0.298, 0.11)]
	var first := _nightly(1, cups.size())
	for i in 2:
		_put("fairy_cup", cups[(first + i * 2) % cups.size()]).rotation.y = _nightly(2 + i, 12) * TAU / 12.0
	_put("fairy_pot", Vector3(0, 0.306, -0.08 if _nightly(4, 2) else -0.03)).rotation.y = _nightly(5, 8) * TAU / 8.0
	if _nightly(6, 3):
		_put("fairy_cake", Vector3(-0.01, 0.306, 0.07)).rotation.y = _nightly(7, 6) * TAU / 6.0


## Somebody moves the furniture about while nobody is looking.
func _rearrange() -> void:
	if not _is_new(str(Session.clock.day if _id else 0)):
		return
	_clear_parts()
	var plan := _nightly(1, 4)
	var up := 0.345
	var down := 0.045
	var rooms: Array[Array] = [
		[["tiny_bed", Vector3(-0.3, up, -0.08), 0.0], ["tiny_dresser", Vector3(-0.12, up, -0.14), 0.0], ["tiny_bath", Vector3(0.13, up, -0.05), 0.0],
			["tiny_table", Vector3(-0.2, down, 0.02), 0.0], ["tiny_chair", Vector3(-0.28, down, 0.02), PI / 2.0], ["tiny_stove", Vector3(0.12, down, -0.1), 0.0]],
		[["tiny_bed", Vector3(-0.12, up, -0.07), 0.0], ["tiny_dresser", Vector3(-0.3, up, -0.14), 0.0], ["tiny_bath", Vector3(0.17, up, 0.05), PI / 2.0],
			["tiny_table", Vector3(0.12, down, 0.03), 0.0], ["tiny_chair", Vector3(0.12, down, 0.11), PI], ["tiny_stove", Vector3(-0.3, down, -0.12), 0.0]],
		[["tiny_bed", Vector3(0.12, up, -0.08), 0.0], ["tiny_dresser", Vector3(-0.3, up, -0.14), 0.0], ["tiny_bath", Vector3(-0.18, up, 0.04), 0.0],
			["tiny_table", Vector3(-0.24, down, 0.05), 0.0], ["tiny_chair", Vector3(-0.15, down, 0.05), -PI / 2.0], ["tiny_stove", Vector3(-0.12, down, -0.12), 0.0]],
		[["tiny_bed", Vector3(-0.3, up, -0.06), 0.0], ["tiny_dresser", Vector3(0.18, up, -0.14), 0.0], ["tiny_bath", Vector3(0.12, down, -0.04), 0.0],
			["tiny_table", Vector3(-0.15, up, 0.06), 0.0], ["tiny_chair", Vector3(-0.15, up, -0.03), 0.0], ["tiny_stove", Vector3(-0.3, down, -0.12), 0.0]],
	]
	for item: Array in rooms[plan]:
		_put(item[0], item[1]).rotation.y = item[2]


func _hang_wishes() -> void:
	var count := _step() if _id else 4
	if not _is_new(str(count)):
		return
	_clear_parts()
	for i in count:
		# Spread around the tree instead of side by side.
		var end := TWIGS[i * 5 % TWIGS.size()]
		var ribbon := _put("wish_ribbon", end - Vector3(end.x, 0, end.z).normalized() * 0.02)
		ribbon.rotation.y = atan2(-end.z, end.x)
		ribbon.material_override = _tinted(RIBBONS[(i * 3 + _id) % RIBBONS.size()])


## Most mushrooms from the second half of summer until the end of autumn, more after a rainy day. The
## ring is a little wider and fuller every year.
func _grow_ring() -> void:
	var day := Session.clock.day
	var season := GardenCalendar.season_of(day)
	var date := GardenCalendar.day_of_season(day)
	var years := SetToys.age_of(_piece) / GardenCalendar.DAYS_PER_YEAR if _id else 1
	var count := 0
	if not _id:
		count = 10
	elif season == GardenCalendar.Season.SUMMER and date > 14:
		count = 5 + (date - 14) / 4
	elif season == GardenCalendar.Season.AUTUMN:
		count = 9 if date < 22 else 6
	else:
		# A few hardy ones hold on, so that it never is a bare ring.
		count = 3 if season == GardenCalendar.Season.WINTER else 5
	if count and _id and maxf(Session.weather.on(maxi(day - 1, 1)).rainfall(), Session.today().rainfall()) >= 0.3:
		count += 4
	count = mini(count + 2 * years, 16) if count else 0
	if not _is_new("%d %d" % [count, years]):
		return
	_clear_parts()
	var width := minf(0.8 + 0.07 * years, 1.0)
	(get_parent().get_child(0) as Node3D).scale = Vector3(width, 1.0, width)
	for i in count:
		var angle := TAU * (i + 0.36 * sin(i * 2.7 + _id)) / count
		var size := 0.8 + 0.42 * fposmod(i * 0.618 + _id * 0.3, 1.0)
		var at := Vector3(cos(angle), 0, sin(angle)) * (0.52 * width + 0.03 * sin(i * 4.1))
		var cap := _put("fairy_ring_cap_%d" % ((i * 3 + i / 4) % 4), at + Vector3.UP * 0.02)
		cap.rotation.y = i * 2.4
		cap.scale = Vector3.ONE * size


func _grow_hedge() -> void:
	var age := SetToys.age_of(_piece) if _id else GROWN
	var stage := "_full" if age >= GROWN else "_half" if age >= HALF_GROWN else ""
	if not _is_new("grown" + stage):
		return
	_clear_parts()
	if stage != "":
		# A hedge is as long as its panel.
		_put(_kind.id + stage).scale.x = _piece.get("length", DecorSpots.PANEL) / DecorSpots.PANEL if _kind.is_fence else 1.0
	if _kind.is_fence and _id and stage != "":
		# Young plants can be stepped over. Even a grown hedge is low enough to hop onto.
		var body := StaticBody3D.new()
		var high := 0.44 if stage == "_full" else 0.27
		Props.add_box(body, Vector3(_piece["length"], high, 0.26), Vector3.UP * high / 2.0)
		add_child(body)
		_parts.append(body)


func _build_on() -> void:
	var done := clampi(SetToys.age_of(_piece), 0, 5) if _id else 5
	if not _is_new(str(done)):
		return
	_clear_parts()
	for i in done:
		_put("model_cottage_%d" % (i + 1))


func _show_snow(night: float) -> void:
	var is_winter := GardenCalendar.season_of(Session.clock.day) == GardenCalendar.Season.WINTER or Session.is_active() and Session.snow_depth() > 0.1
	is_winter = is_winter or _id == 0
	var is_on := _id != 0 and night > BuildView.FIRE_LIT
	_parts[0].visible = is_winter
	for i in 2:
		_panes[i].visible = is_winter == (i == 0) and (is_on or i == 0)
		_light(i, is_on)
	_shine(is_on)


func _show_photo() -> void:
	if not _id:
		return
	_read_album()
	var count := _album.pictures.size()
	var file: String = _album.pictures[posmod(_step(), count)]["file"] if count else ""
	if not _is_new("%s %d" % [file, _step()]):
		return
	_part.visible = count > 0
	if count:
		var paint := ShaderMaterial.new()
		paint.shader = preload("res://shaders/canvas_photo.gdshader")
		paint.set_shader_parameter("photo", _album.texture(posmod(_step(), count)))
		_part.material_override = paint


## The wild finds of the journal, the newest first.
func _fill_case() -> void:
	var finds := Session.garden.market.finds
	var ids: Array = finds.keys() if _id else preload("res://src/garden/local_finds.gd").FINDS.keys().slice(0, 9)
	ids.reverse()
	var pages := maxi(ceili(ids.size() / float(SetToys.SHOWN_FINDS)), 1)
	var first := posmod(_step(), pages) * SetToys.SHOWN_FINDS
	if not _is_new("%d %d" % [ids.size(), first]):
		return
	_clear_parts()
	var shown := ids.slice(first, first + SetToys.SHOWN_FINDS)
	for i in shown.size():
		var find: Node3D = preload("res://src/world/find_model.gd").build(shown[i])
		var holder := Node3D.new()
		add_child(holder)
		_parts.append(holder)
		holder.add_child(find)
		var box := AABB()
		for part: MeshInstance3D in find.find_children("*", "MeshInstance3D", true, false):
			var pose := part.transform
			var above := part.get_parent()
			while above != find and above is Node3D:
				pose = (above as Node3D).transform * pose
				above = above.get_parent()
			var own := find.transform * pose * part.get_aabb()
			box = own if box.size == Vector3.ZERO else box.merge(own)
		var fit := minf(0.2 / maxf(box.size.x, 0.01), minf(0.215 / maxf(box.size.y, 0.01), 0.22 / maxf(box.size.z, 0.01)))
		holder.scale = Vector3.ONE * minf(fit, 1.4)
		var middle := box.get_center()
		holder.position = Vector3(CASE_X[i % 4], CASE_Y[i / 4], 0.0) - Vector3(middle.x, box.position.y, middle.z) * holder.scale
	if not _is_outside():
		Paint.shelter(self)


## The crop that came closest to as big as its kind can get.
func _show_record() -> void:
	var sizes := Session.garden.market.sizes
	var best := "pumpkin" if not _id else ""
	var share := -1.0
	for id: String in sizes:
		var species := Species.find(id)
		if species and species.has_size() and sizes[id] / species.biggest > share:
			share = sizes[id] / species.biggest
			best = id
	if not _is_new(best):
		return
	_clear_parts()
	if best == "":
		return
	var crop := MeshInstance3D.new()
	crop.mesh = PlantShapes.sample(Species.find(best))
	var box := crop.mesh.get_aabb()
	var fit := 0.4 / maxf(box.size.x, maxf(box.size.y, box.size.z))
	crop.scale = Vector3.ONE * fit
	crop.position = Vector3(0, 0.613, 0) - Vector3(box.get_center().x, box.position.y, box.get_center().z) * fit
	add_child(crop)
	_parts.append(crop)
	if _id and not _is_outside():
		Paint.shelter(crop)


func _bake_for(season: int) -> void:
	if _is_new(str(season)):
		_clear_parts()
		_put("bake_" + ["spring", "summer", "autumn", "winter"][season])


# --- The rain run ----------------------------------------------------------------------------

## Follows the water from every open barrel through whatever stands close enough. In the rain all of
## it runs.
func _find_runs() -> void:
	var now := Time.get_ticks_msec() / 1000.0
	if absf(now - _run_checked) < TICK * 0.8:
		return
	_run_checked = now
	_running.clear()
	var pieces := Session.garden.layout.pieces
	var run: Array[int] = []
	var is_wet := _is_raining()
	for id in pieces:
		if pieces[id]["kind"] in RAIN_KINDS:
			run.append(id)
			if is_wet or (pieces[id]["kind"] == "overflow_barrel" and Session.games.has(id) and Session.games[id].busy()):
				_running[id] = true
	var open := _running.keys()
	while not open.is_empty():
		var from := DecorSpots.foot_of(pieces[open.pop_back()]).grown(RUN_GAP / 2.0)
		for id in run:
			if not _running.has(id) and from.overlaps(DecorSpots.foot_of(pieces[id]).grown(RUN_GAP / 2.0)):
				_running[id] = true
				open.append(id)


## Whatever runs over goes into a gutter, if one stands under the leaf.
func _aim_spill() -> void:
	var outward := Vector3(0.07, 0.0, 0.0)
	var drop := SPILL.y
	if _id:
		var tip := global_transform * SPILL
		for piece: Dictionary in Session.garden.layout.pieces.values():
			if piece["kind"] != "rain_gutter" or piece["inside"]:
				continue
			var trough := BuildView.pose_of(piece)
			var at := trough.affine_inverse() * tip
			var reach: float = piece["length"] / 2.0 - 0.08
			var into := trough * Vector3(clampf(at.x, -reach, reach), TROUGH, 0.0)
			if at.y > TROUGH and Vector2(into.x - tip.x, into.z - tip.z).length() < 0.5:
				outward = global_basis.inverse() * Vector3(into.x - tip.x, 0.0, into.z - tip.z)
				drop = tip.y - into.y
	if _is_new("%.2v %.2f" % [outward, drop]):
		var jet := _jet(SPILL, outward, drop)
		_parts[2].queue_free()
		_parts[2] = jet


# --- What moves every frame ------------------------------------------------------------------

func _move(delta: float) -> void:
	var is_still := Settings.less_motion or _id == 0
	var kind := _kind.base
	if DOORS.has(kind):
		_move_door(delta)
		return
	match kind:
		"puddle_pond":
			for i in 2:
				var boat := _parts[1 + i]
				var t := 0.0 if is_still else _time
				boat.position = Vector3(-0.12 + 0.045 * sin(t * 0.21 + i), 0.05 + 0.002 * sin(t * 1.9 + i * 2.0), (-0.06 if i == 0 else 0.085) + 0.02 * sin(t * 0.33 + 2.0 * i))
				boat.rotation = Vector3(0.05 * sin(t * 1.4 + i), 0.5 * sin(t * 0.17 + i * 1.6) + i * 0.8, 0.04 * sin(t * 1.7))
		"leaf_swing":
			# Every now and then somebody has a turn, wind or no wind.
			var share := fposmod(_time / 46.0, 1.0)
			var effort := smoothstep(0.55, 0.68, share) * (1.0 - smoothstep(0.86, 1.0, share)) if _corner >= FairyCorner.LIT else 0.0
			_part.rotation.x = 0.0 if is_still else sin(_time * 2.9) * (0.42 * effort + (0.03 * _air()))
		"petal_mobile":
			_open = lerpf(_open, 1.6 if _is_passed(1.3) else 0.12, 1.0 - exp(-0.8 * delta))
			_part.rotation.y += 0.0 if is_still else _open * delta
		"wishing_branch":
			for i in _parts.size():
				_parts[i].rotation.x = 0.0 if is_still else 0.16 * _air() * sin(_time * 1.9 + i * 1.3)
			_wish_away()
		"log_drum":
			_drum(delta)
		"acorn_xylophone":
			_walk_on_keys(delta)
		"gourd_rattles":
			_push_gourds(delta)
		"reed_pipes":
			var pipe := _fresh_cue()
			if pipe >= 0:
				var mouth := Vector3(-0.294 + 0.098 * pipe, 1.18, 0)
				_smoke.position = mouth
				_smoke.restart()
				_open = 0.35
				Sounds.play_note("note_pipe", global_transform * mouth, SetToys.PIPES[pipe], -3.0)
			_open = maxf(_open - delta, 0.0)
			_smoke.emitting = _open > 0.0 and not is_still
		"boat_bowl":
			_sail(delta)
		"camp_kettle":
			var is_hot := _smoke.emitting
			_part.rotation.z = 0.0 if is_still else 0.03 * sin(_time * 1.3) * (1.0 if is_hot else 0.4)
		"rain_gutter":
			_flow(delta)
			for part in _parts:
				part.visible = _swing > 0.02
		"bucket_wheel":
			_flow(delta)
			_parts[0].visible = _swing > 0.35
			_drops.emitting = _swing > 0.35 and not is_still
			_part.rotation.z = fposmod(_part.rotation.z - delta * 0.9 * _swing * (0.4 if Settings.less_motion else 1.0), TAU)
			_creak("tock", 0.9 * 8.0 * _swing, delta)
		"drip_cups":
			_flow(delta)
			_parts[0].visible = _swing > 0.2
			_drops.emitting = _swing > 0.2 and not is_still
			_trickle(delta, Vector3(0.2, 0.1, 0))
		"overflow_barrel":
			_flow(delta)
			var is_open := _is_playing()
			_parts[0].visible = true
			_parts[1].visible = is_open
			_parts[2].visible = _swing > 0.2 and not is_open
			_drops.emitting = is_open and not is_still
			if _fresh_cue() >= 0:
				Sounds.play_at("water", global_position + Vector3.UP * 0.3, -6.0)
			_trickle(delta, Vector3(0, 0.1, 0.4))
		"ribbon_pole":
			_dance(delta)
		"sprinkler_flower":
			if _fresh_cue() >= 0:
				Sounds.play_at("water", global_position + Vector3.UP, -7.0)
			var is_on := _step() == 1 and _id != 0
			_drops.emitting = is_on
			_swing = move_toward(_swing, 1.0 if is_on else 0.0, delta)
			_turned(delta, 0.9 if Settings.less_motion else 2.6)
			_trickle(delta, Vector3(0, 0.8, 0.3))
		"leaf_pile":
			_jump_in()
		"snow_lantern":
			if _is_lit and not is_still:
				_panes[1].scale = Vector3.ONE
		"potters_wheel":
			_shape_clay(delta)
		"fiddle_stand":
			_fiddle(delta)
		"music_box":
			var plays := _play_tune("note_box", Vector3(0, 0.2, 0), -4.0)
			_swing = 0.0
			_part.rotation.x += delta * (1.0 if Settings.less_motion else 3.2) if plays else 0.0
			_parts[0].rotation.y += delta * (0.5 if Settings.less_motion else 1.5) if plays else 0.0
		"pump_organ":
			var plays := _play_tune("note_organ", Vector3(0, 0.9, -0.2), -5.0, true)
			_open = move_toward(_open, 1.0 if plays else 0.0, delta * 3.0)
			for i in 2:
				_parts[i].rotation.x = -0.24 + _open * (0.12 + 0.12 * sin(_time * (1.6 if Settings.less_motion else 5.0) + PI * i))
		"barrel_tub":
			var is_taken := _id != 0 and Session.is_sat_on(_id)
			_open = move_toward(_open, 1.0 if is_taken else 0.55, delta * 0.7)
			_part.scale = Vector3(1.0, 0.6 + 0.9 * _open, 1.0)
			_part.position.y = 0.45 + (0.0 if is_still else 0.006 * sin(_time * 1.6))
			_part.rotation.y = 0.0 if is_still else 0.02 * sin(_time * 0.5)
			_smoke.emitting = is_taken and not is_still
			if is_taken != _is_opening:
				_is_opening = is_taken
				if delta > 0.0:
					Sounds.play_at("splash", global_position + Vector3.UP * 0.4, -8.0)
		"clay_oven":
			_bake(is_still)
		"cookie_crock":
			_have_cookie()
		"paper_birds":
			for i in _parts.size():
				var t := 0.0 if is_still else _time
				_parts[i].rotation = Vector3(0.05 * sin(t * 0.9 + i), i * 1.1 + 0.8 * sin(t * (0.21 + 0.03 * i) + i * 1.7), 0.05 * sin(t * 0.7 + 2.0 * i))
		"felt_moth":
			_swing_moth(delta)


func _move_door(delta: float) -> void:
	var cue := _fresh_cue()
	if cue >= 0:
		Sounds.play_at("fairy", global_transform * DOORS[_kind.id], -7.0)
		_until_check = 0.0
	var game := _game_now()
	var wanted := 0.0
	if game and game.busy():
		# A crack, a look, and shut again.
		wanted = 0.3 * sin(PI * clampf(game.seconds() / 1.2, 0.0, 1.0))
	elif _corner >= FairyCorner.LIVELY and _id and _nightly(3, 3) == 0 and _is_evening(Session.clock.hour, 1.0):
		wanted = AJAR
	_open = lerpf(_open, wanted, 1.0 - exp(-6.0 * delta))
	_part.rotation.y = -_open * OPENS.get(_kind.id, 1.5)
	if _gift and _piece.get("gift", false) and not Settings.less_motion:
		_gift.position.y = STEPS[_kind.id].y + 0.012 * absf(sin(_time * 2.0)) * smoothstep(0.75, 0.95, fposmod(_time / 5.0, 1.0))


## Whether a gnome is this close by, on the level.
func _is_passed(reach: float) -> bool:
	if not _id or not is_inside_tree():
		return false
	for gnome: Node3D in get_tree().get_nodes_in_group(&"gnomes"):
		if Vector2(gnome.global_position.x - global_position.x, gnome.global_position.z - global_position.z).length() < reach and absf(gnome.global_position.y - global_position.y) < 4.0:
			return true
	return false


func _wish_away() -> void:
	if _fresh_cue() >= 0:
		Sounds.play_at("fairy", global_position + Vector3.UP, -9.0)
		_until_check = 0.0


func _drum(delta: float) -> void:
	var tongue := _fresh_cue()
	if tongue >= 0:
		# The nearer mallet, so that two people can drum from both ends.
		_turns = 0 if TONGUES[tongue].x < 0.0 else 1
		_open = 1.0
		_swing = tongue
		Sounds.play_note("note_drum", global_transform * TONGUES[tongue], SetToys.DRUM[tongue], 0.0)
	_open = move_toward(_open, 0.0, delta * 2.6)
	for i in 2:
		var mallet := _parts[i]
		var away := Basis(Vector3.UP, PI * i)
		var pose := Transform3D(away, MALLETS[i])
		if i == _turns and _open > 0.0:
			var at := TONGUES[int(_swing)]
			var grip := at + Vector3(-0.3 if i == 0 else 0.3, 0.2 + 0.12 * sin(PI * clampf(1.0 - _open, 0.0, 1.0)), 0.06)
			var way := (at + Vector3.UP * 0.035 - grip).normalized()
			var up := way.cross(Vector3.BACK).normalized()
			var struck := Transform3D(Basis(way, up, way.cross(up)).orthonormalized(), grip)
			pose = pose.interpolate_with(struck, smoothstep(0.0, 0.35, _open))
		mallet.transform = pose


## Every bar rings once when a boot comes down on it.
func _walk_on_keys(delta: float) -> void:
	if not _id or not is_inside_tree():
		return
	_until_sound -= delta
	var now: Dictionary[int, bool] = {}
	for gnome: Node3D in get_tree().get_nodes_in_group(&"gnomes"):
		var at := to_local(gnome.global_position)
		if absf(at.z) < 0.4 and at.y > -0.05 and at.y < 0.3:
			var bar := roundi(at.x / BAR_GAP + 3.5)
			if bar >= 0 and bar < _parts.size():
				now[bar] = true
	for bar in now:
		if not _on.has(bar) and _until_sound <= 0.0:
			_until_sound = BAR_REST
			_bodies[bar] = 1.0
			Sounds.play_note("note_wood", global_transform * _parts[bar].position, SetToys.BARS[bar], 1.0)
	_on = now
	for i in _parts.size():
		_bodies[i] = move_toward(_bodies[i], 0.35 if now.has(i) else 0.0, delta * 5.0)
		_parts[i].position.y = BAR_HEIGHT - 0.012 * _bodies[i]


func _push_gourds(delta: float) -> void:
	var pushed := _fresh_cue()
	if pushed >= 0:
		_bodies[pushed] = 1.0
		Sounds.play_at("rattle", global_transform * (GOURDS[pushed] + Vector3.DOWN * 0.3), -1.0, "Effects", [0.8, 1.15, 0.95][pushed])
	for i in 3:
		_bodies[i] = maxf(_bodies[i] - delta * 0.45, 0.0)
		var breeze := 0.0 if Settings.less_motion or not _id else 0.05 * _air() * sin(_time * 1.4 + i * 2.0)
		_parts[i].rotation.x = breeze + 0.62 * _bodies[i] * _bodies[i] * sin((1.0 - _bodies[i]) * 19.0)


## Boats go from the bowl to the water in an arc, and then where the wind takes them.
func _sail(delta: float) -> void:
	if not _id:
		return
	var cue := _fresh_cue()
	var count := _step()
	if cue >= 0:
		Sounds.play_at("plop" if count else "page", global_position, -8.0)
	if count != _parts.size():
		if count < _parts.size():
			_clear_parts()
			_bodies.clear()
		while _parts.size() < count:
			var boat := _put("paper_boat", Vector3.UP * 0.15)
			boat.top_level = true
			boat.material_override = _tinted([Color("fffaf0"), Color("f3d9c9"), Color("cfe0dc")][_parts.size() - 1])
			_bodies.append(0.0 if cue >= 0 and _parts.size() == count else 1.0)
	if _parts.is_empty():
		return
	if _until_check > TICK - 0.05 or not has_meta(&"water"):
		set_meta(&"water", SetToys.water_near(Session.garden, _piece))
	var water: PackedVector4Array = get_meta(&"water")
	for i in _parts.size():
		_parts[i].visible = not water.is_empty()
		if water.is_empty():
			continue
		_bodies[i] = minf(_bodies[i] + delta * 1.3, 1.0)
		var t := 0.0 if Settings.less_motion else _time
		var around := i * TAU / 3.0 + t * 0.045
		var reach: float = water[0].w * (0.62 + 0.3 * sin(t * 0.07 + i * 2.1))
		var afloat := Vector3(water[0].x + cos(around) * reach, water[0].y + 0.006 * sin(t * 1.6 + i), water[0].z + sin(around) * reach)
		var from := global_transform * Vector3(0, 0.15, 0)
		var share := smoothstep(0.0, 1.0, _bodies[i])
		_parts[i].global_position = from.lerp(afloat, share) + Vector3.UP * 0.7 * sin(PI * share)
		_parts[i].rotation = Vector3(0.06 * sin(t * 1.3 + i), -around - PI / 2.0 + 0.5 * sin(t * 0.23 + i), 0.05 * sin(t * 1.7 + i * 2.0))
		_parts[i].scale = Vector3.ONE * lerpf(1.0, 1.35, share)


func _flow(delta: float) -> void:
	_swing = move_toward(_swing, 1.0 if _running.has(_id) and _id else 0.0, delta * 0.8)


## Water that can be heard while it runs.
func _trickle(delta: float, at: Vector3) -> void:
	_until_sound -= delta
	if _swing > 0.5 and _until_sound <= 0.0 and _id:
		_until_sound = randf_range(1.2, 2.6)
		if _is_heard(6.0):
			Sounds.play_at("drip", global_transform * at, -7.0, "Nature")


func _dance(delta: float) -> void:
	var game := _game_now()
	var wound := float(mini(_step(), 1))
	if _fresh_cue() >= 0:
		Sounds.play_at("wool", global_position + Vector3.UP * 1.4, -4.0)
	if game and game.busy() and not Settings.less_motion:
		var t := smoothstep(0.0, 1.0, clampf(game.seconds() / 5.0, 0.0, 1.0))
		wound = t if game.prop.step else 1.0 - t
	var gust := 0.0 if Settings.less_motion or not _id else 0.05 * _air()
	for i in _parts.size():
		# Neighbors go around opposite ways, over and under.
		var way := 1.0 if i % 2 == 0 else -1.0
		var reach := lerpf(1.0, 0.15, smoothstep(0.1, 1.0, wound)) + gust * sin(_time * 1.6 + i * 0.9) * (1.0 - wound)
		_parts[i].rotation.y = i * PI / 4.0 + way * wound * TAU * 1.5 + gust * sin(_time * 1.1 + i)
		_parts[i].scale = Vector3(1.0, 1.0 + 0.035 * way * wound, reach)


func _turned(delta: float, speed: float) -> void:
	_open = fposmod(_open + delta * speed * _swing, TAU)
	_part.basis = Basis(SPRAY_WAY, -_open)


func _jump_in() -> void:
	if not _id or not is_inside_tree():
		return
	var inside: Dictionary[int, bool] = {}
	for gnome: Node3D in get_tree().get_nodes_in_group(&"gnomes"):
		var at := to_local(gnome.global_position)
		if Vector2(at.x, at.z).length() < 0.62 and at.y > -0.3 and at.y < 0.45:
			var key := gnome.get_instance_id()
			inside[key] = true
			if not _on.has(key):
				Sounds.play_at("shake", gnome.global_position, -2.0)
				Sounds.play_at("step_grass", gnome.global_position, 1.0)
				if not Settings.less_motion:
					for burst: CPUParticles3D in _parts:
						burst.restart()
						burst.emitting = true
	_on = inside


func _shape_clay(delta: float) -> void:
	var game := _game_now()
	var busy := game != null and game.busy()
	var is_taken := _id != 0 and Session.is_sat_on(_id)
	_swing = move_toward(_swing, 1.0 if busy else 0.25 if is_taken else 0.0, delta * 0.8)
	_part.rotation.y = fposmod(_part.rotation.y + delta * 6.5 * _swing * (0.3 if Settings.less_motion else 1.0), TAU)
	if _fresh_cue() >= 0:
		Sounds.play_at("scratch", global_transform * Vector3(0, 0.6, -0.13), -14.0, "Effects", 0.6)
	var step := clampi(_step(), 0, 2) if _id else 2
	var before := posmod(step - 1, SetToys.POTS)
	var t := clampf(game.seconds() / 3.4, 0.0, 1.0) if busy else 1.0
	for i in SetToys.POTS:
		_parts[i].visible = i == (step if t > 0.5 else before)
		# One shape sinks into a round lump, and the next one rises out of it.
		var share := absf(t - 0.5) * 2.0
		_parts[i].scale = Vector3(lerpf(1.12, 1.0, share), lerpf(0.55, 1.0, share), lerpf(1.12, 1.0, share)) if busy else Vector3.ONE


func _fiddle(delta: float) -> void:
	var plays := _play_tune("note_fiddle", Vector3(0, 0.8, 0.1), -6.0, true)
	_open = move_toward(_open, 1.0 if plays else 0.0, delta * 2.5)
	if _swing >= 1.0:
		_swing = 0.0
		_turns = 1 - _turns
	_ease_bow(delta)
	var rest := Transform3D(Basis.IDENTITY, Vector3(0.178, 0.222, -0.052))
	# Across the strings, which face the front, back and forth with each note.
	var across := Transform3D(Basis(Vector3.BACK, PI / 2.0 - 0.12), Vector3(0.22 + 0.13 * _note_at_bow, 0.56, 0.135))
	_part.transform = rest.interpolate_with(across, smoothstep(0.0, 1.0, _open))


var _note_at_bow := 0.0

func _ease_bow(delta: float) -> void:
	_note_at_bow = lerpf(_note_at_bow, 1.0 if _turns else -1.0, 1.0 - exp(-9.0 * delta))


func _bake(is_still: bool) -> void:
	if _fresh_cue() >= 0:
		Sounds.play_at("puff" if Sounds.find("puff") else "tap", global_position + Vector3.UP * 0.7, -6.0)
	var is_on := _step() == 1 and _id != 0
	_flames.visible = is_on
	_smoke.emitting = is_on and not is_still
	if is_on != _is_lit:
		_shine(is_on)
	if is_on and not is_still:
		PieceModel.flicker(_flames, _time)


## Up, over to the side and back again.
func _have_cookie() -> void:
	var game := _game_now()
	var t := clampf(game.seconds() / 1.7, 0.0, 1.0) if game and game.busy() and not Settings.less_motion else 0.0
	var lift := smoothstep(0.0, 0.25, t) * (1.0 - smoothstep(0.72, 1.0, t))
	_part.position = Vector3(0.05 * lift, 0.262 + 0.17 * lift, 0)
	_part.rotation.z = -0.5 * lift
	if _fresh_cue() >= 0:
		Sounds.play_at("clink", global_position + Vector3.UP * 0.3, -10.0, "Effects", 0.8)
		_until_sound = 0.55
		_has_knocked = false
	if not _has_knocked:
		_until_sound -= get_process_delta_time()
		if _until_sound <= 0.0:
			_has_knocked = true
			Sounds.play_at("munch", global_position + Vector3.UP * 0.5, -6.0)


func _swing_moth(delta: float) -> void:
	if _fresh_cue() >= 0:
		flick()
	_swing = maxf(_swing - delta * 0.28, 0.0)
	var breeze := 0.0 if Settings.less_motion or not _id else 0.05 * _air()
	_part.rotation = Vector3(0.6 * _swing * _swing * sin((1.0 - _swing) * 34.0), breeze * sin(_time * 0.8), 0.32 * _swing * sin((1.0 - _swing) * 27.0) + breeze * sin(_time * 1.3))


## Somebody, or some cat, has given it a push.
func flick() -> void:
	if _kind.id == "felt_moth" and not Settings.less_motion:
		_swing = 1.0
		if is_inside_tree():
			Sounds.play_at("flap", global_position + Vector3.UP * 0.8, -14.0)
