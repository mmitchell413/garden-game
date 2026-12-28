class_name MarketGreen
extends Node3D
## The market at the end of the far path: four stalls. The neighbors who keep them are in villagers.gd.

const RIBBONS := preload("res://src/garden/garden_ribbons.gd")
const ROSETTES := {
	"first": preload("res://assets/models/market/ribbon_first.glb"),
	"friend": preload("res://assets/models/market/ribbon_friend.glb"),
	"grower": preload("res://assets/models/market/ribbon_grower.glb"),
	"neighbor": preload("res://assets/models/market/ribbon_neighbor.glb"),
	"wild": preload("res://assets/models/market/ribbon_wild.glb"),
	"picnic": preload("res://assets/models/market/ribbon_picnic.glb"),
	"seasons": preload("res://assets/models/market/ribbon_seasons.glb"),
	"road": preload("res://assets/models/market/ribbon_road.glb"),
}
const DARK_WOOD := Palette.DARK_OAK
const COUNTER := Vector3(2.7, 0.56, 0.8)
## What the neighbors stand on, so the counter does not hide them.
const STEP := 0.24
## From where you stand to the middle of the counter, and on to the neighbor behind it.
const TO_COUNTER := 1.2
const TO_NEIGHBOR := MapData.TO_NEIGHBOR - TO_COUNTER
const ROOF := 2.25
const CANVAS := preload("res://shaders/market_canvas.gdshader")
const STALLS := {
	"bramble": {
		"stand": preload("res://assets/models/market/bramble.glb"),
		"canvas": preload("res://assets/models/market/bramble_canvas.glb"),
	},
	"pip": {
		"stand": preload("res://assets/models/market/pip.glb"),
		"canvas": preload("res://assets/models/market/pip_canvas.glb"),
	},
	"burdock": {
		"stand": preload("res://assets/models/market/burdock.glb"),
		"canvas": preload("res://assets/models/market/burdock_canvas.glb"),
	},
	"wren": {
		"stand": preload("res://assets/models/market/wren.glb"),
		"canvas": preload("res://assets/models/market/wren_canvas.glb"),
	},
}
const STUMP := preload("res://assets/models/market/stump.glb")
const BOTANICAL := preload("res://src/world/botanical_garden.gd")
const STUMP_POSY := preload("res://assets/models/market/stump_posy.glb")
const POT := preload("res://assets/models/interior/pot.glb")
## The pot is modelled with a radius of one.
const POT_SIZE := 0.12
const PRODUCE := preload("res://assets/models/market/bramble_goods.glb")
const BOOKS := preload("res://assets/models/interior/books_stack.glb")
const PENNANT := preload("res://assets/models/market/pennant.glb")
const ARROW := preload("res://assets/models/market/market_arrow.glb")
const SIGNS := {"bramble": "Fruit & Flowers", "pip": "Seeds", "burdock": "Tools", "wren": "Weather"}
const LAMP_RANGE := 7.0
const BOX := preload("res://assets/models/structures/honesty_box.glb")
## Where each box stands on the counter, clear of the goods.
const BOX_SPOTS := {"bramble": Vector3(0.0, 0.65, 0.06), "pip": Vector3(0.0, 0.65, -0.12), "burdock": Vector3(0.2, 0.65, -0.12), "wren": Vector3(0.0, 0.65, -0.12)}
const BOX_NOTES := {"bramble": "Gone home\nfor soup", "pip": "Back soon!\nSeeds need sleep", "burdock": "Back in the\nmorning", "wren": "Out looking\nat the sky"}

var _flowers := Node3D.new()
var _picnic: Dictionary[String, Node3D] = {}
var _rack := StaticBody3D.new()
var _ribbons: Dictionary[String, MeshInstance3D] = {}
var _map: MapData
var _stalls: Dictionary[String, StaticBody3D] = {}
var _lamps: Array[OmniLight3D] = []
var _glass: ShaderMaterial
var _canvas := ShaderMaterial.new()
## The stall whose neighbor has something to ask, marked by a small flag.
var _flags: Dictionary[String, Node3D] = {}
## The honesty boxes, out on the counter while their owner is away.
var _boxes: Dictionary[String, Node3D] = {}
## Wren's own small copy of the message by the bell.
var _signal := Node3D.new()


func build(map: MapData) -> void:
	_map = map
	_canvas.shader = CANVAS
	_glass = Paint.toon(Color("f7dc9a")).duplicate()
	_glass.set_shader_parameter("glow", Palette.BUTTER)
	for id in _map.stalls:
		_add_stall(Neighbor.find(id))
	_add_middle()
	_add_ribbons()
	var botanical := BOTANICAL.new()
	add_child(botanical)
	botanical.build(map)
	_add_signpost(MapData.point_of(map.land["market_sign"]))
	Session.garden_changed.connect(func(patch: Dictionary) -> void:
		if patch.has("market") or patch.has("flag"):
			refresh())
	Session.garden_replaced.connect(refresh)
	refresh()


