class_name SkyRig
extends Node3D
## Sun, moon, sky colours and fog, all driven by the hour of the day.

const SKY_SHADER := preload("res://shaders/sky.gdshader")
const SUNRISE := 5.5
const SUNSET := 20.5
## Hours over which moonlight takes over from the sun.
const DUSK := 0.9

## One row per key moment: hour, sky top, horizon, light, light strength, shade, shade strength.
const MOMENTS: Array[Array] = [
	[0.0, "1b2350", "34396e", "a3b0e6", 0.40, "6c6699", 0.46],
	[4.8, "25305f", "5a5184", "a3b0e6", 0.34, "766c9c", 0.46],
	[6.0, "8fb4d2", "f9c6a0", "ffbe8c", 0.50, "a48fb2", 0.52],
	[7.5, "5c9ae8", "e6e6dc", "ffdfb4", 0.80, "b8a7ab", 0.54],
	[10.0, "488ce5", "c1dafa", "ffe8c6", 0.91, "a9b0c4", 0.46],
	[14.0, "3f81e2", "c6dbfb", "ffe9c5", 0.94, "aab0c3", 0.46],
	[17.5, "82b0cf", "f6dfb6", "ffda9c", 0.89, "a29ab7", 0.46],
	[19.3, "7279a8", "fbb27c", "ffa768", 0.62, "9a80a8", 0.48],
	[20.5, "414a80", "cf7f84", "f09a84", 0.20, "7d6c9f", 0.46],
	[21.5, "202a5a", "49467a", "a3b0e6", 0.38, "6f689b", 0.46],
	[24.0, "1b2350", "34396e", "a3b0e6", 0.40, "6c6699", 0.46],
]

const SHADOW_REACH := 60.0
## With lighter drawing, shadows end sooner and the view is drawn a little smaller.
const LIGHT_SHADOW_REACH := 26.0
const LIGHT_SCALE := 0.8

## Only the current garden's pond and open sea receive sky reflections.
var water_surfaces: Array[ShaderMaterial] = []
var _forward := RenderingServer.get_current_rendering_method() == "forward_plus"
var _focus := MeshInstance3D.new()
var _light := DirectionalLight3D.new()
var _environment := Environment.new()
var _sky_material := ShaderMaterial.new()


## Shadows are half of all that is drawn, so they do the most for a slow computer.
func _match_detail() -> void:
	var is_light := Settings.light_detail
	_focus.visible = not is_light
	if _forward:
		_environment.ssao_enabled = not is_light
		_environment.ssil_enabled = not is_light
	RenderingServer.directional_soft_shadow_filter_set_quality(
		RenderingServer.SHADOW_QUALITY_SOFT_LOW if is_light else RenderingServer.SHADOW_QUALITY_SOFT_ULTRA)
	RenderingServer.positional_soft_shadow_filter_set_quality(
		RenderingServer.SHADOW_QUALITY_SOFT_LOW if is_light else RenderingServer.SHADOW_QUALITY_SOFT_ULTRA)
	if is_light:
		_light.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	elif _forward:
		_light.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	else:
		_light.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	_light.directional_shadow_max_distance = LIGHT_SHADOW_REACH if is_light else SHADOW_REACH
	if DisplayServer.get_name() != "headless":
		var view := get_viewport()
		view.msaa_3d = Viewport.MSAA_2X if is_light else Viewport.MSAA_4X
		view.scaling_3d_scale = LIGHT_SCALE if is_light else 1.0
		_environment.glow_enabled = not is_light


