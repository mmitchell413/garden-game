class_name PlantMesh
extends RefCounted
## Collects leaves, stems, fruit and petals into one mesh for shaders/plant.gdshader, which
## explains what the color alpha and UVs mean.

const RIGID := 0.0
const LEAFY := 1.0
## Petals let light through as leaves do, but never yellow.
const PETAL := 0.1

static var _parts: Dictionary[PackedScene, Array] = {}

var _vertices := PackedVector3Array()
var _normals := PackedVector3Array()
var _colors := PackedColorArray()
var _uvs := PackedVector2Array()
var _indices := PackedInt32Array()


func finish(material: Material) -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _vertices
	arrays[Mesh.ARRAY_NORMAL] = _normals
	arrays[Mesh.ARRAY_COLOR] = _colors
	arrays[Mesh.ARRAY_TEX_UV] = _uvs
	arrays[Mesh.ARRAY_INDEX] = _indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, material)
	return mesh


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
	var edges := [-1.0, -0.55, -0.09, 0.0, 0.09, 0.55, 1.0] if broad else [-1.0, 0.0, 1.0]
	var steps := widths.size() - 1
	var first := _vertices.size()
	var at := base
	for i in steps + 1:
		var along := float(i) / steps
		var angle := lerpf(rise, fall, along)
		var direction := out * cos(angle) + Vector3.UP * sin(angle)
		if i > 0:
			at += direction * length / steps
		var normal := side.cross(direction).normalized()
		if normal.y < 0.0 and rise < PI / 2.0:
			normal = -normal
		var half := width * widths[i] / 2.0
		var sink := flop + along * along * length
		for edge: float in edges:
			var phase := i * (1.58 if broad else 2.4) + edge * 1.3 + heading * 3.0
			var wave := ruffle * sin(phase)
			if broad:
				wave *= smoothstep(0.0, 0.65, along)
			var lift := edge * edge * (cup * half + wave)
			var slope := edge * (0.35 + cup)
			if broad:
				if edge == 0.0:
					lift += half * 0.034
				slope = 2.0 * edge * (cup + wave / maxf(half, 0.06))
			_vertices.append(at + side * edge * half + normal * lift)
			_normals.append((normal - side * slope).normalized())
			var shade := vein if edge == 0.0 else color.lightened(0.07 * along)
			if broad:
				shade = shade.darkened(0.23 * (1.0 - along))
			_colors.append(Color(shade, healthy))
			_uvs.append(Vector2(sink, sway * (0.3 + along)))
	_stitch(first, steps, edges.size() - 1, edges.size())


## A round stem through the given points.
func stem(points: PackedVector3Array, thick: float, thin: float, color: Color, flop := 0.0, sway := 0.1,
		healthy := LEAFY, sides := 6) -> void:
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
			_uvs.append(Vector2(flop * along, sway * along))
	_stitch(first, count - 1, sides, sides + 1)


## Fold authored parts into the same surface as the leaves. The calyx and
## the tomato have identical motion coordinates, even as the vine wilts.
func crop_part(scene: PackedScene, center: Vector3, radius: float, tint: Color,
		flop := 0.0, sway := 0.0, healthy := RIGID) -> void:
	if not _parts.has(scene):
		_parts[scene] = GardenKit.mesh(scene).surface_get_arrays(0)
	var arrays := _parts[scene]
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var first := _vertices.size()
	for i in points.size():
		_vertices.append(center + points[i] * radius)
		_colors.append(Color(colors[i] * tint, healthy))
		_uvs.append(Vector2(flop, sway))
	_normals.append_array(arrays[Mesh.ARRAY_NORMAL])
	for index: int in arrays[Mesh.ARRAY_INDEX]:
		_indices.append(first + index)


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
	var flop: float = options.get("flop", 0.1)
	var sway: float = options.get("sway", 0.3)
	var cup: float = options.get("cup", 0.12)
	var tip: Color = options.get("tip", color.lightened(0.08))
	var vein: Color = options.get("vein", color)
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
		for edge: float in [-1.0, 0.0, 1.0]:
			_vertices.append(at + side * edge * half + normal * absf(edge) * cup * half)
			_normals.append((normal - side * edge * 0.3).normalized())
			_colors.append(Color((vein if edge == 0.0 else color).lerp(tip, share), healthy))
			_uvs.append(Vector2(flop, sway))
	_stitch(first, steps, 2, 3)
