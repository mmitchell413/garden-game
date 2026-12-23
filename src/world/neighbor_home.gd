extends "res://src/world/interior.gd"
## A neighbor's private room. Visitors can read the note, but never move the owner's things.

const SOUP := preload("res://assets/models/market/picnic_soup.glb")
const JAM := preload("res://assets/models/market/picnic_jam.glb")
const POSY := preload("res://assets/models/market/picnic_posy.glb")
const SALAD := preload("res://assets/models/market/picnic_salad.glb")
const BRASS := Color("e3ab4b")
const INK := Color("39475a")
const ROSE := Color("d57168")
const LEAF := Color("688444")
const BLUE := Color("527898")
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
	_plants.draw(self)
	_ground_furniture()
	Paint.shelter(self)


func _door_style() -> String:
	return Home.RESIDENCES[resident]


func _rug() -> void:
	if resident == "pip":
		super()
		return
	if resident == "wren":
		for i in 3:
			var radius := 1.36 - i * 0.075
			var hue: Color = [accent, BRASS, trim][i]
			var ring := Paint.part(self, Paint.tube(radius, radius, 0.009, 64), hue, Vector3.UP * (0.008 + i * 0.007))
			_finish(ring, hue, Finish.WOOL)
		for i in 8:
			var a := i * PI / 4
			var ray := Vector3(sin(a), 0, cos(a))
			var length := 0.47 if i % 2 == 0 else 0.29
			Paint.part(self, Paint.ball(1), CREAM if i % 2 == 0 else BRASS, ray * (length + 0.08) + Vector3.UP * 0.029,
				Vector3(0, rad_to_deg(a), 0), Vector3(0.1, 0.005, length))
		Paint.part(self, Paint.tube(0.2, 0.2, 0.014), BRASS, Vector3.UP * 0.033)
		return
	var width := 3.1 if resident == "bramble" else 2.16
	for i in 15:
		var stripe: Color = [trim, CREAM, accent, accent, accent][i % 5]
		_board(Vector3(0, 0.012, (i - 7) * 0.145), Vector3(width, 0.021, 0.147), stripe)
	for side: int in [-1, 1]:
		for i in 22:
			_board(Vector3(side * (width / 2 + 0.05), 0.013, (i - 10.5) * 0.095), Vector3(0.16, 0.017, 0.053), CREAM)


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
			Paint.part(self, Paint.tube(0.069, 0.095, height - 0.12), WOOD, foot + Vector3.UP * (height - 0.12) / 2)
			Paint.part(self, Paint.tube(0.091, 0.091, 0.08), trim, foot + Vector3.UP * 0.11)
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
				var pot := Vector3(x + 0.01 + i * 0.31, 1.35, 2.68)
				Paint.part(self, Paint.tube(0.1, 0.14, 0.22), RUST, pot + Vector3.UP * 0.11)
				Paint.part(self, Paint.tube(0.141, 0.141, 0.024), WOOD, pot + Vector3.UP * 0.22)
				for sign_x: int in [-1, 1]:
					Paint.part(self, Paint.ball(0.06), LEAF, pot + Vector3(sign_x * 0.053, 0.275, 0),
						Vector3(0, 0, sign_x * -34), Vector3(0.54, 1.33, 0.75))
		"burdock":
			_prop(preload("res://assets/models/structures/birdhouse.glb"), Vector3(x, 1.35, 2.65), 1.17, PI, GardenKit.Finish.JOINERY)
			for i in 5:
				_board(Vector3(x + (i - 2) * 0.29, 0.5, 2.56), Vector3(0.24, 1, 0.09), HONEY)
			for y: float in [0.25, 0.77]:
				_board(Vector3(x, y, 2.48), Vector3(1.62, 0.105, 0.09), WOOD)
			Props.add_box(self, Vector3(1.62, 1, 0.22), Vector3(x, 0.5, 2.54))
		"wren":
			for i in 5:
				var height := 0.41 + i * 0.05
				_board(Vector3(x + (i - 2) * 0.23, 1.35 + height / 2, 2.66),
					Vector3(0.21, height, 0.36), [BLUE, accent, HONEY, trim, INK][i])
				_board(Vector3(x + (i - 2) * 0.23, 1.48, 2.475), Vector3(0.19, 0.046, 0.019), BRASS)


