class_name FindMesh
extends PlantMesh
## Extends the plant builder with curved limbs, shells and uneven ground, so that a small find can
## be one smooth mesh that carries its own colors.

## Marks turf in the leaf coordinates, which rigid parts don't need. See shaders/plant.gdshader.
const TURF := 4.0
## A cover that leaves a surface as it is (see overgrow).
const BARE := -0.43


## A sheet of points, "rows" along and "columns" around or across. "point" takes a row share and
## a column share and gives a position, and "shade" gives its color.
func surface(rows: int, columns: int, point: Callable, shade: Callable, wraps := true) -> void:
	var spots: Array[PackedVector3Array] = []
	for i in rows + 1:
		var row := PackedVector3Array()
		for j in columns + 1:
			row.append(point.call(float(i) / rows, float(j) / columns))
		spots.append(row)
	var first := _vertices.size()
	var outward := 0.0
	for i in rows + 1:
		var middle := Vector3.ZERO
		for j in columns:
			middle += spots[i][j] / columns
		for j in columns + 1:
			var ahead := spots[mini(i + 1, rows)][j] - spots[maxi(i - 1, 0)][j]
			var before := posmod(j - 1, columns) if wraps else maxi(j - 1, 0)
			var after := (j + 1) % columns if wraps else mini(j + 1, columns)
			if wraps and j == columns:
				after = 1
			var across := spots[i][after] - spots[i][before]
			if across.length() < 0.0005:
				# A pole has no width of its own, so it borrows from the row beside it.
				var beside := 1 if i == 0 else i - 1
				across = spots[beside][after] - spots[beside][before]
			var normal := across.cross(ahead)
			_vertices.append(spots[i][j])
			_normals.append(normal.normalized() if normal.length_squared() > 0.0 else Vector3.UP)
			_colors.append(Color(shade.call(float(i) / rows, float(j) / columns), RIGID))
			_uvs.append(Vector2.ZERO)
			outward += _normals[-1].dot(spots[i][j] - middle)
	var corner := _indices.size()
	_stitch(first, rows, columns, columns + 1)
	if wraps and outward < 0.0:
		# It was drawn from the other end, so its inside faces out. Turn it round.
		for i in range(first, _vertices.size()):
			_normals[i] = -_normals[i]
		for i in range(corner, _indices.size(), 3):
			var swapped := _indices[i + 1]
			_indices[i + 1] = _indices[i + 2]
			_indices[i + 2] = swapped


## A limb that bends smoothly through its points and tapers through its thicknesses, with closed
## ends. "flat" squashes it along "up", as for a strap or a horn.
func limb(points: Array, thick: Array, color: Color, tip := color, flat := 1.0, up := Vector3.UP, sides := 9, steps := 0) -> void:
	skin(points, thick, func(along: float, _around: float) -> Color: return color.lerp(tip, along), flat, up, sides, steps)


## A limb with markings. "shade" takes the share along it and the share around it, where a
## quarter is the underside and three quarters is the back.
func skin(points: Array, thick: Array, shade: Callable, flat := 1.0, up := Vector3.UP, sides := 9, steps := 0) -> void:
	var rows := steps if steps > 0 else (points.size() - 1) * 4 + 2
	var spots := PackedVector3Array()
	var widths := PackedFloat32Array()
	for i in rows + 1:
		# The outermost rows sit close to the ends, which rounds them.
		var share := clampf((i - 1.0) / (rows - 2.0), 0.0, 1.0)
		spots.append(_bend(points, share))
		var at := share * (thick.size() - 1)
		var k := mini(int(at), thick.size() - 2)
		widths.append(0.0 if i == 0 or i == rows else lerpf(thick[k], thick[k + 1], at - k))
	spots[0] += spots[1].direction_to(spots[2]) * -widths[1] * 0.35
	spots[rows] += spots[rows - 2].direction_to(spots[rows - 1]) * widths[rows - 1] * 0.35
	var point := func(along: float, around: float) -> Vector3:
		var i := roundi(along * rows)
		var ahead := (spots[mini(i + 1, rows)] - spots[maxi(i - 1, 0)]).normalized()
		var side := ahead.cross(up)
		side = side.normalized() if side.length() > 0.05 else ahead.cross(Vector3(0.93, 0.1, 0.31)).normalized()
		var over := ahead.cross(side)
		return spots[i] + (side * cos(TAU * around) + over * sin(TAU * around) * flat) * widths[i]
	surface(rows, sides, point, shade)


static func _bend(points: Array, share: float) -> Vector3:
	var at := share * (points.size() - 1)
	var k := mini(int(at), points.size() - 2)
	var a: Vector3 = points[k]
	var b: Vector3 = points[k + 1]
	var before: Vector3 = points[k - 1] if k > 0 else a * 2.0 - b
	var after: Vector3 = points[k + 2] if k + 2 < points.size() else b * 2.0 - a
	return a.cubic_interpolate(b, before, after, at - k)


## A straight, pointed spine.
func spine(foot: Vector3, along: Vector3, thick: float, long: float, color: Color) -> void:
	var side := along.cross(Vector3(0.93, 0.1, 0.31)).normalized()
	var over := along.cross(side)
	surface(1, 4, func(share: float, around: float) -> Vector3:
		return foot + along * long * share + (side * cos(TAU * around) + over * sin(TAU * around)) * thick * lerpf(1.0, 0.18, share),
		func(share: float, _around: float) -> Color: return color.darkened(0.2).lerp(color.lightened(0.12), share))


