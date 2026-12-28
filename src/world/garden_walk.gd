extends StaticBody3D
## Approach from the front door to the garden gate. All coordinates below
## use the same quadrant as MapData.stream_distance, except house-local trim.
const BRIDGE := preload("res://assets/models/scenery/rope_bridge.glb")
const WHEEL := preload("res://assets/models/scenery/mill_wheel.glb")
const WELL := preload("res://assets/models/scenery/orchard_well.glb")
const BALCONY := preload("res://assets/models/scenery/flower_balcony.glb")
const PLANTS := preload("res://src/world/cottage_plants.gd")
const WOOD := GardenKit.Finish.JOINERY
const BEARINGS := preload("res://assets/models/scenery/mill_bearings.glb")
const SLUICE := preload("res://assets/models/scenery/sluice.glb")
const WALK := preload("res://assets/models/scenery/hut_walk.glb")
const FINDS := preload("res://src/world/find_model.gd")
var _map: MapData
var _side: Vector2
var _wheel: MeshInstance3D
var _rng := RandomNumberGenerator.new()


func build(map: MapData, home: Home) -> void:
	_map = map
	_side = map.cottage.sign()
	_rng.seed = 1827
	set_process(false)
	if map.approach_kind.is_empty():
		return
	if map.has_brook:
		_crossing()
		_banks()
	match map.approach_kind:
		"mill":
			_mill()
			_roses(home)
		"well":
			var foot := map.on_ground(MapData.WELL * _side)
			GardenKit.part(self, WELL, WOOD, Color.WHITE, foot)
			Props.add_box(self, Vector3(1.72, 1.88, 1.72), foot + Vector3.UP * 0.94)
		"sluice":
			_balcony(home)
			_sluice()
			_terrace()
		"terrace":
			_terrace()
			_roses(home)
		"lagoon":
			_veranda(home)
		"brook":
			_bank_leaves(false)
	_borders()
	_gate_pots()


func _crossing() -> void:
	var center := MapData.CROSSING * _side
	var at := Vector3(center.x, 0, center.y)
	var turn := Basis(Vector3.UP, -0.155 * _side.x * _side.y)
	var bridge := GardenKit.part(self, BRIDGE, WOOD, Color.WHITE, at)
	bridge.basis = turn.scaled_local(Vector3(1.0, 1.0, 1.18))
	Props.add_box(self, Vector3(4.12, 0.16, 2.36), at - Vector3.UP * 0.16, turn)
	for side: float in [-1.0, 1.0]:
		Props.add_box(self, Vector3(3.89, 0.64, 0.14), at + turn * Vector3(0, 0.28, side * 1.10), turn)


func _mill() -> void:
	var at := Vector3(7.6 * _side.x, 1.16, 19.8 * _side.y)
	_wheel = GardenKit.part(self, WHEEL, WOOD, Color.WHITE, at)
	GardenKit.part(self, BEARINGS, WOOD, Color.WHITE, at)
	Props.add_box(self, Vector3(2.56, 3.1, 2.86), at)
	set_process(true)


func _process(delta: float) -> void:
	_wheel.rotate_x(_side.y * delta * 0.32)


# A rock spring fills the raised timber lip. The water sheet shares the
# brook material and begins at the underside of the spout.
func _sluice() -> void:
	var source := Vector3(6 * _side.x, 0, 22.12 * _side.y)
	var rocks: Array[Transform3D] = []
	for i in 7:
		var x := (i - 3) * 0.43
		var size := Vector3(0.67, 1.38 - absf(x) * 0.64, 0.61)
		var turn := Basis(Vector3.UP, i * 2.4).scaled_local(size)
		rocks.append(Transform3D(turn, source + Vector3(x, 0.11, _side.y * (0.53 - x * x * 0.37))))
	_batch(Scenery.BOULDER, rocks, GardenKit.Finish.MASONRY)
	Props.add_box(self, Vector3(2.93, 1.65, 1.11), source + Vector3(0, 0.35, 0.31 * _side.y))
	var mouth := source - Vector3.BACK * _side.y * 0.54
	var gate := GardenKit.part(self, SLUICE, WOOD, Color.WHITE, mouth)
	gate.rotation.y = PI if _side.y > 0 else 0.0