func _add_ribbons() -> void:
	add_child(_rack)
	_rack.position = _map.on_ground(_map.ribbon_rack)
	_rack.rotation.y = _map.rack_turn
	Props.add_box(_rack, Vector3(1.94, 1.86, 0.29), Vector3.UP * 0.93)
	GardenKit.part(_rack, preload("res://assets/models/market/ribbon_rack.glb"), GardenKit.Finish.JOINERY, Color.WHITE)
	_write(_rack, "Garden ribbons", Vector3(0, 1.795, 0.122), 0, 0.0018)
	var i := 0
	for id: String in RIBBONS.GOALS:
		var at := Vector3((i % 4 - 1.5) * 0.433, 1.403 - floori(i / 4.0) * 0.536, 0.166)
		_ribbons[id] = GardenKit.part(_rack, ROSETTES[id], GardenKit.Finish.WOOL, Color.WHITE, at, Vector3(0, 0, -4 if i % 2 else 3))
		i += 1


func refresh() -> void:
	var won := RIBBONS.earned(Session.garden.market)
	for id in _ribbons:
		_ribbons[id].visible = id in won
	var made := Session.garden.market.picnic
	_flowers.visible = made.is_empty()
	for id in _picnic:
		_picnic[id].visible = made.has(id)
	BOTANICAL.hoist(_signal)
	for id in _flags:
		_flags[id].visible = Session.garden.market.requests.has(id)


func mind_boxes() -> void:
	for id in _boxes:
		_boxes[id].visible = Session.is_active() and not NeighborDay.is_at_stall(id)


func light_up(night: float) -> void:
	_glass.set_shader_parameter("glow_strength", night * 1.5)
	for lamp in _lamps:
		lamp.light_energy = night * 2.0
		lamp.visible = night > 0.01


## A stall faces -Z, towards the middle of the green.
func _add_stall(neighbor: Neighbor) -> void:
	var stand := _map.stalls[neighbor.id]
	var outward := (stand - _map.market).normalized()
	var stall := StaticBody3D.new()
	stall.position = _map.on_ground(stand + outward * TO_COUNTER)
	stall.rotation.y = atan2(outward.x, outward.y)
	add_child(stall)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(COUNTER.x + 0.3, 3.0, 2.3)
	shape.shape = box
	shape.position = Vector3(0.0, 1.5, 0.7)
	stall.add_child(shape)

	var parts: Dictionary = STALLS[neighbor.id]
	var front := Vector3(0.0, 180.0, 0.0)
	GardenKit.part(stall, parts.stand, GardenKit.Finish.JOINERY, Color.WHITE, Vector3.ZERO, front)
	var awning := MeshInstance3D.new()
	awning.mesh = GardenKit.mesh(parts.canvas)
	awning.material_override = _canvas
	awning.rotation_degrees = front
	stall.add_child(awning)
	_write(stall, SIGNS[neighbor.id], Vector3(0.0, 0.302, -0.54), 180.0, 0.0036)
	_add_lamp(stall, Vector3(COUNTER.x / 2.0 - 0.14, ROOF - 0.42, -0.55))
	if neighbor.trade == Neighbor.Trade.TOOLS:
		_add_tools(stall)
	_add_goods(stall, neighbor.id)

	GardenKit.part(stall, GardenKit.BOARD, GardenKit.Finish.JOINERY, DARK_WOOD,
		Vector3(0.0, STEP / 2.0, TO_NEIGHBOR), Vector3.ZERO, Vector3(1.3, STEP, 0.7))
	_stalls[neighbor.id] = stall
	if neighbor.id == "wren":
		stall.add_child(_signal)
		_signal.position = Vector3(-COUNTER.x / 2.0 - 0.34, 0.0, -0.5)
		_signal.rotation.y = PI
		_signal.scale = Vector3.ONE * 0.72
	var tin := GardenKit.part(stall, BOX, GardenKit.Finish.JOINERY, Color.WHITE, BOX_SPOTS[neighbor.id], Vector3(0, 180, 0))
	_write(tin, BOX_NOTES[neighbor.id], Vector3(0.0, 0.362, -0.214), 0.0, 0.00092)
	tin.get_child(-1).rotation.x = -0.11
	_boxes[neighbor.id] = tin

	var pennant := GardenKit.part(stall, PENNANT, GardenKit.Finish.WOOL, Color.WHITE,
		Vector3(-COUNTER.x / 2.0 - 0.04, ROOF + 0.1, -0.42))
	pennant.set_instance_shader_parameter("flutter", 2.0)
	_flags[neighbor.id] = pennant


func _write(parent: Node3D, text: String, at: Vector3, turn: float, size: float) -> void:
	var words := Label3D.new()
	words.text = text
	words.font = CozyTheme.SCRIPT
	words.font_size = 64
	words.pixel_size = size
	words.outline_size = 0
	words.modulate = Palette.CREAM
	words.shaded = false
	words.double_sided = false
	words.position = at
	words.rotation_degrees.y = turn
	parent.add_child(words)