func _ready() -> void:
	if _forward:
		# Garden-scale creases under boots, roof tiles and overlapping leaves.
		_environment.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
		_environment.glow_hdr_threshold = 1.12
		_environment.ssao_radius = 0.38
		_environment.ssao_intensity = 1.48
		_environment.ssao_power = 1.21
		_environment.ssao_detail = 0.46
		_environment.ssao_light_affect = 0.19
		_environment.ssil_radius = 1.98
		_environment.ssil_intensity = 0.76
		_environment.ssil_normal_rejection = 1.05
	_light.shadow_enabled = true
	# A sun with a size makes Godot guess each pixel's softness from a few samples, which hatches
	# small shadows with pinstripes. Without one, shadow_blur softens every shadow evenly.
	_light.light_angular_distance = 0.0
	# Keep a dedicated near cascade for thin, two-sided crop leaves.
	_light.directional_shadow_split_1 = 0.085 if _forward else 0.22
	_light.directional_shadow_split_2 = 0.245
	_light.directional_shadow_split_3 = 0.51
	_light.directional_shadow_blend_splits = true
	add_child(_light)
	# Draw before translucent rain and other effects. The HUD is a separate canvas.
	if DisplayServer.get_name() != "headless":
		var quad := QuadMesh.new()
		quad.size = Vector2.ONE * 2.0
		var focus := ShaderMaterial.new()
		focus.shader = preload("res://shaders/distance_focus.gdshader")
		focus.render_priority = Material.RENDER_PRIORITY_MIN
		_focus.mesh = quad
		_focus.material_override = focus
		_focus.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_focus.extra_cull_margin = Gnome.SIGHT
	add_child(_focus)
	Settings.changed.connect(_match_detail)
	_match_detail()

	_sky_material.shader = SKY_SHADER
	var sky := Sky.new()
	sky.sky_material = _sky_material
	sky.radiance_size = Sky.RADIANCE_SIZE_32
	_environment.background_mode = Environment.BG_SKY
	_environment.sky = sky
	_environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_environment.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	if _forward:
		_environment.tonemap_mode = Environment.TONE_MAPPER_REINHARDT
		_environment.tonemap_exposure = 1.27
		_environment.tonemap_white = 1.46
		# The soft tonemapper greys the midday garden. Put back some of its colour.
		_environment.adjustment_enabled = true
	_environment.fog_enabled = true
	_environment.fog_mode = Environment.FOG_MODE_DEPTH
	_environment.fog_depth_begin = 9.0
	_environment.fog_depth_end = 137.0
	_environment.fog_density = 0.305
	_environment.fog_sky_affect = 0.0
	_environment.glow_enabled = not Settings.light_detail
	_environment.glow_intensity = 0.14 if _forward else 0.26
	_environment.glow_bloom = 0.018
	var world_environment := WorldEnvironment.new()
	world_environment.environment = _environment
	add_child(world_environment)


## 0 in daylight, 1 at night. Lanterns and fireflies follow this.
static func darkness(hour: float) -> float:
	return maxf(1.0 - smoothstep(SUNRISE - 0.2, SUNRISE + 1.0, hour), smoothstep(SUNSET - 1.4, SUNSET + 0.3, hour))


static func sun_direction(hour: float) -> Vector3:
	var angle := (hour - SUNRISE) / (SUNSET - SUNRISE) * PI
	# Leaning the arc keeps the noon sun off the zenith, so shadows never vanish.
	return Vector3(cos(angle), sin(angle), 0.0).rotated(Vector3.RIGHT, 0.71)


static func moon_direction(hour: float) -> Vector3:
	var since_sunset := fposmod(hour - SUNSET, 24.0)
	var angle := lerpf(0.35, 2.6, since_sunset / 9.0)
	return Vector3(cos(angle), sin(angle), 0.0).rotated(Vector3.RIGHT, -0.45)


