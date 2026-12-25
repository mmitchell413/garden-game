class_name PlantMesh
extends RefCounted
## Collects leaves, stems, fruit and petals into one mesh for shaders/plant.gdshader, which
## explains what the color alpha and UVs mean.

## Stripes around a fruit, the grid of kernels around and up an ear, and the share of odd ones in 100.
const STRIPES := 5
const KERNELS := Vector2(14.0, 9.0)
const SPECKLED := 42
const BUD := preload("res://assets/models/crops/bud.glb")
const DISC := preload("res://assets/models/crops/disc.glb")
const POMPOM := preload("res://assets/models/crops/pompom.glb")
const FLORETS := preload("res://assets/models/crops/florets.glb")
const ROSETTE := preload("res://assets/models/crops/rosette.glb")
const POSY := preload("res://assets/models/crops/posy.glb")
const RIGID := 0.0
const LEAFY := 1.0
## Petals let light through as leaves do, but never yellow.
const PETAL := 0.1

static var _parts: Dictionary[PackedScene, Array] = {}
static var _seeded: Dictionary[PackedScene, PackedByteArray] = {}

var _blade: Array
var _growth: float
var _vertices := PackedVector3Array()
var _normals := PackedVector3Array()
var _colors := PackedColorArray()
var _uvs := PackedVector2Array()
var _veins := PackedVector2Array()
var _indices := PackedInt32Array()
var _distant := PackedInt32Array()
var _copied := 0
static var _coarse_blades: Dictionary[PackedScene, PackedInt32Array] = {}
var _coarse := PackedInt32Array()


func foliage(species_id: String, growth: float) -> void:
	_growth = growth
	var scene := crop_scene(species_id + "_leaf")
	_blade = part_arrays(scene)
	if _blade[Mesh.ARRAY_TEX_UV] != null:
		if not _coarse_blades.has(scene):
			# Imported vertices can be reordered. Recover the grid along the midrib.
			var coords: PackedVector2Array = _blade[Mesh.ARRAY_TEX_UV]
			var order := range(coords.size())
			order.sort_custom(func(a: int, b: int) -> bool: return coords[a] < coords[b])
			var columns := 1
			while columns < order.size() and coords[order[columns]].x == coords[order[0]].x:
				columns += 1
			_coarse_blades[scene] = _reduced_grid(order, 0, columns)
		_coarse = _coarse_blades[scene]


# Keep both margins and the midrib, halving the rows in the distance.
static func _reduced_grid(order: Array, offset: int, columns := 7) -> PackedInt32Array:
	var result := PackedInt32Array()
	var end := order.size() - columns
	# Three samples suffice for a narrow blade. The fan also needs its lobes.
	var step := 2 if columns > 13 else 3
	for row in range(0, end, 2 * columns):
		var next := mini(row + 2 * columns, end)
		for col in range(0, columns - 1, step):
			var a := row + col
			var b := next + col
			for index: int in [a, b, a + step, a + step, b, b + step]:
				result.append(offset + order[index])
	return result


func _replace_lod(start: int, simplified: PackedInt32Array, offset: int) -> void:
	_distant.append_array(_indices.slice(_copied, start))
	for index in simplified:
		_distant.append(offset + index)
	_copied = _indices.size()


static func crop_scene(id: String) -> PackedScene:
	return load("res://assets/models/crops/%s.glb" % id)


static func part_arrays(scene: PackedScene) -> Array:
	if not _parts.has(scene):
		_parts[scene] = GardenKit.mesh(scene).surface_get_arrays(0)
	return _parts[scene]


func finish(material: Material) -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _vertices
	arrays[Mesh.ARRAY_NORMAL] = _normals
	arrays[Mesh.ARRAY_COLOR] = _colors
	arrays[Mesh.ARRAY_TEX_UV] = _uvs
	# UV2 is reserved for leaf coordinates. Other parts keep a zero sentinel.
	_veins.resize(_vertices.size())
	arrays[Mesh.ARRAY_TEX_UV2] = _veins
	arrays[Mesh.ARRAY_INDEX] = _indices
	var mesh := ArrayMesh.new()
	var lods := {}
	if _copied > 0:
		_distant.append_array(_indices.slice(_copied))
		lods[0.013] = _distant
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], lods)
	mesh.surface_set_material(0, material)
	return mesh