func _letter() -> void:
	var at := MapData.letter_position(resident)
	_board(at + Vector3(0, -0.169, 0), Vector3(0.56, 0.062, 0.25), WOOD)
	var stand := Node3D.new()
	stand.position = at
	stand.rotation_degrees.x = -22
	add_child(stand)
	Paint.part(stand, Paint.rounded(Vector3(0.52, 0.38, 0.046)), HONEY)
	Paint.part(stand, Paint.rounded(Vector3(0.47, 0.33, 0.016)), CREAM, Vector3.BACK * 0.032)
	for i in 3:
		Paint.part(stand, Paint.box(Vector3(0.29 - i * 0.042, 0.014, 0.006)), INK, Vector3(-0.044, 0.083 - i * 0.056, 0.044))
	Paint.part(stand, Paint.tube(0.054, 0.05, 0.022), RUST, Vector3(0.135, -0.078, 0.052), Vector3(90, 0, 0))


func _kitchen() -> void:
	_plants.apples(Vector3(3, 0.31, -1.25), Color("c83d2a"))
	# Floral china above the headboard, with a raised glazed rim.
	for i in 3:
		var at := Vector3(-2.63 + (i - 1) * 0.64, 2.09 - absf(i - 1) * 0.2, -2.9)
		var r := 0.34 if i == 1 else 0.245
		Paint.part(self, Paint.tube(r, r * 0.96, 0.072, 32), CREAM, at, Vector3(90, 0, 0))
		var rim := TorusMesh.new()
		rim.inner_radius = r * 0.77
		rim.outer_radius = r * 0.88
		Paint.part(self, rim, accent, at + Vector3.BACK * 0.04, Vector3(90, 0, 0))
		for j in 6:
			var turn := Basis(Vector3.BACK, j * TAU / 6)
			_plants.oval(at + Vector3.BACK * 0.042 + turn.y * r * 0.35, Vector3(0.13, 0.25, 0.027) * r, trim, turn)
		_plants.oval(at + Vector3.BACK * 0.044, Vector3(0.16, 0.16, 0.028) * r, BRASS)
	_desk(0, -2.01, 2.8, 0.82, 1.22)
	_prop(SOUP, Vector3(0, 0.82, -2.28), 0.71)
	_prop(SALAD, Vector3(-0.86, 0.82, -2.1), 0.55)
	_prop(JAM, Vector3(0.85, 0.82, -2.27), 0.49)
	for side: int in [-1, 1]:
		var seat := Vector3(side * 0.91, 0, -0.96)
		Paint.part(self, Paint.tube(0.23, 0.16, 0.38), WOOD, seat + Vector3.UP * 0.19)
		Paint.part(self, Paint.tube(0.32, 0.34, 0.1), HONEY, seat + Vector3.UP * 0.4)
		Paint.part(self, Paint.ball(0.31), accent, seat + Vector3.UP * 0.45, Vector3.ZERO, Vector3(1, 0.24, 1))
		Props.add_box(self, Vector3(0.56, 0.5, 0.56), seat + Vector3.UP * 0.25)
		Paint.part(self, Paint.tube(0.11, 0.18, 0.12), CREAM, Vector3(side * 0.9, 0.88, -1.66))
		Paint.part(self, Paint.tube(0.15, 0.15, 0.012), RUST, Vector3(side * 0.9, 0.94, -1.66))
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


func _packet(at: Vector3, hue: Color) -> void:
	_board(at, Vector3(0.32, 0.44, 0.057), CREAM)
	_board(at + Vector3(0, 0.15, 0.031), Vector3(0.31, 0.07, 0.013), hue)
	_board(at + Vector3(0, -0.08, 0.032), Vector3(0.022, 0.16, 0.012), LEAF)
	for i in 6:
		var a := i * PI / 3
		Paint.part(self, Paint.ball(0.046), hue, at + Vector3(sin(a) * 0.06, cos(a) * 0.06, 0.037))
	Paint.part(self, Paint.ball(0.042), BRASS, at + Vector3(0, 0, 0.061))


