extends MultiMeshInstance3D
## One shower per use. Each drop keeps its launch position even if the player turns.

const JETS := 17
const DROPS := JETS * 8
const POUR := 0.19
const FLIGHT := 0.26
const SPLASH := 0.13
# Perforated face of the rose in garden_kit.watering_can.
const ROSE := Vector3(0, -0.03, -0.497)

var _can: ToolModel
var _starts := PackedVector3Array()
var _launched := 0
var _age := 0.0
var _source := Vector3.UP


func _init(can: ToolModel, target: Vector3) -> void:
	_can = can
	position = target
	_starts.resize(DROPS)
	var drop := Paint.ball(0.0052)
	drop.radial_segments = 8
	drop.rings = 4
	var water := ShaderMaterial.new()
	water.shader = preload("res://shaders/watering.gdshader")
	drop.material = water
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = drop
	multimesh.instance_count = DROPS
	multimesh.visible_instance_count = 0


func _process(delta: float) -> void:
	_age += delta
	if _age >= POUR + FLIGHT + SPLASH:
		queue_free()
		return
	var count := mini(DROPS, 1 + int(_age * DROPS / POUR))
	if count > _launched and is_instance_valid(_can) and _can.is_inside_tree():
		_source = to_local(_can.to_global(ROSE))
	for i in count:
		var t := (_age - POUR * i / DROPS) / FLIGHT
		# Keep a few distinct streams close to the rose. Break them into
		# uneven beads as they spread towards the roots.
		var jet := i % JETS
		var angle := jet * 2.4 + 0.068 * sin(i * 1.7)
		var radius := sqrt((jet + 0.45) / JETS)
		var fan := Vector3(cos(angle), 0, sin(angle)) * radius
		var size := 0.85 + 0.21 * sin(i * 4.7)
		if i >= _launched:
			_starts[i] = _source + fan * 0.046
		var start := _starts[i]
		var end := fan * (0.29 + 0.037 * sin(i * 2.1))
		var at := start.lerp(end, t) + Vector3.UP * (0.42 * t * (1.0 - t))
		var velocity := end - start + Vector3.UP * (0.42 - 0.84 * t)
		var stretch := lerpf(3.7, 1.32, smoothstep(0.18, 0.96, t))
		var shape := Vector3(size, size, stretch * size)
		if t > 1.0:
			var bounce := minf(1.0, (t - 1.0) * FLIGHT / SPLASH)
			at = end + fan * 0.10 * bounce + Vector3.UP * (0.32 * bounce * (1.0 - bounce))
			shape = Vector3.ONE * size * (1.0 - bounce * bounce)
		if velocity.is_zero_approx():
			velocity = Vector3.DOWN
		var basis := Basis.looking_at(velocity, Vector3.RIGHT if absf(velocity.normalized().y) > 0.99 else Vector3.UP)
		multimesh.set_instance_transform(i, Transform3D(basis.scaled_local(shape), at))
	_launched = count
	multimesh.visible_instance_count = count
