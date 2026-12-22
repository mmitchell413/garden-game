class_name PieceModel
extends RefCounted
## The look of everything that can be built, except soil and the paths that the ground shader
## paints. Models are centered on their area, with their foot at the origin.

const BOARD := 0.16
const CEDAR := Color("a8714a")
const STEEL := Color("aeb9b8")
const HOSE_COLOR := Color("5b8a6a")
const TWINE := Color("d8c08c")
const HOSE_RADIUS := 0.05
## Covers stand at least this high, and higher over tall plants.
const LOWEST_COVER := 2.6
const SUPPORT_HEIGHTS: Dictionary[String, float] = {"trellis": 4.1, "stake": 8.0, "cage": 6.6, "flower_net": 2.2}
const ARCH_STEPS := 12
const CLOTHS := {
	"hail_net": Color(0.93, 0.95, 0.93, 0.55), "frost_cloth": Color(0.97, 0.97, 1.0, 0.5),
	"shade_cloth": Color(0.24, 0.33, 0.27, 0.6), "glasshouse": Color(0.86, 0.95, 0.97, 0.2),
}
const CLOTH_SHADER := preload("res://shaders/cloth.gdshader")

static var _cache: Dictionary[String, ArrayMesh] = {}


## "top" is how high a cover stands above the lawn. "joins" lists the sides a hose runs on to.
static func create(kind: PieceKind, size: Vector2i, top := LOWEST_COVER, joins: Array[Vector2i] = []) -> Node3D:
	var model := Node3D.new()
	var key := "%s %s %.1f %s" % [kind.id, size, top, joins]
	if not _cache.has(key):
		_cache[key] = _draw(kind, size, top, joins)
	var visual := MeshInstance3D.new()
	visual.mesh = _cache[key]
	if kind.id in ["basic_bed", "raised_bed"]:
		visual.set_instance_shader_parameter("wood_half", Vector2(size) * MapData.SQUARE * 0.5)
	# Tall parts thin out while building, so they never hide the plan.
	visual.set_instance_shader_parameter("thins_out", 1.0)
	model.add_child(visual)
	if kind.layer == PieceKind.Layer.COVER:
		model.add_child(_make_cloth(kind, Vector2(size) * MapData.SQUARE / 2.0, top))
	return model


static func _draw(kind: PieceKind, size: Vector2i, top: float, joins: Array[Vector2i]) -> ArrayMesh:
	var root := Node3D.new()
	var half := Vector2(size) * MapData.SQUARE / 2.0
	match kind.id:
		"basic_bed":
			_add_planks(root, half, kind.rim, 2, Palette.HONEY_OAK, Palette.DARK_OAK)
		"raised_bed":
			_add_planks(root, half, kind.rim, 3, CEDAR, CEDAR.darkened(0.25))
		"metal_bed":
			_add_steel(root, half, kind.rim)
		"pond":
			_add_pond_edge(root, half)
		"flower_net":
			_add_flower_net(root)
		"glasshouse":
			_add_glasshouse(root, half, size, top)
		"stones":
			_add_stones(root)
		"tap":
			_add_tap(root)
			_add_hose(root, joins)
		"hose":
			_add_hose(root, joins if not joins.is_empty() else [Vector2i.LEFT, Vector2i.RIGHT] as Array[Vector2i])
		"sprinkler":
			_add_sprinkler(root)
			_add_hose(root, joins)
		"trellis":
			_add_trellis(root)
		"stake":
			_add_stake(root)
		"cage":
			_add_cage(root)
		_:
			if kind.layer == PieceKind.Layer.COVER:
				_add_hoops(root, half, size, top)
	var mesh := Paint.fused(root)
	root.free()
	return mesh


static func _add_planks(root: Node3D, half: Vector2, rim: float, layers: int, color: Color, post: Color) -> void:
	var edge := half + Vector2.ONE * BOARD / 2.0
	var thickness := rim / layers
	for side: float in [-1.0, 1.0]:
		for layer in layers:
			var height := thickness * (layer + 0.5)
			var tone := color.darkened(0.08 * ((layer + 1) % 2))
			var board := GardenKit.mesh(GardenKit.BOARD)
			var turn := 180.0 * (layer % 2)
			Paint.part(root, board, tone, Vector3(0, height, edge.y * side),
				Vector3(0, turn, 0), Vector3(edge.x * 2.0, thickness * 1.09, BOARD))
			Paint.part(root, board, tone, Vector3(edge.x * side, height, 0),
				Vector3(0, turn + 90, 0), Vector3(edge.y * 2.0, thickness * 1.09, BOARD))
		for end: float in [-1.0, 1.0]:
			var turn := rad_to_deg(atan2(side, end)) - 45.0 + 3.0 * side
			Paint.part(root, GardenKit.mesh(GardenKit.POST), post.lightened(0.12),
				Vector3(edge.x * side, (rim + 0.1) / 2.0, edge.y * end),
				Vector3(0, turn, 0), Vector3(0.32, rim + 0.16, 0.32))


