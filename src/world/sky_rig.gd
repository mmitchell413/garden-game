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
	[0.0, "0f1738", "26305c", "8fa6e0", 0.38, "4a5a94", 0.41],
	[4.8, "18234d", "4a4a78", "8fa6e0", 0.32, "56639c", 0.41],
	[6.0, "5b7fb8", "f7b98a", "ffb27a", 0.49, "9b92b8", 0.46],
	[7.5, "5f9fd6", "fbdcae", "ffd9a0", 0.73, "a9b0c8", 0.49],
	[10.0, "4f9ade", "cfe9f0", "fff0d0", 0.86, "a8bccb", 0.53],
	[14.0, "4a97de", "d3ecf0", "fff3d8", 0.89, "a8bccb", 0.53],
	[17.5, "5a94cc", "f6dcae", "ffd596", 0.79, "aba9c0", 0.49],
	[19.3, "56699f", "fb9f68", "ff9a5c", 0.59, "a088a8", 0.43],
	[20.5, "2e3a72", "c5687a", "f08a78", 0.20, "6f6b9e", 0.40],
	[21.5, "141d46", "3d3b6b", "8fa6e0", 0.34, "505e98", 0.41],
	[24.0, "0f1738", "26305c", "8fa6e0", 0.38, "4a5a94", 0.41],
]

var _light := DirectionalLight3D.new()
var _environment := Environment.new()
var _sky_material := ShaderMaterial.new()


func _ready() -> void:
	_light.shadow_enabled = true
	_light.shadow_blur = 1.6
	_light.shadow_opacity = 0.85
	_light.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	_light.directional_shadow_max_distance = 60.0
	_light.directional_shadow_blend_splits = true
	add_child(_light)

	_sky_material.shader = SKY_SHADER
	var sky := Sky.new()
	sky.sky_material = _sky_material
	sky.radiance_size = Sky.RADIANCE_SIZE_32
	_environment.background_mode = Environment.BG_SKY
	_environment.sky = sky
	_environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_environment.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	_environment.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	_environment.fog_enabled = true
	_environment.fog_mode = Environment.FOG_MODE_DEPTH
	_environment.fog_depth_begin = 24.0
	_environment.fog_depth_end = 110.0
	_environment.fog_density = 0.55
	_environment.fog_sky_affect = 0.0
	_environment.glow_enabled = true
	_environment.glow_intensity = 0.35
	_environment.glow_bloom = 0.04
	var world_environment := WorldEnvironment.new()
	world_environment.environment = _environment
	add_child(world_environment)


## 0 in daylight, 1 at night. Lanterns and fireflies follow this.
static func darkness(hour: float) -> float:
	return maxf(1.0 - smoothstep(SUNRISE - 0.2, SUNRISE + 1.0, hour), smoothstep(SUNSET - 1.4, SUNSET + 0.3, hour))


static func sun_direction(hour: float) -> Vector3:
	var angle := (hour - SUNRISE) / (SUNSET - SUNRISE) * PI
	# Leaning the arc keeps the noon sun off the zenith, so shadows never vanish.
	return Vector3(cos(angle), sin(angle), 0.0).rotated(Vector3.RIGHT, 0.55)


static func moon_direction(hour: float) -> Vector3:
	var since_sunset := fposmod(hour - SUNSET, 24.0)
	var angle := lerpf(0.35, 2.6, since_sunset / 9.0)
	return Vector3(cos(angle), sin(angle), 0.0).rotated(Vector3.RIGHT, -0.45)


func set_hour(hour: float) -> void:
	var next := 1
	while next < MOMENTS.size() - 1 and MOMENTS[next][0] < hour:
		next += 1
	var from := MOMENTS[next - 1]
	var to := MOMENTS[next]
	var t := clampf(inverse_lerp(from[0], to[0], hour), 0.0, 1.0)
	var top := Color(from[1]).lerp(Color(to[1]), t)
	var horizon := Color(from[2]).lerp(Color(to[2]), t)
	var glow := Color(from[3]).lerp(Color(to[3]), t)
	var strength := lerpf(from[4], to[4], t)
	var night := darkness(hour)

	var sun := sun_direction(hour)
	var moon := moon_direction(hour)
	var is_day := hour > SUNRISE and hour < SUNSET
	# Fade through zero as the light changes hands, so shadows never jump.
	var handover := minf(absf(hour - SUNRISE), absf(hour - SUNSET)) / DUSK
	_light.light_color = glow
	_light.light_energy = strength * smoothstep(0.0, 1.0, handover)
	var toward := sun if is_day else moon
	# Very low light makes endless shadows, so hold it a little above the horizon.
	toward.y = maxf(toward.y, 0.16)
	_light.look_at_from_position(Vector3.ZERO, -toward.normalized(), Vector3.UP)

	_environment.ambient_light_color = Color(from[5]).lerp(Color(to[5]), t)
	_environment.ambient_light_energy = lerpf(from[6], to[6], t)
	_environment.fog_light_color = horizon.lerp(top, 0.25)

	_sky_material.set_shader_parameter("top_color", top)
	_sky_material.set_shader_parameter("horizon_color", horizon)
	_sky_material.set_shader_parameter("sun_color", glow)
	_sky_material.set_shader_parameter("sun_direction", sun)
	_sky_material.set_shader_parameter("moon_direction", moon)
	_sky_material.set_shader_parameter("star_amount", smoothstep(0.55, 1.0, night))
	_sky_material.set_shader_parameter("cloud_color", Color.WHITE.lerp(horizon, 0.35).lerp(top.lightened(0.12), night))
	_sky_material.set_shader_parameter("cloud_shade", Color("c3d0e0").lerp(horizon, 0.5).lerp(top.lightened(0.05), night))
