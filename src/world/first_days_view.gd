extends Node3D
## Small landmarks outside the building grid in Cottage Hollow.
const DAYS := preload("res://src/garden/first_days.gd")
const BREAD := preload("res://assets/models/market/tea_bread.glb")
const SPRIG := preload("res://assets/models/market/tea_sprig.glb")
const PROPS := preload("res://src/world/outing_props.gd")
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
		PROPS.put(_planter, "day_pot", Vector3(side * 0.37, 0, 0), Vector3(0, side * 70, 0))
		var crop := MeshInstance3D.new()
		var look := {"size": 1.0, "fruit": -1.0, "bare": false}
		crop.mesh = PlantShapes.mesh_for(Species.find("radish"), look, side + 1)
		crop.position = Vector3(side * 0.37, 0.53, 0)
		_roots.add_child(crop)
	for piece in [_pot, _leaves, _bread]:
		add_child(piece)
	_pot.position = map.on_ground(DAYS.POT)
	PROPS.put(_pot, "day_pot")
	_pot.add_child(_shoots)
	_shoots.position.y = 0.53
	PROPS.put(_shoots, "day_shoots")
	# A little striped awning keeps frost off the tender shoots.
	PROPS.put(_pot, "day_awning")
	_leaves.position = map.on_ground(DAYS.PACKET)
	PROPS.put(_leaves, "day_leaves")
	_bread.position = map.on_ground(map.market + Vector2(0.4, -0.38)) + Vector3.UP * 0.47
	_bread.add_child(_sprig)
	GardenKit.part(_bread, BREAD, GardenKit.Finish.BOTANICAL, Color.WHITE)
	GardenKit.part(_sprig, SPRIG, GardenKit.Finish.BOTANICAL, Color.WHITE)
	Paint.shelter(self)
	Session.garden_replaced.connect(refresh)
	Session.garden_changed.connect(func(patch: Dictionary) -> void:
		if patch.has("first_days") or patch.has("outing") or patch.has("firefly") or patch.has("project"):
			refresh())
	refresh()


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
