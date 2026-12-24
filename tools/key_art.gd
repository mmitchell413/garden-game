extends Node3D
## Standalone lighting and material study. Run tools/key_art.tscn with F6,
## or pass -- --capture to save the reference frames under build/ and exit.
## No session is started. Only this preview uses the compact garden layout.

func _ready() -> void:
	var land := Place.here.map().land.duplicate(true)
	land.erase("approach")
	land.cottage = [0.5, -27.0]
	land.turn = -0.54
	land.pond = [-10.0, -26.0]
	land.pond_radius = 5.3
	land.mushrooms = [[-17.0, -18.5], [2.5, -19.5]]
	land.barrow = [-16.0, -13.0, 0.7]
	land.paths[0] = [[-1.0, -23.8], [-4.6, -20.0], [-6.4, -17.0], [-6.4, -11.0]]
	land.paths[1] = [[-6.4, -17.0], [-7.0, -18.8], [-7.6, -20.8]]
	land.lanterns = [[-1.0, -21.0]]
	land.bushes = [[-16.0, -18.8], [-13.5, -32.0], [4.7, -22.0]]
	land.trees[1] = [-4.0, -32.0, 9.2]
	# Keep the compact cottage and reflecting pool free of trunks.
	land.trees = land.trees.filter(func(tree: Array) -> bool:
		return MapData.point_of(tree).distance_to(MapData.point_of(land.cottage)) > 6.5)
	land.sign = [2.5, -17.0, 1.32]
	land.tunnel = [16.0, -20.0]
	var map := MapData.new(land)
	map.rod = Vector2(-14.0, -21.0)
	# Leave quest props out of the close-up along the water's edge.
	map.mooncaps.clear()
	var sky := SkyRig.new()
	var ground := Ground.new()
	var meadow := Meadow.new()
	var trees := Foliage.new()
	var scenery := Scenery.new()
	var backdrop := Backdrop.new()
	for part in [sky, ground, meadow, trees, scenery, backdrop]:
		add_child(part)
	ground.build(map, ImageTexture.create_from_image(map.field))
	# The staged bed sits outside the build grid. Exclude its footprint from seeding.
	for z in [-14.1, -15.75, -17.4]:
		map.paths.append(PackedVector2Array([Vector2(-16.65, z), Vector2(-8.26, z)]))
	meadow.build(map, ground.ground_material)
	map.paths.resize(map.paths.size() - 3)
	trees.build(map)
	scenery.build(map, ground.pond_material)
	backdrop.build(map, ground.ground_material)
	sky.water_surfaces.append(ground.pond_material)
	var weather := WeatherView.new()
	sky.show_sky(10.6, weather)
	weather.free()
	RenderingServer.global_shader_parameter_set("bloom", 1.0)
	var bed := PlotView.new()
	add_child(bed)
	var kind := PieceKind.find("basic_bed")
	for square in Session.garden.soil.values():
		square.merge({"moisture": 0.47}, true)
	bed.build(kind, Layout.FIRST_BED)
	bed.position = Vector3(-12.28, 0, -15.75)
	for i in 5:
		_crop(bed, "radish", Vector2i(11 - i, 5), kind.height)
		_crop(bed, "lettuce", Vector2i(11 - i, 4), kind.height)
	for i in 2:
		_crop(bed, "tomato", Vector2i(7 - i * 4, 0), kind.height)
	_crop(bed, "marigold", Vector2i(11, 1), kind.height)
	bed.refresh_roots()
	var gardener := GnomeModel.new()
	add_child(gardener)
	gardener.position = map.on_ground(Vector2(-6.38, -16.45))
	gardener.rotation.y = 2.07
	gardener.dress({"hat": 0, "coat": 0, "hat_color": "b73324", "coat_color": "5f6b45"})
	gardener.hold_tool(Garden.Tool.CAN)
	gardener.swing_tool()
	gardener.animate(GnomeModel.SWING_SECONDS * 0.29, 0.0, -0.18)
	var shower := preload("res://src/world/watering.gd").new(gardener.watering_can(), Vector3(-7.94, kind.height, -15.52))
	add_child(shower)
	shower.set_process(false)
	shower._process(shower.POUR)
	var camera := Camera3D.new()
	add_child(camera)
	camera.make_current()
	camera.far = Gnome.SIGHT
	camera.fov = 47
	camera.position = Vector3(-7.24, 1.43, -11.19)
	camera.look_at(Vector3(-7.8, 1.15, -16.32))
	if "--capture" in OS.get_cmdline_user_args():
		await _capture("key-art")
		camera.position = Vector3(-7.34, 1.24, -14.12)
		camera.look_at(Vector3(-7.32, 0.65, -16.03))
		await _capture("key-art-watering")
		camera.position = Vector3(-7.12, 0.94, -12.62)
		camera.look_at(Vector3(-8.41, 0.65, -13.86))
		await _capture("key-art-crops")
		camera.position = Vector3(-9.5, 0.94, -20.7)
		camera.look_at(Vector3(-9.5, -0.28, -24.6))
		await _capture("key-art-pond")
		get_tree().quit()


func _crop(bed: PlotView, id: String, cell: Vector2i, height: float) -> void:
	var species := Species.find(id)
	# "cell" counts half squares from the corner of the bed.
	var spot := Vector2(bed.area.position) + Garden.OldPlots.spot_of(id, cell)
	var number := Session.garden.plants.size() + 1
	var plant := {"species": id, "spot": spot, "growth": species.days, "care": 1.0, "nights": 1}
	Session.garden._put_plant(number, plant.merged(Garden.NEW_PLANT))
	var crop := MeshInstance3D.new()
	crop.mesh = PlantShapes.mesh_for(species, PlantShapes.look_of(Session.garden, number), number)
	var point := (spot - Rect2(bed.area).get_center()) * MapData.SQUARE
	crop.position = Vector3(point.x, height + 0.03, point.y)
	GardenView.pose_crop(crop, id, number, point)
	bed.add_child(crop)
	if id == "tomato":
		var stake := PieceModel.create(PieceKind.find("stake"), Vector2i.ONE)
		stake.position = Vector3(point.x, height, point.y)
		bed.add_child(stake)


func _capture(label: String) -> void:
	for frame in 10:
		await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build"))
	var suffix := "-gl" if RenderingServer.get_current_rendering_method() == "gl_compatibility" else ""
	var error := get_viewport().get_texture().get_image().save_png("res://build/" + label + suffix + ".png")
	if error != OK:
		push_error(error_string(error))
