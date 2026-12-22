class_name MarketGreen
extends Node3D
## The market at the end of the far path: four stalls, and the neighbors who keep them.

const WOOD := Palette.HONEY_OAK
const DARK_WOOD := Palette.DARK_OAK
const COUNTER := Vector3(2.7, 0.56, 0.8)
## What the neighbors stand on, so the counter does not hide them.
const STEP := 0.24
## From where you stand to the middle of the counter, and on to the neighbor behind it.
const TO_COUNTER := 1.2
const TO_NEIGHBOR := MapData.TO_NEIGHBOR - TO_COUNTER
const ROOF := 2.25
const NOTICE_DISTANCE := 7.0
const TURN_EASE := 4.0
const STRIPES := 6
const AWNINGS := {
	"bramble": Palette.TERRACOTTA, "pip": Color("8fae62"), "burdock": Palette.MUSTARD, "wren": Color("7f9fb8"),
}
const SIGNS := {"bramble": "Fruit & Flowers", "pip": "Seeds", "burdock": "Tools", "wren": "Weather"}
const LAMP_RANGE := 7.0

var _map: MapData
var _neighbors: Dictionary[String, GnomeModel] = {}
var _lamps: Array[OmniLight3D] = []
var _glass: ShaderMaterial
var _has_greeted: Dictionary[String, bool] = {}
## The stall whose neighbor has something to ask, marked by a small flag.
var _flags: Dictionary[String, Node3D] = {}


func build(map: MapData) -> void:
	_map = map
	_glass = Paint.toon(Color("f7dc9a")).duplicate()
	_glass.set_shader_parameter("glow", Palette.BUTTER)
	for id in _map.stalls:
		_add_stall(Neighbor.find(id))
	_add_middle()
	_add_signpost(MapData.point_of(map.land["market_sign"]))
	Session.garden_changed.connect(func(patch: Dictionary) -> void:
		if patch.has("market"):
			refresh())
	Session.garden_replaced.connect(refresh)
	refresh()


func refresh() -> void:
	for id in _flags:
		_flags[id].visible = Session.garden.market.requests.has(id)


func light_up(night: float) -> void:
	_glass.set_shader_parameter("glow_strength", night * 1.5)
	for lamp in _lamps:
		lamp.light_energy = night * 2.0
		lamp.visible = night > 0.01


