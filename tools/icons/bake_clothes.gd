extends Node
## Photographs every hat and piece of clothing for the wardrobe, one 128-pixel cell each: first the
## hats, then the pieces, in the order of data/clothes.json. Run it again after adding one or changing
## a model. Needs a screen, or Xvfb.
##
##     godot --path . tools/icons/bake_clothes.tscn

const OUT := "res://assets/ui/clothes.png"
const CELL := 128
const COLUMNS := 8
## What each piece is shown in, when the dye it starts with would hide how it is made.
const DYES := {
	"sweater": "teal", "t_shirt": "sky", "checked_shirt": "brick", "striped_jersey": "blue", "knit_vest": "sage", "raincoat": "sunflower",
	"apron": "sage", "shorts": "blue", "patched_pants": "blue", "rolled_jeans": "blue", "knickerbockers": "ochre", "striped_leggings": "berry",
	"sandals": "tan", "clogs": "sunflower", "sneakers": "cherry", "rain_boots": "sunflower", "curly_shoes": "moss",
	"flower_glasses": "rose", "heart_glasses": "cherry", "square_glasses": "ink",
}


func _ready() -> void:
	var portrait := GnomePortrait.new()
	portrait.set_process(false)
	add_child(portrait)
	var view := portrait._viewport
	view.size = Vector2i.ONE * CELL * 4
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var camera := view.get_camera_3d()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	var looks: Array[Dictionary] = []
	for hat in Garment.hats.size():
		looks.append({"hat": hat})
	for piece in Garment.all():
		if piece.parts.is_empty():
			continue
		looks.append({"hat": 0, piece.slot: piece.id, piece.slot + "_dye": DYES.get(piece.id, Garment.slots[piece.slot]["dye"])})
	var sheet := Image.create_empty(CELL * COLUMNS, CELL * ceili(looks.size() / float(COLUMNS)), false, Image.FORMAT_RGBA8)
	for i in looks.size():
		var look := looks[i]
		var slot: String = "hat" if i < Garment.hats.size() else look.keys()[1]
		var parts: Array = Garment.hats[i]["parts"] if slot == "hat" else Garment.find(look[slot]).parts
		portrait.model.dress(look.merged({"beard": false}))
		portrait.model.animate(0.0, 0.0, 0.0)
		portrait.model.rotation.y = 0.75 if slot == "shoes" else 0.15 if slot == "glasses" else 0.4
		var shown := parts.map(func(part: Dictionary) -> Mesh:
			return GnomeModel._skinned(Garment.model_of(part)) if part.get("on") == "body" else GardenKit.mesh(Garment.model_of(part)))
		var box := AABB()
		for mesh: MeshInstance3D in portrait.model.find_children("*", "MeshInstance3D", true, false):
			mesh.visible = mesh.mesh in shown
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
