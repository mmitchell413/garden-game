extends "res://src/world/interior.gd"
## A neighbor's private room. Visitors can read the note, but never move the owner's things.

const SOUP := preload("res://assets/models/market/picnic_soup.glb")
const JAM := preload("res://assets/models/market/picnic_jam.glb")
const POSY := preload("res://assets/models/market/picnic_posy.glb")
const SALAD := preload("res://assets/models/market/picnic_salad.glb")
var resident: String


func _init(id: String) -> void:
	resident = id
	name = id.capitalize() + "Room"
	position = MapData.room_origin(id)
	var look := Neighbor.find(id).look
	accent = Color(look.coat_color)
	trim = Color(look.hat_color)
	plaster = Color("f4e4c6").lerp(trim, 0.12)


func _ready() -> void:
	_shell()
	var bed := MapData.BED
	if resident in ["burdock", "wren"]:
		bed.x *= -1
	_bed(bed)
	match resident:
		"bramble": _kitchen()
		"pip": _seed_room()
		"burdock": _workshop()
		"wren": _lookout()
	_letter()
	_entryway()
	_ground_furniture()
	Paint.shelter(self)


func _door_style() -> String:
	return Home.RESIDENCES[resident]


func _rug_name() -> String:
	return resident


# Fit the original painted meshes by their bounds so even props with an offset origin sit flush.
func _prop(scene: PackedScene, at: Vector3, span: float, yaw := 0.0, finish := GardenKit.Finish.CLAY) -> MeshInstance3D:
	var part := GardenKit.part(self, scene, finish, Color.WHITE)
	var bounds := part.get_aabb()
	part.rotation.y = yaw
	part.scale = Vector3.ONE * span / bounds.get_longest_axis_size()
	var foot := bounds.get_center()
	foot.y = bounds.position.y
	part.position = at - part.basis * foot
	return part


func _desk(x: float, z: float, width: float, height := 0.82, depth := 0.94) -> void:
	_board(Vector3(x, height - 0.07, z), Vector3(width, 0.14, depth), HONEY)
	_board(Vector3(x, height - 0.19, z), Vector3(width - 0.14, 0.18, depth - 0.12), WOOD)
	for side: int in [-1, 1]:
		for end: int in [-1, 1]:
			var foot := Vector3(x + side * (width / 2 - 0.16), 0, z + end * (depth / 2 - 0.14))
			_art("desk_leg", GardenKit.Finish.JOINERY, foot).scale.y = height - 0.12
	Props.add_box(self, Vector3(width, height, depth), Vector3(x, height / 2, z))


# A seat and a shelf for things the owner takes to market in the morning.
func _entryway() -> void:
	var x := -2.44 if resident in ["bramble", "wren"] else 2.44
	_prop(preload("res://assets/models/structures/bench.glb"), Vector3(-x, 0, 2.44), 1.84, PI, GardenKit.Finish.JOINERY)
	Props.add_box(self, Vector3(1.78, 0.67, 0.64), Vector3(-x, 0.335, 2.44))
	_board(Vector3(x, 1.29, 2.71), Vector3(1.92, 0.105, 0.53), HONEY)
	for dx: float in [-0.71, 0.71]:
		_board(Vector3(x + dx, 1.09, 2.82), Vector3(0.105, 0.37, 0.24), WOOD)
	match resident:
		"bramble":
			for i in 3:
				_prop(JAM, Vector3(x - 0.53 + i * 0.53, 1.35, 2.67), 0.46, PI + i * 0.2)
			_prop(preload("res://assets/models/scenery/barrel.glb"), Vector3(x, 0, 2.38), 1.03, PI, GardenKit.Finish.JOINERY)
			Props.add_box(self, Vector3(0.79, 1, 0.79), Vector3(x, 0.5, 2.38))
		"pip":
			_prop(POSY, Vector3(x - 0.54, 1.35, 2.68), 0.68, PI)
			for i in 3:
				_art("seedling", GardenKit.Finish.BOTANICAL,
					Vector3(x + 0.01 + i * 0.31, 1.343, 2.68)).rotation.y = i * 1.9
		"burdock":
			_prop(preload("res://assets/models/structures/birdhouse.glb"), Vector3(x, 1.35, 2.65), 1.17, PI, GardenKit.Finish.JOINERY)
			for i in 5:
				_board(Vector3(x + (i - 2) * 0.29, 0.5, 2.56), Vector3(0.24, 1, 0.09), HONEY)
			for y: float in [0.25, 0.77]:
				_board(Vector3(x, y, 2.48), Vector3(1.62, 0.105, 0.09), WOOD)
			Props.add_box(self, Vector3(1.62, 1, 0.22), Vector3(x, 0.5, 2.54))
		"wren":
			_art("books_row", GardenKit.Finish.WOOL, Vector3(x, 1.343, 2.66))