func show_sky(hour: float, weather: WeatherView) -> void:
	var next := 1
	while next < MOMENTS.size() - 1 and MOMENTS[next][0] < hour:
		next += 1
	var from := MOMENTS[next - 1]
	var to := MOMENTS[next]
	var t := smoothstep(from[0], to[0], hour)
	var top := Color(from[1]).lerp(Color(to[1]), t)
	var horizon := Color(from[2]).lerp(Color(to[2]), t)
	var glow := Color(from[3]).lerp(Color(to[3]), t)
	var strength := lerpf(from[4], to[4], t)
	var night := darkness(hour)
	# Thick cloud drains color from the sky and softens the sun and its shadows.
	var veil := smoothstep(0.45, 1.0, weather.overcast)
	var grey := lerpf(0.86, 0.3, night)
	var cloudy := Color(grey * 0.86, grey * 0.9, grey * 0.97)
	top = top.lerp(cloudy.darkened(0.16), veil * 0.85)
	horizon = horizon.lerp(cloudy, veil * 0.75)
	glow = glow.lerp(cloudy.lightened(0.3), veil * 0.6)
	strength *= 1.0 - veil * 0.55

	var sun := sun_direction(hour)
	var moon := moon_direction(hour)
	var is_day := hour > SUNRISE and hour < SUNSET
	# Fade through zero as the light changes hands, so shadows never jump.
	var handover := minf(absf(hour - SUNRISE), absf(hour - SUNSET)) / DUSK
	var direct := smoothstep(0.0, 1.0, handover)
	var daylight := (1.0 - night) * (1.0 - veil) * direct
	RenderingServer.global_shader_parameter_set("canopy_light", daylight)
	if _forward:
		# A gentle daylight shoulder keeps the pale stone and cloud highlights distinct.
		_environment.tonemap_exposure = 1.27 + 0.13 * daylight
		_environment.tonemap_white = 1.46 + 0.12 * daylight
		_environment.adjustment_contrast = 1.0 + 0.06 * daylight
		_environment.adjustment_saturation = 1.0 + 0.1 * daylight
	_light.light_color = glow
	_light.light_energy = strength * direct * (1.8 if _forward else 1.0)
	var toward := sun if is_day else moon
	# Very low light makes endless shadows, so hold it a little above the horizon.
	toward.y = maxf(toward.y, 0.16)
	var low_sun := 1.0 - direct * smoothstep(0.11, 0.65, toward.y)
	# Enough bias to keep grazing rays free of self-shadow stripes, and little enough that a
	# pebble or a jar still touches its own shadow. Forward+ has finer depth to work with.
	_light.shadow_normal_bias = (1.0 if _forward else 1.26) + (0.5 if _forward else 0.99) * low_sun
	_light.shadow_bias = (0.03 if _forward else 0.115) + (0.02 if _forward else 0.075) * low_sun
	_light.shadow_blur = (1.3 if _forward else 1.42) + 0.4 * low_sun + 0.48 * veil
	_light.shadow_opacity = (0.955 - 0.065 * low_sun) * (1.0 - veil * 0.65)
	_light.look_at_from_position(Vector3.ZERO, -toward.normalized(), Vector3.UP)

	_environment.ambient_light_color = Color(from[5]).lerp(Color(to[5]), t)
	# Keep diffuse skylight through the sun/moon crossover, with no moving shadow.
	var twilight := (1.0 - direct) * (0.12 + strength * 0.49)
	_environment.ambient_light_energy = lerpf(from[6], to[6], t) * (1.0 + veil * 0.28) + twilight + weather.glow * 0.12
	if _forward:
		_environment.ambient_light_energy *= lerpf(1.19, 1.32, night)
	_environment.fog_light_color = horizon.lerp(top, 0.32)

	_environment.fog_depth_begin = lerpf(9.0, 2.0, weather.haze)
	_environment.fog_depth_end = lerpf(137.0, 48.0, weather.haze)
	_environment.fog_density = lerpf((0.248 if _forward else 0.29) + low_sun * 0.055, 0.96, weather.haze)
	_environment.fog_sky_affect = weather.haze * 0.6
	_sky_material.set_shader_parameter("cloud_cover", lerpf(0.2, 0.95, weather.overcast))
	_sky_material.set_shader_parameter("sun_veil", veil)
	_sky_material.set_shader_parameter("storm_glow", weather.glow)
	_sky_material.set_shader_parameter("top_color", top)
	_sky_material.set_shader_parameter("horizon_color", horizon)
	_sky_material.set_shader_parameter("sun_color", glow)
	for surface in water_surfaces:
		surface.set_shader_parameter("sky_top", top)
		surface.set_shader_parameter("sky_horizon", horizon)
		surface.set_shader_parameter("light_direction", toward.normalized())
		surface.set_shader_parameter("light_tint", glow)
		surface.set_shader_parameter("light_visibility", direct * (1.0 - veil) * (1.0 - night * 0.76))
		surface.set_shader_parameter("rainfall", weather.rainfall)
	_sky_material.set_shader_parameter("sun_direction", sun)
	_sky_material.set_shader_parameter("moon_direction", moon)
	_sky_material.set_shader_parameter("star_amount", smoothstep(0.55, 1.0, night) * (1.0 - veil))
	_sky_material.set_shader_parameter("cloud_color", Color.WHITE.lerp(horizon, lerpf(0.35, 0.85, veil)).lerp(top.lightened(0.12), night))
	_sky_material.set_shader_parameter("cloud_shade", Color("a0adcd").lerp(horizon, 0.39).lerp(top.lightened(0.05), night))
