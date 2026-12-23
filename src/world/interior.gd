extends StaticBody3D
## One enclosed room shared by the garden's players, using ordinary movement and poses.

const WOOD := Color("77503b")
const HONEY := Color("b78253")
const CREAM := Color("ffe1ad")
const TEAL := Color("397974")
const RUST := Color("b94e38")
var accent := TEAL
var trim := RUST
var plaster := Color("f2dfbd")
var _pane: ShaderMaterial
var _plants := preload("res://src/world/cottage_plants.gd").new()
var _pieces := Node3D.new()
var _ribbons: Dictionary[String, MeshInstance3D] = {}
var _rims: Array[MeshInstance3D] = []


func highlight(slot: int) -> void:
	for i in _rims.size():
		_rims[i].material_override = Paint.toon(CREAM, HONEY, 0.6) if slot == i else Paint.toon(HONEY)


func _ready() -> void:
	position = MapData.ROOM
	add_to_group("cottage_mats")
	_shell()
	_bed()
	_ribbon_board()
	add_child(_pieces)
	for spot in MapData.DISPLAYS:
		_rims.append(Paint.part(self, Paint.tube(0.66, 0.65, 0.024, 32), HONEY, spot + Vector3.UP * 0.012))
		Paint.part(self, Paint.tube(0.58, 0.58, 0.012, 32), WOOD, spot + Vector3.UP * 0.026)
	_plants.draw(self)
	_ground_furniture()
	Paint.shelter(self)
	Session.garden_replaced.connect(_refresh)
	Session.garden_changed.connect(func(patch: Dictionary) -> void:
		if patch.has("furnishings"):
			_refresh()
		elif patch.has("market"):
			_show_ribbons())
	_refresh()


const SURFACE := preload("res://shaders/cottage_surface.gdshader")
enum Finish { LIMEWASH, TIMBER, WOOL, FLOOR }
var _finishes: Dictionary[String, ShaderMaterial] = {}
var _sunbeam := SpotLight3D.new()
var _pendants: Array[OmniLight3D] = []
var _last_night := -1.0


# Bake soft floor contact from furniture footprints once, including under the rug.
func _ground_furniture() -> void:
	const SCALE := 24
	var marks := Image.create_empty(8 * SCALE, 6 * SCALE, false, Image.FORMAT_R8)
	for node in get_children():
		if not node is CollisionShape3D or not node.shape is BoxShape3D:
			continue
		var size: Vector3 = node.shape.size
		if size.y > 3 or size.x > 5 or node.position.y > 1.5:
			continue
		var center := (Vector2(node.position.x, node.position.z) + Vector2(4, 3)) * SCALE
		var half := Vector2(size.x, size.z) * SCALE * 0.5
		var spread := 9.0
		var extent := half + Vector2.ONE * spread
		for y in range(maxi(0, floori(center.y - extent.y)), mini(marks.get_height(), ceili(center.y + extent.y))):
			for x in range(maxi(0, floori(center.x - extent.x)), mini(marks.get_width(), ceili(center.x + extent.x))):
				var d := (Vector2(x + 0.5, y + 0.5) - center).abs() - half
				var shade := 1.0 - smoothstep(-2.0, spread, d.max(Vector2.ZERO).length())
				marks.set_pixel(x, y, Color(maxf(shade, marks.get_pixel(x, y).r), 0, 0))
	var contacts := ImageTexture.create_from_image(marks)
	for material: ShaderMaterial in _finishes.values():
		material.set_shader_parameter("contacts", contacts)


func _finish(part: MeshInstance3D, tint: Color, finish: Finish, size := Vector3.ONE) -> void:
	var key := "%s/%d" % [tint.to_html(), finish]
	if not _finishes.has(key):
		var material := ShaderMaterial.new()
		material.shader = SURFACE
		material.set_shader_parameter("pigment", tint)
		material.set_shader_parameter("night", maxf(0.0, _last_night))
		material.set_shader_parameter("finish", finish)
		if finish == Finish.LIMEWASH:
			material.set_shader_parameter("clapboard", _door_style() == "hut")
			material.set_shader_parameter("alpine", _door_style() == "chalet")
		_finishes[key] = material
	part.material_override = _finishes[key]
	part.set_instance_shader_parameter("room_origin", position)
	part.set_instance_shader_parameter("panel_size", size)
	var axis := Vector3.ZERO
	axis[size.max_axis_index()] = 1.0
	part.set_instance_shader_parameter("grain_axis", axis)


