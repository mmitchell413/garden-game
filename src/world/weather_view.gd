class_name WeatherView
extends Node3D
## Shows the day's weather and season: falling rain, snow, hail and leaves around the camera,
## and the values that every shader and the sky share. Changes ease in, so nothing pops.

const EASE := 0.7
## Fallen things appear in a box this wide around the camera, and this far above it.
const REACH := 13.0
const CEILING := 9.0
const LEAF_COLORS: Array[Color] = [Color("d08a3c"), Color("b9573a"), Color("d6b04e")]

## Read by SkyRig: overcast, haze and a storm's distant glow, each from 0 to 1.
var overcast := 0.0
var haze := 0.0
var glow := 0.0
## How hard rain, snow or hail is falling now.
var falling := 0.0
var rainfall := 0.0
var breeze := 0.3

var _shown_day := 0
var _values: Dictionary[String, float] = {"snow_cover": 0.0, "wet_ground": 0.0, "frost_cover": 0.0, "wind_strength": 1.0}
var _rain: CPUParticles3D
var _snow: CPUParticles3D
var _hail: CPUParticles3D
var _leaves: CPUParticles3D
var _is_fresh := true
var _next_glow := 6.0
var _glow_left := 0.0


func _ready() -> void:
	var streak := Paint.box(Vector3(0.011, 0.42, 0.011))
	_rain = _make_fall(streak, Color(0.86, 0.93, 0.97, 0.55), 700, 0.75, 14.0)
	_rain.particle_flag_align_y = true
	_snow = _make_fall(_low_ball(0.032), Color(0.98, 0.99, 1.0), 900, 6.5, 1.5)
	_snow.spread = 25.0
	_hail = _make_fall(_low_ball(0.04), Color(0.93, 0.97, 1.0), 260, 0.75, 14.0)
	var leaf := Paint.ball(0.075)
	leaf.radial_segments = 6
	leaf.rings = 2
	_leaves = _make_fall(leaf, Color.WHITE, 36, 9.0, 1.0)
	_leaves.scale_amount_min = 0.6
	_leaves.spread = 35.0
	_leaves.angle_max = 360.0
	_leaves.particle_flag_rotate_y = true
	_leaves.angular_velocity_min = -120.0
	_leaves.angular_velocity_max = 120.0
	var tints := Gradient.new()
	tints.colors = PackedColorArray(LEAF_COLORS)
	tints.offsets = PackedFloat32Array([0.0, 0.4, 0.8])
	tints.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	_leaves.color_initial_ramp = tints


## Skips the easing, for a new morning or a newly opened garden.
func snap() -> void:
	_is_fresh = true
	_shown_day = 0


func show_weather(weather: Weather, day: int, hour: float, delta: float) -> void:
	var today := weather.on(day)
	var share := 1.0 if _is_fresh else 1.0 - exp(-EASE * delta)
	_is_fresh = false
	var strength := today.strength_at(hour)
	# Clouds gather before the rain, and thin out after it.
	var nearness := maxf(maxf(today.strength_at(hour + 1.0), today.strength_at(hour - 1.0)), strength)
	var clouds: float = DayWeather.CLOUDS[today.kind]
	var wind: float = DayWeather.BREEZE[today.kind]
	if today.ends > today.starts:
		clouds = lerpf(0.5, clouds, nearness)
		wind = lerpf(0.35, wind, nearness)
	overcast = lerpf(overcast, clouds, share)
	breeze = lerpf(breeze, wind, share)
	falling = lerpf(falling, strength, share)
	var hazy := 0.0
	match today.kind:
		DayWeather.Kind.FOG:
			hazy = strength
		DayWeather.Kind.RAIN, DayWeather.Kind.STORM, DayWeather.Kind.SNOW:
			hazy = strength * 0.45
		DayWeather.Kind.HEAT:
			hazy = 0.12
	haze = lerpf(haze, hazy, share)

	_set_value("snow_cover", weather.snow_depth(day, hour), share)
	_set_value("wet_ground", _wetness(today, hour), share)
	_set_value("wind_strength", (0.45 + 1.75 * wind) * (0.25 if Settings.less_motion else 1.0), share)
	_set_value("frost_cover", _frost(weather, day, hour), share)
	if day != _shown_day:
		_shown_day = day
		var look := SeasonLook.on(day)
		for key: String in look:
			RenderingServer.global_shader_parameter_set(key, look[key])

	_fall(today, SeasonLook.on(day))
	_flicker(today, strength, delta)