## Imported blades have a unit midrib along +X. Bend that midrib into an
## arc, keeping its length and the sculpted cross section at every row.
func blade(base: Vector3, heading: float, rise: float, fall: float, length: float,
		width: float, color: Color, flop := 0.0, vein := color.lightened(0.21), sway := 0.4) -> void:
	var points: PackedVector3Array = _blade[Mesh.ARRAY_VERTEX]
	if _blade[Mesh.ARRAY_TEX_UV] != null:
		_veins.resize(_vertices.size())
		_veins.append_array(_blade[Mesh.ARRAY_TEX_UV])
	var normals: PackedVector3Array = _blade[Mesh.ARRAY_NORMAL]
	var colors: PackedColorArray = _blade[Mesh.ARRAY_COLOR]
	var first := _vertices.size()
	var out := Vector3(cos(heading), 0, sin(heading))
	var side := Vector3(-out.z, 0, out.x)
	var bend := fall - rise
	# Roll each fan progressively around its midrib, carrying its normals with it.
	var twist := 0.46 * sin(heading * 3.0 + length * 7.0)
	# Broad blades turn sideways towards gaps. Keep the root fixed and
	# carry the tangents with the curve, including on the reduced mesh.
	var sweep := 0.15 * sin(heading * 1.71 + length * 8.3) * smoothstep(0.09, 0.42, width)
	var start := out * sin(rise) - Vector3.UP * cos(rise)
	var girth := width * lerpf(0.63, 1.0, smoothstep(0.0, 0.55, _growth))
	for i in points.size():
		var p := points[i]
		var t := p.x
		var angle := rise + t * bend
		var along := out * cos(angle) + Vector3.UP * sin(angle)
		var up := Vector3.UP * cos(angle) - out * sin(angle)
		var arc := along * t if absf(bend) < 0.001 else (-up - start) / bend
		var n := normals[i]
		var roll := twist * t * t
		var across := side * cos(roll) + up * sin(roll)
		var face := up * cos(roll) - side * sin(roll)
		var section := face * p.y + across * p.z
		_vertices.append(base + arc * length + section * girth + side * (length * sweep * t * t))
		# Inverse transpose of the bent, twisting cross section. Its outer
		# edge travels farther than its inner edge as the blade curves.
		var run := length - bend * girth * section.dot(up)
		var turn := 2.0 * twist * t * (n.y * p.z - n.z * p.y)
		var cross_normal := face * n.y + across * n.z
		var slope := ((n.x - turn) * girth - 2.0 * t * sweep * length * cross_normal.dot(side)) / maxf(run, 0.12 * length + 0.0001)
		_normals.append((along * slope + cross_normal).normalized())
		var wash := colors[i]
		var tint := color.lerp(vein, 0.59) if wash.b < wash.r * 0.84 else color
		_colors.append(Color(tint * wash * 1.13, LEAFY))
		_uvs.append(Vector2(flop + t * t * length, sway * (0.3 + t)))
	var start_index := _indices.size()
	for index: int in _blade[Mesh.ARRAY_INDEX]:
		_indices.append(first + index)
	if not _coarse.is_empty():
		_replace_lod(start_index, _coarse, first)