func _gate_pots() -> void:
	var flowers := PLANTS.new()
	var hues := [Color("e67554"), Color("ffce5e"), Color("fff2dc")]
	# A small potting group against the pickets, outside the buildable grid.
	for i in 3:
		var point := Vector2(2.46 + i * 0.65, 10.69 + 0.22 * sin(3.8 * i)) * _side
		var radius := 0.34 if i == 1 else 0.23
		flowers.pot(self, _map.on_ground(point), radius, hues[i], i == 2)
	flowers.draw(self)


func _banks() -> void:
	var stones: Array[Transform3D] = []
	var reeds: Array[Transform3D] = []
	var heads: Array[Transform3D] = []
	var rushes: Array[Transform3D] = []
	var straight := _map.approach_kind == "sluice"
	for side: float in [-1.0, 1.0]:
		for i in 25:
			var z := 15.32 + i * 0.287
			var x := _map.stream_center(z) + side * _map.stream_width(z)
			var point := Vector2(x, z) * _side
			var foot := _map.on_ground(point)
			if not straight:
				var size := _rng.randf_range(0.22, 0.57)
				var turn := Basis(Vector3.UP, _rng.randf() * TAU)
				stones.append(Transform3D(turn.scaled(Vector3.ONE * size), foot - Vector3.UP * 0.09))
			if i % 7 in [1, 2, 3] and _map.path_distance(point) > 1.3:
				var tuft := point + Vector2(_side.x * side * 0.21, 0)
				var pose := Basis(Vector3.UP, i * 2.31).scaled(Vector3.ONE * _rng.randf_range(0.68, 1.26))
				rushes.append(Transform3D(pose, _map.on_ground(tuft)))
				if i % 7 == 2 and not straight:
					reeds.append(Transform3D(pose, foot + pose.y * 0.5))
					heads.append(Transform3D(pose.orthonormalized(), foot + pose.y))
	_batch(Scenery.BANK, stones, GardenKit.Finish.MASONRY)
	_batch(Scenery.SEDGE, rushes)
	_batch(Scenery.REED, reeds)
	_batch(Scenery.CATTAIL, heads)
	if _map.approach_kind in ["lagoon", "mill"]:
		for i in 5:
			var z := 16.23 + 0.39 * i
			var x := _map.stream_center(z) - _map.stream_width(z) + 0.59 + 0.21 * sin(i * 2.61)
			var center := Vector3(x * _side.x, -0.09, z * _side.y)
			var size := 0.66 if i == 2 else 0.39
			var pad := GardenKit.part(self, Scenery.PAD, GardenKit.Finish.BOTANICAL, Color.WHITE,
				center, Vector3(0, i * 137.5, 0), Vector3.ONE * size)
			pad.set_instance_shader_parameter("lily_pad", 1.0)
			if i == 2:
				GardenKit.part(self, Scenery.LILY, GardenKit.Finish.BOTANICAL, Color.WHITE,
					center + Vector3.UP * 0.007, Vector3.ZERO, Vector3.ONE * 0.83)


func _batch(scene: PackedScene, poses: Array[Transform3D], finish := GardenKit.Finish.BOTANICAL) -> void:
	if poses.is_empty():
		return
	var group := Props.draw_many(self, GardenKit.mesh(scene), Color.WHITE, poses)
	group.material_override = GardenKit.painted(finish, Color.WHITE)
	if scene == Scenery.SPIKES or scene == Scenery.SORREL:
		group.set_instance_shader_parameter("flutter", 4.0)


func _roses(home: Home) -> void:
	var vines := PLANTS.new()
	for side: float in [-1.0, 1.0]:
		var start := Vector3(3.38 * side, 0.08, 2.71)
		var corner := Vector3(3.12 * side, 2.49, 2.78)
		var roses := Color("e98874") if side > 0 else Color("fff2ca")
		vines.trail(start, corner, roses, 0.04)
		vines.trail(corner, Vector3(side * 1.32, 2.52, 2.76), roses, 0.16)
		for i in 4:
			var x := side * (3.12 - i * 0.17)
			vines.trail(Vector3(x, 2.44, 2.72), Vector3(x, 2.04 + 0.1 * i, 2.84), roses, 0.05)
	vines.draw(home)


