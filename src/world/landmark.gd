class_name Landmark
extends StaticBody3D
## One thing worth a walk in each garden away from home, off the path to the market.

const WOOD := Palette.HONEY_OAK
const DARK_WOOD := Palette.DARK_OAK

var _map: MapData


func build(map: MapData) -> void:
	_map = map
	var spot: Array = map.land["landmark"]
	position = map.on_ground(MapData.point_of(spot))
	rotation.y = spot[2]
	match map.land["home"]:
		"farmhouse":
			_add_prize_pumpkin()
		"stump":
			_add_hollow_log()
		"villa":
			_add_sea_seat()
		"chalet":
			_add_lookout()
		"hut":
			_add_jetty()


## Bigger than a gnome, with a rosette and a ladder against it.
func _add_prize_pumpkin() -> void:
	const ORANGE := Color("e0812f")
	for i in 10:
		var turn := TAU * i / 10.0
		Paint.part(self, Paint.ball(1.0), ORANGE.darkened(0.07 * (i % 2)), Vector3(cos(turn) * 0.95, 1.15, sin(turn) * 0.95),
			Vector3(0.0, -rad_to_deg(turn), 0.0), Vector3(0.85, 1.2, 0.72))
	Paint.part(self, Paint.tube(0.22, 0.13, 0.7, 7), Color("7c8a4a"), Vector3(0.05, 2.45, 0.0), Vector3(0.0, 0.0, 14.0))
	for leaf: Vector3 in [Vector3(1.5, 0.12, 1.4), Vector3(-1.7, 0.12, 0.9), Vector3(-0.6, 0.12, -1.9)]:
		Paint.part(self, Paint.ball(0.6), Color("6f9450"), leaf, Vector3.ZERO, Vector3(1.0, 0.18, 0.85))
	Paint.part(self, Paint.tube(0.34, 0.34, 0.08, 12), Color("c8473a"), Vector3(0.0, 1.5, 1.9), Vector3(90.0, 0.0, 0.0))
	Paint.part(self, Paint.tube(0.2, 0.2, 0.1, 12), Palette.BUTTER, Vector3(0.0, 1.5, 1.92), Vector3(90.0, 0.0, 0.0))
	for side: float in [-0.12, 0.12]:
		Paint.part(self, Paint.box(Vector3(0.14, 0.55, 0.04)), Color("c8473a"), Vector3(side, 1.1, 1.92), Vector3(0.0, 0.0, side * 90.0))
	for side: float in [-0.3, 0.3]:
		Paint.part(self, Paint.box(Vector3(0.08, 2.7, 0.08)), WOOD, Vector3(1.95, 1.15, side), Vector3(0.0, 0.0, 18.0))
	for rung in 6:
		var up := 0.3 + rung * 0.38
		Paint.part(self, Paint.box(Vector3(0.06, 0.06, 0.6)), DARK_WOOD, Vector3(1.95 - (up - 1.15) * 0.325, up, 0.0))
	Props.add_box(self, Vector3(3.4, 2.4, 3.4), Vector3(0.0, 1.2, 0.0))


## Old enough to walk through, with moss on its back.
func _add_hollow_log() -> void:
	const BARK := Color("7a5a43")
	const LENGTH := 6.0
	const STAVES := 14
	for i in STAVES:
		var turn := TAU * i / STAVES
		var at := Vector3(cos(turn) * 1.45, 1.1 + sin(turn) * 1.45, 0.0)
		if at.y < 0.0:
			continue
		var is_top := sin(turn) > 0.55
		Paint.part(self, Paint.rounded(Vector3(0.74, 0.34, LENGTH - 0.5 * (i % 3)), 0.4), Color("6f9450") if is_top else BARK.lightened(0.05 * (i % 2)),
			at, Vector3(0.0, 0.0, rad_to_deg(turn) - 90.0))
		Props.add_box(self, Vector3(0.74, 0.34, LENGTH), at, Basis(Vector3.BACK, turn - PI / 2.0))
	for cap: Vector3 in [Vector3(1.75, 0.5, 1.6), Vector3(1.9, 0.35, 1.0), Vector3(-1.85, 0.45, -1.4)]:
		Paint.part(self, Paint.tube(0.06, 0.05, cap.y, 8), Color("efe3cc"), Vector3(cap.x, cap.y / 2.0, cap.z))
		Paint.part(self, Paint.ball(0.26), Color("c98a4e"), cap, Vector3.ZERO, Vector3(1.0, 0.55, 1.0))