## A soft, uneven lump. "rough" is how far its surface wanders, as a share of its size.
func lump(at: Vector3, size: Vector3, color: Color, tip := color, rough := 0.08, turn := Basis.IDENTITY, detail := 10) -> void:
	var seeded := at.x * 31.0 + at.z * 17.0 + size.x * 9.0
	surface(detail, detail + 6, func(down: float, around: float) -> Vector3:
		var out := Vector3(sin(PI * down) * cos(TAU * around), cos(PI * down), sin(PI * down) * sin(TAU * around))
		return at + turn * (out * size * (1.0 + rough * _wander(out, seeded))),
		func(down: float, _around: float) -> Color: return tip.lerp(color, smoothstep(0.0, 0.6, down)))


## A smooth ball with markings. "shade" takes the direction out from its middle.
func orb(at: Vector3, size: Vector3, shade: Callable, turn := Basis.IDENTITY, detail := 14) -> void:
	var way := func(down: float, around: float) -> Vector3: return Vector3(sin(PI * down) * cos(TAU * around), cos(PI * down), sin(PI * down) * sin(TAU * around))
	surface(detail, detail + 6, func(down: float, around: float) -> Vector3: return at + turn * (way.call(down, around) * size),
		func(down: float, around: float) -> Color: return shade.call(way.call(down, around)))


## Slow, smooth wandering between -1 and 1 over the surface of a ball.
static func _wander(out: Vector3, seeded: float) -> float:
	return 0.5 * sin(out.x * 3.1 + seeded) * cos(out.z * 2.7 - seeded) + 0.5 * sin(out.y * 4.3 + out.x * 2.3 + seeded * 1.7)


## Ground with an uneven edge that runs under the grass. "rise" gives its height at a place, and
## "shade" its color there.
func ground(size: Vector2, rise: Callable, shade: Callable, rings := 14, sides := 40, uneven := 0.13, is_turf := false) -> void:
	var place := func(out: float, around: float) -> Vector2:
		var angle := TAU * around
		var reach := 1.0 + uneven * (0.6 * sin(angle * 3.0 + 0.7) + 0.4 * sin(angle * 5.0 + 2.1))
		return Vector2(cos(angle), sin(angle)) * size * reach * out
	var first := _vertices.size()
	surface(rings, sides, func(out: float, around: float) -> Vector3:
		var spot: Vector2 = place.call(out, around)
		return Vector3(spot.x, lerpf(rise.call(spot.x, spot.y), -0.04, smoothstep(0.72, 1.0, out)), spot.y),
		func(out: float, around: float) -> Color:
			var spot: Vector2 = place.call(out, around)
			return shade.call(spot.x, spot.y))
	if is_turf:
		# Blades stand along its rim, so that it runs out into the grass without a hard line.
		var blades := roundi(46.0 * (size.x + size.y))
		for i in blades:
			var out := 0.66 + 0.3 * fposmod(i * 0.618, 1.0)
			var spot: Vector2 = place.call(out, (i + 0.5 * sin(i * 2.3)) / blades)
			var foot := Vector3(spot.x, lerpf(rise.call(spot.x, spot.y), -0.04, smoothstep(0.72, 1.0, out)) - 0.01, spot.y)
			var lean := Vector3(cos(i * 1.9), 0.0, sin(i * 1.9)) * 0.03
			var tall := 0.055 + 0.045 * fposmod(i * 0.37, 1.0)
			limb([foot, foot + lean * 0.4 + Vector3.UP * tall * 0.6, foot + lean * 1.5 + Vector3.UP * tall], [0.0075, 0.0065, 0.001], shade.call(spot.x, spot.y), shade.call(spot.x, spot.y).lightened(0.12), 0.35, Vector3.UP, 4, 5)
		overgrow(first, func(at: Vector3) -> float: return smoothstep(0.45, 0.85, Vector2(at.x / size.x, at.z / size.y).length()))


## Lets the meadow around it grow over everything drawn since vertex "first", so that it takes on
## the color of the season and the snow. "cover" gives the share of it at a place.
func overgrow(first: int, cover: Callable) -> void:
	_veins.resize(_vertices.size())
	for i in range(first, _vertices.size()):
		_veins[i] = Vector2(TURF + cover.call(_vertices[i]), 0.0)


func count() -> int:
	return _vertices.size()


## A profile of (radius, height) spun around an axis. "flute" ripples it and "colors" run along it.
func turned(at: Vector3, turn: Basis, profile: Array, colors: Array, flute := Callable(), sides := 24) -> void:
	var rows := profile.size() - 1
	surface(rows, sides, func(along: float, around: float) -> Vector3:
		var spot: Vector2 = profile[roundi(along * rows)]
		var ripple: Vector2 = flute.call(along, around) if flute.is_valid() else Vector2(1.0, 0.0)
		return at + turn * Vector3(cos(TAU * around) * spot.x * ripple.x, spot.y + ripple.y, sin(TAU * around) * spot.x * ripple.x),
		func(along: float, _around: float) -> Color:
			return colors[mini(roundi(along * (colors.size() - 1)), colors.size() - 1)])


func is_empty() -> bool:
	return _vertices.is_empty()


## Joins the finished shapes to a model.
func show_in(root: Node3D) -> void:
	var view := MeshInstance3D.new()
	view.mesh = finish(PlantShapes.material())
	root.add_child(view)
