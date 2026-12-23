extends RefCounted
## Cluster the small petals, broad leaves, fruit and wooden pegs into two batches per room.
var _poses: Array[Transform3D] = []
var _colors: Array[Color] = []
var _leaves: Array[Transform3D] = []
var _greens: Array[Color] = []
var _rng := RandomNumberGenerator.new()


func _init() -> void:
	_rng.seed = 3167


func oval(at: Vector3, size: Vector3, hue: Color, turn := Basis.IDENTITY) -> void:
	_poses.append(Transform3D(turn * Basis.from_scale(size), at))
	_colors.append(hue)


func leaf(at: Vector3, toward: Vector3, width: float, hue: Color) -> void:
	var turn := Basis.looking_at(toward.normalized(), Vector3.BACK if absf(toward.normalized().y) > 0.89 else Vector3.UP)
	_leaves.append(Transform3D(turn * Basis.from_scale(Vector3(width, width, toward.length())), at))
	_greens.append(hue)


func flower(at: Vector3, radius: float, hue: Color) -> void:
	var face := Basis.from_euler(Vector3(_rng.randf_range(-0.84, -0.07), _rng.randf_range(-0.7, 0.7), _rng.randf() * TAU))
	for j in 6:
		var turn := face * Basis(Vector3.BACK, j * TAU / 6)
		oval(at + turn.y * radius * 0.52, Vector3(0.31, 0.52, 0.2) * radius, hue, turn)
	oval(at + face.z * radius * 0.2, Vector3.ONE * radius * 0.31, Color("f4b440"))


func trail(from: Vector3, to: Vector3, hue: Color, sag: float) -> void:
	var count := ceili(from.distance_to(to) * 12)
	for i in count + 1:
		var t := float(i) / count
		var at := from.lerp(to, t) + Vector3(0, -sag * sin(PI * t) + sin(t * 16) * 0.034, 0.04 * sin(i))
		var sign_x := 1 if i % 2 else -1
		var tip := Vector3(sign_x * _rng.randf_range(0.09, 0.21), _rng.randf_range(-0.21, 0.08), 0.13)
		leaf(at, tip, 0.096, Color("527634").lerp(Color("9eb547"), _rng.randf()))
		oval(at, Vector3(0.075, 0.078, 0.06), Color("49652d"))
		if i % 5 == 1:
			flower(at + Vector3(0.06 * sign_x, -0.06, 0.16), _rng.randf_range(0.075, 0.116), hue)


func pot(parent: Node3D, at: Vector3, radius: float, hue: Color, broad := false) -> void:
	var vessel := Paint.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.68, 0), Vector2(0.73, 0.06),
		Vector2(0.93, 1.16), Vector2(1.04, 1.17), Vector2(1.06, 1.35), Vector2(1.01, 1.42), Vector2(0.89, 1.42), Vector2(0.87, 1.21)]))
	Paint.part(parent, vessel, Color("ba603b"), at, Vector3.ZERO, Vector3.ONE * radius)
	var soil := at + Vector3.UP * radius * 1.28
	oval(soil, Vector3(0.93, 0.14, 0.93) * radius, Color("533523"))
	for i in (10 if broad else 17):
		var a := i * 2.4
		var r := _rng.randf_range(0.9, 1.66) * radius * (1.29 if broad else 1.0)
		var rise := (2.95 if broad else 1.38) * radius * _rng.randf_range(0.36, 1.25)
		var tip := Vector3(cos(a) * r, rise, sin(a) * r)
		var green := Color("345829").lerp(Color("91b334"), _rng.randf())
		var stem := tip * (0.42 if broad else 0.67) + Vector3.UP * radius * (0.42 if broad else 0.64)
		oval(soil + stem * 0.5, Vector3(radius * 0.033, stem.length() * 0.56, radius * 0.033), green,
			Basis(Quaternion(Vector3.UP, stem.normalized())))
		if broad:
			leaf(soil + stem, tip * 0.59, radius * 0.67, green)
		else:
			leaf(soil, tip, radius * 0.41, green)
			flower(soil + stem, radius * 0.45, hue.lerp(Color.WHITE, _rng.randf() * 0.3))


func apples(at: Vector3, hue: Color) -> void:
	for i in 9:
		var a := i * 2.4
		var fruit := at + Vector3(cos(a), 0, sin(a)) * (0.21 if i < 6 else 0.095)
		fruit.y += 0.15 if i >= 6 else 0.0
		oval(fruit, Vector3(0.119, 0.114, 0.112), hue.lerp(Color("f5ac42"), _rng.randf() * 0.29))
		oval(fruit + Vector3.UP * 0.118, Vector3(0.012, 0.044, 0.012), Color("643f28"))
		leaf(fruit + Vector3.UP * 0.124, Vector3(cos(a), 0.28, sin(a)) * 0.127, 0.045, Color("739538"))


func draw(parent: Node3D) -> void:
	var ball := Paint.ball(1.0)
	ball.radial_segments = 10
	ball.rings = 5
	Props.draw_many(parent, ball, Color.WHITE, _poses, _colors)
	# Curled leaf with a raised midrib, tapering to a point.
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row in 7:
		for col in 4:
			for step: Vector2 in [Vector2.ZERO, Vector2.RIGHT, Vector2.DOWN, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN]:
				var t := (row + step.y) / 7.0
				var x := (col + step.x) * 0.5 - 1.0
				var width := pow(maxf(0.0, sin(t * PI)), 0.72)
				var p := Vector3(x * width, (0.78 - 0.3 * absf(x)) * width, -t)
				surface.set_color(Color.WHITE * (0.76 + t * 0.21 + 0.14 * (1.0 - absf(x))))
				surface.add_vertex(p)
	surface.generate_normals()
	var blades := Props.draw_many(parent, surface.commit(), Color.WHITE, _leaves, _greens)
	var both_sides := StandardMaterial3D.new()
	both_sides.cull_mode = BaseMaterial3D.CULL_DISABLED
	both_sides.vertex_color_use_as_albedo = true
	both_sides.roughness = 1.0
	blades.material_override = both_sides