func _set_value(key: String, target: float, share: float) -> void:
	var value := lerpf(_values[key], target, share)
	if value != _values[key] or share == 1.0:
		_values[key] = value
		RenderingServer.global_shader_parameter_set(key, value)


## Ground stays dark for a while after rain.
static func _wetness(today: DayWeather, hour: float) -> float:
	if not today.is_wet() or hour < today.starts:
		return 0.0
	return smoothstep(today.starts, today.starts + 0.8, hour) * (1.0 - smoothstep(today.ends + 1.0, today.ends + 4.0, hour))


## Last night's frost sparkles until the morning sun reaches it.
static func _frost(weather: Weather, day: int, hour: float) -> float:
	if day < 2 or not weather.on(day - 1).has_frost():
		return 0.0
	return 1.0 - smoothstep(8.0, 10.5, hour)


func _fall(today: DayWeather, look: Dictionary) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera:
		# Look a little ahead, where the eyes are.
		var ahead := -camera.global_basis.z * Vector3(1.0, 0.0, 1.0)
		global_position = camera.global_position + ahead * REACH * 0.45
	var slant := Vector3(0.8, 0.0, 0.55) * breeze
	var is_rain := today.kind in [DayWeather.Kind.RAIN, DayWeather.Kind.STORM, DayWeather.Kind.DRIZZLE, DayWeather.Kind.HAIL]
	var amount := 0.35 if today.kind in [DayWeather.Kind.DRIZZLE, DayWeather.Kind.HAIL] else 0.7
	if today.kind == DayWeather.Kind.STORM:
		amount = 1.0
	rainfall = amount * falling if is_rain else 0.0
	_blow(_rain, is_rain and falling > 0.05, Vector3.DOWN + slant * 0.35)
	# Lighter rain is finer, because changing the number of drops would restart them.
	_rain.scale_amount_min = lerpf(0.45, 1.0, amount * falling)
	_rain.scale_amount_max = _rain.scale_amount_min
	_blow(_hail, today.kind == DayWeather.Kind.HAIL and falling > 0.1, Vector3.DOWN + slant * 0.15)
	_blow(_snow, today.kind == DayWeather.Kind.SNOW and falling > 0.05, Vector3.DOWN + slant)
	var has_loose_leaves: bool = look["autumn"] > 0.6 and look["bare"] < 0.97
	_blow(_leaves, has_loose_leaves and not Settings.less_motion, Vector3.DOWN * 0.8 + slant * 2.0)


func _blow(fall: CPUParticles3D, is_on: bool, direction: Vector3) -> void:
	if fall.emitting != is_on:
		fall.emitting = is_on
	fall.direction = direction.normalized()


## A storm far away lights the clouds. It swells slowly and stays dim, with no flashing.
func _flicker(today: DayWeather, strength: float, delta: float) -> void:
	_glow_left = maxf(_glow_left - delta, 0.0)
	if today.kind == DayWeather.Kind.STORM and strength > 0.6:
		_next_glow -= delta
		if _next_glow <= 0.0:
			_next_glow = randf_range(9.0, 20.0)
			_glow_left = 1.6
	glow = sin(PI * _glow_left / 1.6)


func _low_ball(size: float) -> SphereMesh:
	var ball := Paint.ball(size)
	ball.radial_segments = 6
	ball.rings = 3
	return ball


func _make_fall(mesh: Mesh, color: Color, amount: int, seconds: float, speed: float) -> CPUParticles3D:
	var fall := CPUParticles3D.new()
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.vertex_color_use_as_albedo = true
	material.albedo_color = color
	if color.a < 1.0:
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mesh.surface_set_material(0, material)
	fall.mesh = mesh
	fall.amount = amount
	fall.lifetime = seconds
	fall.local_coords = false
	fall.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	fall.emission_box_extents = Vector3(REACH, 1.5, REACH)
	fall.position.y = CEILING
	fall.gravity = Vector3.ZERO
	fall.spread = 2.0
	fall.initial_velocity_min = speed * 0.85
	fall.initial_velocity_max = speed * 1.15
	fall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fall.emitting = false
	add_child(fall)
	return fall