## Corrugated sheet with a rolled top edge and rounded corners.
static func _add_steel(root: Node3D, half: Vector2, rim: float) -> void:
	const RIB := 0.2
	var edge := half + Vector2.ONE * BOARD / 2.0
	var rib := Paint.tube(0.07, 0.07, rim, 8)
	for side: float in [-1.0, 1.0]:
		Paint.part(root, Paint.box(Vector3(edge.x * 2.0, rim, 0.06)), STEEL, Vector3(0.0, rim / 2.0, edge.y * side))
		Paint.part(root, Paint.box(Vector3(0.06, rim, edge.y * 2.0)), STEEL, Vector3(edge.x * side, rim / 2.0, 0.0))
		for i in roundi(edge.x * 2.0 / RIB) + 1:
			Paint.part(root, rib, STEEL.darkened(0.06), Vector3(-edge.x + i * edge.x * 2.0 / roundi(edge.x * 2.0 / RIB), rim / 2.0, edge.y * side))
		for i in roundi(edge.y * 2.0 / RIB) + 1:
			Paint.part(root, rib, STEEL.darkened(0.06), Vector3(edge.x * side, rim / 2.0, -edge.y + i * edge.y * 2.0 / roundi(edge.y * 2.0 / RIB)))
		var roll := STEEL.lightened(0.2)
		Paint.part(root, Paint.tube(0.075, 0.075, edge.x * 2.0, 10), roll, Vector3(0.0, rim, edge.y * side), Vector3(0.0, 0.0, 90.0))
		Paint.part(root, Paint.tube(0.075, 0.075, edge.y * 2.0, 10), roll, Vector3(edge.x * side, rim, 0.0), Vector3(90.0, 0.0, 0.0))
		for end: float in [-1.0, 1.0]:
			Paint.part(root, Paint.tube(0.13, 0.13, rim + 0.06, 14), STEEL.darkened(0.12), Vector3(edge.x * side, (rim + 0.06) / 2.0, edge.y * end))


## Rounded stones all the way around the water.
static func _add_pond_edge(root: Node3D, half: Vector2) -> void:
	const STONE := 0.62
	var stone := Paint.ball(0.5)
	var edge := half + Vector2.ONE * 0.12
	for along: Array in [[Vector2(-edge.x, -edge.y), Vector2(edge.x, -edge.y)], [Vector2(edge.x, -edge.y), Vector2(edge.x, edge.y)],
			[Vector2(edge.x, edge.y), Vector2(-edge.x, edge.y)], [Vector2(-edge.x, edge.y), Vector2(-edge.x, -edge.y)]]:
		var from: Vector2 = along[0]
		var to: Vector2 = along[1]
		var count := roundi(from.distance_to(to) / STONE)
		for i in count:
			var at := from.lerp(to, (i + 0.5 * float(i > 0)) / count)
			var tone := Palette.FIELD_STONE.lightened(0.05 * (i * 7 % 4)) if i % 3 else Palette.FIELD_STONE.darkened(0.08)
			Paint.part(root, stone, tone, Vector3(at.x, 0.2, at.y), Vector3(0.0, i * 47.0, 0.0), Vector3(0.78, 0.66 + 0.1 * (i % 3), 0.62))


## Wide mesh stretched between four canes, for flowers to grow up through.
static func _add_flower_net(root: Node3D) -> void:
	const TOP := SUPPORT_HEIGHTS["flower_net"]
	var half := MapData.SQUARE / 2.0 - 0.05
	for x: float in [-half, half]:
		for z: float in [-half, half]:
			Paint.part(root, Paint.tube(0.04, 0.035, TOP, 7), Palette.HONEY_OAK, Vector3(x, TOP / 2.0, z))
	for level: float in [1.1, 1.95]:
		for i in 5:
			var across := lerpf(-half, half, i / 4.0)
			Paint.part(root, Paint.tube(0.014, 0.014, half * 2.0, 5), TWINE, Vector3(0.0, level, across), Vector3(0.0, 0.0, 90.0))
			Paint.part(root, Paint.tube(0.014, 0.014, half * 2.0, 5), TWINE, Vector3(across, level, 0.0), Vector3(90.0, 0.0, 0.0))