func _balcony(home: Home) -> void:
	GardenKit.part(home, BALCONY, WOOD, Color.WHITE)
	var creepers := PLANTS.new()
	for side: float in [-1.0, 1.0]:
		for i in 10:
			var top := Vector3(side * (1.31 + i * 0.18), 3.47, 4.12)
			var tip := top + Vector3(0.1 * sin(i), -0.28 - _rng.randf() * 0.51, 0.16)
			creepers.trail(top, tip, Color("ea4734") if i % 3 else Color("ffaf70"), 0.03)
	creepers.draw(home)
	_window_flowers(home, 2.12, 3.41, 3.98, 1.74)


# Keep the flowers anchored to the sill. A few raised clusters sit above
# the trailing foliage, with petals bent forward around a recessed center.
func _window_flowers(home: Home, span: float, height: float, depth: float, width: float) -> void:
	const BLADE: Array[float] = [0.08, 0.64, 0.97, 0.8, 0.13]
	const PETAL: Array[float] = [0.22, 0.78, 1.0, 0.87, 0.32]
	var flowers := PlantMesh.new()
	var tropical := _map.approach_kind == "lagoon"
	var hue := Color("f3835a") if tropical else Color("d33628")
	for side: float in [-1.0, 1.0]:
		for i in 7:
			var angle := i * 2.4 + side
			var root := Vector3(side * span + width * (i / 6.0 - 0.5), height, depth)
			var crown := root + Vector3(sin(angle) * 0.069, 0.27 + 0.11 * cos(angle), 0.176)
			var stem := Color("467232")
			flowers.stem([root, root.lerp(crown, 0.48) + Vector3.UP * 0.06, crown], 0.013, 0.008, stem, 0, 0.032)
			for j in 4:
				flowers.leaf(root, 0.31 + j * 0.81, 1.2, -1.21 + 0.6 * sin(j + angle), 0.32, 0.19,
					BLADE, stem.lerp(Color("92a43e"), j / 4.0), {"cup": 0.28, "sway": 0.024})
			var face := Vector3(0.27 * sin(angle), 0.58 + 0.34 * sin(angle), 1).normalized()
			var axis := face.cross(Vector3.RIGHT).normalized()
			var color := hue.lerp(Color("ffe9bc"), 0.73 if i % 4 == 1 else 0.08)
			for j in 5:
				var ray := axis.rotated(face, angle + TAU * j / 5)
				flowers.petal(crown, ray, face, 0.125 + 0.019 * sin(angle), 0.123, PETAL,
					color, 0.42, {"sway": 0.032, "cup": 0.24, "tip": color.lightened(0.24)})
			flowers.ball(crown + face * 0.017, 0.036, Color("efab37"), Vector3.ONE, 0, 0.032)
	var display := MeshInstance3D.new()
	display.mesh = flowers.finish(PlantShapes.material())
	home.add_child(display)


func _terrace() -> void:
	var blocks: Array[Transform3D] = []
	var lavender: Array[Transform3D] = []
	for i in 11:
		var point := Vector2(12 + i * 0.51, 12.82 + 0.25 * cos(i * 0.47)) * _side
		var at := _map.on_ground(point)
		blocks.append(Transform3D(Basis.from_scale(Vector3(0.72, 0.89, 0.59)), at - Vector3.UP * 0.16))
		var crown := _map.on_ground(point + Vector2(0, 0.64 * _side.y))
		var size := 1.75 + 0.2 * sin(i * 1.9)
		lavender.append(Transform3D(Basis(Vector3.UP, 2.4 * i).scaled(Vector3.ONE * size), crown))
	_batch(Scenery.BANK, blocks, GardenKit.Finish.MASONRY)
	# Bushes planted in the ground. The lavender landmark is a great urn, which
	# at this spacing made a row of a dozen pots.
	var model := FINDS.build("lavender_flowers")
	var bush := (model.get_child(-1) as MeshInstance3D).mesh
	model.free()
	Props.draw_many(self, bush, Color.WHITE, lavender).material_override = PlantShapes.material()