## A leaf that arches from one steepness to another (radians above level) as it grows out
## along "heading" (an angle around the plant). Each width is a share of the leaf's widest
## point, spaced evenly from base to tip.
##
## Options: ruffle (wavy edge height), cup (raised edges), flop (droop already gathered at
## the base), sway, vein (midrib color) and healthy (0 for petals, which never yellow).
func leaf(base: Vector3, heading: float, rise: float, fall: float, length: float, width: float,
		widths: Array[float], color: Color, options := {}) -> void:
	var out := Vector3(cos(heading), 0.0, sin(heading))
	var side := Vector3(-out.z, 0.0, out.x)
	var ruffle: float = options.get("ruffle", 0.0)
	var cup: float = options.get("cup", 0.12)
	var flop: float = options.get("flop", 0.0)
	var sway: float = options.get("sway", 0.4)
	var vein: Color = options.get("vein", color.lightened(0.16))
	var healthy: float = options.get("healthy", LEAFY)
	# Reserve extra cross sections for broad leaves, keeping tiny petals inexpensive.
	var broad := width >= 0.18 and healthy == LEAFY
	var basal_lobes: float = options.get("basal_lobes", 0.0)
	if broad:
		_veins.resize(_vertices.size())
	var edges := [-1.0, -0.77, -0.31, 0.0, 0.31, 0.77, 1.0] if broad else [-1.0, 0.0, 1.0]
	var rounded: bool = broad and options.get("round_tip", false)
	if rounded:
		# Reserve the tightest sections for the rolled edges and the rib.
		edges = [-1.0, -0.955, -0.83, -0.61, -0.32, -0.085, 0.0, 0.085, 0.32, 0.61, 0.83, 0.955, 1.0]
	var divisions := 3 if rounded else 2 if broad else 1
	var steps := (widths.size() - 1) * divisions
	var first := _vertices.size()
	var at := base
	var previous := 0.0
	for i in steps + 1:
		var along := float(i) / steps
		# Cluster the last rows around the curved tip of the radish.
		if rounded and along > 0.66:
			along = 0.66 + 0.34 * sin((along - 0.66) / 0.34 * PI * 0.5)
		# Keep the shoulder upright, letting the weight turn the end down.
		var arc := along * (0.56 + 0.44 * along) if broad else along
		var angle := lerpf(rise, fall, arc)
		var direction := out * cos(angle) + Vector3.UP * sin(angle)
		if i > 0:
			at += direction * length * (along - previous)
		previous = along
		var normal := side.cross(direction).normalized()
		if normal.y < 0.0 and rise < PI / 2.0:
			normal = -normal
		var k := i / divisions
		var span := widths[k]
		if rounded:
			# Interpolate through each lobe before rounding the terminal fan.
			var f := float(i % divisions) / divisions
			var last := widths.size() - 1
			var next := widths[mini(k + 1, last)]
			var left := span + (next - widths[maxi(k - 1, 0)]) / 6.0
			var right := next - (widths[mini(k + 2, last)] - span) / 6.0
			span = bezier_interpolate(span, left, right, next, f)
		elif broad and i > 0 and i < steps:
			# Round the lobes but retain the notches between them.
			if i % 2:
				var shoulders := widths[maxi(k-1, 0)] + widths[mini(k+2, widths.size()-1)]
				span = (9.0 * (widths[k] + widths[k+1]) - shoulders) / 16.0
			else:
				span = widths[k] * 0.81 + (widths[k-1] + widths[k+1]) * 0.095
		if rounded and along > 0.66:
			var tip := (along - 0.66) / 0.34
			span = lerpf(span, sqrt(maxf(0.0, 1.0 - tip * tip)) * 0.99 + 0.01, smoothstep(0.0, 0.21, tip))
		var half := width * span / 2.0
		# Stagger the two sides of a broad leaf without disturbing the midrib.
		var envelope := sin(along * PI) if broad else 0.0
		var lobe := sin(along * 14.0 + heading * 2.0) * envelope if broad else 0.0
		var curl := 0.09 * half * along * sin(heading + 4.0 * along) if broad else 0.0
		var roll := 0.34 * sin(heading * 2.0 + along * 3.1) * along if broad else 0.0
		var sink := flop + along * along * length
		for edge: float in edges:
			var phase := i * (0.79 if broad else 2.4) + edge * 1.3 + heading * 3.0
			if rounded:
				phase = along * 18.0 + sin(9.0 * along + heading) + edge * 1.8 + heading * 3.0
			var wave := ruffle * sin(phase)
			if broad:
				wave *= smoothstep(0.0, 0.65, along) * minf(1.0, 2.5 * span)
			var lift := edge * edge * (cup * half + wave)
			var slope := edge * (0.35 + cup)
			var offset := edge * half
			var sweep := 0.0
			if broad:
				_veins.append(Vector2(along, edge * 0.5 + 0.5))
				offset *= 1.0 + 0.115 * lobe * edge
				offset += curl
				sweep = length * edge * edge * (0.046 * span * envelope + 0.024 * lobe * edge)
				# The two lobes of a heart-shaped blade fold back past the stalk.
				sweep -= basal_lobes * half * absf(edge) * (1.0 - smoothstep(0.08, 0.48, along))
				lift += half * (0.044 * (1.0 - absf(edge)) + edge * roll)
				lift -= pow(edge, 4) * half * 0.11 * along
				slope = roll + 2.0 * edge * (cup + wave / maxf(half, 0.06)) - 0.44 * edge * edge * edge * along
			if rounded:
				var margin := absf(edge)
				var fluting := sin(phase + 1.25) * edge * envelope
				var scallop := sin(phase * 1.76 + heading) * envelope * margin
				offset *= 1.0 + 0.076 * fluting * margin + 0.032 * scallop
				sweep += half * envelope * (0.06 * fluting - 0.085 * margin * margin)
				lift += half * (0.069 * fluting + 0.041 * scallop - 0.078 * pow(margin, 8) * along)
				lift += half * 0.041 * (1.0 - smoothstep(0.0, 0.18, margin)) * (1.0 - along)
			_vertices.append(at + direction * sweep + side * offset + normal * lift)
			_normals.append((normal - side * slope).normalized())
			var shade := vein if edge == 0.0 else color.lightened(0.07 * along)
			if broad:
				shade = shade.darkened(0.32 * (1.0 - along))
				if rounded:
					shade = shade.lightened(0.052 * absf(edge) * along)
			_colors.append(Color(shade, healthy))
			_uvs.append(Vector2(sink, sway * (0.3 + along)))
	var start_index := _indices.size()
	_stitch(first, steps, edges.size() - 1, edges.size())
	if broad:
		# Follow the changing margin along the blade. Blend with the smooth
		# cross section so a deep notch doesn't create a hard lighting seam.
		var stride := edges.size()
		for i in range(first + stride, _vertices.size() - stride):
			var across := (i - first) % stride
			var tangent := _vertices[i + stride] - _vertices[i - stride]
			var lateral := _vertices[i + int(across < stride - 1)] - _vertices[i - int(across > 0)]
			var surface := lateral.cross(tangent).normalized()
			_normals[i] = _normals[i].lerp(surface, 0.78 if rounded else 0.56).normalized()
		_replace_lod(start_index, _reduced_grid(range(_vertices.size() - first), first, stride), 0)