func _seed_room() -> void:
	_desk(0, -2.29, 3.1)
	_prop(GardenKit.CAN, Vector3(-1.12, 0.82, -2.21), 0.67, -0.7, GardenKit.Finish.TIN)
	for i in 3:
		_packet(Vector3(0.48 + 0.38 * i, 1.04, -2.23), [ROSE, BLUE, RUST][i])
	_board(Vector3(2.63, 1.02, -2.48), Vector3(1.85, 2.04, 0.81), WOOD, true)
	for row in 5:
		for col in 4:
			var at := Vector3(1.98 + col * 0.435, 0.24 + row * 0.39, -2.038)
			_board(at, Vector3(0.414, 0.36, 0.12), HONEY if (row + col) % 3 else trim)
			_board(at + Vector3(0, 0.075, 0.064), Vector3(0.21, 0.062, 0.016), CREAM)
			Paint.part(self, Paint.ball(0.051), BRASS, at + Vector3(0, -0.055, 0.09))
	for i in 4:
		_packet(Vector3(1.98 + i * 0.43, 2.26, -2.33), [BLUE, RUST, ROSE, LEAF][i])
	for i in 3:
		var pot := Vector3(2.99 - i * 0.31, 0, -1.5 + i * 0.5)
		var r := 0.34 - i * 0.045
		_plants.pot(self, pot, r, [Color("ffb028"), Color("e7786e"), Color("fff4d2")][i])
		Props.add_box(self, Vector3.ONE * r * 1.5, pot + Vector3.UP * r * 0.75)
	_board(Vector3(-2.65, 1.97, -2.88), Vector3(1.84, 0.79, 0.11), trim)
	for i in 4:
		_packet(Vector3(-3.29 + i * 0.43, 1.97, -2.78), [RUST, ROSE, BLUE, LEAF][i])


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
		for side: int in [-1, 1]:
			var hook := Vector3(x + side * 0.087, 2.28, -2.61)
			_board(hook, Vector3(0.06, 0.06, 0.32), WOOD)
			_board(hook + Vector3(0, 0.05, 0.136), Vector3(0.064, 0.14, 0.064), WOOD)
			Paint.part(self, Paint.ball(0.042), BRASS, hook + Vector3(0, 0.12, 0.136))
	# A mounting rail anchors the tool hooks.
	_board(Vector3(-2.54, 2.284, -2.711), Vector3(2.14, 0.1, 0.074), HONEY)
	# Vise, its brass screw and the stack of offcuts for the next gate.
	for side: int in [-1, 1]:
		_board(Vector3(-1.3, 0.95, -1.96 + side * 0.16), Vector3(0.49, 0.3, 0.12), INK)
	Paint.part(self, Paint.tube(0.063, 0.063, 0.68), BRASS, Vector3(-1.3, 0.91, -1.92), Vector3(90, 0, 0))
	Paint.part(self, Paint.tube(0.022, 0.022, 0.39), WOOD, Vector3(-1.3, 0.91, -1.58), Vector3(0, 0, 28))
	for i in 4:
		_board(Vector3(0.92 + 0.05 * (i % 2), 0.88 + i * 0.12, -2.24), Vector3(0.95 - i * 0.072, 0.12, 0.44), HONEY if i % 2 else WOOD)
	_desk(-3.22, -0.66, 1.03, 0.72, 1.09)
	var pot := Vector3(-3.22, 0.96, -0.66)
	Paint.part(self, Paint.ball(0.29), accent, pot, Vector3.ZERO, Vector3(1, 0.85, 1))
	Paint.part(self, Paint.tube(0.21, 0.16, 0.065), BRASS, pot + Vector3.UP * 0.2)
	Paint.part(self, Paint.ball(0.064), WOOD, pot + Vector3.UP * 0.27)
	Paint.part(self, Paint.tube(0.09, 0.05, 0.36), accent, pot + Vector3(0.31, 0.08, 0), Vector3(0, 0, -51))
	var handle := TorusMesh.new()
	handle.inner_radius = 0.19
	handle.outer_radius = 0.24
	Paint.part(self, handle, WOOD, pot + Vector3(0, 0.19, 0), Vector3(90, 0, 0))
	for i in 3:
		_board(Vector3(-2.18, 0.07 + i * 0.14, -1.41), Vector3(1.24, 0.14, 0.37), WOOD if i == 1 else HONEY)
	Props.add_box(self, Vector3(1.24, 0.42, 0.37), Vector3(-2.18, 0.21, -1.41))


