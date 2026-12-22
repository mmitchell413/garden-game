class_name MoleRoad
extends StaticBody3D
## The round door into the hill. Moles dug the tunnels behind it, and they lead to every
## garden the gnomes look after.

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
	for i in 7:
		var angle := rng.randf_range(-0.2, PI + 0.2)
		var at := Vector3(cos(angle) * 2.75, 1.0 + sin(angle) * 0.9, 0.0 - rng.randf())
		Paint.part(self, Paint.ball(0.1), [Palette.CREAM, Palette.BUTTER, Color("9a86c4")][i % 3], at)
	# A ring of stones around the door.
	Paint.part(self, Paint.tube(1.42, 1.42, 0.5, 26), EARTH, Vector3(0.0, 1.05, 1.15), Vector3(90.0, 0.0, 0.0))
	for i in 15:
		var angle := lerpf(-0.45, PI + 0.45, i / 14.0)
		Paint.part(self, Paint.rounded(Vector3(0.5, 0.42, 0.6), 0.45), Palette.FIELD_STONE.darkened(rng.randf() * 0.18),
			Vector3(cos(angle) * 1.4, 1.05 + sin(angle) * 1.4, 1.25), Vector3(0.0, 0.0, rad_to_deg(angle) + 90.0))
	Paint.part(self, Paint.tube(1.18, 1.18, 0.3, 28), Palette.MUSTARD.darkened(0.12), Vector3(0.0, 1.05, 1.36), Vector3(90.0, 0.0, 0.0))
	for x: float in [-0.7, -0.35, 0.0, 0.35, 0.7]:
		Paint.part(self, Paint.box(Vector3(0.04, 2.3 * sqrt(1.0 - x * x * 0.75), 0.05)), Palette.DARK_OAK, Vector3(x, 1.05, 1.51))
	Props.glow(self, glass, Paint.tube(0.3, 0.3, 0.1, 20), Vector3(0.0, 1.5, 1.52), Vector3(90.0, 0.0, 0.0))
	Paint.part(self, Paint.ball(0.1), Palette.TIN.darkened(0.2), Vector3(0.78, 1.0, 1.58))
	Paint.part(self, Paint.rounded(Vector3(2.4, 0.22, 1.0), 0.3), Palette.FIELD_STONE, Vector3(0.0, 0.0, 1.8))
	_add_sign()
	Props.add_box(self, Vector3(4.6, 4.0, 4.0), Vector3(0.0, 1.6, -0.6))


func _add_sign() -> void:
	var board := Vector3(2.35, 1.25, 1.7)
	Paint.part(self, Paint.tube(0.07, 0.06, 1.3, 8), Palette.DARK_OAK, Vector3(board.x, 0.6, board.z - 0.06))
	Paint.part(self, Paint.box(Vector3(1.5, 0.5, 0.08)), Palette.HONEY_OAK, board, Vector3(0.0, 0.0, -2.0))
	var words := Label3D.new()
	words.text = "Mole Road"
	words.font = CozyTheme.FONT
	words.font_size = 64
	words.pixel_size = 0.0034
	words.outline_size = 0
	words.modulate = Palette.CREAM
	words.shaded = false
	words.position = board + Vector3(0.0, 0.0, 0.05)
	words.rotation_degrees.z = -2.0
	add_child(words)