## A round stem through the given points.
func stem(points: PackedVector3Array, thick: float, thin: float, color: Color, flop := 0.0, sway := 0.1,
		healthy := LEAFY, sides := 6, start_motion := Vector2.ZERO) -> void:
	var first := _vertices.size()
	var count := points.size()
	for i in count:
		var ahead := (points[mini(i + 1, count - 1)] - points[maxi(i - 1, 0)]).normalized()
		var across := ahead.cross(Vector3(0.31, 0.2, 0.93)).normalized()
		var over := ahead.cross(across)
		var along := float(i) / (count - 1)
		for j in sides + 1:
			var angle := TAU * j / sides
			var normal := across * cos(angle) + over * sin(angle)
			_vertices.append(points[i] + normal * lerpf(thick, thin, along))
			_normals.append(normal)
			_colors.append(Color(color, healthy))
			_uvs.append(start_motion.lerp(Vector2(flop, sway), along))
	_stitch(first, count - 1, sides, sides + 1)


## Fold authored parts into the same surface as the leaves. The calyx and
## the tomato have identical motion coordinates, even as the vine wilts.
## "pattern" can hold a color for the "middle" of a head, for the "core" that shows from above, for "stripes" along the fruit or for
## "specks", such as odd kernels.
func crop_part(scene: PackedScene, center: Vector3, radius: float, tint: Color,
		flop := 0.0, sway := 0.0, healthy := RIGID, shape := Basis.IDENTITY, tip := tint, pattern := {}) -> void:
	if radius <= 0.0:
		return
	var arrays := part_arrays(scene)
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var normal_basis := shape.inverse().transposed()
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var is_seed := _seeds(scene) if pattern.has("seeds") else PackedByteArray()
	var first := _vertices.size()
	for i in points.size():
		var p := points[i]
		_vertices.append(center + shape * p * radius)
		_normals.append((normal_basis * normals[i]).normalized())
		var paint := tint.lerp(tip, smoothstep(-0.25, 0.35, -p.y))
		var around := atan2(p.z, p.x) / TAU
		if pattern.has("middle"):
			paint = paint.lerp(pattern["middle"], 1.0 - smoothstep(0.45, 0.9, Vector2(p.x, p.z).length()))
		elif pattern.has("core"):
			# Only as deep as one sees into the flower. Its sides keep the outer color.
			paint = paint.lerp(pattern["core"], (1.0 - smoothstep(0.25, 0.6, Vector2(p.x, p.z).length())) * smoothstep(-0.1, 0.3, p.y))
		elif pattern.has("stripes"):
			paint = paint.lerp(pattern["stripes"], smoothstep(-0.25, 0.25, sin(around * TAU * STRIPES)))
		elif pattern.has("seeds") and is_seed[i]:
			paint = pattern["seeds"]
		elif pattern.has("specks"):
			var chance := hash(Vector2i(roundi(around * KERNELS.x), roundi(p.y * KERNELS.y)))
			if chance % 100 < pattern["speckled"]:
				paint = pattern["specks"][chance / 100 % pattern["specks"].size()]
		_colors.append(Color(colors[i] * paint, healthy))
		_uvs.append(Vector2(flop, sway))
	for index: int in arrays[Mesh.ARRAY_INDEX]:
		_indices.append(first + index)


