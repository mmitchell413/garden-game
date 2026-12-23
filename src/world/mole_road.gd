class_name MoleRoad
extends StaticBody3D
## The round door into the hill. Moles dug the tunnels behind it, and they lead to every
## garden the gnomes look after.

const ROUND_DOOR := preload("res://assets/models/homes/stump/door.glb")
const SIGN := preload("res://assets/models/market/garden_sign.glb")
const MOSS := preload("res://assets/models/wildlife/moss.glb")
const SORREL := preload("res://assets/models/wildlife/wood_sorrel.glb")
const MOUND := Color("8aa257")
const EARTH := Color("7a5a44")


## Stands at the tunnel and faces the place where gnomes stop in front of it.
func build(map: MapData, glass: Material) -> void:
	position = map.on_ground(map.tunnel)
	var toward := map.tunnel_stand - map.tunnel
	rotation.y = atan2(toward.x, toward.y)
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	Paint.part(self, Paint.ball(2.7), MOUND, Vector3(0.0, -0.3, -1.0), Vector3.ZERO, Vector3(1.15, 0.95, 1.0))
	for i in 24:
		var angle := rng.randf() * TAU
		var height := rng.randf_range(0.05, 0.9)
		var out := Vector3(cos(angle) * sqrt(1.0 - height * height), height, sin(angle) * sqrt(1.0 - height * height))
		if out.z > 0.55 and height < 0.8:
			continue
		Paint.part(self, Paint.ball(rng.randf_range(0.25, 0.55)), Palette.MOSS.lerp(MOUND, rng.randf()).darkened(rng.randf() * 0.15),
			Vector3(0.0, -0.3, -1.0) + out * Vector3(3.0, 2.5, 2.6), Vector3.ZERO, Vector3(1.0, 0.45, 1.0))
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
	for i in 15:
		var angle := lerpf(-0.45, PI + 0.45, i / 14.0)
		Paint.part(self, Paint.rounded(Vector3(0.5, 0.42, 0.6), 0.45), Palette.FIELD_STONE.darkened(rng.randf() * 0.18),
			Vector3(cos(angle) * 1.4, 1.05 + sin(angle) * 1.4, 1.25), Vector3(0.0, 0.0, rad_to_deg(angle) + 90.0))
	# The round cottage door is authored relative to its house. Place the
	# planks just beyond the turf, with glass behind the raised crossbars.
	var scale_factor := 1.15
	var center := Vector3(0.0, 1.05, 1.76)
	var origin := center - Vector3(0.0, 1.108, 2.963) * scale_factor
	GardenKit.part(self, ROUND_DOOR, GardenKit.Finish.JOINERY, Color.WHITE, origin,
		Vector3.ZERO, Vector3.ONE * scale_factor)
	Props.glow(self, glass, Paint.tube(0.303, 0.303, 0.025, 32),
		center + Vector3(0.0, 0.45, 0.09) * scale_factor, Vector3(90.0, 0.0, 0.0))
	Paint.part(self, Paint.rounded(Vector3(2.4, 0.22, 1.0), 0.3), Palette.FIELD_STONE, Vector3(0.0, 0.0, 1.8))
	_add_sign()
	Props.add_box(self, Vector3(4.6, 4.0, 4.0), Vector3(0.0, 1.6, -0.6))


func _add_sign() -> void:
	var post := Vector3(2.45, 0.0, 1.7)
	GardenKit.part(self, SIGN, GardenKit.Finish.JOINERY, Color.WHITE, post)
	var words := Label3D.new()
	words.text = "Mole Road"
	words.font = CozyTheme.FONT
	words.font_size = 64
	words.pixel_size = 0.0034
	words.outline_size = 0
	words.modulate = Palette.CREAM
	words.shaded = false
	words.position = post + Vector3(0.0, 1.1, 0.154)
	words.double_sided = false
	add_child(words)
