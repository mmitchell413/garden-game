class_name MoleRoad
extends StaticBody3D
## The round door into the hill. Moles dug the tunnels behind it, and they lead to every
## garden the gnomes look after.

const ROUND_DOOR := preload("res://assets/models/homes/stump/door.glb")
const SIGN := preload("res://assets/models/market/garden_sign.glb")
const MOSS := preload("res://assets/models/wildlife/moss.glb")
const SORREL := preload("res://assets/models/wildlife/wood_sorrel.glb")
const MOUND := preload("res://assets/models/scenery/mole_hill.glb")
const ARCH := preload("res://assets/models/scenery/mole_arch.glb")
const TURF := preload("res://shaders/turf.gdshader")
const EARTH := Color("7a5a44")


## Stands at the tunnel and faces the place where gnomes stop in front of it.
func build(map: MapData, glass: Material) -> void:
	position = map.on_ground(map.tunnel)
	var toward := map.tunnel_stand - map.tunnel
	rotation.y = atan2(toward.x, toward.y)
	var bank := MeshInstance3D.new()
	bank.mesh = GardenKit.mesh(MOUND)
	var turf := ShaderMaterial.new()
	turf.shader = TURF
	bank.material_override = turf
	add_child(bank)
	for i in 9:
		var angle := i * TAU / 9.0
		var y := 0.71 + 0.19 * sin(i * 2.4)
		var radius := sqrt(1.0 - y * y)
		var at := Vector3(3.05 * radius * cos(angle), 2.52 * y - 0.3, 2.65 * radius * sin(angle) - 1.0)
		GardenKit.part(self, SORREL, GardenKit.Finish.BOTANICAL, Color.WHITE, at,
			Vector3(16.0 * sin(angle), i * 137.5, -16.0 * cos(angle)), Vector3.ONE * (1.1 + 0.22 * cos(i)))
	for side: float in [-1.0, 1.0]:
		GardenKit.part(self, MOSS, GardenKit.Finish.BOTANICAL, Color.WHITE,
			Vector3(side * 1.86, 0.06, 1.23), Vector3(12, side * 27, -side * 11), Vector3.ONE * 1.52)
	# A ring of stones around the door.
	Paint.part(self, Paint.tube(1.42, 1.42, 0.5, 26), EARTH, Vector3(0.0, 1.05, 1.15), Vector3(90.0, 0.0, 0.0))
	GardenKit.part(self, ARCH, GardenKit.Finish.MASONRY, Color.WHITE)
	# The round cottage door is authored relative to its house. Place the
	# planks just beyond the turf, with glass behind the raised crossbars.
	var scale_factor := 1.15
	var center := Vector3(0.0, 1.05, 1.76)
	var origin := center - Vector3(0.0, 1.108, 2.963) * scale_factor
	GardenKit.part(self, ROUND_DOOR, GardenKit.Finish.JOINERY, Color.WHITE, origin,
		Vector3.ZERO, Vector3.ONE * scale_factor)
	Props.glow(self, glass, Paint.tube(0.303, 0.303, 0.025, 32),
		center + Vector3(0.0, 0.45, 0.09) * scale_factor, Vector3(90.0, 0.0, 0.0))
	_add_sign()
	Props.add_box(self, Vector3(4.6, 4.0, 4.0), Vector3(0.0, 1.6, -0.6))


func _add_sign() -> void:
	var post := Vector3(2.45, 0.0, 1.7)
	GardenKit.part(self, SIGN, GardenKit.Finish.JOINERY, Color.WHITE, post)
	var words := Label3D.new()
	words.text = "Mole Road"
	words.font = CozyTheme.SCRIPT
	words.font_size = 64
	words.pixel_size = 0.0034
	words.outline_size = 0
	words.modulate = Palette.CREAM
	words.shaded = false
	words.position = post + Vector3(0.0, 1.1, 0.154)
	words.double_sided = false
	add_child(words)
