extends Node3D
## Full hives show the season's jar. Only nearby hives need flying bees.
const JARS := {
	"clover": preload("res://assets/models/structures/honey_clover.glb"),
	"sunflower": preload("res://assets/models/structures/honey_sunflower.glb"),
	"heather": preload("res://assets/models/structures/honey_heather.glb"),
	"spice": preload("res://assets/models/structures/honey_spice.glb"),
}
const VISITORS := preload("res://src/world/visitors.gd")
const FLIGHT := preload("res://src/world/butterfly_flight.gd")
var _bees: Array[MeshInstance3D] = []
var _time := 0.0


var _id := 0
var _jar: MeshInstance3D
var _open: Node3D
var _honey: MeshInstance3D


func dress(id: int, hive: Dictionary) -> void:
	_id = id
	if hive.has("honey"):
		Paint.part(self, GardenKit.mesh(preload("res://assets/models/structures/comb.glb")), Color.WHITE)
		_jar = Paint.part(self, GardenKit.mesh(JARS[hive.honey]), Color.WHITE, Vector3(0, 0.437, 0.608))
		add_to_group("honey_taps")
		_open = Node3D.new()
		add_child(_open)
		_open.position = _jar.position
		_open.hide()
		var glass := Paint.part(_open, Paint.tube(0.116, 0.113, 0.225), Color.WHITE, Vector3.UP * 0.114)
		var clear := StandardMaterial3D.new()
		clear.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		clear.albedo_color = Color(0.88, 0.98, 1.0, 0.25)
		glass.material_override = clear
		Paint.part(_open, GardenKit.mesh(preload("res://assets/models/house/jar_open.glb")), Color.WHITE)
		_honey = Paint.part(_open, GardenKit.mesh(preload("res://assets/models/house/jar_honey.glb")), Color.WHITE, Vector3.UP * 0.012)
		Paint.part(_open, GardenKit.mesh(preload("res://assets/models/house/honey_stream.glb")), Color.WHITE, Vector3(0, 0.166, 0.016))


func pour(id: int, fraction: float) -> void:
	_open.visible = id == _id and fraction > 0.0
	_jar.visible = not _open.visible
	if _open.visible:
		_honey.scale.y = maxf(0.008, fraction * 0.21)


func _process(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	var flying := Session.is_active() and camera != null and camera.global_position.distance_squared_to(global_position) < 144.0
	flying = flying and Session.clock.hour >= 7 and Session.clock.hour < 18 and Garden.insects_fly(Session.today())
	if flying and _bees.is_empty():
		for i in 2:
			_bees.append(VISITORS.flier(self, true))
	if flying and not Settings.less_motion:
		_time += delta
	for i in _bees.size():
		var bee := _bees[i]
		bee.visible = flying
		if not flying:
			continue
		var t := 0.0 if Settings.less_motion else _time
		var side := 1.0 if i else -1.0
		var phase := t * (1.58 + i * 0.21) + i * PI + global_position.x
		var a := phase + 0.41 * sin(2.0 * phase)
		var height := 0.98 + 0.21 * sin(2.0 * a + i) + 0.035 * sin(6.1 * phase)
		bee.position = Vector3(side * (0.86 + 0.19 * cos(a)), height, 0.43 + 0.34 * sin(a))
		bee.rotation.y = atan2(side * sin(a) * 0.19, -cos(a) * 0.34)
		FLIGHT.pose(bee, FLIGHT.Kind.BEE, t + i + global_position.z, 1.0, -0.29 * side, 0.19 * cos(2.0 * a + i))