## Neighbors turn to whoever is closest, and wave the first time they come by.
func greet(gnomes: Array[Vector3], delta: float) -> void:
	for id in _neighbors:
		var model := _neighbors[id]
		var stall := model.get_parent() as Node3D
		var nearest := NOTICE_DISTANCE
		var goal := 0.0
		for at in gnomes:
			var offset := stall.to_local(at) - model.position
			if offset.length() < nearest:
				nearest = offset.length()
				goal = clampf(atan2(-offset.x, -offset.z), -1.2, 1.2)
		var is_near := nearest < NOTICE_DISTANCE
		if is_near and not _has_greeted.get(id, false):
			model.wave()
			Sounds.speak(id, model.global_position + Vector3.UP)
		_has_greeted[id] = is_near
		model.rotation.y = lerp_angle(model.rotation.y, goal, 1.0 - exp(-TURN_EASE * delta))
		model.animate(delta, 0.0, 0.0)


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

	# Planks across the front, under a thick worn top.
	for i in 7:
		var x := (i - 3) * COUNTER.x / 7.0
		Paint.part(stall, Paint.rounded(Vector3(COUNTER.x / 7.0 - 0.02, COUNTER.y, 0.07), 0.15), WOOD.darkened(0.05 * (i % 3)),
			Vector3(x, COUNTER.y / 2.0, -COUNTER.z / 2.0))
	Paint.part(stall, Paint.box(Vector3(COUNTER.x, COUNTER.y - 0.08, COUNTER.z - 0.1)), DARK_WOOD, Vector3(0.0, COUNTER.y / 2.0 - 0.04, 0.0))
	Paint.part(stall, Paint.rounded(Vector3(COUNTER.x + 0.2, 0.09, COUNTER.z + 0.16), 0.15), WOOD.lightened(0.08), Vector3(0.0, COUNTER.y + 0.04, 0.0))
	for x: float in [-1.0, 1.0]:
		for z: float in [-0.42, 1.6]:
			var height := ROOF if z < 0.0 else ROOF + 0.45
			Paint.part(stall, Paint.tube(0.06, 0.05, height, 8), DARK_WOOD, Vector3(x * (COUNTER.x / 2.0 + 0.04), height / 2.0, z))
	_add_awning(stall, AWNINGS[neighbor.id])
	_add_sign(stall, SIGNS[neighbor.id])
	_add_lamp(stall, Vector3(COUNTER.x / 2.0 - 0.14, ROOF - 0.42, -0.55))
	match neighbor.trade:
		Neighbor.Trade.CROPS:
			_add_crates(stall)
		Neighbor.Trade.SEEDS:
			_add_packets(stall)
		Neighbor.Trade.TOOLS:
			_add_tools(stall)
		Neighbor.Trade.WEATHER:
			_add_instruments(stall)

	var model := GnomeModel.new()
	stall.add_child(model)
	model.dress(neighbor.look)
	model.position = Vector3(0.0, STEP, TO_NEIGHBOR)
	Paint.part(stall, Paint.box(Vector3(1.3, STEP, 0.7)), DARK_WOOD, Vector3(0.0, STEP / 2.0, TO_NEIGHBOR))
	_neighbors[neighbor.id] = model

	var flag := Node3D.new()
	flag.position = Vector3(-COUNTER.x / 2.0 - 0.04, ROOF + 0.1, -0.42)
	stall.add_child(flag)
	Paint.part(flag, Paint.tube(0.02, 0.02, 0.7, 6), DARK_WOOD, Vector3(0.0, 0.3, 0.0))
	var pennant := PrismMesh.new()
	pennant.size = Vector3(0.3, 0.46, 0.03)
	Paint.part(flag, pennant, Palette.BRICK_RED, Vector3(0.24, 0.48, 0.0), Vector3(0.0, 0.0, -90.0))
	_flags[neighbor.id] = flag


## Striped cloth, sloping down to a scalloped edge at the front.
func _add_awning(stall: Node3D, color: Color) -> void:
	var width := (COUNTER.x + 0.5) / STRIPES
	for i in STRIPES:
		var x := (i - (STRIPES - 1) / 2.0) * width
		var shade := color if i % 2 == 0 else Palette.CREAM
		Paint.part(stall, Paint.box(Vector3(width, 0.05, 2.75)), shade, Vector3(x, ROOF + 0.2, 0.52), Vector3(-10.5, 0.0, 0.0))
		Paint.part(stall, Paint.tube(width / 2.0, width / 2.0, 0.04, 16), shade, Vector3(x, ROOF - 0.07, -0.84), Vector3(90.0, 0.0, 0.0))


func _add_sign(stall: Node3D, text: String) -> void:
	Paint.part(stall, Paint.rounded(Vector3(2.0, 0.42, 0.06), 0.15), DARK_WOOD, Vector3(0.0, 0.3, -0.46))
	_write(stall, text, Vector3(0.0, 0.3, -0.5), 180.0, 0.0036)


func _write(parent: Node3D, text: String, at: Vector3, turn: float, size: float) -> void:
	var words := Label3D.new()
	words.text = text
	words.font = CozyTheme.FONT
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
	Paint.part(stall, Paint.tube(0.012, 0.012, 0.3, 5), DARK_WOOD, at + Vector3.UP * 0.28)
	Paint.part(stall, Paint.tube(0.16, 0.03, 0.1, 10), Palette.TIN, at + Vector3.UP * 0.13)
	Paint.part(stall, Paint.ball(0.1), Color.WHITE, at).material_override = _glass
	var lamp := OmniLight3D.new()
	lamp.position = at
	lamp.light_color = Palette.BUTTER
	lamp.omni_range = LAMP_RANGE
	lamp.omni_attenuation = 1.3
	stall.add_child(lamp)
	_lamps.append(lamp)