## Which points of a berry belong to the seeds on its skin: all that do not touch its flesh.
static func _seeds(scene: PackedScene) -> PackedByteArray:
	if _seeded.has(scene):
		return _seeded[scene]
	var arrays := part_arrays(scene)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	# Points in one place count as one, because the surface is split where its normals are.
	var spots: Dictionary[Vector3, int] = {}
	var group := PackedInt32Array()
	for p in points:
		group.append(spots.get_or_add(p.snappedf(0.0005), group.size()))
	var is_settled := false
	while not is_settled:
		is_settled = true
		for i in range(0, indices.size(), 3):
			var lowest := mini(group[indices[i]], mini(group[indices[i + 1]], group[indices[i + 2]]))
			for j in 3:
				var root := group[indices[i + j]]
				if root != lowest:
					group[root] = mini(group[root], lowest)
					group[indices[i + j]] = lowest
					is_settled = false
		for i in group.size():
			group[i] = group[group[i]]
	var sizes: Dictionary[int, int] = {}
	for root in group:
		sizes[root] = sizes.get(root, 0) + 1
	var flesh: int = sizes.values().max()
	var result := PackedByteArray()
	for root in group:
		result.append(int(sizes[root] < flesh))
	_seeded[scene] = result
	return result


## Small spots and one large one on the skin of a fruit, for a melon like a night sky.
func stars(scene: PackedScene, center: Vector3, radius: float, shape: Basis, color: Color) -> void:
	const COUNT := 44
	const MOON := 0.17
	var points: PackedVector3Array = part_arrays(scene)[Mesh.ARRAY_VERTEX]
	for i in COUNT:
		# Spread all around, but not in rows. None go on the underside.
		var up := lerpf(0.85, -0.55, fposmod(i * 0.618, 1.0))
		var way := Vector3(cos(i * 1.7) * sqrt(1.0 - up * up), up, sin(i * 1.7) * sqrt(1.0 - up * up))
		var size := radius * (0.028 + 0.011 * (i * 3 % 4))
		if i == 0:
			way = Vector3(0.35, 0.5, 0.8).normalized()
			size = radius * MOON
		var spot := points[0]
		for p in points:
			if p.normalized().dot(way) > spot.normalized().dot(way):
				spot = p
		var skin := shape * spot * radius
		ball(center + skin - skin.normalized() * size * 0.6, size, color, Vector3.ONE, 0.0, 0.0, color, 5, 8)