func _board(at: Vector3, size: Vector3, tint: Color, solid := false) -> void:
	var board := Paint.part(self, Paint.rounded(size, 0.12, 12) if not solid else Paint.box(size), tint, at)
	if tint == WOOD or tint == HONEY:
		_finish(board, tint, Finish.TIMBER, size)
	elif solid and tint == plaster:
		_finish(board, tint, Finish.LIMEWASH)
	elif at.y < 0.05:
		_finish(board, tint, Finish.WOOL)
	if solid:
		Props.add_box(self, size, at)


func set_night(night: float) -> void:
	if is_equal_approx(_last_night, night):
		return
	_last_night = night
	_pane.set_shader_parameter("night", night)
	for material: ShaderMaterial in _finishes.values():
		material.set_shader_parameter("night", night)
	_sunbeam.light_energy = 3.3 * (1.0 - night)
	for lamp in _pendants:
		lamp.light_energy = lerpf(0.38, 1.32, night)


func _shell() -> void:
	_pane = ShaderMaterial.new()
	_pane.shader = preload("res://shaders/cottage_glass.gdshader")
	_pane.set_shader_parameter("lagoon", _door_style() == "hut")
	_pane.set_shader_parameter("alpine", _door_style() == "chalet")
	Props.add_box(self, Vector3(8.4, 0.3, 6.4), Vector3.DOWN * 0.15)
	for i in 16:
		var plank := Paint.part(self, Paint.box(Vector3(0.5, 0.16, 6.3)),
			HONEY.lerp(WOOD, 0.12 * (i * 7 % 5)), Vector3(i * 0.5 - 3.75, -0.08, 0))
		_finish(plank, Color("c19769").lerp(WOOD, 0.065 * (i * 7 % 5)), Finish.FLOOR, Vector3(0.5, 0.16, 6.3))
	_board(Vector3(0, 3.4, 0), Vector3(8.6, 0.3, 6.6), WOOD, true)
	for side: int in [-1, 1]:
		_board(Vector3(side * 4.1, 1.6, 0), Vector3(0.2, 3.5, 6.6), plaster, true)
		_board(Vector3(0, 1.6, side * 3.1), Vector3(8.5, 3.5, 0.2), plaster, true)
		for y: float in [0.14, 0.86, 3.08]:
			_board(Vector3(side * 3.97, y, 0), Vector3(0.16, 0.15, 6.1), WOOD)
			_board(Vector3(0, y, side * 2.97), Vector3(8, 0.15, 0.16), WOOD)
		for end: int in [-1, 1]:
			_board(Vector3(side * 3.9, 1.6, end * 2.9), Vector3(0.34, 3.4, 0.34), WOOD)
	for x: float in [-2.7, 0, 2.7]:
		_board(Vector3(x, 3.15, 0), Vector3(0.23, 0.33, 6.1), HONEY)
	for angle: float in [0, 90, -90]:
		var frame := Node3D.new()
		add_child(frame)
		frame.rotation_degrees.y = angle
		frame.position = frame.basis * Vector3(0, 1.83, -2.95 if angle == 0 else -3.95)
		if angle == 0:
			if _door_style() == "hut":
				_coastal_window(frame)
			else:
				GardenKit.part(frame, Home.WINDOW, GardenKit.Finish.JOINERY, Color.WHITE)
				Props.glow(frame, _pane, GardenKit.mesh(Home.PANE), Vector3.ZERO)
		else:
			Paint.part(frame, Paint.tube(0.64, 0.62, 0.13, 36), WOOD, Vector3.ZERO, Vector3(90, 0, 0))
			Props.glow(frame, _pane, Paint.tube(0.53, 0.53, 0.04, 36), Vector3(0, 0, 0.07), Vector3(90, 0, 0))
			for turn: int in [0, 90]:
				Paint.part(frame, Paint.rounded(Vector3(1.08, 0.052, 0.06)), HONEY, Vector3(0, 0, 0.1), Vector3(0, 0, turn))
			Paint.part(frame, Paint.rounded(Vector3(1.5, 0.12, 0.3)), WOOD, Vector3(0, -0.65, 0.09))
	_joinery()
	_door()
	_rug()
	_lamps()