func _lookout() -> void:
	_plants.pot(self, Vector3(1.96, 0, -1.37), 0.29, CREAM, true)
	Props.add_box(self, Vector3(0.58, 0.55, 0.58), Vector3(1.96, 0.275, -1.37))
	_desk(0, -2.29, 2.98)
	_prop(POSY, Vector3(1.03, 0.82, -2.29), 0.67)
	for i in 3:
		_board(Vector3(-1 + 0.06 * i, 0.89 + i * 0.14, -2.25), Vector3(0.61, 0.14, 0.46), [BLUE, accent, HONEY][i])
	# Brass barometer with painted divisions from storms to clear skies.
	var dial := Vector3(-2.58, 1.93, -2.86)
	for i in 3:
		var radius: float = [0.82, 0.75, 0.68][i]
		Paint.part(self, Paint.tube(radius, radius, 0.08, 48), [WOOD, BRASS, CREAM][i], dial + Vector3.BACK * i * 0.06, Vector3(90, 0, 0))
	for i in 17:
		var a := -120.0 + 15.0 * i
		var tick := Vector3(0, 0.54, 0.17).rotated(Vector3.BACK, deg_to_rad(a))
		Paint.part(self, Paint.rounded(Vector3(0.031, 0.15 if i % 4 == 0 else 0.07, 0.03)), INK, dial + tick, Vector3(0, 0, a))
	var needle := Vector3(0, 0.24, 0.2).rotated(Vector3.BACK, -0.73)
	Paint.part(self, Paint.rounded(Vector3(0.056, 0.57, 0.042)), RUST, dial + needle, Vector3(0, 0, -42))
	Paint.part(self, Paint.ball(0.091), BRASS, dial + Vector3.BACK * 0.23)
	# A small brass telescope on a spreading tripod, angled toward the west window.
	var pivot := Vector3(-2.53, 1.13, -1.05)
	for i in 3:
		var a := TAU * i / 3
		var foot := pivot + Vector3(cos(a) * 0.53, -pivot.y, sin(a) * 0.53)
		var leg := Paint.part(self, Paint.tube(0.05, 0.073, pivot.distance_to(foot)), WOOD, (pivot + foot) / 2)
		leg.basis = Basis(Quaternion(Vector3.UP, foot.direction_to(pivot)))
	Props.add_box(self, Vector3(0.91, 1.16, 0.91), pivot - Vector3.UP * 0.56)
	var axis := Vector3(-1.4, 0.69, 1.05).normalized()
	for i in 5:
		var radius: float = [0.075, 0.1, 0.145, 0.17, 0.2][i]
		var tube := Paint.part(self, Paint.tube(radius, radius, 0.29), BRASS if i % 2 == 0 else INK, pivot + axis * (i - 2) * 0.29)
		tube.basis = Basis(Quaternion(Vector3.UP, axis))
	for end: int in [-1, 1]:
		var lens := Paint.part(self, Paint.ball(1), Color("23374c"), pivot + axis * end * 0.735)
		var r := 0.17 if end == 1 else 0.054
		lens.basis = Basis(Quaternion(Vector3.UP, axis)) * Basis.from_scale(Vector3(r, 0.024, r))
	for band: float in [-1.45, -0.45, 0.55, 1.45]:
		var collar := Paint.part(self, Paint.tube(0.185, 0.185, 0.038), Color("93562b"), pivot + axis * band * 0.29)
		collar.basis = Basis(Quaternion(Vector3.UP, axis)) * Basis.from_scale(Vector3(1.0 + band * 0.16, 1, 1.0 + band * 0.16))
	# A cloud and three drops hung above the quilt.
	for i in 3:
		var x := 2.73 + (i - 1) * 0.4
		Paint.part(self, Paint.ball(0.45 if i == 1 else 0.32), CREAM, Vector3(x, 2.39, -2.49))
		Paint.part(self, Paint.tube(0.009, 0.009, 1.57), HONEY, Vector3(x, 2.34, -2.49))
		Paint.part(self, Paint.ball(0.1), BLUE, Vector3(x, 1.55, -2.49), Vector3.ZERO, Vector3(0.8, 1.4, 0.8))