func _letter() -> void:
	_art("letter", GardenKit.Finish.JOINERY, MapData.letter_position(resident))


func _kitchen() -> void:
	_art("apples", GardenKit.Finish.BOTANICAL, Vector3(3, 0.31, -1.25))
	# Floral china above the headboard, with a raised glazed rim.
	for i in 3:
		var at := Vector3(-2.63 + (i - 1) * 0.64, 2.09 - absf(i - 1) * 0.2, -2.95)
		_art("plate", GardenKit.Finish.BOTANICAL, at, 0.34 if i == 1 else 0.245)
	_desk(0, -2.01, 2.8, 0.82, 1.22)
	_prop(SOUP, Vector3(0, 0.82, -2.28), 0.71)
	_prop(SALAD, Vector3(-0.86, 0.82, -2.1), 0.55)
	_prop(JAM, Vector3(0.85, 0.82, -2.27), 0.49)
	for side: int in [-1, 1]:
		var seat := Vector3(side * 0.91, 0, -0.96)
		_art("stool", GardenKit.Finish.JOINERY, seat).rotation.y = side * 0.4
		Props.add_box(self, Vector3(0.56, 0.5, 0.56), seat + Vector3.UP * 0.25)
		_art("bowl", GardenKit.Finish.BOTANICAL, Vector3(side * 0.9, 0.82, -1.66)).rotation.y = 0.4 if side > 0 else 2.3
	# A freestanding larder with preserves and baskets of market vegetables.
	_board(Vector3(2.64, 1.18, -2.76), Vector3(1.83, 2.36, 0.18), accent)
	for x: float in [1.75, 3.53]:
		_board(Vector3(x, 1.23, -2.48), Vector3(0.13, 2.46, 0.79), WOOD)
	Props.add_box(self, Vector3(1.92, 2.48, 0.81), Vector3(2.64, 1.24, -2.48))
	for i in 4:
		var top := 0.18 + i * 0.72
		_board(Vector3(2.64, top - 0.06, -2.47), Vector3(2.01, 0.12, 0.87), HONEY)
		for j in 3:
			var scene: PackedScene = [SALAD, JAM, SOUP, POSY][(i + j / 2) % 4]
			_prop(scene, Vector3(2.11 + j * 0.53, top, -2.4), 0.46, j * 0.29)
	_prop(ToolModel.BASKET, Vector3(3, 0, -1.25), 0.97, -0.38, GardenKit.Finish.WICKER)
	_prop(preload("res://assets/models/structures/pie_pumpkin.glb"), Vector3(2.22, 0, -1.27), 0.68)


func _packet(at: Vector3, kind: String) -> void:
	_art("packet_" + kind, GardenKit.Finish.WOOL, at)