func _coastal_window(frame: Node3D) -> void:
	var blue := Color("578297")
	Props.glow(frame, _pane, Paint.box(Vector3(1.31, 1.32, 0.06)), Vector3.ZERO)
	for i in [-1, 0, 1]:
		Paint.part(frame, Paint.rounded(Vector3(1.5, 0.079, 0.13)), CREAM, Vector3(0, i * 0.66, 0.077))
		Paint.part(frame, Paint.rounded(Vector3(0.079, 1.4, 0.13)), CREAM, Vector3(i * 0.66, 0, 0.081))
		if i != 0:
			Paint.part(frame, Paint.rounded(Vector3(0.42, 1.41, 0.094)), blue, Vector3(i * 0.936, 0, 0.07))
			for slat in 11:
				Paint.part(frame, Paint.rounded(Vector3(0.36, 0.093, 0.046)), blue.lightened(0.11),
					Vector3(i * 0.936, (slat - 5) * 0.113, 0.134), Vector3(-19, 0, 0))
	Paint.part(frame, Paint.rounded(Vector3(1.65, 0.118, 0.29)), HONEY, Vector3(0, -0.74, 0.105))


func _door_style() -> String:
	return Place.here.land.home


func _door() -> void:
	var style := _door_style()
	var turn := Vector3(0, 180, 0)
	if not Home.REGIONAL.has(style):
		var door := Vector3(0, 0, 2.84)
		GardenKit.part(self, Home.DOOR, GardenKit.Finish.JOINERY, Color.WHITE, door, turn)
		Props.glow(self, _pane, GardenKit.mesh(Home.PORTHOLE), door, turn)
		return
	var sill: Vector2 = Home.THRESHOLDS[style]
	var offset := Vector3(0, -sill.y, 3.025 + sill.x)
	GardenKit.part(self, Home.REGIONAL[style].door, GardenKit.Finish.JOINERY, Color.WHITE, offset, turn)
	# The outdoor glass mesh also contains every other window. Only fill this porthole.
	var pane := Vector3(0, 1.52 if style == "stump" else 1.655, 2.68)
	Props.glow(self, _pane, Paint.tube(0.254, 0.254, 0.009, 32), pane, Vector3(90, 0, 0))


func _rug() -> void:
	for i in 4:
		var radius := 1.4 - i * 0.09
		var fabric: Color = [accent, CREAM, trim, accent][i]
		var layer := Paint.part(self, Paint.tube(radius, radius, 0.012, 64), fabric,
			Vector3.UP * (0.009 + 0.006 * i), Vector3.ZERO, Vector3(1.33, 1, 1))
		_finish(layer, fabric, Finish.WOOL)
	for i in 8:
		var a := i * TAU / 8
		Paint.part(self, Paint.ball(0.17), CREAM, Vector3(sin(a), 0, cos(a)) * 0.42 + Vector3.UP * 0.034,
			Vector3(0, rad_to_deg(a), 0), Vector3(0.6, 0.04, 1.32))
	Paint.part(self, Paint.tube(0.26, 0.26, 0.012), HONEY, Vector3.UP * 0.034)