## Open crates at each end, with the middle left clear for talking, of whatever the season's plants give.
func _add_crates(stall: Node3D) -> void:
	for i in 2:
		var crate := Node3D.new()
		crate.position = Vector3(-0.94 + i * 1.88, COUNTER.y + 0.09, -0.08)
		crate.rotation.x = -0.22
		stall.add_child(crate)
		Paint.part(crate, Paint.box(Vector3(0.68, 0.16, 0.5)), WOOD.darkened(0.12), Vector3(0.0, 0.09, 0.0))
		for z: float in [-0.25, 0.25]:
			Paint.part(crate, Paint.box(Vector3(0.7, 0.2, 0.03)), WOOD, Vector3(0.0, 0.11, z))
		var species := Species.find(["tomato", "marigold"][i])
		for j in 12:
			var at := Vector3((j % 4 - 1.5) * 0.155, 0.2 + 0.02 * (j % 3), (j / 4 - 1) * 0.15)
			Paint.part(crate, Paint.ball(0.085), species.color.lightened(0.06 * (j % 2)), at)
			if species.picture == "fruit":
				Paint.part(crate, Paint.tube(0.03, 0.005, 0.07, 5), Color("6d9450"), at + Vector3.UP * 0.09)


func _add_packets(stall: Node3D) -> void:
	for i in 8:
		var species := Species.all()[i % Species.all().size()]
		var side := -1.0 if i % 4 < 2 else 1.0
		var packet := Node3D.new()
		packet.position = Vector3(side * (0.68 + (i % 2) * 0.36), COUNTER.y + 0.25 + 0.08 * (i / 4), -0.18 + 0.26 * (i / 4))
		packet.rotation_degrees = Vector3(-14.0, 0.0, (i * 37 % 9) - 4.0)
		stall.add_child(packet)
		Paint.part(packet, Paint.box(Vector3(0.26, 0.36, 0.03)), Palette.CREAM)
		Paint.part(packet, Paint.box(Vector3(0.262, 0.07, 0.034)), Color("6d9450"), Vector3(0.0, 0.15, 0.0))
		Paint.part(packet, Paint.ball(0.075), species.color, Vector3(0.0, -0.02, -0.02), Vector3.ZERO, Vector3(1.0, 1.0, 0.4))
	for side: float in [-1.0, 1.0]:
		Paint.part(stall, Paint.box(Vector3(0.8, 0.1, 0.5)), DARK_WOOD, Vector3(side * 0.86, COUNTER.y + 0.12, 0.05))


func _add_tools(stall: Node3D) -> void:
	for i in 3:
		var tool := ToolModel.create([Garden.Tool.TROWEL, Garden.Tool.SHEARS, Garden.Tool.CAN][i])
		tool.position = Vector3([-1.0, -0.6, 0.95][i], COUNTER.y + (0.4 if i == 2 else 0.13), 0.1)
		tool.rotation_degrees.y = [70.0, 20.0, 60.0][i]
		stall.add_child(tool)
	# Long handles lean on the back rail.
	Paint.part(stall, Paint.box(Vector3(COUNTER.x, 0.07, 0.07)), DARK_WOOD, Vector3(0.0, 1.35, 1.6))
	for i in 3:
		var tool := ToolModel.create(Garden.Tool.SHOVEL if i != 1 else Garden.Tool.HOE)
		tool.position = Vector3(-0.85 + i * 0.85, 0.5, 1.4)
		tool.rotation_degrees = Vector3(82.0, 0.0, 0.0)
		stall.add_child(tool)


