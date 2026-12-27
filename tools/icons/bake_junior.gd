extends Node
## Takes Junior's portrait for the last cell of details.png, beside Zen's painted one. Run it again after
## changing his model. Needs a screen, or Xvfb.
##
##     godot --path . tools/icons/bake_junior.tscn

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
	var dog := JuniorModel.new()
	view.add_child(dog)
	dog.delight = 1.0
	# His tail would show behind an ear.
	dog._rig.set_bone_pose_scale(dog._index.tail_0, Vector3.ONE * 0.001)
	for i in 60:
		dog.animate(1.0 / 60.0)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 1.02
	view.add_child(camera)
	var middle := Vector3(0.0, 1.27, -0.6)
	camera.look_at_from_position(middle + Vector3(0.13, 0.04, -1.0) * 5.0, middle)
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var image := view.get_texture().get_image()
	image.convert(Image.FORMAT_RGBA8)
	# His ruff ends in a few soft points, like the other portraits.
	for x in LARGE:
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
	var corner := Vector2i(ToolIcons.Detail.JUNIOR % 7, ToolIcons.Detail.JUNIOR / 7) * CELL
	sheet.fill_rect(Rect2i(corner, Vector2i.ONE * CELL), Color.TRANSPARENT)
	sheet.blit_rect(image, Rect2i(Vector2i.ZERO, image.get_size()), corner + (Vector2i.ONE * CELL - image.get_size()) / 2)
	sheet.save_png(SHEET)
	get_tree().quit()