func _veranda(home: Home) -> void:
	GardenKit.part(home, WALK, WOOD, Color.WHITE)
	_window_flowers(home, 1.99, 1.09, 2.717, 0.98)
	# Four walkable segments follow the bowed outer run in water_garden.py.
	for i in range(2, 17, 4):
		var t := i / 16.0
		var at := Vector3(-3.28 - 0.53 * sin(PI * t), -0.056, 3.91 - i * 0.386)
		Props.add_box(home, Vector3(2.65, 0.21, 1.59), at, Basis(Vector3.UP, 0.246 * cos(PI * t)))
	Props.add_box(home, Vector3(4.12, 0.21, 1.96), Vector3(-0.14, -0.056, 3.0))
	_bank_leaves(true)


# Long petioles carry the lagoon's heart-shaped blades. In the cooler
# woodland, paired pinnae follow each arching frond instead.
func _bank_leaves(tropical: bool) -> void:
	const HEART: Array[float] = [0.07, 0.83, 1.0, 0.92, 0.77, 0.63, 0.42, 0.18, 0.01]
	const PINNA: Array[float] = [0.06, 0.93, 1.0, 0.67, 0.015]
	var plant := PlantMesh.new()
	for i in 7:
		var angle := 2.4 * i
		var outward := Vector3(cos(angle), 0, sin(angle))
		var hue := Color("347044").lerp(Color("90af39"), i / 7.0)
		var rise := 0.43 + 0.137 * i
		var tip := Vector3.UP * rise + outward * (0.52 - 0.049 * i)
		if tropical:
			plant.stem([Vector3.ZERO, tip * 0.48 + Vector3.UP * 0.14, tip], 0.032, 0.017, Color("74923e"))
			plant.leaf(tip, angle, 0.24 + 0.062 * i, -1.18, 0.93, 0.72, HEART, hue,
				{"basal_lobes": 1.08, "cup": 0.29, "ruffle": 0.032, "sway": 0.14})
		else:
			var rib := PackedVector3Array([Vector3.ZERO])
			for j in range(1, 10):
				var t := j / 9.0
				var point := outward * (0.72 * t) + Vector3.UP * (rise * 0.6 * sin(t * 2.15))
				rib.append(point)
				for side: float in [-1.0, 1.0]:
					plant.leaf(point, angle + side * 1.1, 0.51, -0.21, 0.28 - 0.22 * t, 0.082 - 0.047 * t, PINNA, hue)
			plant.stem(rib, 0.021, 0.005, Color("7e9f42"))
	var poses: Array[Transform3D] = []
	for i in 9:
		var z := 15.9 + i * 0.71
		var q := Vector2(_map.stream_center(z) - _map.stream_width(z), z)
		var size := 0.74 + 0.23 * sin(i * 1.91)
		var turn := Basis(Vector3.UP, i * 2.4).scaled(Vector3.ONE * size)
		poses.append(Transform3D(turn, _map.on_ground(q * _side)))
	var batch := Props.draw_many(self, plant.finish(PlantShapes.material()), Color.WHITE, poses)
	batch.material_override = null


# Clumps have a tall spine and a lower skirt. Leave quiet gaps between stands.
func _borders() -> void:
	var spikes: Array[Transform3D] = []
	var sorrel: Array[Transform3D] = []
	var sedge: Array[Transform3D] = []
	for edge: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		var along := edge.orthogonal()
		for t: float in [-0.86, -0.55, -0.24, 0.29, 0.61, 0.87]:
			var center := edge * (MapData.GARDEN_HALF + Vector2.ONE * 0.29) + along * MapData.GARDEN_HALF * t
			for j in range(-5, 6):
				var h := 1.0 - absf(j) * 0.12
				var at := center + along * (0.31 * j) + edge * _rng.randf_range(-0.63, 0.27)
				if _map.path_distance(at) < 1.28 or _map.stream_distance(at) < 0.26:
					continue
				var pose := Basis(Vector3.UP, _rng.randf() * TAU)
				var size := h * _rng.randf_range(1.13, 1.86)
				var foot := _map.on_ground(at)
				sedge.append(Transform3D(pose.scaled(Vector3.ONE * size), foot))
				if j % 2 == 0:
					spikes.append(Transform3D(pose.scaled(Vector3.ONE * size), foot))
				var toe := at - edge * 0.35
				sorrel.append(Transform3D(pose.scaled(Vector3.ONE * (size + 0.62)), _map.on_ground(toe)))
	_batch(Scenery.SPIKES, spikes)
	_batch(Scenery.SORREL, sorrel)
	_batch(Scenery.SEDGE, sedge)