## A white frame with a pitched roof, and a little stove pipe at one end.
static func _add_glasshouse(root: Node3D, half: Vector2, size: Vector2i, top: float) -> void:
	var white := Palette.CREAM
	var eave := glass_eave(top)
	var edge := half + Vector2.ONE * 0.16
	var bays := maxi(size.x, 1)
	for i in bays + 1:
		var x := lerpf(-edge.x, edge.x, float(i) / bays)
		for side: float in [-1.0, 1.0]:
			Paint.part(root, Paint.box(Vector3(0.09, eave, 0.09)), white, Vector3(x, eave / 2.0, edge.y * side))
			var slope := Vector2(edge.y, top - eave)
			Paint.part(root, Paint.box(Vector3(0.08, 0.08, slope.length())), white, Vector3(x, (eave + top) / 2.0, edge.y * side / 2.0),
				Vector3(rad_to_deg(atan2(slope.y, slope.x)) * side, 0.0, 0.0))
	for level: float in [0.08, eave * 0.5, eave]:
		for side: float in [-1.0, 1.0]:
			Paint.part(root, Paint.box(Vector3(edge.x * 2.0, 0.08, 0.08)), white, Vector3(0.0, level, edge.y * side))
			Paint.part(root, Paint.box(Vector3(0.08, 0.08, edge.y * 2.0)), white, Vector3(edge.x * side, level, 0.0))
	Paint.part(root, Paint.box(Vector3(edge.x * 2.0 + 0.2, 0.12, 0.14)), white, Vector3(0.0, top, 0.0))
	Paint.part(root, Paint.rounded(Vector3(0.5, 0.6, 0.44), 0.2), Palette.BARK_INK.lightened(0.12), Vector3(edge.x + 0.3, 0.32, 0.0))
	Paint.part(root, Paint.box(Vector3(0.04, 0.2, 0.22)), Color("f0a040"), Vector3(edge.x + 0.56, 0.3, 0.0))
	Paint.part(root, Paint.tube(0.08, 0.08, 2.0, 8), Palette.BARK_INK.lightened(0.12), Vector3(edge.x + 0.3, 1.5, 0.0))


## How high the walls of a glasshouse stand before the roof begins.
static func glass_eave(top: float) -> float:
	return top * 0.72


## The panes of a glasshouse: four walls, two gables and a roof.
static func _make_glass(half: Vector2, top: float) -> MeshInstance3D:
	var edge := half + Vector2.ONE * 0.16
	var eave := glass_eave(top)
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var faces: Array[PackedVector3Array] = []
	for side: float in [-1.0, 1.0]:
		var z := edge.y * side
		var x := edge.x * side
		faces.append([Vector3(-edge.x, 0.0, z), Vector3(edge.x, 0.0, z), Vector3(edge.x, eave, z), Vector3(-edge.x, eave, z)])
		faces.append([Vector3(-edge.x, eave, z), Vector3(edge.x, eave, z), Vector3(edge.x, top, 0.0), Vector3(-edge.x, top, 0.0)])
		faces.append([Vector3(x, 0.0, -edge.y), Vector3(x, 0.0, edge.y), Vector3(x, eave, edge.y), Vector3(x, eave, -edge.y)])
		faces.append([Vector3(x, eave, -edge.y), Vector3(x, eave, edge.y), Vector3(x, top, 0.0)])
	for face in faces:
		surface.set_normal((face[1] - face[0]).cross(face[2] - face[0]).normalized())
		for i in range(1, face.size() - 1):
			for corner: int in [0, i, i + 1]:
				surface.set_uv(Vector2(face[corner].x + face[corner].z, face[corner].y))
				surface.add_vertex(face[corner])
	var glass := MeshInstance3D.new()
	glass.mesh = surface.commit()
	return glass


static func _add_stones(root: Node3D) -> void:
	var slab := Paint.lathe([Vector2(0.5, -0.08), Vector2(0.5, 0.03), Vector2(0.43, 0.07), Vector2(0.0, 0.08)], 9)
	for spot: Array in [[Vector3(-0.3, 0.0, -0.32), 0.86, 20.0], [Vector3(0.36, 0.0, 0.02), 0.72, 95.0], [Vector3(-0.28, 0.0, 0.42), 0.68, 200.0]]:
		Paint.part(root, slab, Palette.FIELD_STONE.lightened(0.06), spot[0], Vector3(0.0, spot[2], 0.0), Vector3(spot[1], 1.0, spot[1] * 0.86))