## A bench between two tall jars, facing the sea.
func _add_sea_seat() -> void:
	_add_bench()
	for side: float in [-1.0, 1.0]:
		var jar := PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.26, 0.0), Vector2(0.55, 0.7), Vector2(0.5, 1.1), Vector2(0.24, 1.4), Vector2(0.34, 1.55), Vector2(0.0, 1.5)])
		Paint.part(self, Paint.lathe(jar), Color("c4764f"), Vector3(side * 1.9, 0.0, 0.1))
		Paint.part(self, Paint.ball(0.42), Color("8d79c9"), Vector3(side * 1.9, 1.75, 0.1), Vector3.ZERO, Vector3(1.0, 0.75, 1.0))
		Props.add_box(self, Vector3(1.0, 2.0, 1.0), Vector3(side * 1.9, 1.0, 0.1))


## A bench and a spyglass, to look at the peaks.
func _add_lookout() -> void:
	_add_bench()
	for i in 3:
		var turn := TAU * i / 3.0
		Paint.part(self, Paint.tube(0.05, 0.04, 1.35, 6), DARK_WOOD, Vector3(1.9 + cos(turn) * 0.26, 0.62, -0.7 + sin(turn) * 0.26),
			Vector3(-sin(turn) * 22.0, 0.0, cos(turn) * 22.0))
	Paint.part(self, Paint.tube(0.15, 0.11, 0.8, 12), Color("c99a4b"), Vector3(1.9, 1.36, -0.85), Vector3(-96.0, 0.0, 0.0))
	Paint.part(self, Paint.tube(0.09, 0.09, 0.4, 12), Color("8a5a3a"), Vector3(1.9, 1.3, -0.35), Vector3(-96.0, 0.0, 0.0))
	Props.add_box(self, Vector3(0.6, 1.5, 0.6), Vector3(1.9, 0.75, -0.7))


## The seat looks along its own -Z.
func _add_bench() -> void:
	Paint.part(self, Paint.rounded(Vector3(2.4, 0.14, 0.8), 0.4), WOOD, Vector3(0.0, 0.52, 0.0))
	for up: float in [0.85, 1.15]:
		Paint.part(self, Paint.rounded(Vector3(2.4, 0.2, 0.1), 0.4), WOOD, Vector3(0.0, up, 0.42 + (up - 0.85) * 0.2), Vector3(12.0, 0.0, 0.0))
	for side: float in [-1.0, 1.0]:
		Paint.part(self, Paint.box(Vector3(0.14, 1.2, 0.12)), DARK_WOOD, Vector3(side, 0.6, 0.42))
		Paint.part(self, Paint.box(Vector3(0.14, 0.52, 0.12)), DARK_WOOD, Vector3(side, 0.26, -0.3))
	Props.add_box(self, Vector3(2.4, 0.6, 0.9), Vector3(0.0, 0.3, 0.05))
	Props.add_box(self, Vector3(2.4, 1.3, 0.15), Vector3(0.0, 0.65, 0.48))


## Runs straight out over the shallows from the beach, with a lantern at the end.
func _add_jetty() -> void:
	var foot := Vector2(position.x, position.z)
	var out := foot.angle()
	# The walkable land ends a little before this.
	var length := _map.reach_towards(out) - foot.length() - 1.4
	position.y = maxf(position.y, _map.sea + 0.3)
	rotation.y = -out - PI / 2.0
	var planks := int(length / 0.42)
	for i in planks:
		Paint.part(self, Paint.rounded(Vector3(2.2 - 0.12 * (i % 3), 0.12, 0.38), 0.4), WOOD.darkened(0.06 * (i % 2)), Vector3(0.03 * (i % 3), 0.12, -i * 0.42))
	Props.add_box(self, Vector3(2.2, 0.3, length), Vector3(0.0, 0.03, 0.2 - length / 2.0))
	# A gentle step up from the sand.
	Props.add_box(self, Vector3(2.2, 0.2, 1.6), Vector3(0.0, -0.02, 0.8), Basis(Vector3.RIGHT, 0.2))
	for i in range(1, ceili(length / 2.4) + 1):
		for side: float in [-1.0, 1.0]:
			Paint.part(self, Paint.tube(0.11, 0.11, 3.2, 8), DARK_WOOD, Vector3(side * 1.12, -1.0, -minf(i * 2.4, length - 0.3)))
	Paint.part(self, Paint.tube(0.05, 0.05, 1.5, 7), DARK_WOOD, Vector3(1.12, 1.2, 0.3 - length))
	Paint.part(self, Paint.box(Vector3(0.32, 0.4, 0.32)), Palette.BUTTER, Vector3(1.12, 2.0, 0.3 - length))
	Paint.part(self, Paint.tube(0.32, 0.03, 0.24, 4), Color("5b6b78"), Vector3(1.12, 2.32, 0.3 - length))