func _add_lamp(stall: Node3D, at: Vector3) -> void:
	GardenKit.part(stall, preload("res://assets/models/house/lamp_hook.glb"), GardenKit.Finish.TOOL, Color.WHITE, at + Vector3.UP * 0.335)
	BoundaryKit.lantern(stall, BoundaryKit.REGIONS[_map.land["home"]], _glass, at, 0.74)
	var lamp := OmniLight3D.new()
	lamp.position = at
	lamp.light_color = Palette.BUTTER
	lamp.omni_range = LAMP_RANGE
	lamp.omni_attenuation = 1.3
	stall.add_child(lamp)
	_lamps.append(lamp)


## What lies on the counter and is not part of the stall's own joinery.
func _add_goods(stall: Node3D, id: String) -> void:
	if id == "bramble":
		# Fruit and petals keep their own colors, which the joinery finish would turn to oak.
		GardenKit.part(stall, PRODUCE, GardenKit.Finish.BOTANICAL, Color.WHITE, Vector3.ZERO, Vector3(0.0, 180.0, 0.0))
	elif id == "wren":
		# Spines to the customer.
		GardenKit.part(stall, BOOKS, GardenKit.Finish.JOINERY, Color.WHITE,
			Vector3(1.03, 0.65, -0.04), Vector3(0.0, -90.0, 0.0), Vector3.ONE * 0.66)


func _add_tools(stall: Node3D) -> void:
	for i in 3:
		var tool := ToolModel.create([Garden.Tool.TROWEL, Garden.Tool.SHEARS, Garden.Tool.CAN][i])
		tool.position = Vector3([-1.0, -0.6, 0.95][i], 0.74 + (0.326 if i == 2 else 0.04), 0.1)
		tool.rotation_degrees.y = [70.0, 20.0, 60.0][i]
		stall.add_child(tool)
	# Long handles lean on the back rail.
	for i in 3:
		var tool := ToolModel.create(Garden.Tool.SHOVEL if i != 1 else Garden.Tool.HOE)
		tool.position = Vector3(-0.85 + i * 0.85, 0.5, 1.4)
		tool.rotation_degrees = Vector3(82.0, 0.0, 0.0)
		stall.add_child(tool)


## A stump table to gather round.
func _add_middle() -> void:
	var stump := StaticBody3D.new()
	stump.position = _map.on_ground(_map.market + Vector2(0.4, 0.0))
	add_child(stump)
	var shape := CollisionShape3D.new()
	var cylinder := CylinderShape3D.new()
	cylinder.radius = 0.7
	cylinder.height = 1.0
	shape.shape = cylinder
	stump.add_child(shape)
	GardenKit.part(stump, STUMP, GardenKit.Finish.JOINERY, Color.WHITE)
	stump.add_child(_flowers)
	var pot := Vector3(0.1, 0.44, 0.1)
	GardenKit.part(_flowers, POT, GardenKit.Finish.CLAY, Color.WHITE, pot, Vector3.ZERO, Vector3.ONE * POT_SIZE)
	GardenKit.part(_flowers, STUMP_POSY, GardenKit.Finish.BOTANICAL, Color.WHITE, pot, Vector3.ZERO,
		Vector3.ONE * POT_SIZE)

	var table := Node3D.new()
	stump.add_child(table)
	table.position.y = 0.45
	# Face the path into the green.
	var approach := _map.paths[2][-2] - _map.market
	table.rotation.y = atan2(approach.x, approach.y)
	_picnic["salad"] = GardenKit.part(table, preload("res://assets/models/market/picnic_salad.glb"),
		GardenKit.Finish.JOINERY, Color.WHITE, Vector3(-0.219, 0, 0.193))
	_picnic["soup"] = GardenKit.part(table, preload("res://assets/models/market/picnic_soup.glb"),
		GardenKit.Finish.JOINERY, Color.WHITE, Vector3(0.252, 0, 0.207))
	_picnic["jam"] = GardenKit.part(table, preload("res://assets/models/market/picnic_jam.glb"),
		GardenKit.Finish.JOINERY, Color.WHITE, Vector3(0.072, 0, -0.088))
	_picnic["posy"] = GardenKit.part(table, preload("res://assets/models/market/picnic_posy.glb"),
		GardenKit.Finish.JOINERY, Color.WHITE, Vector3(-0.236, 0, -0.265))


func _add_signpost(spot: Vector2) -> void:
	var post := StaticBody3D.new()
	post.position = _map.on_ground(spot)
	# Read by gnomes leaving the garden, and pointing along the path.
	var toward := _map.market - spot
	post.rotation.y = 0.0 if toward.y > 0.0 else PI
	var side := signf(toward.x * toward.y)
	add_child(post)
	# Both faces are finished. Turn the arrow without mirroring its lettering.
	GardenKit.part(post, ARROW, GardenKit.Finish.JOINERY, Color.WHITE, Vector3.ZERO,
		Vector3(0.0, 180.0 if side < 0.0 else 0.0, 0.0))
	for face: float in [-1.0, 1.0]:
		_write(post, "Market", Vector3(-0.074 * side, 1.2, face * 0.155),
			180.0 if face < 0.0 else 0.0, 0.003)