static func _add_tap(root: Node3D) -> void:
	Paint.part(root, Paint.rounded(Vector3(0.26, 1.15, 0.26), 0.2), Palette.DARK_OAK, Vector3(0.0, 0.55, 0.0))
	Paint.part(root, Paint.rounded(Vector3(0.34, 0.09, 0.34), 0.3), Palette.HONEY_OAK, Vector3(0.0, 1.14, 0.0))
	var brass := Palette.MUSTARD.darkened(0.1)
	Paint.part(root, Paint.tube(0.05, 0.05, 0.28, 10), brass, Vector3(0.0, 0.86, 0.22), Vector3(90.0, 0.0, 0.0))
	Paint.part(root, Paint.tube(0.06, 0.05, 0.16, 10), brass, Vector3(0.0, 0.8, 0.36))
	Paint.part(root, Paint.tube(0.025, 0.025, 0.12, 8), brass, Vector3(0.0, 0.95, 0.24))
	for turn: float in [0.0, 90.0]:
		Paint.part(root, Paint.rounded(Vector3(0.26, 0.05, 0.06), 0.5), Palette.BRICK_RED, Vector3(0.0, 1.02, 0.24), Vector3(0.0, turn, 0.0))
	# The hose hangs from the spout to the ground.
	Paint.part(root, Paint.tube(HOSE_RADIUS, HOSE_RADIUS, 0.74, 8), HOSE_COLOR, Vector3(0.0, 0.38, 0.36))
	Paint.part(root, Paint.tube(HOSE_RADIUS, HOSE_RADIUS, 0.4, 8), HOSE_COLOR, Vector3(0.0, HOSE_RADIUS, 0.18), Vector3(90.0, 0.0, 0.0))


static func _add_hose(root: Node3D, joins: Array[Vector2i]) -> void:
	Paint.part(root, Paint.ball(HOSE_RADIUS), HOSE_COLOR, Vector3(0.0, HOSE_RADIUS, 0.0))
	var half := MapData.SQUARE / 2.0
	for side in joins:
		var out := Vector3(side.x, 0.0, side.y)
		# A gentle wiggle that still meets the next length in the middle of its side.
		var across := Vector3(out.z, 0.0, -out.x) * 0.09
		var points: Array[Vector3] = [Vector3.ZERO, out * half * 0.35 + across, out * half * 0.7 + across * 0.6, out * half]
		for i in 3:
			var span := points[i + 1] - points[i]
			var middle := (points[i] + points[i + 1]) / 2.0 + Vector3.UP * HOSE_RADIUS
			Paint.part(root, Paint.tube(HOSE_RADIUS, HOSE_RADIUS, span.length() + 0.03, 8), HOSE_COLOR, middle,
				Vector3(90.0, rad_to_deg(atan2(span.x, span.z)), 0.0))


static func _add_sprinkler(root: Node3D) -> void:
	Paint.part(root, Paint.tube(0.26, 0.2, 0.07, 16), Palette.SLATE_BLUE, Vector3(0.0, 0.08, 0.0))
	Paint.part(root, Paint.tube(0.05, 0.05, 0.5, 10), Palette.MUSTARD.darkened(0.1), Vector3(0.0, 0.34, 0.0))
	Paint.part(root, Paint.rounded(Vector3(0.6, 0.07, 0.07), 0.4), Palette.MUSTARD, Vector3(0.0, 0.6, 0.0), Vector3(0.0, 35.0, 0.0))
	Paint.part(root, Paint.ball(0.08), Palette.MUSTARD, Vector3(0.0, 0.62, 0.0))


## Two rows of twine, one for each row of plants in the square.
static func _add_trellis(root: Node3D) -> void:
	const TOP := SUPPORT_HEIGHTS["trellis"]
	var half := MapData.SQUARE / 2.0
	for z: float in [-MapData.SLOT / 2.0, MapData.SLOT / 2.0]:
		for x: float in [-half + 0.06, half - 0.06]:
			Paint.part(root, Paint.tube(0.05, 0.04, TOP, 7), Palette.DARK_OAK, Vector3(x, TOP / 2.0, z))
		for level: float in [0.5, 1.4, 2.3, 3.2]:
			Paint.part(root, Paint.tube(0.014, 0.014, half * 2.0 - 0.1, 5), TWINE, Vector3(0.0, level, z), Vector3(0.0, 0.0, 90.0))
		Paint.part(root, Paint.tube(0.045, 0.045, half * 2.0, 7), Palette.DARK_OAK, Vector3(0.0, TOP - 0.05, z), Vector3(0.0, 0.0, 90.0))
		for i in 3:
			Paint.part(root, Paint.tube(0.012, 0.012, TOP - 0.5, 5), TWINE, Vector3(-half + (i + 1) * half / 2.0, TOP / 2.0 + 0.2, z))