func _lamps() -> void:
	# A broad shaft from the left window gives all the small objects one shadow direction.
	add_child(_sunbeam)
	_sunbeam.position = Vector3(-3.69, 2.16, 0.22)
	_sunbeam.basis = Basis.looking_at(Vector3(1.3, 0.1, -1.02) - _sunbeam.position)
	_sunbeam.light_color = Color("ffebbf")
	_sunbeam.spot_range = 9.2
	_sunbeam.spot_angle = 52
	_sunbeam.spot_attenuation = 0.64
	_sunbeam.spot_angle_attenuation = 1.55
	_sunbeam.shadow_enabled = true
	_sunbeam.shadow_blur = 2.6
	_sunbeam.shadow_bias = 0.04
	_sunbeam.shadow_normal_bias = 0.65
	_sunbeam.light_size = 0.16
	for x: float in [-2, 2]:
		var light := OmniLight3D.new()
		light.position = Vector3(x, 2.36, 0)
		light.light_color = Color("ffdeb0")
		light.omni_range = 6.8
		light.omni_attenuation = 0.78
		add_child(light)
		_pendants.append(light)
		var iron := Color("59453b")
		Paint.part(self, Paint.tube(0.025, 0.025, 0.51), iron, Vector3(x, 2.98, 0))
		Paint.part(self, Paint.tube(0.29, 0.075, 0.155, 8), iron, Vector3(x, 2.72, 0))
		Paint.part(self, Paint.tube(0.14, 0.21, 0.36, 8), CREAM, Vector3(x, 2.47, 0)).material_override = Paint.toon(CREAM, CREAM, 1.25)
		Paint.part(self, Paint.tube(0.105, 0.18, 0.076, 8), iron, Vector3(x, 2.28, 0))
		for i in 4:
			var a := PI * (i + 0.5) / 2
			var rail := Paint.part(self, Paint.tube(0.019, 0.019, 0.39), iron, Vector3(x, 2.465, 0) + Vector3(sin(a), 0, cos(a)) * 0.185)
			rail.rotation = Vector3(0, a, 0)
			rail.rotate_object_local(Vector3.RIGHT, 0.17)
	set_night(SkyRig.darkness(Session.clock.hour))


func _joinery() -> void:
	var style := _door_style()
	# Braced oak corners and pairs of dowels like the orchard porch.
	for side: int in [-1, 1]:
		for end: int in [-1, 1]:
			var at := Vector3(side * 3.51, 2.72, end * 2.77)
			var brace := Paint.part(self, Paint.rounded(Vector3(0.19, 1.23, 0.18), 0.12), WOOD, at, Vector3(0, 0, side * 43))
			_finish(brace, WOOD, Finish.TIMBER, Vector3(0.19, 1.23, 0.18))
			for direction: int in [-1, 1]:
				_plants.oval(at + Vector3(-side * direction * 0.254, direction * 0.27, -end * 0.094), Vector3.ONE * 0.043, HONEY)
		var trailing := Color("ffefe3") if side < 0 else Color("ffa39b")
		if style == "chalet":
			_board(Vector3(side * 1.22, 1.58, -2.91), Vector3(0.15, 3.14, 0.14), WOOD)
		else:
			_plants.trail(Vector3(0, 2.89, -2.7), Vector3(1.14 * side, 2.78, -2.71), trailing, 0.052)
			_plants.trail(Vector3(1.14 * side, 2.78, -2.71), Vector3(side * 1.04, 2.22 if side < 0 else 1.82, -2.66), trailing, 0.07)
		# Small pots set on the round window ledges.
		_plants.pot(self, Vector3(side * 3.82, 1.24, side * 0.38), 0.132, Color("ffe5a8"), style == "hut")
	if style == "chalet":
		var box := Vector3(2.68, 1.88, -2.78)
		_board(box, Vector3(1.71, 0.12, 0.39), WOOD)
		for i in 3:
			_plants.pot(self, box + Vector3((i - 1) * 0.52, 0.06, 0), 0.167, Color("ee5141"))
	if position == MapData.ROOM and style != "chalet":
		for x: float in [1.82, 3.16]:
			_board(Vector3(x, 1.662, -2.82), Vector3(0.105, 0.25, 0.22), WOOD)
		_board(Vector3(2.49, 1.82, -2.77), Vector3(1.94, 0.12, 0.45), WOOD)
		for i in 3:
			_plants.pot(self, Vector3(1.88 + i * 0.6, 1.88, -2.72), 0.156 if i != 1 else 0.2, [Color("cb8ece"), CREAM, Color("ed895c")][i])
	for sign_x: int in [-1, 1]:
		var at := Vector3(sign_x * 1.28, 2.83, 2.68)
		_plants.trail(at, at + Vector3(-1.28 * sign_x, 0.025, 0), CREAM, 0.085)
		_plants.trail(at, at + Vector3(0.14 * sign_x, -0.95, 0), Color("f1aa89"), 0.02)


