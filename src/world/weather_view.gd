class_name WeatherView
extends Node3D
## Shows the day's weather and season: falling rain, snow, hail and leaves around the camera,
## and the values that every shader and the sky share. Changes ease in, so nothing pops.

const EASE := 0.7
## Fallen things appear in a box this wide around the camera, and this far above it.
const REACH := 13.0
const CEILING := 9.0
## The shaders of what falls know this many roofs, those closest by.
const ROOFS := 4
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
var _values: Dictionary[String, float] = {"morning_dew": 0.0, "snow_cover": 0.0, "wet_ground": 0.0, "frost_cover": 0.0, "wind_strength": 1.0}
var _rain: CPUParticles3D
var _snow: CPUParticles3D
var _hail: CPUParticles3D
var _leaves: CPUParticles3D
var _is_fresh := true
var _next_glow := 6.0
var _glow_left := 0.0


func _ready() -> void:
	_rain = _make_fall(_drop(0, Vector2(0.029, 0.39)), 1150, 0.82, 14.0)
	_rain.particle_flag_align_y = true
	_snow = _make_fall(_drop(1, Vector2.ONE * 0.125), 940, 7.8, 1.48)
	_hail = _make_fall(_drop(2, Vector2.ONE * 0.082), 260, 0.83, 14.0)
	_leaves = _make_fall(_curled_leaf(), 78, 10.0, 1.12)
	_leaves.scale_amount_min = 0.6
	_leaves.emission_box_extents = Vector3(9.0, 1.3, 9.0)
	_leaves.spread = 20.0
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
	var dew := smoothstep(4.0, 6.0, hour) * (1.0 - smoothstep(8.0, 10.75, hour))
	_set_value("morning_dew", dew * (1.0 - _values["frost_cover"]), share)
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
	RenderingServer.global_shader_parameter_set("rain_impacts", 0.0 if Settings.less_motion else rainfall)
	_blow(_rain, is_rain and falling > 0.05, Vector3.DOWN + slant * 0.35)
	# Lighter rain is finer, because changing the number of drops would restart them.
	_rain.scale_amount_min = lerpf(0.45, 1.0, amount * falling)
	_rain.scale_amount_max = _rain.scale_amount_min * 1.3
	_blow(_hail, today.kind == DayWeather.Kind.HAIL and falling > 0.1, Vector3.DOWN + slant * 0.15)
	_blow(_snow, today.kind == DayWeather.Kind.SNOW and falling > 0.05, Vector3.DOWN + slant)
	var has_loose_leaves: bool = look["autumn"] > 0.6 and look["bare"] < 0.97
	# Start upwind so the slow leaves actually reach the visible garden.
	var drift := slant * 1.34
	_leaves.position = Vector3.UP * 5.7 - drift * 4.6
	_blow(_leaves, has_loose_leaves and not Settings.less_motion, Vector3.DOWN + drift)
	if camera and [_rain, _hail, _snow, _leaves].any(func(fall: CPUParticles3D) -> bool: return fall.emitting):
		_keep_out(camera.global_position)


## Nothing falls below the roofs of garden buildings.
func _keep_out(eye: Vector3) -> void:
	var near := get_tree().get_nodes_in_group(&"roofs").filter(func(one: Building) -> bool:
		return not one.kind_id in Building.LEAKY and one.global_position.distance_to(eye) < REACH * 1.7)
	near.sort_custom(func(a: Building, b: Building) -> bool: return a.global_position.distance_squared_to(eye) < b.global_position.distance_squared_to(eye))
	var spaces: Array[Projection] = []
	var parts := PackedVector4Array()
	for i in ROOFS:
		if i < near.size():
			var dry := Building.dry_part(near[i].kind_id)
			dry.w = Building.ROOFS[near[i].kind_id].end.y - 0.4
			spaces.append(Projection(near[i].global_transform.affine_inverse()))
			parts.append(dry)
		else:
			spaces.append(Projection.IDENTITY)
			parts.append(Vector4.ZERO)
	for fall: CPUParticles3D in [_rain, _hail, _snow, _leaves]:
		var paint := fall.mesh.surface_get_material(0) as ShaderMaterial
		paint.set_shader_parameter("roof_spaces", spaces)
		paint.set_shader_parameter("roof_parts", parts)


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


# Taper the streak in the shader. Round flakes turn to the camera and drift.
static func _drop(kind: int, size: Vector2) -> QuadMesh:
	var quad := QuadMesh.new()
	quad.size = size
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://shaders/precipitation.gdshader")
	paint.set_shader_parameter("kind", kind)
	quad.material = paint
	return quad


# Fold the two halves towards the midrib and turn up the tip.
static func _curled_leaf() -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 17:
		var t := i / 16.0
		var width := 0.082 * pow(maxf(sin(PI * t), 0.0), 0.73) * (1.14 - 0.34 * t)
		for j in 5:
			var x := (j - 2) * 0.5
			surface.set_uv(Vector2(x, t))
			surface.add_vertex(Vector3(width * x + t * t * 0.034, (t - 0.5) * 0.27,
				absf(x) * width * 0.32 + 0.059 * t * t * t))
			if i and j:
				var n := i * 5 + j
				for index: int in [n - 6, n - 1, n, n, n - 5, n - 6]:
					surface.add_index(index)
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://shaders/autumn_leaf.gdshader")
	surface.set_material(paint)
	return surface.commit()


func _make_fall(mesh: Mesh, amount: int, seconds: float, speed: float) -> CPUParticles3D:
	var fall := CPUParticles3D.new()
	fall.scale_amount_min = 0.54
	fall.scale_amount_max = 1.24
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