static func _add_stake(root: Node3D) -> void:
	Paint.part(root, Paint.tube(0.09, 0.075, 8.0, 9), Palette.HONEY_OAK, Vector3(0.24, 4.0, 0.1))
	for i in 4:
		Paint.part(root, Paint.tube(0.1, 0.1, 0.1, 9), TWINE, Vector3(0.24, 1.4 + i * 1.7, 0.1))


static func _add_cage(root: Node3D) -> void:
	const TOP := SUPPORT_HEIGHTS["cage"]
	const SIDES := 12
	var wire := Color("a9a58f")
	for i in 6:
		var out := Vector3(cos(TAU * i / 6.0), 0.0, sin(TAU * i / 6.0))
		var post := Paint.part(root, Paint.tube(0.026, 0.026, TOP, 6), wire, out * 1.05 + Vector3.UP * TOP / 2.0)
		post.rotation = Vector3(out.z * 0.03, 0.0, -out.x * 0.03)
	for level: float in [0.9, 2.3, 3.7, 5.1, 6.5]:
		var radius := 0.95 + level * 0.03
		for i in SIDES:
			var angle := TAU * (i + 0.5) / SIDES
			Paint.part(root, Paint.tube(0.02, 0.02, TAU * radius / SIDES + 0.03, 5), wire,
				Vector3(cos(angle) * radius, level, sin(angle) * radius), Vector3(90.0, -rad_to_deg(angle), 0.0))


## Arched poles across the bed, one for every other square.
static func _add_hoops(root: Node3D, half: Vector2, size: Vector2i, top: float) -> void:
	var count := maxi(2, size.x / 2 + 1)
	for i in count:
		var x := lerpf(-half.x, half.x, float(i) / (count - 1))
		for step in ARCH_STEPS:
			var from := arch_point(float(step) / ARCH_STEPS, half.y, top)
			var to := arch_point(float(step + 1) / ARCH_STEPS, half.y, top)
			var span := to - from
			Paint.part(root, Paint.tube(0.04, 0.04, span.length() + 0.04, 7), Palette.LINEN.darkened(0.12),
				Vector3(x, (from.y + to.y) / 2.0, (from.x + to.x) / 2.0), Vector3(rad_to_deg(atan2(span.x, span.y)), 0.0, 0.0))


## A point on the arch from one side of a bed (0) over the top to the other (1): x is across
## the bed and y is up. The sides rise straight before they curve over.
static func arch_point(share: float, half_width: float, top: float) -> Vector2:
	var angle := PI * share
	var bulge := pow(sin(angle), 0.55)
	return Vector2(-cos(angle) * (half_width + 0.1), bulge * top)


static func _make_cloth(kind: PieceKind, half: Vector2, top: float) -> MeshInstance3D:
	var cloth := _make_glass(half, top) if kind.is_heated() else _make_hoop_cloth(half, top)
	var material := ShaderMaterial.new()
	material.shader = CLOTH_SHADER
	material.set_shader_parameter("color", CLOTHS[kind.id])
	material.set_shader_parameter("is_net", kind.id in ["hail_net", "shade_cloth"])
	cloth.material_override = material
	cloth.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return cloth


static func _make_hoop_cloth(half: Vector2, top: float) -> MeshInstance3D:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var length := half.x * 2.0
	var along := 0.0
	for step in ARCH_STEPS:
		var from := arch_point(float(step) / ARCH_STEPS, half.y + 0.02, top + 0.04)
		var to := arch_point(float(step + 1) / ARCH_STEPS, half.y + 0.02, top + 0.04)
		var next := along + from.distance_to(to)
		var normal := Vector3(0.0, to.x - from.x, -(to.y - from.y)).normalized()
		var corners: Array[Vector3] = [Vector3(-half.x, from.y, from.x), Vector3(half.x, from.y, from.x), Vector3(-half.x, to.y, to.x), Vector3(half.x, to.y, to.x)]
		var uvs: Array[Vector2] = [Vector2(0.0, along), Vector2(length, along), Vector2(0.0, next), Vector2(length, next)]
		for corner: int in [0, 1, 2, 1, 3, 2]:
			surface.set_normal(normal)
			surface.set_uv(uvs[corner])
			surface.add_vertex(corners[corner])
		along = next
	var cloth := MeshInstance3D.new()
	cloth.mesh = surface.commit()
	return cloth
