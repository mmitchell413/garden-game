extends MultiMeshInstance3D
## One shower per use. Each drop keeps its launch position even if the player turns.

const DROPS := 72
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
	var drop := Paint.ball(0.009)
	drop.radial_segments = 6
	drop.rings = 3
	drop.material = Paint.toon(Color("b0e2ee"), Color("fff8ce"), 0.29)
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
		var fan := Vector3(cos(i * 2.4), 0, sin(i * 2.4)) * sqrt(float(i % 13 + 1) / 13.0)
		if i >= _launched:
			_starts[i] = _source + fan * 0.046
		var start := _starts[i]
		var end := fan * 0.31
		var at := start.lerp(end, t) + Vector3.UP * (0.42 * t * (1.0 - t))
		var velocity := end - start + Vector3.UP * (0.42 - 0.84 * t)
		var shape := Vector3(0.8, 0.8, 1.9)
		if t > 1.0:
			var bounce := minf(1.0, (t - 1.0) * FLIGHT / SPLASH)
			at = end + fan * 0.10 * bounce + Vector3.UP * (0.32 * bounce * (1.0 - bounce))
			shape = Vector3.ONE * (1.0 - bounce)
		if velocity.is_zero_approx():
			velocity = Vector3.DOWN
		var basis := Basis.looking_at(velocity, Vector3.RIGHT if absf(velocity.normalized().y) > 0.99 else Vector3.UP)
		multimesh.set_instance_transform(i, Transform3D(basis.scaled_local(shape), at))
	_launched = count
	multimesh.visible_instance_count = count