func _bed(at := MapData.BED) -> void:
	_board(at + Vector3.UP * 0.29, Vector3(1.48, 0.27, 2.16), WOOD)
	Props.add_box(self, Vector3(1.48, 0.55, 2.16), at + Vector3.UP * 0.275)
	for side: int in [-1, 1]:
		for end: int in [-1, 1]:
			var foot := at + Vector3(side * 0.694, 0, end * 1.025)
			var height := 1.28 if end < 0 else 0.59
			_board(foot + Vector3.UP * height * 0.5, Vector3(0.145, height, 0.145), WOOD)
			Paint.part(self, Paint.ball(0.096), HONEY, foot + Vector3.UP * height)
		var fold := Paint.part(self, Paint.rounded(Vector3(0.15, 0.34, 1.55), 0.36), accent, at + Vector3(side * 0.68, 0.46, 0.264))
		_finish(fold, accent, Finish.WOOL)
	_board(at + Vector3(0, 0.72, -1), Vector3(1.43, 0.88, 0.14), HONEY)
	_board(at + Vector3(0, 1.16, -1), Vector3(1.55, 0.109, 0.17), WOOD)
	_board(at + Vector3.UP * 0.46, Vector3(1.42, 0.19, 2), CREAM)
	var pillow := Paint.part(self, Paint.rounded(Vector3(1.19, 0.33, 0.58), 0.63), CREAM, at + Vector3(0, 0.705, -0.662), Vector3(16, 0, -3))
	_finish(pillow, CREAM, Finish.WOOL)
	for x in 5:
		for z in 5:
			var tint: Color = [trim, accent, CREAM, accent, HONEY][(x + z * 3) % 5]
			var center := at + Vector3((x - 2) * 0.275, 0.594 - 0.011 * (x - 2) * (x - 2), z * 0.29 - 0.157)
			var patch := Paint.part(self, Paint.rounded(Vector3(0.292, 0.207, 0.317), 0.37), tint, center)
			_finish(patch, tint, Finish.WOOL)
	var cuff := Paint.part(self, Paint.rounded(Vector3(1.47, 0.19, 0.21), 0.51), CREAM, at + Vector3(0, 0.643, -0.324))
	_finish(cuff, CREAM, Finish.WOOL)


func _ribbon_board() -> void:
	_board(Vector3(-2.72, 2, -2.93), Vector3(1.94, 1.17, 0.11), WOOD)
	_board(Vector3(-2.72, 2, -2.87), Vector3(1.81, 1.04, 0.055), TEAL)
	for id: String in MarketGreen.ROSETTES:
		var i := _ribbons.size()
		var at := Vector3(-2.72 + (i % 4 - 1.5) * 0.43, 2.25 - floori(i / 4.0) * 0.5, -2.8)
		Paint.part(self, Paint.ball(0.028), HONEY, at + Vector3.UP * 0.12)
		_ribbons[id] = GardenKit.part(self, MarketGreen.ROSETTES[id], GardenKit.Finish.WOOL, Color.WHITE, at)


func _show_ribbons() -> void:
	var won := MarketGreen.RIBBONS.earned(Session.garden.market)
	for id in _ribbons:
		_ribbons[id].visible = id in won


func _refresh() -> void:
	for old in _pieces.get_children():
		old.queue_free()
	if not Session.garden:
		return
	_show_ribbons()
	for slot in Session.garden.furnishings:
		var kind := PieceKind.find(Session.garden.furnishings[slot])
		var model := PieceModel.create(kind, kind.size)
		var bounds := (model.get_child(0) as MeshInstance3D).get_aabb()
		var factor := minf(1.0, 1.38 / bounds.get_longest_axis_size())
		model.scale = Vector3.ONE * factor
		var spot := MapData.DISPLAYS[slot]
		model.position = spot + Vector3.UP * (0.032 - bounds.position.y * factor)
		model.rotation.y = atan2(-spot.x, -spot.z)
		_pieces.add_child(model)
		var body := StaticBody3D.new()
		model.add_child(body)
		Props.add_box(body, bounds.size * Vector3(0.8, 1.0, 0.8), bounds.get_center())
	Paint.shelter(_pieces)