func _seed_room() -> void:
	_desk(0, -2.29, 3.1)
	_prop(GardenKit.CAN, Vector3(-1.12, 0.82, -2.21), 0.67, -0.7, GardenKit.Finish.TIN)
	for i in 3:
		_packet(Vector3(0.48 + 0.38 * i, 1.04, -2.23), ["rose", "blue", "rust"][i])
	_board(Vector3(2.63, 1.02, -2.48), Vector3(1.85, 2.04, 0.81), WOOD, true)
	_art("seed_drawers", GardenKit.Finish.JOINERY)
	for i in 4:
		_packet(Vector3(1.98 + i * 0.43, 2.26, -2.33), ["blue", "rust", "rose", "leaf"][i])
	for i in 3:
		var pot := Vector3(2.99 - i * 0.31, 0, -1.5 + i * 0.5)
		var r := 0.34 - i * 0.045
		_pot(pot, r, ["gold", "pink", "cream"][i])
		Props.add_box(self, Vector3.ONE * r * 1.5, pot + Vector3.UP * r * 0.75)
	_board(Vector3(-2.65, 1.97, -2.88), Vector3(1.84, 0.79, 0.11), trim)
	for i in 4:
		_packet(Vector3(-3.29 + i * 0.43, 1.97, -2.78), ["rust", "rose", "blue", "leaf"][i])


func _workshop() -> void:
	_desk(-0.47, -2.31, 4.18)
	_board(Vector3(-2.54, 1.92, -2.82), Vector3(2.27, 1.65, 0.14), accent)
	for i in 3:
		var x := -3.26 + 0.71 * i
		var tool := ToolModel.create([Garden.Tool.SHOVEL, Garden.Tool.HOE, Garden.Tool.TROWEL][i])
		tool.rotation_degrees = Vector3(-90, 0, -7 if i == 0 else 3)
		tool.position = Vector3(x, 2.12, -2.58)
		tool.scale = Vector3.ONE * (1.5 if i == 2 else 1.1)
		add_child(tool)
	# The tool rail, its pegged hooks, and the vise with its brass screw.
	_art("fittings", GardenKit.Finish.JOINERY)
	# The stack of offcuts for the next gate.
	for i in 4:
		_board(Vector3(0.92 + 0.05 * (i % 2), 0.88 + i * 0.12, -2.24), Vector3(0.95 - i * 0.072, 0.12, 0.44), HONEY if i % 2 else WOOD)
	_desk(-3.22, -0.66, 1.03, 0.72, 1.09)
	var pot := Vector3(-3.22, 0.985, -0.66)
	_art("teapot", GardenKit.Finish.BOTANICAL, pot)
	for i in 3:
		_board(Vector3(-2.18, 0.07 + i * 0.14, -1.41), Vector3(1.24, 0.14, 0.37), WOOD if i == 1 else HONEY)
	Props.add_box(self, Vector3(1.24, 0.42, 0.37), Vector3(-2.18, 0.21, -1.41))


func _lookout() -> void:
	_pot(Vector3(1.96, 0, -1.37), 0.29, "taro")
	Props.add_box(self, Vector3(0.58, 0.55, 0.58), Vector3(1.96, 0.275, -1.37))
	_desk(0, -2.29, 2.98)
	_prop(POSY, Vector3(1.03, 0.82, -2.29), 0.67)
	_art("books_stack", GardenKit.Finish.WOOL, Vector3(-0.94, 0.82, -2.25))
	# Brass barometer with painted weather from storms to clear skies.
	_art("barometer", GardenKit.Finish.JOINERY, Vector3(-2.58, 1.93, -2.86))
	_art("barometer_face", GardenKit.Finish.BOTANICAL, Vector3(-2.58, 1.93, -2.86))
	# A small brass telescope on a spreading tripod, angled toward the west window.
	var pivot := Vector3(-2.53, 1.13, -1.05)
	_art("telescope", GardenKit.Finish.JOINERY, pivot)
	Props.add_box(self, Vector3(0.91, 1.16, 0.91), pivot - Vector3.UP * 0.56)
	# A cloud and three drops hung above the quilt.
	_art("raincloud", GardenKit.Finish.BOTANICAL, Vector3(2.73, 0, -2.49))