## A barometer, a rain jar and a weather vane on the roof.
func _add_instruments(stall: Node3D) -> void:
	var top := COUNTER.y + 0.09
	Paint.part(stall, Paint.rounded(Vector3(0.44, 0.6, 0.1), 0.3), DARK_WOOD, Vector3(-0.95, top + 0.28, 0.0), Vector3(-8.0, 0.0, 0.0))
	Paint.part(stall, Paint.tube(0.16, 0.16, 0.05, 20), Palette.CREAM, Vector3(-0.95, top + 0.34, -0.06), Vector3(82.0, 0.0, 0.0))
	Paint.part(stall, Paint.box(Vector3(0.02, 0.13, 0.02)), Palette.BRICK_RED, Vector3(-0.93, top + 0.37, -0.1), Vector3(-8.0, 0.0, -35.0))
	Paint.part(stall, Paint.tube(0.1, 0.12, 0.36, 14), Palette.WASHED_BLUE, Vector3(0.68, top + 0.18, 0.1))
	Paint.part(stall, Paint.tube(0.13, 0.13, 0.03, 14), Palette.TIN, Vector3(0.68, top + 0.37, 0.1))
	for i in 3:
		Paint.part(stall, Paint.rounded(Vector3(0.42, 0.06, 0.3), 0.15), [Palette.MULBERRY, Palette.SLATE_BLUE, Palette.MOSS][i],
			Vector3(1.05, top + 0.03 + i * 0.065, 0.0), Vector3(0.0, 12.0 * i - 10.0, 0.0))
	var vane := Vector3(0.0, ROOF + 0.5, 0.6)
	Paint.part(stall, Paint.tube(0.02, 0.02, 0.8, 6), DARK_WOOD, vane + Vector3.UP * 0.2)
	Paint.part(stall, Paint.box(Vector3(0.8, 0.04, 0.04)), Palette.TIN, vane + Vector3.UP * 0.5)
	Paint.part(stall, Paint.tube(0.12, 0.0, 0.2, 4), Palette.TIN, vane + Vector3(0.45, 0.5, 0.0), Vector3(0.0, 0.0, -90.0))
	Paint.part(stall, Paint.box(Vector3(0.18, 0.2, 0.03)), Palette.TIN, vane + Vector3(-0.4, 0.5, 0.0))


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
	Paint.part(stump, Paint.lathe([Vector2(0.85, -0.05), Vector2(0.66, 0.12), Vector2(0.62, 0.42), Vector2(0.0, 0.42)], 18), Foliage.BARK)
	for i in 3:
		Paint.part(stump, Paint.tube(0.56 - 0.17 * i, 0.56 - 0.17 * i, 0.02, 20), WOOD.lightened(0.1 + 0.08 * (i % 2)), Vector3(0.0, 0.43 + 0.004 * i, 0.0))
	Paint.part(stump, Paint.tube(0.12, 0.14, 0.2, 14), Palette.TERRACOTTA, Vector3(0.1, 0.54, 0.1))
	for i in 7:
		var out := Vector3(cos(i * 2.4), 0.0, sin(i * 2.4)) * 0.1 * sqrt(i / 2.0)
		Paint.part(stump, Paint.ball(0.075), [Palette.BUTTER, Palette.CREAM, Palette.BLOSSOM][i % 3], Vector3(0.1, 0.74, 0.1) + out)


func _add_signpost(spot: Vector2) -> void:
	var post := StaticBody3D.new()
	post.position = _map.on_ground(spot)
	# Read by gnomes leaving the garden, and pointing along the path.
	var toward := _map.market - spot
	post.rotation.y = 0.0 if toward.y > 0.0 else PI
	var side := signf(toward.x * toward.y)
	add_child(post)
	Paint.part(post, Paint.tube(0.07, 0.06, 1.5, 8), DARK_WOOD, Vector3(0.0, 0.7, 0.05))
	var board := Vector3(-0.1 * side, 1.2, -0.04)
	Paint.part(post, Paint.box(Vector3(1.1, 0.4, 0.08)), WOOD, board)
	Paint.part(post, Paint.tube(0.2, 0.0, 0.26, 4), WOOD, board + Vector3(0.66 * side, 0.0, 0.0), Vector3(0.0, 0.0, -90.0 * side), Vector3(1.0, 1.0, 0.28))
	_write(post, "Market", board + Vector3(0.0, 0.0, -0.05), 180.0, 0.003)
