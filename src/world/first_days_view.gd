extends Node3D
## Small landmarks outside the building grid in Cottage Hollow.
const DAYS := preload("res://src/garden/first_days.gd")
const CLAY := Color("c45636")
const CREAM := Color("ffdfa0")
const STEM := Color("88b340")
var _roots := Node3D.new()
var _planter := Node3D.new()
var _pot := Node3D.new()
var _shoots := Node3D.new()
var _leaves := Node3D.new()
var _bread := Node3D.new()
var _sprig := Node3D.new()
var _weekend: Node3D
var _outing_view: Node3D
var _projects := preload("res://src/world/project_view.gd").new()


func build(map: MapData) -> void:
	add_child(_projects)
	add_child(_planter)
	_planter.position = map.on_ground(DAYS.PLANTER)
	_planter.rotation.y = -0.45
	_planter.add_child(_roots)
	for side in [-1, 1]:
		_bowl(_planter, side * 0.37)
		var crop := MeshInstance3D.new()
		var look := {"size": 1.0, "fruit": -1.0, "bare": false}
		crop.mesh = PlantShapes.mesh_for(Species.find("radish"), look, side + 1)
		crop.position = Vector3(side * 0.37, 0.53, 0)
		_roots.add_child(crop)
	for piece in [_pot, _leaves, _bread]:
		add_child(piece)
	_pot.position = map.on_ground(DAYS.POT)
	_bowl(_pot, 0.0)
	_pot.add_child(_shoots)
	_shoots.position.y = 0.53
	for i in 17:
		var dir := Vector3.RIGHT.rotated(Vector3.UP, i * 2.4)
		var base := dir * 0.25 * sqrt(i / 17.0)
		var height := 0.24 + 0.03 * (i % 4)
		Paint.part(_shoots, Paint.tube(0.014, 0.012, height, 6), STEM, base + Vector3.UP * height / 2)
		for side in [-1, 1]:
			_leaf(_shoots, base + Vector3.UP * height + dir * side * 0.05, dir * side, 0.1)
	# A little striped awning keeps frost off the tender shoots.
	for side in [-1, 1]:
		Paint.part(_pot, Paint.tube(0.028, 0.028, 1.2), Color("905232"), Vector3(side * 0.41, 0.6, -0.2))
	for i in 7:
		var stripe := Paint.part(_pot, Paint.rounded(Vector3(0.16, 0.09, 0.87)), CREAM if i % 2 else Color("40968b"),
			Vector3((i - 3) * 0.15, 1.24, 0), Vector3(12, 0, 0))
		stripe.material_override = GardenKit.painted(GardenKit.Finish.WOOL, CREAM if i % 2 else Color("40968b"))
	_leaves.position = map.on_ground(DAYS.PACKET)
	for j in 10:
		var dir := Vector3.RIGHT.rotated(Vector3.UP, j * 2.4)
		Paint.part(_leaves, Paint.ball(0.32), Color("d79334") if j % 3 else STEM,
			dir * 0.32 + Vector3.UP * 0.14, Vector3(0, j * 137.5, 18), Vector3(1, 0.2, 0.52))
	var packet := Paint.part(_leaves, Paint.rounded(Vector3(0.42, 0.52, 0.07)), CREAM,
		Vector3(0, 0.32, 0), Vector3(-19, -122, 9))
	for j in 5:
		Paint.part(packet, Paint.ball(0.076), Color("8662be"), Vector3(cos(j * 1.257), sin(j * 1.257), 0.4) * 0.09)
	Paint.part(packet, Paint.ball(0.055), Color("ffc33a"), Vector3(0, 0, 0.085))
	# A blue feather pokes out above the leaves.
	for side in [-1, 1]:
		Paint.part(_leaves, Paint.ball(0.29), Color("3da6ed") if side == 1 else Color("2567ae"),
			Vector3(0.22 + side * 0.05, 0.58, 0), Vector3(0, 0, -24), Vector3(0.23, 1, 0.18))
	_bread.position = map.on_ground(map.market + Vector2(0.4, -0.49)) + Vector3.UP * 0.47
	_bread.add_child(_sprig)
	Paint.part(_bread, Paint.tube(0.15, 0.19, 0.04), Color("9adeda"))
	for i in 2:
		Paint.part(_bread, Paint.rounded(Vector3(0.26, 0.055, 0.19)), CREAM, Vector3(0, 0.05 + i * 0.06, 0))
	for side in [-1, 1]:
		_leaf(_sprig, Vector3(side * 0.05, 0.15, 0), Vector3.RIGHT * side, 0.08)
	Paint.shelter(self)
	Session.garden_replaced.connect(refresh)
	Session.garden_changed.connect(func(patch: Dictionary) -> void:
		if patch.has("first_days") or patch.has("outing") or patch.has("firefly") or patch.has("project"):
			refresh())
	refresh()


func _bowl(parent: Node3D, x: float) -> void:
	var bowl := Paint.part(parent, Paint.tube(0.24, 0.35, 0.48), CLAY, Vector3(x, 0.23, 0))
	bowl.material_override = GardenKit.painted(GardenKit.Finish.CLAY, CLAY)
	var lip := Paint.part(parent, Paint.tube(0.36, 0.37, 0.1), CLAY.lightened(0.15), Vector3(x, 0.47, 0))
	lip.material_override = GardenKit.painted(GardenKit.Finish.CLAY, CLAY.lightened(0.15))
	Paint.part(parent, Paint.tube(0.342, 0.345, 0.035), CREAM, Vector3(x, 0.39, 0))
	Paint.part(parent, Paint.tube(0.32, 0.32, 0.02), Color("5e392b"), Vector3(x, 0.52, 0))


func _leaf(parent: Node3D, at: Vector3, dir: Vector3, size: float) -> void:
	Paint.part(parent, Paint.ball(size), STEM if dir.x > 0 else Color("518638"), at,
		Vector3(0, rad_to_deg(atan2(-dir.z, dir.x)), 38), Vector3(1, 0.3, 0.53))


func refresh() -> void:
	var first := Session.garden.first_days
	var day := Session.clock.day
	visible = Place.here.id == Place.HOME
	_planter.visible = first.enabled
	_roots.visible = not first.pulled
	_pot.visible = first.enabled and first.has_pot(day)
	_shoots.visible = day >= 2
	_shoots.scale = Vector3.ONE * (0.32 if first.cut else (0.57 if day == 2 else 1.0))
	_leaves.visible = (day == 2 and not first.found) or Session.garden.outing.active("packet")
	if _leaves.visible:
		var outing := Session.garden.outing
		_leaves.position = Place.here.map().on_ground(DAYS.PACKET if day == 2 else outing.LEAVES[outing.variant])
	_bread.visible = day == 3 or first.shared
	_sprig.visible = first.shared
	if visible and day >= 6:
		if not _weekend:
			_weekend = preload("res://src/world/weekend.gd").new()
			add_child(_weekend)
			_weekend.build(Place.here.map())
		_weekend.show()
		_weekend.refresh(Place.here.map())
	elif _weekend:
		_weekend.hide()
	if visible and day >= Session.garden.outing.START:
		_projects.refresh(Place.here.map())
		if not _outing_view:
			_outing_view = preload("res://src/world/discovery_view.gd").new()
			add_child(_outing_view)
		_outing_view.show()
		_outing_view.refresh(Place.here.map())
	elif _outing_view:
		_outing_view.hide()
