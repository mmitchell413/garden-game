class_name Landmark
extends StaticBody3D
## One thing worth a walk in each garden away from home, off the path to the market.

const PUMPKIN := preload("res://assets/models/landmarks/pumpkin.glb")
const LOG := preload("res://assets/models/landmarks/log.glb")
const BENCH := preload("res://assets/models/landmarks/bench.glb")
const LAVENDER := preload("res://assets/models/landmarks/lavender.glb")
const SPYGLASS := preload("res://assets/models/landmarks/spyglass.glb")
const DECK := preload("res://assets/models/landmarks/deck.glb")
const PILE := preload("res://assets/models/landmarks/pile.glb")

var _map: MapData


func build(map: MapData, glass: Material) -> void:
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
			_add_jetty(glass)


## Bigger than a gnome, with a rosette and a ladder against it.
func _add_prize_pumpkin() -> void:
	GardenKit.part(self, PUMPKIN, GardenKit.Finish.GOURD, Color.WHITE)
	Props.add_box(self, Vector3(3.4, 2.4, 3.4), Vector3(0.0, 1.2, 0.0))


## Old enough to walk through, with moss on its back.
func _add_hollow_log() -> void:
	GardenKit.part(self, LOG, GardenKit.Finish.BARK, Color.WHITE)
	const LENGTH := 6.0
	const STAVES := 14
	for i in STAVES:
		var turn := TAU * i / STAVES
		var at := Vector3(cos(turn) * 1.45, 1.1 + sin(turn) * 1.45, 0.0)
		if at.y < 0.0:
			continue
		Props.add_box(self, Vector3(0.74, 0.34, LENGTH), at, Basis(Vector3.BACK, turn - PI / 2.0))


## A bench between two tall jars, facing the sea.
func _add_sea_seat() -> void:
	_add_bench()
	for side: float in [-1.0, 1.0]:
		GardenKit.part(self, LAVENDER, GardenKit.Finish.BOTANICAL, Color.WHITE, Vector3(side * 1.9, 0.0, 0.1))
		Props.add_box(self, Vector3(1.0, 2.0, 1.0), Vector3(side * 1.9, 1.0, 0.1))


## A bench and a spyglass, to look at the peaks.
func _add_lookout() -> void:
	_add_bench()
	GardenKit.part(self, SPYGLASS, GardenKit.Finish.TIN, Color.WHITE, Vector3(1.9, 0.0, -0.7))
	Props.add_box(self, Vector3(0.6, 1.5, 0.6), Vector3(1.9, 0.75, -0.7))


## The seat looks along its own -Z.
func _add_bench() -> void:
	GardenKit.part(self, BENCH, GardenKit.Finish.JOINERY, Color.WHITE)
	Props.add_box(self, Vector3(2.4, 0.6, 0.9), Vector3(0.0, 0.3, 0.05))
	Props.add_box(self, Vector3(2.4, 1.3, 0.15), Vector3(0.0, 0.65, 0.48))


## Runs straight out over the shallows from the beach, with a lantern at the end.
func _add_jetty(glass: Material) -> void:
	var foot := Vector2(position.x, position.z)
	var out := foot.angle()
	# The walkable land ends a little before this.
	var length := _map.reach_towards(out) - foot.length() - 1.4
	position.y = maxf(position.y, _map.sea + 0.3)
	rotation.y = -out - PI / 2.0
	var planks := int(length / 0.42)
	for i in planks:
		var board := GardenKit.part(self, DECK, GardenKit.Finish.JOINERY, Color.WHITE.darkened(0.06 * (i % 2)))
		board.position = Vector3(0.03 * (i % 3), 0.12, -i * 0.42)
		board.scale.x = 1.0 - 0.045 * (i % 3)
	Props.add_box(self, Vector3(2.2, 0.3, length), Vector3(0.0, 0.03, 0.2 - length / 2.0))
	# A gentle step up from the sand.
	Props.add_box(self, Vector3(2.2, 0.2, 1.6), Vector3(0.0, -0.02, 0.8), Basis(Vector3.RIGHT, 0.2))
	for i in range(1, ceili(length / 2.4) + 1):
		for side: float in [-1.0, 1.0]:
			GardenKit.part(self, PILE, GardenKit.Finish.JOINERY, Color.WHITE,
				Vector3(side * 1.12, -1.0, -minf(i * 2.4, length - 0.3)))
	GardenKit.part(self, PILE, GardenKit.Finish.JOINERY, Color.WHITE,
		Vector3(1.12, 1.2, 0.3 - length), Vector3.ZERO, Vector3(0.55, 0.47, 0.55))
	BoundaryKit.lantern(self, BoundaryKit.REGIONS.hut, glass, Vector3(1.12, 2.0, 0.3 - length), 1.4)
