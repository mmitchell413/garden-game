extends CPUParticles3D
## Gold dust that the wind carries from crops it pollinates, and the puff from a gnome's brush.

const GOLD := Color("f0a818")
const PALE := Color("ffd65c")
const CLEARNESS := 0.85
## Below this much wind the dust stays where it is.
const LEAST_BREEZE := 0.3
## Fewer specks on an ordinary day than on a windy one.
const SPECKS := 8
const SPECKS_IN_WIND := 18
const MOST_SPECKS := 140
const MOST_PLANTS := 40
const CHECK_SECONDS := 0.5

var _check_left := 0.0


func _ready() -> void:
	mesh = _speck(0.026)
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	emitting = false
	lifetime = 4.5
	randomness = 0.6
	emission_shape = CPUParticles3D.EMISSION_SHAPE_POINTS
	spread = 18.0
	# Heavy for pollen, so it sinks past the leaves to the silks below.
	gravity = Vector3(0.0, -0.11, 0.0)
	scale_amount_min = 0.55
	scale_amount_max = 1.2
	scale_amount_curve = _come_and_go()
	color_initial_ramp = _golds()
	Session.garden_replaced.connect(_find_plants)
	Session.day_started.connect(func(_day: int, _notes: Array[String]) -> void: _find_plants())
	Session.garden_changed.connect(func(patch: Dictionary) -> void:
		if patch.has("plants"):
			_find_plants())
	_find_plants()


func _process(delta: float) -> void:
	_check_left -= delta
	if _check_left > 0.0:
		return
	_check_left = CHECK_SECONDS
	var hour := Session.clock.hour
	var is_on := not emission_points.is_empty() and not Settings.less_motion and hour < Garden.Pollination.DUSK \
		and DayWeather.BREEZE[Session.today().kind] >= LEAST_BREEZE and Session.today().strength_at(hour) < 0.05
	if emitting != is_on:
		emitting = is_on


## The crops in flower whose pollen flies on the wind.
func _find_plants() -> void:
	var garden := Session.garden
	var points := PackedVector3Array()
	for id in garden.plants:
		if points.size() == MOST_PLANTS:
			break
		if garden.species_of(id).pollination in ["block", "wind"] and garden.stage_of(id) == Garden.Stage.FLOWERING \
				and not garden.is_resting(id, Session.clock.day):
			points.append(GardenView.top_of(garden, id) - Vector3.UP * 0.18)
	var breeze := DayWeather.BREEZE[Session.today().kind]
	var specks := mini(MOST_SPECKS, points.size() * (SPECKS_IN_WIND if breeze > 0.8 else SPECKS))
	if points == emission_points and (points.is_empty() or specks == amount):
		return
	emission_points = points
	if points.is_empty():
		emitting = false
		return
	amount = specks
	# The way the leaves and rain blow too.
	direction = Vector3(0.8, 0.0, 0.55).normalized()
	initial_velocity_min = 0.25 + 0.5 * breeze
	initial_velocity_max = 0.4 + 0.9 * breeze
	_check_left = 0.0


## A soft cloud that hangs over the flowers for a moment.
static func puff(parent: Node3D, at: Vector3) -> void:
	var dust := CPUParticles3D.new()
	# Fine dust before the eyes, and still visible from behind the gnome.
	var camera := parent.get_viewport().get_camera_3d() if parent.is_inside_tree() else null
	dust.mesh = _speck(clampf(at.distance_to(camera.global_position) * 0.0065, 0.004, 0.026) if camera else 0.015)
	dust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dust.amount = 14 if Settings.less_motion else 44
	dust.one_shot = true
	# Three dabs of the brush, so not all at once.
	dust.explosiveness = 0.55
	dust.lifetime = 1.5
	dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	dust.emission_sphere_radius = 0.19
	dust.direction = Vector3.UP
	dust.spread = 70.0
	dust.initial_velocity_min = 0.12
	dust.initial_velocity_max = 0.42
	dust.damping_min = 0.25
	dust.damping_max = 0.45
	dust.gravity = Vector3(0.05, -0.12, 0.03)
	dust.scale_amount_min = 0.6
	dust.scale_amount_max = 1.6
	dust.scale_amount_curve = _come_and_go()
	dust.color_initial_ramp = _golds()
	dust.position = at
	dust.finished.connect(dust.queue_free)
	parent.add_child(dust)
	dust.emitting = true


static func _speck(radius: float) -> SphereMesh:
	var ball := SphereMesh.new()
	ball.radius = radius
	ball.height = radius * 2.0
	ball.radial_segments = 8
	ball.rings = 4
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.vertex_color_use_as_albedo = true
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.albedo_color.a = CLEARNESS
	ball.material = paint
	return ball


static func _golds() -> Gradient:
	var golds := Gradient.new()
	golds.colors = PackedColorArray([GOLD, PALE])
	return golds


static func _come_and_go() -> Curve:
	var size := Curve.new()
	size.add_point(Vector2(0.0, 0.0))
	size.add_point(Vector2(0.15, 1.0))
	size.add_point(Vector2(0.7, 0.9))
	size.add_point(Vector2(1.0, 0.0))
	return size
