extends Node
## Photographs every hat and piece of clothing for the wardrobe, one 128-pixel cell each: first the
## hats, then the pieces, in the order of data/clothes.json, then the hairstyles of data/looks.json on
## a head. Run it again after adding one or changing
## a model. Needs a screen, or Xvfb.
##
##     godot --path . tools/icons/bake_clothes.tscn

const OUT := "res://assets/ui/clothes.png"
const CELL := 128
const COLUMNS := 8
## A different gnome for each hairstyle: skin tone and hair color.
const SITTERS := [
	["tan", "dark_brown"], ["light", "golden"], ["olive", "black"], ["deep", "black"], ["fair", "copper"],
	["brown", "chestnut"], ["rosy", "auburn"], ["golden", "dark_brown"], ["bronze", "black"], ["rich_brown", "dark_brown"],
	["deep", "black"], ["brown", "black"], ["rich_brown", "chestnut"], ["light", "brown"], ["bronze", "silver"],
]
## Hairstyles that show best from the side or the front.
const TURNS := {"bun": 1.75, "ponytail": 1.55, "puffs": 0.25}


func _ready() -> void:
	var portrait := GnomePortrait.new()
	add_child(portrait)
	# Its camera is aimed here instead.
	portrait.set_process(false)
	var view := portrait._viewport
	view.size = Vector2i.ONE * CELL * 4
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var camera := view.get_camera_3d()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	var looks: Array[Dictionary] = []
	for hat in Garment.hats.size():
		if not Garment.is_bare(hat):
			looks.append({"hat": hat})
	var hats := looks.size()
	for piece in Garment.all():
		if piece.parts.is_empty():
			continue
		looks.append({"hat": 0, piece.slot: piece.id, piece.slot + "_dye": piece.dye})
	var sitter := 0
	for style: String in GnomeProfile.hairs:
		looks.append({"hat": Garment.bare_head(), "hair": style, "skin": SITTERS[sitter % SITTERS.size()][0], "hair_dye": SITTERS[sitter % SITTERS.size()][1]})
		sitter += 1
	var sheet := Image.create_empty(CELL * COLUMNS, CELL * ceili(looks.size() / float(COLUMNS)), false, Image.FORMAT_RGBA8)
	for i in looks.size():
		var look := looks[i]
		var slot: String = "hat" if i < hats else look.keys()[1]
		var parts: Array = Garment.hats[i]["parts"] if slot == "hat" else [] if slot == "hair" else Garment.find(look[slot]).parts
		portrait.model.dress(look.merged({"beard": false}))
		portrait.model.animate(0.0, 0.0, 0.0)
		portrait.model.rotation.y = 0.75 if slot == "shoes" else 0.15 if slot == "glasses" else TURNS.get(look["hair"], 0.7) if slot == "hair" else 0.4
		var shown := parts.map(func(part: Dictionary) -> Mesh:
			return GnomeModel._skinned(Garment.model_of(part)) if part.get("on") == "body" else GardenKit.mesh(Garment.model_of(part)))
		var box := AABB()
		for mesh: MeshInstance3D in portrait.model.find_children("*", "MeshInstance3D", true, false):
			mesh.visible = portrait.model._head.is_ancestor_of(mesh) if slot == "hair" else mesh.mesh in shown
			if mesh.visible:
				# Sleeves are modeled straight out, but hang down.
				var bounds := mesh.global_transform * mesh.get_aabb()
				box = bounds if box.size == Vector3.ZERO else box.merge(bounds)
		camera.size = box.size.length() * 1.1
		var middle := box.get_center()
		camera.look_at_from_position(middle + Vector3(0.0, 0.7 if slot == "shoes" else 0.22, -1.0).normalized() * 4.0, middle)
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
	sheet.save_png(OUT)
	print("%d pictures in %s" % [looks.size(), OUT])
	get_tree().quit()