## Fruit, buds and roots. Stretch squashes or lengthens the ball.
func ball(center: Vector3, radius: float, color: Color, stretch := Vector3.ONE, flop := 0.0, sway := 0.0,
		tip_color := color, rings := 7, sides := 10) -> void:
	var first := _vertices.size()
	for i in rings + 1:
		var tilt := PI * i / rings
		for j in sides + 1:
			var angle := TAU * j / sides
			var normal := Vector3(sin(tilt) * cos(angle), cos(tilt), sin(tilt) * sin(angle))
			_vertices.append(center + normal * radius * stretch)
			_normals.append((normal / stretch).normalized())
			_colors.append(Color(color.lerp(tip_color, smoothstep(0.55, 1.0, float(i) / rings)), RIGID))
			_uvs.append(Vector2(flop, sway))
	_stitch(first, rings, sides, sides + 1)


func _stitch(first: int, rows: int, columns: int, stride: int) -> void:
	for row in rows:
		for column in columns:
			var a := first + row * stride + column
			var b := a + stride
			for corner: int in [a, b, a + 1, a + 1, b, b + 1]:
				_indices.append(corner)


## A petal, bract or lobe that can face any way. It grows along "along" with its top side
## towards "face", and bends away from that side as it goes ("bend" in radians, or towards
## it if negative).
func petal(base: Vector3, along: Vector3, face: Vector3, length: float, width: float, widths: Array[float],
		color: Color, bend := 0.3, options := {}) -> void:
	var side := along.cross(face).normalized()
	var edges := [-1.0, -0.46, 0.0, 0.46, 1.0] if width > 0.09 or options.get("streaks", Color.TRANSPARENT).a > 0.0 else [-1.0, 0.0, 1.0]
	var flop: float = options.get("flop", 0.1)
	var sway: float = options.get("sway", 0.3)
	var cup: float = options.get("cup", 0.12)
	var tip: Color = options.get("tip", color.lightened(0.08))
	var vein: Color = options.get("vein", color)
	# A streak up the middle that fades before the tip. A clear color draws none.
	var rim_color: Color = options.get("rim", Color.TRANSPARENT)
	var flame: Color = options.get("flame", Color.TRANSPARENT)
	# Fine lines from the foot to near the tip, up the middle and along both edges.
	var streaks: Color = options.get("streaks", Color.TRANSPARENT)
	var healthy: float = options.get("healthy", PETAL)
	var steps := widths.size() - 1
	var first := _vertices.size()
	var at := base
	for i in steps + 1:
		var share := float(i) / steps
		var direction := along.rotated(side, -bend * share)
		var normal := side.cross(direction).normalized()
		if i > 0:
			at += direction * length / steps
		var half := width * widths[i] / 2.0
		for edge: float in edges:
			var rim := edge * edge
			var curl := cup + 0.11 * sin(share * PI)
			var lift := rim * curl + 0.04 * sin(edge * 5.0 + share * 6.0)
			_vertices.append(at + side * edge * half + normal * lift * half - direction * rim * half * 0.12)
			_normals.append((normal - side * edge * curl * 2.0).normalized())
			var shade := (vein if edge == 0.0 else color).lerp(tip, share)
			if rim_color.a > 0.0:
				shade = shade.lerp(rim_color, rim * rim * lerpf(0.3, 0.85, share))
			if flame.a > 0.0 and rim < 0.5:
				shade = shade.lerp(flame, (1.0 - rim) * (1.0 - smoothstep(0.65, 1.0, share)))
			if streaks.a > 0.0 and absf(edge) != 0.46:
				shade = shade.lerp(streaks, 1.0 - smoothstep(0.6, 1.0, share))
			_colors.append(Color(shade * (0.69 + 0.28 * share + 0.07 * rim), healthy))
			_uvs.append(Vector2(flop, sway))
	_stitch(first, steps, edges.size() - 1, edges.size())
