extends Node
## Photographs every wandering animal for the journal, one 128-pixel cell each, in the order of
## fauna.gd. Run it again after adding an animal or changing a model. Needs a screen, or Xvfb.
##
##     godot --path . tools/icons/bake_fauna.tscn

const OUT := "res://assets/ui/fauna.png"
const CELL := 128
const COLUMNS := 10
## These show their best side from above or in the act of something.
const ACTS := {"red_squirrel": &"sit", "dormouse": &"sit", "ground_squirrel": &"stand", "prairie_chicken": &"boom", "marmot": &"stand", "ermine": &"stand"}
const FROM_ABOVE := ["seven_spot_ladybug", "rose_chafer", "stag_beetle", "red_admiral", "mason_bee", "demoiselle", "meadow_grasshopper", "convergent_ladybug", "differential_grasshopper", "dung_beetle", "rainbow_scarab", "snail_eater", "june_beetle", "golden_buprestid", "bumble_queen", "monarch", "shore_crab", "blenny", "limpet", "dog_whelk", "sea_slug", "alpine_salamander", "alpine_newt", "two_spot_ladybug", "rhinoceros_beetle", "hermanns_tortoise", "mangrove_crab", "fiddler_crab", "leafcutter_ant", "melipona", "anemone", "snakelocks", "urchin", "diadema"]
## Long and flat, so these lie across the picture and are seen from high up.
const FLAT := ["ensatina", "red_eft", "garter_snake", "crayfish", "banana_slug", "starfish", "brittle_star", "cushion_star", "chiton", "jellyfish", "harlequin_beetle", "hercules_beetle", "rosalia", "apollo", "blue_morpho", "mountain_emerald", "spiny_lobster", "cicada"]


func _ready() -> void:
	var view := SubViewport.new()
	view.size = Vector2i.ONE * CELL * 4
	view.transparent_bg = true
	view.own_world_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(view)
	var surroundings := WorldEnvironment.new()
	surroundings.environment = Environment.new()
	surroundings.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	surroundings.environment.ambient_light_color = Color("fff1dc")
	surroundings.environment.ambient_light_energy = 0.75
	view.add_child(surroundings)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, 32, 0)
	sun.light_color = Color("fff0d0")
	sun.light_energy = 0.9
	view.add_child(sun)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	view.add_child(camera)
	var ids := Fauna.KINDS.keys()
	var sheet := Image.create_empty(CELL * COLUMNS, CELL * ceili(ids.size() / float(COLUMNS)), false, Image.FORMAT_RGBA8)
	for i in ids.size():
		var animal := FaunaModel.of(ids[i])
		animal.act = ACTS.get(ids[i], &"look")
		animal.since = 1.5
		view.add_child(animal)
		animal.snap()
		# Facing right, a little towards the reader, like the painted birds.
		var is_flat: bool = ids[i] in FLAT
		animal.rotation.y = -PI / 2.0 - (0.5 if not is_flat else -0.75)
		var middle := animal.transform * animal.bounds().get_center()
		var size := animal.bounds().size.length() * 1.5
		camera.size = size
		camera.look_at_from_position(middle + Vector3(0.0, 2.4 if is_flat else 0.9 if ids[i] in FROM_ABOVE else 0.25, 1.0).normalized() * 8.0, middle)
		for frame in 3:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var image := view.get_texture().get_image()
		image.fix_alpha_edges()
		image = image.get_region(image.get_used_rect())
		var share := (CELL - 6.0) / maxi(image.get_width(), image.get_height())
		image.resize(roundi(image.get_width() * share), roundi(image.get_height() * share), Image.INTERPOLATE_LANCZOS)
		var corner := Vector2i(i % COLUMNS, i / COLUMNS) * CELL + (Vector2i.ONE * CELL - image.get_size()) / 2
		sheet.blit_rect(image, Rect2i(Vector2i.ZERO, image.get_size()), corner)
		animal.free()
	sheet.save_png(OUT)
	print("%d animals in %s" % [ids.size(), OUT])
	get_tree().quit()
