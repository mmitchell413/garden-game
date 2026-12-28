extends Node
## Paints the framed portraits of the companions for the cottage wall. Run it again after changing one
## of their models. Needs a screen, or Xvfb.
##
##     godot --path . tools/icons/bake_portraits.tscn

const OUT := "res://assets/ui/portraits/%s.png"
const SIZE := Vector2i(336, 392)
const FINE := 2
## Behind each of them: the light in the middle, the shade around it, and flowers.
const BACKDROPS := {
	"zen": [Color("dfe3b4"), Color("7f9a6d"), Color("c9a0c4")],
	"junior": [Color("cfe4e2"), Color("6f9ba0"), Color("f3e6c0")],
	"pebble": [Color("e6e2ae"), Color("8fa05e"), Color("f2d27a")],
	"hazel": [Color("dbe6cf"), Color("5f8f86"), Color("f4ead0")],
	"puddle": [Color("d3e6e4"), Color("5f97a0"), Color("f0cf6a")],
	"clover": [Color("f8e6bd"), Color("d3a268"), Color("f6f0e0")],
}


func _ready() -> void:
	var view := SubViewport.new()
	view.size = SIZE * FINE
	view.transparent_bg = true
	view.own_world_3d = true
	view.msaa_3d = Viewport.MSAA_4X
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(view)
	var surroundings := WorldEnvironment.new()
	surroundings.environment = Environment.new()
	surroundings.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	surroundings.environment.ambient_light_color = Color("fff1dc")
	surroundings.environment.ambient_light_energy = 0.55
	view.add_child(surroundings)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38, 148, 0)
	sun.light_color = Color("fff0d0")
	sun.light_energy = 0.62
	view.add_child(sun)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	view.add_child(camera)
	for id: String in BACKDROPS:
		var sitter: Node3D
		var middle := Vector3(0.0, 0.92, -0.2)
		if id == "clover":
			sitter = preload("res://src/world/clover.gd").new()
			view.add_child(sitter)
			# She faces the other way.
			sitter.rotation.y = PI
			sitter.show()
			sitter.model.pose(0.1, 1.0, 0.25, 0.4)
			middle = Vector3(0.0, 0.4, 0.0)
			camera.size = 1.0
		else:
			var pet: PetModel = ZenModel.new() if id == "zen" else TurtleModel.new() if id == "pebble" else HazelModel.new() if id == "hazel" else DuckModel.new() if id == "puddle" else JuniorModel.new()
			sitter = pet
			view.add_child(pet)
			pet.pose = PetModel.Pose.SIT
			if pet is JuniorModel:
				pet.delight = 1.0
			pet.gaze = Vector2(0.05, 0.3)
			pet.snap()
			for i in 80:
				pet.animate(1.0 / 60.0)
			camera.size = 1.5 if id == "zen" else 1.75
			middle.y = 0.92 if id == "zen" else 1.12
			if id == "pebble":
				camera.size = 0.9
				middle = Vector3(0.0, 0.25, -0.07)
			elif id == "hazel":
				camera.size = 1.0
				middle = Vector3(0.0, 0.68, -0.05)
			elif id == "puddle":
				camera.size = 1.02
				middle = Vector3(0.0, 0.49, -0.17)
		# A duck's eyes are at the sides of her head, and so is the blue on her wing.
		var from := Vector3(-1.0, 0.16, -0.62) if id == "puddle" else Vector3(-0.55, 0.12, -1.0)
		camera.look_at_from_position(middle + from * 5.0, middle)
		for i in 3:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var picture := _backdrop(BACKDROPS[id])
		var image := view.get_texture().get_image()
		image.convert(Image.FORMAT_RGBA8)
		image.fix_alpha_edges()
		image.resize(SIZE.x, SIZE.y, Image.INTERPOLATE_LANCZOS)
		picture.blend_rect(image, Rect2i(Vector2i.ZERO, SIZE), Vector2i.ZERO)
		_brush(picture)
		picture.save_png(OUT % id)
		sitter.free()
	get_tree().quit()


## Loose dabs of color, lighter in the middle, and a few flowers at the foot.
func _backdrop(colors: Array) -> Image:
	var picture := Image.create_empty(SIZE.x, SIZE.y, false, Image.FORMAT_RGBA8)
	picture.fill(colors[1])
	var dice := RandomNumberGenerator.new()
	dice.seed = 7
	for i in 900:
		var at := Vector2(dice.randf() * SIZE.x, dice.randf() * SIZE.y)
		var far := (at / Vector2(SIZE) - Vector2(0.5, 0.42)).length() * 1.7
		var tone: Color = (colors[0] as Color).lerp(colors[1], smoothstep(0.1, 1.0, far + dice.randf_range(-0.12, 0.12)))
		_dab(picture, at, Vector2(dice.randf_range(14, 30), dice.randf_range(6, 12)), dice.randf_range(-0.9, -0.3), tone, 0.5)
	for i in 26:
		var at := Vector2(dice.randf() * SIZE.x, SIZE.y * dice.randf_range(0.78, 0.98))
		_dab(picture, at + Vector2(0, 14), Vector2(3, 16), dice.randf_range(-0.2, 0.2), (colors[1] as Color).darkened(0.25), 0.8)
		for k in 5:
			_dab(picture, at + Vector2.from_angle(k * TAU / 5.0) * 5.0, Vector2(5, 4), k * TAU / 5.0, colors[2], 0.85)
		_dab(picture, at, Vector2(3, 3), 0.0, Color("e0a040"), 1.0)
	return picture


func _dab(picture: Image, at: Vector2, half: Vector2, turn: float, tone: Color, strength: float) -> void:
	var reach := ceili(maxf(half.x, half.y))
	for y in range(maxi(int(at.y) - reach, 0), mini(int(at.y) + reach, SIZE.y)):
		for x in range(maxi(int(at.x) - reach, 0), mini(int(at.x) + reach, SIZE.x)):
			var off := (Vector2(x, y) - at).rotated(-turn) / half
			var soft := 1.0 - smoothstep(0.7, 1.0, off.length())
			if soft > 0.0:
				picture.set_pixel(x, y, picture.get_pixel(x, y).lerp(tone, soft * strength))


## Every pixel takes the mean of its calmest neighborhood, which leaves flat strokes with crisp edges.
func _brush(picture: Image) -> void:
	const R := 3
	var source: Image = picture.duplicate()
	var data := source.get_data()
	var wide := SIZE.x
	for y in SIZE.y:
		for x in wide:
			var calmest := INF
			var best := Color.BLACK
			for q: Vector2i in [Vector2i(-R, -R), Vector2i(0, -R), Vector2i(-R, 0), Vector2i.ZERO]:
				var sum := Vector3.ZERO
				var squares := 0.0
				var count := 0
				for v in range(maxi(y + q.y, 0), mini(y + q.y + R + 1, SIZE.y)):
					for u in range(maxi(x + q.x, 0), mini(x + q.x + R + 1, wide)):
						var i := (v * wide + u) * 4
						var c := Vector3(data[i], data[i + 1], data[i + 2])
						sum += c
						squares += c.length_squared()
						count += 1
				var spread := squares / count - (sum / count).length_squared()
				if spread < calmest:
					calmest = spread
					best = Color(sum.x / count / 255.0, sum.y / count / 255.0, sum.z / count / 255.0)
			picture.set_pixel(x, y, best)
