extends Node
## Takes Junior's, Pebble's, Hazel's and Puddle's portraits for the last cells of details.png, beside Zen's painted one. Run it
## again after changing a model. Needs a screen, or Xvfb.
##
##     godot --path . tools/icons/bake_pets.tscn

const SHEET := "res://assets/ui/details.png"
const CELL := 128
const LARGE := 512


func _ready() -> void:
	var view := SubViewport.new()
	view.size = Vector2i.ONE * LARGE
	view.transparent_bg = true
	view.own_world_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(view)
	var surroundings := WorldEnvironment.new()
	surroundings.environment = Environment.new()
	surroundings.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	surroundings.environment.ambient_light_color = Color("fff1dc")
	surroundings.environment.ambient_light_energy = 0.55
	view.add_child(surroundings)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 158, 0)
	sun.light_color = Color("fff0d0")
	sun.light_energy = 0.6
	view.add_child(sun)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	view.add_child(camera)
	var dog := JuniorModel.new()
	view.add_child(dog)
	dog.delight = 1.0
	# His tail would show behind an ear.
	dog._rig.set_bone_pose_scale(dog._index.tail_0, Vector3.ONE * 0.001)
	camera.size = 1.02
	var middle := Vector3(0.0, 1.27, -0.6)
	camera.look_at_from_position(middle + Vector3(0.13, 0.04, -1.0) * 5.0, middle)
	await _take(view, dog, ToolIcons.Detail.JUNIOR, true)
	dog.free()
	# Pebble is small enough to show whole, shell and all.
	var turtle := TurtleModel.new()
	turtle.pose = PetModel.Pose.SIT
	view.add_child(turtle)
	camera.size = 1.1
	middle = Vector3(0.0, 0.25, -0.07)
	camera.look_at_from_position(middle + Vector3(-0.75, 0.28, -1.0) * 5.0, middle)
	await _take(view, turtle, ToolIcons.Detail.PEBBLE, false)
	turtle.free()
	var squirrel := HazelModel.new()
	squirrel.pose = PetModel.Pose.SIT
	view.add_child(squirrel)
	squirrel.snap()
	squirrel._rig.set_bone_pose_scale(squirrel._index.tail_0, Vector3.ONE * 0.001)
	sun.light_energy = 0.8
	camera.size = 0.74
	middle = Vector3(0.0, 0.83, -0.2)
	camera.look_at_from_position(middle + Vector3(-0.22, 0.04, -1.0) * 5.0, middle)
	await _take(view, squirrel, ToolIcons.Detail.HAZEL, true)
	squirrel.free()
	var duck := DuckModel.new()
	view.add_child(duck)
	duck.snap()
	camera.size = 0.72
	middle = Vector3(0.0, 0.70, -0.32)
	camera.look_at_from_position(middle + Vector3(-0.62, 0.06, -1.0) * 5.0, middle)
	await _take(view, duck, ToolIcons.Detail.PUDDLE, true)
	get_tree().quit()


func _take(view: SubViewport, pet: PetModel, cell: int, has_hem: bool) -> void:
	for i in 60:
		pet.animate(1.0 / 60.0)
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var image := view.get_texture().get_image()
	image.convert(Image.FORMAT_RGBA8)
	# His ruff ends in a few soft points, like the other portraits.
	for x in LARGE if has_hem else 0:
		var u := x / float(LARGE) * 2.0 - 1.0
		var hem := LARGE * (0.93 - 0.72 * u * u - 0.028 * absf(sin(u * 13.0)))
		for y in range(maxi(int(hem) - 3, 0), LARGE):
			var pixel := image.get_pixel(x, y)
			pixel.a *= clampf((hem - y) / 3.0, 0.0, 1.0)
			image.set_pixel(x, y, pixel)
	image.fix_alpha_edges()
	image = image.get_region(image.get_used_rect())
	var share := (CELL - 10.0) / maxi(image.get_width(), image.get_height())
	image.resize(roundi(image.get_width() * share), roundi(image.get_height() * share), Image.INTERPOLATE_LANCZOS)
	var sheet := Image.load_from_file(ProjectSettings.globalize_path(SHEET))
	var corner := Vector2i(cell % 7, cell / 7) * CELL
	if sheet.get_height() < corner.y + CELL:
		var taller := Image.create(sheet.get_width(), corner.y + CELL, false, sheet.get_format())
		taller.blit_rect(sheet, Rect2i(Vector2i.ZERO, sheet.get_size()), Vector2i.ZERO)
		sheet = taller
	sheet.fill_rect(Rect2i(corner, Vector2i.ONE * CELL), Color.TRANSPARENT)
	sheet.blit_rect(image, Rect2i(Vector2i.ZERO, image.get_size()), corner + (Vector2i.ONE * CELL - image.get_size()) / 2)
	sheet.save_png(SHEET)
