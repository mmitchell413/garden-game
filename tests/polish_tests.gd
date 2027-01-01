extends Node
## Checks of invites, keys, settings, sounds and art. Run with tests/run.sh.

const EVERY_SOUND: Array[String] = [
	"dig", "till", "chop", "crack", "plant", "water", "snip", "pick", "pull", "knock", "step_grass", "step_stone",
	"step_wood", "step_snow", "step_sand", "page", "tap", "dull", "coins", "door", "robin", "songbird",
	"dove", "owl", "gull", "bee", "frog", "voice", "thunder", "cue_sprout", "cue_harvest", "cue_discover",
	"cue_night", "tune_title",
	"cast", "plop", "bite", "splash", "bounce", "hop", "shells", "wool", "moss", "shutter", "compost",
	"basket", "net", "honey", "gate", "creak", "rope", "mailbox", "cue_friend", "meow", "purr", "clink", "rattle", "tock", "drip",
]

var _failures := 0
var _checks := 0


func _ready() -> void:
	_test_garden_kit()
	_test_leaf_surfaces()
	_test_construction()
	_test_soil_models()
	_test_stepping_stones()
	_test_gnome()
	_test_tool_strokes()
	_test_painted_materials()
	_test_tools()
	_test_first_person_tools()
	_test_camera_views()
	_test_woodland()
	_test_environment_surfaces()
	_test_meadow()
	_test_butterfly_wings()
	_test_wildlife_motion()
	_test_cottage()
	_test_regional_homes()
	_test_boundaries()
	_test_invites()
	_test_private_addresses()
	_test_sounds()
	_test_garden_music()
	_test_soundscape()
	_test_key_names()
	_test_changing_keys()
	_test_controller()
	_test_no_mark_is_left()
	_test_guide()
	_test_news_card()
	await _test_medal_shortcut()
	_test_journal_ui()
	_test_wardrobe()
	await _test_inventory()
	await _test_seed_packets()
	await _test_shared_stock()
	_test_build_collection()
	_test_nodes_view()
	await _test_garden_menu()
	await _test_decisions()
	_test_older_keys()
	_test_door()
	_test_opening_to_friends()
	await _test_held_notes()
	print("%d checks, %d failed" % [_checks, _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _check(passed: bool, what: String) -> void:
	_checks += 1
	if not passed:
		_failures += 1
		printerr("FAILED: ", what)


func _equal(actual: Variant, expected: Variant, what: String) -> void:
	_check(actual == expected, "%s: expected %s, got %s" % [what, expected, actual])


func _test_garden_kit() -> void:
	for scene in [GardenKit.CAN, GardenKit.GRIP, GardenKit.WAVE, GardenKit.SLEEVE,
			GardenKit.POST, GardenKit.BOARD, GardenKit.TOMATO, GardenKit.CALYX, GardenKit.RADISH]:
		var mesh := GardenKit.mesh(scene)
		_equal(mesh.get_surface_count(), 1, scene.resource_path + " has one painted surface")
		var arrays := mesh.surface_get_arrays(0)
		var count: int = arrays[Mesh.ARRAY_VERTEX].size()
		_equal(arrays[Mesh.ARRAY_COLOR].size(), count, scene.resource_path + " has vertex colors")
		_check(arrays[Mesh.ARRAY_INDEX].size() > 0, scene.resource_path + " is indexed")
	for kind in ["basic_bed", "raised_bed"]:
		for size: Vector2i in [Vector2i(1, 3), Vector2i(6, 2)]:
			var model := PieceModel.create(PieceKind.find(kind), size)
			var bounds := (model.get_child(0) as MeshInstance3D).mesh.get_aabb()
			var extra := Vector2(bounds.size.x, bounds.size.z) - Vector2(size) * MapData.SQUARE
			_check(extra.x > 0.0 and extra.y > 0.0 and extra.x < 0.65 and extra.y < 0.65,
				"%s rails fit the footprint %s" % [kind, size])
			model.free()
	for texture: Texture2D in [ToolIcons.songbird(0), ToolIcons.item("flower_vase/marigold", 42),
			ToolIcons.ribbon("c84130", 42), ToolIcons.shadow("pea", Color.BLACK, 42), ToolIcons.weather(DayWeather.Kind.SUN, 42)]:
		_equal(texture.get_size(), Vector2(42, 42), "the icon fits its logical slot")
		var source := texture.get_image()
		_check(source.get_width() >= 128 and source.has_mipmaps(), "the icon retains high-resolution pixels")
	var pictures := {}
	for group in [[Market.WINGS.GUIDE.BIRD_NAMES, ToolIcons.songbird],
			[Market.WINGS.NAMES, ToolIcons.insect], [Market.FISH.NAMES, ToolIcons.fish]]:
		for i in group[0].size():
			_check_icon(pictures, group[0][i], group[1].call(i))
	for id: String in Fauna.KINDS:
		_check_icon(pictures, id, ToolIcons.fauna(id))
	for id: String in Market.COMPANIONS:
		_check_icon(pictures, id, ToolIcons.visitor(id))
	for piece in PieceKind.in_group("decor"):
		_check_icon(pictures, piece.id, ToolIcons.item(piece.id))
	var icons := {}
	for species in Species.all():
		var texture := ToolIcons.plant(species, 34)
		_equal(texture.get_size(), Vector2(34, 34), species.id + " fits the stall row")
		var icon := texture.get_image()
		_check(icon.get_width() >= 128 and icon.has_mipmaps(), species.id + " keeps its painted detail")
		_check(icon.get_used_rect().has_area(), species.id + " has a visible icon")
		var fingerprint := hash(icon.get_data())
		_check(not icons.has(fingerprint), species.id + " has a distinct icon")
		icons[fingerprint] = true
		var stages := [Vector2(0, -1), Vector2(0.5, -1), Vector2(1, 1 if species.has_flowers else -1)]
		if species.has_flowers:
			stages.append_array([Vector2(0.8, 0.2), Vector2(0.9, 0.6)])
		for stage: Vector2 in stages:
			var label := "%s %s" % [species.id, stage]
			var look := {"size": stage.x, "fruit": stage.y, "bare": false}
			var plant := PlantShapes.mesh_for(species, look, 0)
			_equal(plant.get_surface_count(), 1, label + " batches produce with leaves")
			var arrays := plant.surface_get_arrays(0)
			var count: int = arrays[Mesh.ARRAY_VERTEX].size()
			_check(count > 0 and plant.get_aabb().is_finite(), label + " has geometry")
			_equal(arrays[Mesh.ARRAY_COLOR].size(), count, label + " has health and color data")
			_equal(arrays[Mesh.ARRAY_TEX_UV].size(), count, label + " has wind data")
			_equal(arrays[Mesh.ARRAY_TEX_UV2].size(), count, label + " has leaf coordinates")


func _check_icon(pictures: Dictionary, id: String, texture: Texture2D) -> void:
	var image := texture.get_image()
	var pixels := hash(image.get_data())
	_check(image.get_used_rect().has_area(), "%s has a visible icon" % id)
	_check(not pictures.has(pixels), "%s has a unique icon" % id)
	pictures[pixels] = id


func _test_leaf_surfaces() -> void:
	# Different cross sections must keep the tip, both edges and centre
	# when simplified, including when the blade follows another mesh.
	for columns in [7, 13, 109]:
		var order := range(9 * columns)
		var indices := PlantMesh._reduced_grid(order, 21, columns)
		var valid := true
		for index in indices:
			valid = valid and index >= 21 and index < 21 + order.size()
		_check(valid, "distant leaf indices stay on their own blade")
		for edge in [0, int(columns / 2), columns - 1]:
			_check(21 + 8 * columns + edge in indices, "distant blade retains its final cross section")
	for id in ["radish", "lettuce", "tomato"]:
		var plant := PlantShapes.mesh_for(Species.find(id), {"size": 1.0, "fruit": 1.0, "bare": false}, 1)
		var arrays := plant.surface_get_arrays(0)
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var coords: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
		var healthy := true
		var margins := 0
		for i in normals.size():
			if coords[i].x > 0.0:
				healthy = healthy and normals[i].is_finite() and normals[i].length_squared() > 0.98
				if coords[i].y == 1.0:
					margins += 1
		_check(healthy and margins > 0, id + " has lit leaf margins and unit normals")


func _test_gnome() -> void:
	var model := GnomeModel.new()
	var profiles: Array[Dictionary] = []
	for i in Garment.hats.size():
		if not Garment.is_bare(i):
			profiles.append(GnomeProfile.create("Gnome", i))
	for neighbor in Neighbor.all():
		profiles.append(neighbor.look)
	for profile in profiles:
		model.dress(profile)
		var parts := model.find_children("*", "MeshInstance3D", true, false)
		var meshes := parts.map(func(part: MeshInstance3D) -> Mesh: return part.mesh)
		_check(GardenKit.mesh(_hat_model(profile["hat"])) in meshes, "hat follows profile")
		_equal(GardenKit.mesh(GnomeModel.BEARD) in meshes, profile["beard"], "beard follows profile")
		for part: Dictionary in GnomeProfile.hairs[profile.get("hair", "short")]["parts"]:
			_check(GardenKit.mesh(Garment.model_of(part)) in meshes, "hair follows profile")
		_equal(GardenKit.mesh(preload("res://assets/models/gnome_bun.glb")) in meshes, profile.get("hair") == "bun", "only a bun has a bun")
		_equal(GardenKit.mesh(preload("res://assets/models/gnome_tassel.glb")) in meshes, profile["hat"] == 1, "tassel follows floppy hat")
	_equal(model._rig.get_bone_count(), 5, "coat binds torso and both sleeves")
	_test_clothes(model)
	_test_hair_and_skin(model)
	var coat := GnomeModel._skinned(Garment.model_of(Garment.find("wool_coat").parts[0])).surface_get_arrays(0)
	var weights: PackedFloat32Array = coat[Mesh.ARRAY_WEIGHTS]
	var bones: PackedInt32Array = coat[Mesh.ARRAY_BONES]
	var active := {}
	var normalized := true
	for i in range(0, weights.size(), 4):
		var total := 0.0
		for j in 4:
			total += weights[i + j]
			if weights[i + j] > 0.0:
				active[bones[i + j]] = true
		normalized = normalized and absf(total - 1.0) < 0.0001
	_check(normalized and active.size() == 5, "normalized weights cover both shoulders and wrists")
	model.wave()
	model.animate(0.4, 0.0, 0.0)
	_equal(model._gloves[1].mesh, GardenKit.mesh(GardenKit.WAVE), "raised palm opens")
	model.animate(GnomeModel.WAVE_SECONDS, 0.0, 0.0)
	_equal(model._gloves[1].mesh, GardenKit.mesh(GnomeModel.HAND), "relaxed palm returns")
	for tool in ToolModel.LONG:
		model.hold_tool(tool)
		model.wave()
		model.animate(0.4, 0.0, 0.0)
		_equal(model._gloves[0].mesh, GardenKit.mesh(GardenKit.WAVE), "supporting hand waves")
		model.animate(GnomeModel.WAVE_SECONDS, 0.0, 0.0)
		_equal(model._gloves[0].mesh, GardenKit.mesh(GardenKit.GRIP), "supporting hand grips again")
		model.swing_tool()
		var rear := ToolModel.CROSSBAR if tool == Garden.Tool.SHOVEL else ToolModel.HOE_END
		for frame in 11:
			model.animate(GnomeModel.SWING_SECONDS / 10.0, 2.0, 0.0)
			var shaft := model._arms[1].transform * model._held.transform
			for i in 2:
				var glove := model._arms[i].transform * model._gloves[i].transform
				var grip := shaft * (ToolModel.SUPPORT if i == 0 else rear)
				_check(glove.origin.is_equal_approx(grip), "glove follows handle")
				_check(is_equal_approx(glove.basis.y.length(), 1.3), "glove keeps its size")
	model.hold_tool(Garden.Tool.CAN)
	model.animate(1.5, 0.0, 0.0)
	model.swing_tool()
	model.animate(GnomeModel.SWING_SECONDS * 0.5, 0.0, 0.0)
	_check((model._arms[1].basis * model._held.basis * Vector3.FORWARD).y < 0, "rose tips down")
	_check(model._torso.rotation.x < 0.0, "gnome leans into the pour")
	model.animate(GnomeModel.SWING_SECONDS, 0.0, 0.0)
	_check(model._torso.transform.is_equal_approx(Transform3D.IDENTITY), "torso returns to rest")
	for arm in model._arms:
		_check(arm.scale.is_equal_approx(Vector3.ONE), "sleeves return to resting length")
	model.free()


## Check the working ends in the gnome's frame, including the shift of weight at the hips.
func _edge(model: GnomeModel) -> Vector3:
	var wrist := model._torso.transform * model._arms[1].transform
	return wrist * model._gloves[1].position + wrist.basis * model._held.basis * ToolModel.EDGES[model._tool]


func _test_tool_strokes() -> void:
	var model := GnomeModel.new()
	model.dress(GnomeProfile.create("Pip", 0))
	var saved := Settings.less_motion
	Settings.less_motion = false
	for tool in [Garden.Tool.PICK, Garden.Tool.HATCHET]:
		model.hold_tool(tool)
		var rest := _edge(model)
		model.swing_tool(Vector3(0, 0.41, -1.2))
		model.animate(ToolModel.HIT_SECONDS * 0.5, 0.0, -0.4)
		var high := _edge(model)
		model.animate(ToolModel.HIT_SECONDS * 0.5, 0.0, -0.4)
		var hit := _edge(model)
		_check(high.y > rest.y + 0.45 and hit.y < high.y - 0.55, "the head swings down from above the shoulder")
		_check(hit.z < high.z - 0.25, "the edge moves forward on the downswing")
		model.animate(0.04, 0.0, -0.4)
		_check(_edge(model).y > hit.y, "the edge rebounds on impact")
		model.animate(ToolBelt.REPEAT_SECONDS - ToolModel.HIT_SECONDS - 0.04, 0.0, -0.4)
		var before := _edge(model)
		model.swing_tool(Vector3(0, 0.41, -1.2))
		model.animate(0.0, 0.0, -0.4)
		_check(_edge(model).is_equal_approx(before), "a repeated swing continues from the last pose")
		model.animate(ToolModel.SWING_SECONDS, 0.0, -0.4)
		_check(_edge(model).is_equal_approx(rest), "the edge settles back to rest")
	model.hold_tool(Garden.Tool.SHOVEL)
	for height: float in [0.0, 0.24, 0.5]:
		model.swing_tool(Vector3(0, height, -1.3))
		model.animate(ToolModel.HIT_SECONDS, 0.0, -0.6)
		_check(_edge(model).y < height - 0.12, "the shovel digs into the soil at each bed height")
		model.animate(0.13, 0.0, -0.6)
		_check(_edge(model).y > height + 0.1, "the scoop clears the bed on the way out")
		model.animate(ToolModel.SWING_SECONDS, 0.0, -0.6)
	model.hold_tool(Garden.Tool.HOE)
	model.swing_tool(Vector3(0, 0.24, -1.2))
	model.animate(ToolModel.HIT_SECONDS, 0.0, -0.5)
	var furthest := _edge(model)
	model.animate(0.13, 0.0, -0.5)
	_check(_edge(model).z > furthest.z + 0.15, "the hoe rakes back towards the gnome")
	model.free()
	Settings.less_motion = saved


## Every piece goes with every other, and bare skin shows only where nothing covers it.
func _test_clothes(model: GnomeModel) -> void:
	for slot: String in Garment.slots:
		_equal(Garment.worn({}, slot).slot, slot, "there is something to start with")
		_check(Garment.dyes(slot).has(Garment.slots[slot]["dye"]), "in a dye that exists")
	for piece in Garment.all():
		for part: Dictionary in piece.parts:
			_check(Garment.model_of(part) != null, "%s has its models" % piece.title)
			if part["on"] == "body":
				var arrays := GnomeModel._skinned(Garment.model_of(part)).surface_get_arrays(0)
				_equal(Array(arrays[Mesh.ARRAY_BONES] as PackedInt32Array).max(), 4, "both sleeves of the %s bend" % piece.title)
	for i in Garment.hats.size():
		model.dress(GnomeProfile.create("Gnome", i))
		var worn := model.find_children("*", "MeshInstance3D", true, false).map(func(part: MeshInstance3D) -> Mesh: return part.mesh)
		for part: Dictionary in Garment.hats[i]["parts"]:
			_check(GardenKit.mesh(Garment.model_of(part)) in worn, "%s is all there" % Garment.hats[i]["name"])
		_equal(GardenKit.mesh(preload("res://assets/models/clothes/hair_top.glb")) in worn, Garment.hats[i].get("open", false), "hair shows on top only in a wreath or without a hat")
	_equal(ToolIcons.CLOTHES.get_height(), 128 * ceili((Garment.hats.size() - 1 + GnomeProfile.hairs.size() + Garment.all().filter(func(piece: Garment) -> bool: return not piece.parts.is_empty()).size()) / 8.0), "every piece has its picture")
	for top in Garment.all("top"):
		for bottom in Garment.all("bottom"):
			for shoes in Garment.all("shoes"):
				model.dress(GnomeProfile.create("Gnome", 0, {"top": top.id, "bottom": bottom.id, "shoes": shoes.id}))
				var meshes := model.find_children("*", "MeshInstance3D", true, false).map(func(part: MeshInstance3D) -> Mesh: return part.mesh)
				_equal(GardenKit.mesh(GnomeModel.ARM) in meshes, "arms" in top.bares, "arms are bare under short sleeves")
				_equal(GardenKit.mesh(GnomeModel.FOOT) in meshes, shoes.id == "sandals", "feet are bare in sandals")
				_equal(GardenKit.mesh(GnomeModel.LEG) in meshes, "legs" in bottom.bares or shoes.id == "sandals" and not bottom.is_stocking, "legs show below shorts and skirts and above sandals")
	model.dress(GnomeProfile.create("Gnome", 0, {"top": "sundress", "bottom": "pleated_skirt"}))
	_equal(model._skirts.size(), 1, "a dress hides the skirt below it")
	model.dress(GnomeProfile.create("Gnome", 0, {"bottom": "pleated_skirt"}))
	_equal(model._skirts.size(), 2, "a skirt and its pin hang from the waist")
	model.sit(0.0, 0.0, 0.0)
	_check(model._skirts.all(func(skirt: Node3D) -> bool: return skirt.scale.y < 0.6), "skirts gather on the lap")
	model.animate(0.0, 0.0, 0.0)
	_check(model._skirts.all(func(skirt: Node3D) -> bool: return is_equal_approx(skirt.scale.y, 1.0)), "and fall back on standing up")
	var tail := GardenKit.mesh(preload("res://assets/models/clothes/scarf_nape.glb"))
	for top: String in ["sweater", "hoodie"]:
		model.dress(GnomeProfile.create("Gnome", 0, {"top": top, "neck": "scarf"}))
		var meshes := model.find_children("*", "MeshInstance3D", true, false).map(func(part: MeshInstance3D) -> Mesh: return part.mesh)
		_equal(tail in meshes, top == "sweater", "a hood covers the back of a scarf")
	var fleece := GardenKit.mesh(preload("res://assets/models/clothes/winter_boot_fleece.glb"))
	for bottom: String in ["trousers", "flared_jeans"]:
		model.dress(GnomeProfile.create("Gnome", 0, {"bottom": bottom, "shoes": "winter_boots"}))
		var meshes := model.find_children("*", "MeshInstance3D", true, false).map(func(part: MeshInstance3D) -> Mesh: return part.mesh)
		_equal(fleece in meshes, bottom == "trousers", "a fleece cuff stays off under flared pants")


func _test_hair_and_skin(model: GnomeModel) -> void:
	var meshes := func() -> Array: return model.find_children("*", "MeshInstance3D", true, false).map(func(part: MeshInstance3D) -> Mesh: return part.mesh)
	for style: String in GnomeProfile.hairs:
		var hair: Dictionary = GnomeProfile.hairs[style]
		for hat: int in [0, 10, Garment.bare_head()]:
			model.dress(GnomeProfile.create("Gnome", hat, {"hair": style}))
			var worn: Array = meshes.call()
			_check(hair["parts"].all(func(part: Dictionary) -> bool: return GardenKit.mesh(Garment.model_of(part)) in worn), "%s is all there" % hair["name"])
			var crown: Array = hair.get("bare_crown", hair["crown"]) if Garment.is_bare(hat) else hair["crown"]
			_equal(crown.any(func(part: Dictionary) -> bool: return GardenKit.mesh(Garment.model_of(part)) in worn), hat != 0, "%s has a crown where it shows" % hair["name"])
	for tone: String in GnomeProfile.skins:
		var look := GnomeProfile.create("Gnome", 0, {"skin": tone, "top": "t_shirt", "bottom": "shorts", "shoes": "sandals"})
		model.dress(look)
		var tint := GnomeProfile.skin_tint(look)
		var shown := 0
		for part: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
			var paint := part.material_override as ShaderMaterial
			if paint and paint.get_shader_parameter("finish") == GardenKit.Finish.SKIN:
				shown += 1
				_equal(paint.get_shader_parameter("tint"), tint, "all of the skin is %s" % tone)
		_equal(shown, 7, "face, arms, legs and feet")
		var hand := Node3D.new()
		_equal((GardenKit.forearm(hand, look).material_override as ShaderMaterial).get_shader_parameter("tint"), tint, "so is the arm in first person")
		hand.free()
	_equal(GnomeProfile.skin_tint({}), Color.WHITE, "a gnome from before looks the same")
	model.dress(GnomeProfile.create("Gnome", 0, {"hair_dye": "copper"}))
	var beard := model.find_children("*", "MeshInstance3D", true, false).filter(func(part: MeshInstance3D) -> bool: return part.mesh == GardenKit.mesh(GnomeModel.BEARD))
	_equal(((beard[0] as MeshInstance3D).material_override as ShaderMaterial).get_shader_parameter("tint"), Color(GnomeProfile.hair_dyes["copper"][1]), "a beard matches the hair")


func _hat_model(hat: int) -> PackedScene:
	return Garment.model_of(Garment.hats[hat]["parts"][0])


func _test_wardrobe() -> void:
	var before := [Settings.look, Settings.hat]
	Settings.look = {}
	Session.start_solo(GnomeProfile.create("Fern", 0))
	Session.roster[77] = GnomeProfile.create("Bram", 1)
	var menu := GardenMenu.new()
	add_child(menu)
	menu.open("wardrobe", "tops")
	var wardrobe := menu._wardrobe
	_check(wardrobe._choices["hat"][1].disabled, "a friend's hat cannot be taken")
	_equal(menu.SECTIONS.keys().find("wardrobe"), 4, "clothes have a section of their own")
	_equal(menu._tabs["wardrobe"].icon, ToolIcons.wardrobe(), "the wardrobe tab shows the painted cabinet")
	_check(ToolIcons.wardrobe().get_image().get_used_rect().has_area(), "the cabinet has a visible icon")
	wardrobe._choices["gender"]["woman"].pressed.emit()
	wardrobe._choices["top"]["sweater"].pressed.emit()
	wardrobe._choices["top_dye"]["rose"].pressed.emit()
	wardrobe._choices["hat"][2].pressed.emit()
	var own: Dictionary = Session.roster[Session.own_id()]
	_equal([own["name"], own["gender"], own["hair"], own["top"], own["top_dye"], own["hat"]], ["Fern", "woman", "braids", "sweater", "rose", 2], "every choice reaches the garden")
	_equal(Settings.profile()["top"], "sweater", "and is kept for next time")
	_check(wardrobe._choices["top"]["sweater"].button_pressed and not wardrobe._choices["top"]["wool_coat"].button_pressed, "only the piece that is worn is marked")
	Session.change_look(own.merged({"hat": 1}, true))
	_equal(Session.roster[Session.own_id()]["hat"], 2, "a taken hat leaves the old one on")
	_equal(Settings.hat, 2, "a hat that is on is the favorite")
	# On a slow connection the host's answers trail behind what a guest picks.
	Session.change_look({"bottom": "shorts"})
	Session.change_look({"shoes": "sandals"})
	own = Session.roster[Session.own_id()]
	_equal([own["top"], own["bottom"], own["shoes"]], ["sweater", "shorts", "sandals"], "a change leaves everything else alone")
	_equal(wardrobe._choices["hat"][1].text, "On Bram", "a hat that is taken says by whom")
	for id: String in Wardrobe.PAGES:
		menu.open("wardrobe", id)
		# A row of colors may stand above the pieces.
		var keys: Array = wardrobe._keys[id].filter(func(key: String) -> bool: return not key.ends_with("_dye"))
		var first: Control = wardrobe._choices[keys[0]].values()[0]
		_equal(first.get_node(first.focus_neighbor_left), menu._rail_buttons[id], "left of a row on %s is the list of pages" % id)
		var way_up: Control = menu._back.get_node(menu._back.focus_neighbor_top)
		_check(way_up.is_visible_in_tree(), "up from the way out is on the page of %s" % id)
		menu._enter_page()
		_equal(get_viewport().gui_get_focus_owner(), wardrobe._choices[keys[0]][own[keys[0]]], "%s starts at what is worn" % id)
	menu.open("wardrobe", "glasses")
	_check(not wardrobe._choices["glasses_dye"]["rose"].is_visible_in_tree(), "no glasses, no color")
	wardrobe._choices["glasses"]["heart_glasses"].pressed.emit()
	_check(wardrobe._choices["glasses_dye"]["rose"].is_visible_in_tree(), "frames come in colors")
	_equal(Session.roster[Session.own_id()]["glasses_dye"], "cherry", "a piece comes in the color of its picture")
	wardrobe._choices["neck"]["scarf"].pressed.emit()
	_equal(Session.roster[Session.own_id()]["neck"], "scarf", "a scarf reaches the garden")
	wardrobe._choices["top"]["raincoat"].pressed.emit()
	wardrobe._choices["top"]["sweater"].pressed.emit()
	_equal(Session.roster[Session.own_id()]["top_dye"], "rose", "and keeps the color picked for it")
	wardrobe._choices["skin"]["deep"].pressed.emit()
	wardrobe._choices["hair"]["locs"].pressed.emit()
	wardrobe._choices["hair_dye"]["black"].pressed.emit()
	own = Session.roster[Session.own_id()]
	_equal([own["skin"], own["hair"], own["hair_dye"]], ["deep", "locs", "black"], "skin and hair reach the garden")
	_equal(Settings.profile()["skin"], "deep", "and are kept for next time")
	menu.open("wardrobe", "hair")
	_check(wardrobe._hat_note.visible, "the portrait on the page for hair has no hat on")
	menu.open("wardrobe", "hats")
	_check(not wardrobe._hat_note.visible, "and has it back on the next page")
	Session.roster[77]["hat"] = Garment.bare_head()
	wardrobe.refresh()
	_check(not wardrobe._choices["hat"][Garment.bare_head()].disabled, "friends may all go without a hat")
	wardrobe._choices["hat"][Garment.bare_head()].pressed.emit()
	_equal(Session.roster[Session.own_id()]["hat"], Garment.bare_head(), "a bare head reaches the garden")
	_check(not wardrobe._choices["hat_dye"]["teal"].is_visible_in_tree(), "no hat, no color")
	wardrobe._choices["hat"][2].pressed.emit()
	wardrobe._choices["hat_dye"]["teal"].pressed.emit()
	own = Session.roster[Session.own_id()]
	_equal([own["glasses"], own["hat_dye"]], ["heart_glasses", "teal"], "glasses and the color of a hat reach the garden")
	_equal(Garment.hat_color(own), Color(Garment.dyes("top")["teal"][1]), "and the hat is dyed")
	var gnome := GnomeModel.new()
	add_child(gnome)
	gnome.dress(own)
	gnome.show_tool(Garden.Tool.CAN, true)
	gnome.dress(own.merged({"top": "t_shirt"}, true))
	_check(gnome._held != null and gnome._held.visible, "a tool stays in hand while changing")
	gnome.free()
	menu.close()
	menu.free()
	Session.leave()
	Settings.look = before[0]
	Settings.hat = before[1]
	Settings.save()


func _test_painted_materials() -> void:
	var root := Node3D.new()
	var coat := Color("5f6b45")
	var sleeve := GardenKit.part(root, GardenKit.SLEEVE, GardenKit.Finish.WOOL, coat)
	var second := GardenKit.part(root, Garment.model_of(Garment.find("wool_coat").parts[0]), GardenKit.Finish.WOOL, coat)
	var felt := GardenKit.part(root, _hat_model(0), GardenKit.Finish.FELT, coat)
	_check(sleeve.material_override == second.material_override, "matching wool shares a material")
	_check(sleeve.material_override != felt.material_override, "felt keeps its own brushwork")
	var can := ToolModel.create(Garden.Tool.CAN)
	root.add_child(can)
	var metal := (can.get_child(0) as MeshInstance3D).material_override as ShaderMaterial
	_equal(metal.get_shader_parameter("finish"), GardenKit.Finish.TIN, "watering can uses tin")
	root.free()


func _test_cottage() -> void:
	var house := Home.new()
	var glass := Paint.toon(Palette.BUTTER).duplicate()
	house.build("stone", glass)
	var panes := 0
	var doors := 0
	var moss_layers := 0
	var triangles := 0
	for child in house.find_children("*", "MeshInstance3D", true, false):
		var part := child as MeshInstance3D
		triangles += int(part.mesh.get_faces().size() / 3.0)
		if part.mesh == GardenKit.mesh(Home.MOSS):
			moss_layers += 1
			var arrays := part.mesh.surface_get_arrays(0)
			_equal(arrays[Mesh.ARRAY_TEX_UV].size(), arrays[Mesh.ARRAY_VERTEX].size(),
				"every moss vertex maps to the painted edge mask")
			_equal((part.material_override as ShaderMaterial).shader, Home.MOSS_SHADER,
				"roof moss uses its own brushwork")
		if part.mesh == GardenKit.mesh(Home.DOOR):
			doors += 1
		if part.material_override == glass:
			panes += 1
	_equal(moss_layers, 1, "both roof slopes share a single moss mesh")
	_equal(doors, 1, "cottage has a separate door")
	_equal(panes, 6, "five windows and the door share the dusk glow")
	_check(triangles <= 15000, "assembled cottage fits the art budget")
	var shapes := house.find_children("*", "CollisionShape3D", true, false)
	_equal(shapes.size(), 1, "one cottage collision box")
	if shapes.size() == 1:
		var box := (shapes[0] as CollisionShape3D).shape as BoxShape3D
		_check(box.size.is_equal_approx(Vector3(7.3, 9.0, 5.1)), "cottage keeps its footprint")
	house.free()


func _test_boundaries() -> void:
	for place in Place.all():
		var kit: Dictionary = BoundaryKit.REGIONS[place.land["home"]]
		var scene := Scenery.new()
		add_child(scene)
		scene.build(place.map())
		var gates := 0
		var spans := 0
		for child in scene.get_children():
			if child is MeshInstance3D and child.mesh == GardenKit.mesh(kit.gate):
				gates += 1
				var vines := child.get_child(0) as MeshInstance3D
				_equal(vines.mesh, GardenKit.mesh(kit.vines), place.id + " has its own gate vines")
				_equal((vines.material_override as ShaderMaterial).shader, BoundaryKit.VINES,
					place.id + " uses painted foliage on the gate")
				var arrays := vines.mesh.surface_get_arrays(0)
				var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
				_equal(uv.size(), arrays[Mesh.ARRAY_VERTEX].size(), place.id + " maps every vine vertex")
				var strokes := {}
				for point in uv:
					strokes[floori(point.x / 2.0)] = true
				_check(strokes.has_all([0, 1, 2]), place.id + " maps leaves, petals and pollen")
			if child is StaticBody3D:
				for shape in child.get_children():
					if not (shape is CollisionShape3D and shape.shape is BoxShape3D):
						continue
					var box := shape.shape as BoxShape3D
					if box.size.x > 10.0 and is_equal_approx(box.size.y, 2.4):
						spans += 1
						if absf(shape.position.z) > 10.0:
							_check(is_equal_approx(absf(shape.position.x) - box.size.x * 0.5, 1.5),
								place.id + " leaves a three metre gate opening")
		_equal(gates, 2, place.id + " has two painted gates")
		_equal(spans, 6, place.id + " keeps the fence collision spans")
		_equal(scene._lamps.size(), place.land["lanterns"].size(), place.id + " keeps every lamp")
		scene.set_life(1.0, 60.0, 0.0)
		for light in scene._lamps:
			_check(light.visible and light.light_energy > 0.0, place.id + " lights the path at night")
			var panes := 0
			for part: MeshInstance3D in light.get_parent().find_children("*", "MeshInstance3D", true, false):
				if part.mesh == GardenKit.mesh(kit.glass) and part.material_override == scene._glass:
					panes += 1
			_equal(panes, 1, place.id + " has a separate glowing lantern pane")
		scene.set_life(0.0, 60.0, 0.0)
		for light in scene._lamps:
			_check(not light.visible, place.id + " switches off in sunlight")
		scene.free()


func _test_regional_homes() -> void:
	var glass := Paint.toon(Palette.BUTTER).duplicate()
	for place in Place.all():
		var style: String = place.land["home"]
		if style == "stone":
			continue
		_check(Home.REGIONAL.has(style), style + " has a dedicated model")
		var house := Home.new()
		house.build(style, glass)
		var parts: Dictionary = Home.REGIONAL[style]
		var meshes: Array[Mesh] = []
		var triangles := 0
		for child in house.find_children("*", "MeshInstance3D", true, false):
			var part := child as MeshInstance3D
			meshes.append(part.mesh)
			triangles += int(part.mesh.get_faces().size() / 3.0)
			if style in ["stump", "hut"] and part.mesh == GardenKit.mesh(parts.roof):
				var arrays := part.mesh.surface_get_arrays(0)
				var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
				_equal(uv.size(), arrays[Mesh.ARRAY_VERTEX].size(), style + " roof has brush coordinates")
				var bounds := Rect2()
				for point in uv:
					bounds = bounds.expand(point)
				var expected := 2.0 if style == "stump" else 4.0
				_check(absf(bounds.end.x - expected) < 0.01, style + " has its painted edge mask")
				_equal((part.material_override as ShaderMaterial).shader, Home.ORGANIC_ROOF,
					style + " uses the soft roof shader")
			if part.mesh == GardenKit.mesh(parts.glass):
				_equal(part.material_override, glass, style + " lights up with the garden")
			else:
				_check(part.material_override is ShaderMaterial, style + " uses painted finishes")
		for key in parts:
			_equal(meshes.count(GardenKit.mesh(parts[key])), 1, style + " has one " + key)
		_check(triangles >= 5000 and triangles <= 15000, style + " fits the art budget")
		var bodies := house.find_children("*", "CollisionShape3D", true, false)
		_equal(bodies.size(), 1, style + " has one collision shape")
		if bodies.size() == 1:
			var shape := (bodies.front() as CollisionShape3D).shape
			_equal(shape is CylinderShape3D, style == "stump", style + " keeps its footprint type")
		var smoke := house.find_children("*", "CPUParticles3D", true, false)
		_equal(smoke.size(), int(style in ["farmhouse", "chalet", "stump"]), style + " chimney smoke")
		house.free()


func _test_soil_models() -> void:
	var area := Rect2i(Layout.FIRST_BED.position, Vector2i(2, 1))
	var first: Array[Transform3D] = []
	for kind: String in ["basic_bed", "raised_bed", "metal_bed", "pond"]:
		var plot := PlotView.new()
		plot.build(PieceKind.find(kind), area)
		plot.refresh_roots()
		var batches := plot.find_children("*", "MultiMeshInstance3D", false, false)
		_equal(batches.size(), 0 if kind == "pond" else 3, kind + " has the right soil layers")
		for i in batches.size():
			var batch: MultiMesh = batches[i].multimesh
			var bounds := batch.mesh.get_aabb()
			_check(bounds.has_volume() and bounds.position.y < 0 and bounds.end.y > 0, "earth has a buried skirt")
			_check(batch.instance_count > 0 and batch.use_custom_data and batch.use_colors, "soil has painted instances")
			# The headless dummy renderer doesn't store MultiMesh transforms or custom data.
			if DisplayServer.get_name() == "headless":
				continue
			var anchored := true
			for j in batch.instance_count:
				var data := batch.get_instance_custom_data(j)
				var uv := Vector2(data.r, data.g)
				var point := batch.get_instance_transform(j).origin
				var expected := (uv - Vector2.ONE * 0.5) * Vector2(area.size) * MapData.SQUARE
				if not Rect2(Vector2.ZERO, Vector2.ONE).has_point(uv) or data.b <= 0.0 or expected.distance_to(Vector2(point.x, point.z)) > 0.005:
					anchored = false
			_check(anchored, "earth samples the soil beneath it")
			if kind == "basic_bed":
				first.append(batch.get_instance_transform(0))
			else:
				_equal(batch.get_instance_transform(0), first[i], "changing the rim preserves the scatter")
		plot.free()


func _test_stepping_stones() -> void:
	for scene in PieceModel.STEPS:
		var mesh := GardenKit.mesh(scene)
		var bounds := mesh.get_aabb()
		_check(bounds.position.y < 0 and bounds.end.y > 0.1, "slab has a buried base and raised rim")
		var arrays := mesh.surface_get_arrays(0)
		_equal(arrays[Mesh.ARRAY_TEX_UV].size(), arrays[Mesh.ARRAY_VERTEX].size(), "stone has weathering coordinates")
	var stones := PieceKind.find("stones")
	var seen := {}
	for x in 12:
		var square := Vector2i(x, 5)
		var a := PieceModel.create(stones, Vector2i.ONE, 0.0, [], square)
		var b := PieceModel.create(stones, Vector2i.ONE, 0.0, [], square)
		var original := a.get_child(0) as MeshInstance3D
		var rebuilt := b.get_child(0) as MeshInstance3D
		_check(original.mesh == rebuilt.mesh and original.transform == rebuilt.transform, "stone survives rebuild")
		seen[original.mesh] = true
		a.free()
		b.free()
	_check(seen.size() >= 3, "a paving run has varied slabs")


func _test_construction() -> void:
	for kind in PieceKind.all():
		var sizes: Array[Vector2i] = [kind.size]
		if kind.is_bed():
			sizes.append(kind.most)
		elif kind.layer == PieceKind.Layer.COVER:
			sizes.append(Vector2i(8, 4))
		for size in sizes:
			var top := 9.2 if size == Vector2i(8, 4) else PieceModel.LOWEST_COVER
			var piece := PieceModel.create(kind, size, top)
			var body := piece.get_child(0) as MeshInstance3D
			var bounds := body.mesh.get_aabb()
			_check(bounds.is_finite() and bounds.has_volume(), kind.id + " has a finite mesh")
			_equal(body.get_instance_shader_parameter("thins_out"), 1.0, kind.id + " supports build mode")
			if kind.layer == PieceKind.Layer.COVER:
				var cover := piece.get_child(1) as MeshInstance3D
				var panes := cover.mesh.get_aabb()
				_check(panes.is_finite() and absf(panes.end.y - top) < 0.1, kind.id + " clears supports")
				_check(bounds.end.y >= top - 0.01, kind.id + " frame reaches the cover")
			if kind.id in PieceModel.SUPPORT_HEIGHTS:
				_check(absf(bounds.end.y - PieceModel.SUPPORT_HEIGHTS[kind.id]) < 0.1,
					kind.id + " fits its support clearance")
			piece.free()
	for direction: Vector2i in Layout.SIDES:
		var hose := PieceModel.create(PieceKind.find("hose"), Vector2i.ONE, 0.0, [direction])
		var mesh := (hose.get_child(0) as MeshInstance3D).mesh
		var end := mesh.get_aabb().get_support(Vector3(direction.x, 0, direction.y))
		var reach := Vector2(end.x, end.z).dot(Vector2(direction))
		_check(absf(reach - MapData.SQUARE / 2.0) < 0.01, "hose meets the next square")
		hose.free()


func _test_meadow() -> void:
	var tuft := GardenKit.mesh(Meadow.TUFT).surface_get_arrays(0)
	var blade_uv: PackedVector2Array = tuft[Mesh.ARRAY_TEX_UV]
	var vertices: PackedVector3Array = tuft[Mesh.ARRAY_VERTEX]
	_equal(blade_uv.size(), vertices.size(), "each grass vertex has bend coordinates")
	var sections := {}
	var ribbons: PackedVector2Array = tuft[Mesh.ARRAY_TEX_UV2]
	for i in blade_uv.size():
		var row := roundi(ribbons[i].x * 3) * 7 + roundi(blade_uv[i].y * 6)
		sections[row * 2 + roundi(blade_uv[i].x)] = true
	_equal(sections.size(), 56, "four grass blades have both edges at every bend")
	var anchored := true
	for i in blade_uv.size():
		if is_zero_approx(vertices[i].y) != is_zero_approx(blade_uv[i].y):
			anchored = false
	_check(anchored, "only grass roots stay fixed during gusts")
	var clover := GardenKit.mesh(Meadow.CLOVER).surface_get_arrays(0)
	var leaflet_uv: PackedVector2Array = clover[Mesh.ARRAY_TEX_UV]
	var leaflet_vertices: PackedVector3Array = clover[Mesh.ARRAY_VERTEX]
	_equal(leaflet_uv.size(), leaflet_vertices.size(), "each clover vertex has bend coordinates")
	for i in leaflet_uv.size():
		_check(leaflet_uv[i].x > 1.5 and (leaflet_vertices[i].y < 0.001) == (leaflet_uv[i].y < 0.001),
			"clover uses the rounded leaf mask and bends above the root")
	var daisy := GardenKit.mesh(Meadow.DAISY).surface_get_arrays(0)
	var flower_uv: PackedVector2Array = daisy[Mesh.ARRAY_TEX_UV]
	_equal(flower_uv.size(), daisy[Mesh.ARRAY_VERTEX].size(), "each flower vertex has brush coordinates")
	var regions := {}
	for point in flower_uv:
		regions[ceili(point.x / 2.0)] = true
	_check(regions.has_all([0, 1, 2, 3]), "flower separates stem, petals, leaves and pollen")
	_check(flower_uv.has(Vector2(1.5, 0.25)) and flower_uv.has(Vector2(3.5, 0.25)),
			"petals and leaves have a centre fold between their edges")


func _test_butterfly_wings() -> void:
	const Guide := preload("res://src/garden/field_guide.gd")
	_equal(Guide.BUG_BODIES.size(), Market.WINGS.NAMES.size(), "every insect has a body of its own")
	_equal(Guide.BUG_WINGS.size(), Market.WINGS.NAMES.size(), "every insect has wings of its own")
	var known := {}
	for wing: PackedScene in Guide.BUG_WINGS:
		var arrays := GardenKit.mesh(wing).surface_get_arrays(0)
		var colors := {}
		for color: Color in arrays[Mesh.ARRAY_COLOR]:
			colors[color] = true
		var box := GardenKit.mesh(wing).get_aabb()
		var id := wing.resource_path.get_file()
		_check(colors.size() > 20 and box.position.x > -0.02, "%s is a painted right wing" % id)
		known[hash(arrays[Mesh.ARRAY_COLOR])] = true
	_check(known.size() > Guide.BUG_WINGS.size() - 8, "only bees with clear wings share a wing pattern")


func _test_wildlife_motion() -> void:
	const Flight := preload("res://src/world/butterfly_flight.gd")
	var saved := Settings.less_motion
	Settings.less_motion = false
	var bird := Robin.new()
	add_child(bird)
	var landing := Vector3(2, 0.3, -1)
	bird.fly_to(landing)
	var rig := bird.model.animal._rig
	var wing_of := func(side: String) -> Basis: return rig.get_bone_global_pose(rig.find_bone("wing_" + side)).basis
	bird._move(0.0)
	var closed: Basis = wing_of.call("r")
	bird._move(0.29)
	var left: Basis = wing_of.call("l")
	var right: Basis = wing_of.call("r")
	_check(bird.position.y > landing.y and not right.is_equal_approx(closed), "the robin opens its wings above the perch")
	_check(is_equal_approx(left.x.y, -right.x.y), "both wings stroke together")
	for i in 4:
		bird._move(0.6)
	_check(bird.position.is_equal_approx(landing) and bird.model.animal.flying == 0.0, "wings close at touchdown")
	Settings.less_motion = true
	bird._move(0.5)
	var still := rig.get_bone_global_pose(rig.find_bone("head"))
	bird._move(0.5)
	_check(bird.model.transform.is_equal_approx(Transform3D.IDENTITY) and still.is_equal_approx(rig.get_bone_global_pose(rig.find_bone("head"))),
			"reduced motion clears idle and landing poses")
	bird.free()
	for index in [0, Market.WINGS.ORIGINAL, Market.WINGS.ORIGINAL + 10, Market.WINGS.ORIGINAL + 20]:
		Settings.less_motion = false
		var guest := Wildlife.Guest.new()
		guest.species = index
		guest.route = [Vector3.ZERO, Vector3(2, 0.1, -1)]
		var patch := Node3D.new()
		guest.body = Flight.butterfly(patch, index)
		var hour := 0.9 / 5.7
		var at := guest.at(hour, 0.02)
		var wing: Node3D = guest.body.get_child(1)
		var stroke := wing.basis
		guest.at(hour, 0.04)
		_check(not wing.basis.is_equal_approx(stroke), "wingbeat advances independently of the day clock")
		var now := guest.body.transform
		stroke = wing.basis
		guest.at(hour + 0.3)
		_check(guest.body.transform == now and wing.basis == stroke, "sampling a past photo does not move the live insect")
		Settings.less_motion = true
		guest.at(hour, 0.05)
		stroke = wing.basis
		guest.at(hour, 0.3)
		_check(wing.basis == stroke and guest.body.position.is_equal_approx(at), "less motion keeps the shared flight path and still wings")
		patch.free()
	Settings.less_motion = saved


func _test_environment_surfaces() -> void:
	# House regions span a full board or stone around the material number.
	var finishes := {Home.FIELDSTONE: [48], Home.SLATE: [44], Home.WINDOW: [36, 40], Home.DOOR: [32]}
	for scene: PackedScene in finishes:
		var arrays := GardenKit.mesh(scene).surface_get_arrays(0)
		var regions := {}
		for uv: Vector2 in arrays[Mesh.ARRAY_TEX_UV]:
			regions[4 * roundi(uv.x / 4.0)] = true
		_check(regions.has_all(finishes[scene]), scene.resource_path + " keeps architectural surface coordinates")
	_check_surface_tags(MoleRoad.MOUND, [0, 1])
	# Rebuilt pieces also mark the direction in which the grain of each wooden part runs.
	var marked := {"bench": [0, 2, 22, 23], "beehive": [0, 22, 23, 26], "birdhouse": [0, 2, 23, 26],
		"bee_hotel": [0, 22, 23, 26], "sanctuary": [0, 2, 22, 23, 26]}
	for id: String in marked:
		_check_surface_tags(load("res://assets/models/structures/%s.glb" % id), marked[id])
	for place in Place.all():
		var map := place.map()
		_equal(map.orchard.size(), map.orchard_tints.size(), place.id + " colours each orchard tree")
		_equal(not map.orchard.is_empty(), map.land.home in ["stone", "farmhouse"], place.id + " matches the pasture backdrop")
		var grounded := true
		for pose in map.orchard:
			var p := Vector2(pose.origin.x, pose.origin.z)
			if p.length() <= map.edge or not pose.origin.is_equal_approx(map.on_ground(p)):
				grounded = false
				break
		_check(grounded, place.id + " plants orchard trees on the slope beyond the garden")
	for scene in [Backdrop.HOLLOW, Backdrop.PRAIRIE, Backdrop.ORCHARD]:
		var arrays := GardenKit.mesh(scene).surface_get_arrays(0)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
		_equal(uv.size(), vertices.size(), scene.resource_path + " maps each landscape surface")
		# Large horizon meshes must retain the upper indices after GLB import.
		var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var highest := -1
		for index in indices:
			highest = maxi(highest, index)
		_equal(highest + 1, vertices.size(), scene.resource_path + " addresses its last vertex")
		var grove := false
		for point in uv:
			if is_equal_approx(point.x, 0.25):
				grove = true
				break
		_check(grove, scene.resource_path + " shades groves separately from pasture")
	_check_surface_tags(Scenery.STEM, [0, 24])
	for scene in Scenery.CAPS:
		_check_surface_tags(scene, [20])
	for kit: Dictionary in BoundaryKit.REGIONS.values():
		_check_surface_tags(kit.rail, [22])
	for stall: Dictionary in MarketGreen.STALLS.values():
		_check_surface_tags(stall.stand, [0, 22, 23])


func _check_surface_tags(scene: PackedScene, expected: Array) -> void:
	var arrays := GardenKit.mesh(scene).surface_get_arrays(0)
	var tags := {}
	if arrays[Mesh.ARRAY_TEX_UV] != null:
		for uv: Vector2 in arrays[Mesh.ARRAY_TEX_UV]:
			tags[roundi(uv.x)] = true
	_check(tags.has_all(expected) and tags.size() == expected.size(), scene.resource_path + " keeps its material regions")


func _test_woodland() -> void:
	var conifers: Array[PackedScene] = []
	for models: Array[PackedScene] in [Foliage.FIR_MODELS, Foliage.PINE_MODELS, Foliage.CYPRESS_MODELS, Foliage.FAR_FIRS, Foliage.FAR_PINES, Foliage.FAR_CYPRESSES]:
		conifers.append_array(models)
	_check(Foliage.leaves_for(conifers[0]).get_shader_parameter("needle") == 1.0, "conifers have needles")
	_check(Foliage.leaves_for(Foliage.CROWN_MODEL).get_shader_parameter("needle") == 0.0, "oaks have leaves")
	for scene: PackedScene in [Foliage.CROWN_MODEL, Foliage.SILVER_MODEL, Foliage.SHRUB_MODEL, Foliage.HEDGE_MODEL, Foliage.FROND_MODEL] + conifers:
		var arrays := GardenKit.mesh(scene).surface_get_arrays(0)
		var count: int = arrays[Mesh.ARRAY_VERTEX].size()
		_equal(arrays[Mesh.ARRAY_COLOR].size(), count, scene.resource_path + " has painted shading")
		_equal(arrays[Mesh.ARRAY_TEX_UV].size(), count, scene.resource_path + " has seasonal and wind data")
		if scene != Foliage.FROND_MODEL:
			var paint_uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
			_equal(paint_uv.size(), count, scene.resource_path + " maps the brushwork over the leaves")
			var bounds := Rect2()
			for uv in paint_uv:
				bounds = bounds.expand(uv)
			_check(bounds.size.x > 0.9 and bounds.size.y > 0.9, "brushwork spans the blade")
			# The shader collapses a whole triangle when its fall date arrives.
			# Mixed dates would leave spikes stretching back to the branch.
			var seasonal_uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
			var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
			var coherent := not indices.is_empty()
			for i in range(0, indices.size(), 3):
				var date := seasonal_uv[indices[i]].x
				if date != seasonal_uv[indices[i + 1]].x or date != seasonal_uv[indices[i + 2]].x:
					coherent = false
					break
			_check(coherent, scene.resource_path + " sheds whole triangles in autumn")
	for place in Place.all():
		var scenery := Foliage.new()
		scenery.build(place.map())
		var bodies := scenery.find_children("*", "StaticBody3D", true, false)
		_check(bodies.size() >= place.land["trees"].size(), "trees keep their collision bodies")
		var groups := scenery.find_children("*", "MultiMeshInstance3D", true, false)
		var seasonal := false
		for group: MultiMeshInstance3D in groups:
			var material := group.material_override as ShaderMaterial
			if material and material.shader == Foliage.FOLIAGE_SHADER:
				seasonal = true
		_check(seasonal, "foliage uses the seasonal shader")
		scenery.free()


func _test_camera_views() -> void:
	var saved := Settings.third_person
	Settings.third_person = true
	var player := Gnome.new()
	player.setup(1, GnomeProfile.create("Pip", 0), true, Vector3.ZERO)
	add_child(player)
	player.belt = ToolBelt.new()
	player._eyes.add_child(player.belt)
	player.belt.setup(player, null, {})
	player.belt.tool = Garden.Tool.CAN
	player._place_camera(1.0)
	_check(player._camera.position.z > 2.0, "third person follows behind the gnome")
	_check(not player.belt._rig.visible and player.watering_can() != null, "third person uses the gnome's can")
	var eyes := player.belt.global_position
	var wall := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(6, 4, 0.2)
	shape.shape = box
	wall.add_child(shape)
	wall.position = Vector3(0, 1, 1.8)
	add_child(wall)
	player._place_camera(0.016)
	_check(player._camera.position.z < 1.7 and player._outside, "wall pulls camera closer")
	_equal(player.belt.global_position, eyes, "camera collision leaves tool aim alone")
	wall.free()
	player._place_camera(1.0)
	_check(player._camera.position.z > 2.0, "camera clears the wall")
	player.taking_photo = true
	player._place_camera(1.0)
	_equal(player._camera.global_position, eyes, "photos use eye level")
	player.taking_photo = false
	player.belt.is_building = true
	player._place_camera(1.0)
	_equal(player._camera.position, Vector3.ZERO, "building uses the lifted aim point")
	player.belt.is_building = false
	player._place_camera(1.0)
	_check(player._outside, "third person returns after building")
	Settings.third_person = false
	player._place_camera(1.0)
	_equal(player._camera.global_position, eyes, "first person keeps tool reach unchanged")
	_check(player.belt._rig.visible, "first person restores the glove")
	player.free()
	Settings.third_person = saved


func _test_first_person_tools() -> void:
	var player := Gnome.new()
	player.setup(1, GnomeProfile.create("Pip", 0), true, Vector3.ZERO)
	var belt := ToolBelt.new()
	player._camera.add_child(belt)
	belt.setup(player, null, {})
	for tool in Garden.Tool.values():
		belt.tool = tool
		belt._show_tool()
		belt._move_hand(1.0)
		var rest := belt._hand.transform
		var two_hands: bool = tool in ToolModel.LONG
		_equal(belt._support.visible, two_hands, "only long tools need the left glove")
		belt._swing_left = ToolBelt.SWING_SECONDS
		for frame in 11:
			belt._move_hand(ToolBelt.SWING_SECONDS / 10.0)
			var hand := belt._rig.transform * belt._hand.transform
			_check(hand.origin.x > 0 and hand.origin.y < 0, "right hand clears the aiming point")
			if two_hands:
				var support := belt._held.transform * ToolModel.SUPPORT
				_check(belt._support.position.is_equal_approx(support), "left glove stays on the shaft")
		_check(belt._hand.transform.is_equal_approx(rest), "tool returns to rest")
	var saved := Settings.less_motion
	Settings.less_motion = false
	belt.tool = Garden.Tool.PICK
	belt._show_tool()
	belt._move_hand(1.0)
	belt._swing_left = ToolBelt.SWING_SECONDS
	belt._move_hand(ToolModel.HIT_SECONDS * 0.5)
	var high := belt._hand.rotation.x
	belt._move_hand(ToolModel.HIT_SECONDS * 0.5)
	_check(high > belt._hand.rotation.x + 0.45, "pick swings down from the right")
	Settings.less_motion = true
	belt._swing_left = ToolBelt.SWING_SECONDS
	belt._move_hand(ToolModel.HIT_SECONDS * 0.5)
	_check(belt._hand.rotation.x < high * 0.6, "less motion softens the windup")
	Settings.less_motion = saved
	belt.tool = Garden.Tool.SHOVEL
	belt._show_tool()
	belt._move_hand(1.0)
	for distance: float in [1.1, 1.8, 3.4]:
		belt._work_distance = distance
		belt._swing_left = ToolBelt.SWING_SECONDS
		belt._move_hand(ToolModel.HIT_SECONDS)
		var tip: Vector3 = belt._rig.transform * belt._hand.transform * ToolModel.EDGES[Garden.Tool.SHOVEL]
		_check(-tip.z > distance and tip.y < 0.0 and absf(tip.x) < 0.06, "the blade plunges through the mark")
		belt._move_hand(ToolBelt.SWING_SECONDS)
	player.free()


func _test_tools() -> void:
	var can := ToolModel.create(Garden.Tool.CAN)
	add_child(can)
	var shower := GardenView.SHOWER.new(can, Vector3(0, -0.8, -1))
	add_child(shower)
	shower._process(0.04)
	var first := shower._starts[0]
	_check((shower.to_global(first) - can.to_global(shower.ROSE)).length() < 0.05, "water leaves the rose")
	can.position.x += 0.2
	shower._process(0.04)
	_equal(shower._starts[0], first, "moving the can leaves airborne water alone")
	_check(shower._starts[shower._launched - 1].x > 0.14, "fresh droplets follow the wrist")
	can.free()
	shower._process(0.12)
	_equal(shower.multimesh.visible_instance_count, shower.DROPS, "switching tools during a pour is safe")
	shower._process(0.5)
	_check(shower.is_queued_for_deletion(), "splash clears after the last drop lands")
	for tool in [Garden.Tool.SHOVEL, Garden.Tool.HOE, Garden.Tool.TROWEL, Garden.Tool.SHEARS, Garden.Tool.BASKET, Garden.Tool.HATCHET, Garden.Tool.PICK, Garden.Tool.ROD]:
		var model := ToolModel.create(tool)
		var shears: bool = tool == Garden.Tool.SHEARS
		_equal(model.get_child_count(), 2 if shears else 1, "tool has one mesh per moving part")
		for part: MeshInstance3D in model.get_children():
			var arrays := part.mesh.surface_get_arrays(0)
			_check(arrays[Mesh.ARRAY_COLOR] != null, "tool carries painted vertex colours")
			var material := part.material_override as ShaderMaterial
			var finish := GardenKit.Finish.WICKER if tool == Garden.Tool.BASKET else GardenKit.Finish.TOOL
			_equal(material.get_shader_parameter("finish"), finish, "tool uses its painted finish")
		if shears:
			var upper := model.get_child(0) as MeshInstance3D
			var lower := model.get_child(1) as MeshInstance3D
			_check(upper.position == lower.position, "blades share a pivot")
			model.snip(1.0)
			_check(is_zero_approx(upper.rotation.y - lower.rotation.y), "blades meet")
			model.snip(0.0)
			_check(upper.rotation.y < 0 and lower.rotation.y > 0, "blades reopen")
		model.free()


func _test_invites() -> void:
	var key := Invite.new_key()
	_check(key > 0 and key < 1 << Invite.KEY_BITS, "a key fits its place")
	for address: String in ["203.0.113.7", "255.255.255.254", "1.0.0.1"]:
		for port: int in [Session.DEFAULT_PORT, 50123]:
			var code := Invite.write(address, port, key)
			_equal(code.length(), 14 if port == Session.DEFAULT_PORT else 19, "length of %s" % code)
			_check(Invite.looks_like_code(code), "%s is taken for a code" % code)
			var typed := code.to_lower().replace("-", " ").replace("0", "o").replace("1", "l")
			var found := Invite.read(typed)
			_check(found != null, "%s can be read" % typed)
			if found:
				_equal([found.address, found.port, found.key], [address, port, key], "what is in %s" % code)
	var good := Invite.write("203.0.113.7", Session.DEFAULT_PORT, key)
	var caught := 0
	for i in good.length():
		if good[i] != "-":
			var slip := good
			slip[i] = "7" if good[i] != "7" else "8"
			caught += int(Invite.read(slip) == null)
	_check(caught >= 11, "a wrong letter is noticed, %d of 12" % caught)
	for text: String in ["", "hello", "192.168.1.20", "7KQ2-M9XD"]:
		_check(Invite.read(text) == null, "\"%s\" is no code" % text)
	_check(not Invite.looks_like_code("192.168.1.20"), "an address is not taken for a code")


func _test_private_addresses() -> void:
	for address: String in ["10.0.0.4", "192.168.1.2", "172.20.0.1", "100.64.3.3", "127.0.0.1", "169.254.0.9"]:
		_check(Invite.is_private(address), "%s stays inside" % address)
	for address: String in ["203.0.113.7", "172.32.0.1", "100.128.0.1", "8.8.8.8"]:
		_check(not Invite.is_private(address), "%s is on the internet" % address)


func _test_sounds() -> void:
	for sound in EVERY_SOUND:
		_check(Sounds.find(sound) != null, "there is a sound for %s" % sound)
	for tool in Garden.TOOL_NAMES.size():
		_check(Sounds.find(GardenView.TOOL_SOUNDS[tool]) != null, "the %s can be heard" % Garden.TOOL_NAMES[tool])
	for kind in PieceKind.all():
		_check(Sounds.find("step_" + kind.tread) != null, "steps on the %s can be heard" % kind.title)
	for sound in Soundscape.LOOPS:
		var stream := Sounds.find_loop(sound)
		_check(stream != null and stream.get("loop"), "%s goes on and on" % sound)
	var first := Sounds.find("dig")
	for i in 6:
		var next := Sounds.find("dig")
		_check(next != first, "the same sound never comes twice in a row")
		first = next


func _test_garden_music() -> void:
	var moods: Array[String] = ["market", "night"]
	for place in Place.all():
		moods.append(place.id)
	for mood in moods:
		_check(Sounds.versions("tune_" + mood) == 3, "%s has three tunes" % mood)
		var heard: Array[AudioStream] = []
		for i in 4:
			heard.append(Sounds.music.next_tune(mood))
		_check(heard[0] != null and heard[1] not in [heard[0], heard[2]] and heard[2] != heard[0] and heard[3] == heard[0],
				"the tunes of %s take turns" % mood)
	_check(Sounds.music.next_tune("title") != null, "a tune without versions still plays")
	_check(Music.cuts_short("hollow", "lagoon"), "a trip ends the tune of the last garden")
	_check(Music.cuts_short("hollow", "night") and Music.cuts_short("title", "hollow"), "night and the title have their own music")
	_check(not Music.cuts_short("hollow", "market") and not Music.cuts_short("market", "hollow"), "the market does not cut a tune short")
	var music := Music.new()
	music.suit("hollow")
	music._wait = 200.0
	music.suit("market")
	music.suit("hollow")
	_check(music._wait == 200.0, "the quiet between tunes outlasts a walk past the market")
	music.suit("market")
	music.suit("lagoon")
	_check(music._wait == Music.FIRST_GAP, "another garden soon plays a tune")
	music.free()


func _test_soundscape() -> void:
	var view := WeatherView.new()
	var map := Place.here.map()
	for kind: DayWeather.Kind in DayWeather.Kind.values():
		var today := DayWeather.new()
		today.kind = kind
		for hour: float in [7.0, 13.0, 23.0]:
			var levels := Soundscape.levels_for(hour, today, view, map, Vector2.ZERO)
			for sound in levels:
				_check(levels[sound] >= 0.0 and levels[sound] <= 1.0, "%s stays gentle" % sound)
			for i in 10:
				var who := Soundscape.caller(hour, today, view, map)
				_check(who == "" or Sounds.find(who) != null, "%s can be heard" % who)
	view.free()
	_test_water_and_fires()


func _test_water_and_fires() -> void:
	var view := WeatherView.new()
	var today := DayWeather.new()
	today.kind = DayWeather.Kind.SUN
	today.high = 72.0
	for place in Place.all():
		var map := place.map()
		var beside := Soundscape.levels_for(13.0, today, view, map, map.pond + Vector2.RIGHT * map.pond_radius)
		_check(beside["pond"] > 0.3, "the pond laps in %s" % place.title)
		if map.has_brook:
			_check(map.water_distance(map.pond, false) < 0.0, "a pond is still water")
	view.free()
	var layout := Layout.new()
	layout.pieces[1] = DecorSpots.create(PieceKind.find("fire_ring"), Vector3(5, 0, 5), 0.0, false)
	layout.pieces[2] = DecorSpots.create(PieceKind.find("frog_spout"), Vector3(5, 0, 5), 0.0, false)
	var here := Vector3(5, 1, 6)
	var night := Soundscape.near_levels(22.0, today, layout, here)
	var noon := Soundscape.near_levels(12.0, today, layout, here)
	_check(night["fire"] > 0.3 and noon["fire"] == 0.0, "a fire crackles only while it burns")
	_check(noon["trickle"] > 0.3 and noon["hive"] == 0.0, "only what stands there can be heard")
	_check(Soundscape.near_levels(22.0, today, layout, here + Vector3.RIGHT * 40.0)["fire"] == 0.0, "a fire far away is silent")


func _test_key_names() -> void:
	var click := Controls.mouse_icon(MOUSE_BUTTON_LEFT)
	_equal(Controls.fill("Press {build} now"), "Press %s now" % Controls.keycap(KEY_B), "a key in a line")
	_equal(Controls.fill("{walk}"), "".join([KEY_W, KEY_A, KEY_S, KEY_D].map(Controls.keycap)), "walking keys")
	_equal(Controls.fill("{use_tool}, {hold}, {drag}"), "%s, Hold %s, %s and drag" % [click, click, click], "mouse icons")
	var seen := {}
	var keys := range(KEY_A, KEY_Z + 1) + range(KEY_0, KEY_9 + 1) + range(KEY_F1, KEY_F35 + 1) + range(KEY_KP_0, KEY_KP_9 + 1)
	keys.append_array([KEY_SPACE, KEY_ENTER, KEY_TAB, KEY_ESCAPE, KEY_END, KEY_SHIFT, KEY_CTRL, KEY_ALT,
		KEY_COMMA, KEY_PERIOD, KEY_SLASH, KEY_BRACKETLEFT, KEY_BRACKETRIGHT])
	for code in keys:
		var cap := Controls.keycap(code as Key)
		_check(cap.length() == 1 and Controls.KEYCAPS.has_char(cap.unicode_at(0)), "%s has art" % OS.get_keycode_string(code))
		_check(not seen.has(cap), "%s is distinct" % OS.get_keycode_string(code))
		seen[cap] = true
	for button: MouseButton in Controls.MOUSE_NAMES:
		var icon := Controls.mouse_icon(button)
		_check(Controls.KEYCAPS.has_char(icon.unicode_at(0)) and not seen.has(icon), "each mouse button has its own icon")
		seen[icon] = true
	Settings.tap_to_hold = true
	_equal(Controls.fill("{hold} / {drag}"), "%s / %s, move, then %s again" % [click, click, click], "words without holding")
	Settings.tap_to_hold = false


func _test_changing_keys() -> void:
	var press := InputEventKey.new()
	press.physical_keycode = KEY_J
	_check(Controls.rebind("build", press), "J can be used for building")
	_equal(Controls.fill("{build}{journal}"), Controls.keycap(KEY_J) + Controls.keycap(KEY_B), "both icons follow a swap")
	_equal(Controls.key_name("build"), "J", "the new key")
	_equal(Controls.key_name("journal"), "B", "the action that had it takes the old one")
	press.pressed = true
	_check(press.is_action_pressed("build") and not press.is_action_pressed("journal"), "the new key works")
	for key: Key in [KEY_ESCAPE, KEY_3]:
		press.physical_keycode = key
		_check(not Controls.rebind("wave", press), "%s stays as it is" % OS.get_keycode_string(key))
	var rebound := Settings.keys.duplicate()
	Controls.reset_keys()
	_equal([Controls.key_name("build"), Controls.key_name("journal")], ["B", "J"], "the usual keys")
	Controls.reset_keys(rebound)
	_equal(Controls.key_name("build"), "J", "undo restores the previous bindings")
	Controls.reset_keys()
	var mouse := InputEventMouseButton.new()
	mouse.button_index = MOUSE_BUTTON_XBUTTON1
	_check(Controls.rebind("move_forward", mouse), "a side button can be bound")
	_check(Controls.fill("{walk}").begins_with(Controls.mouse_icon(mouse.button_index)), "walking shows the new mouse button")
	Controls.reset_keys()
	_check(Controls.fill("{walk}").begins_with(Controls.keycap(KEY_W)), "reset restores the walking icon")
	press.physical_keycode = KEY_UP
	_check(not Controls.rebind("wave", press), "the arrow keys cannot be given away")
	_check(press.is_action_pressed("move_forward"), "the arrow keys still walk")


func _test_controller() -> void:
	_equal(Controls.names_for("PS5 Controller")[JOY_BUTTON_A], "Cross", "PlayStation names")
	_equal(Controls.names_for("Nintendo Switch Pro Controller")[JOY_BUTTON_A], "B", "Nintendo names")
	_equal(Controls.names_for("Xbox Series Controller")[JOY_BUTTON_A], "A", "Xbox names")
	Controls.is_pad = true
	var previous_names := Controls._pad_names
	for layout: Dictionary in [Controls.XBOX_NAMES, Controls.PLAYSTATION_NAMES, Controls.NINTENDO_NAMES]:
		Controls._pad_names = layout
		for binding: String in layout.values() + Controls.SHARED_NAMES.values() + ["Left stick", "Right stick"]:
			var icon := Controls._glyph(binding)
			_check(icon.length() == 1 and CozyTheme.BUTTONS.has_char(icon.unicode_at(0)), binding + " has a painted button")
		_equal(Controls.fill("{jump}"), Controls._glyph(layout[JOY_BUTTON_A]), "jump follows the controller layout")
		_equal(Controls.fill("{calendar}"), Controls.button_for("menu"), "calendar uses the menu button")
		_check(Controls.fill("{hold}").begins_with("Hold "), "button art keeps the hold instruction")
		_check(Controls.fill("{walk}") != Controls.fill("{skip_along}"), "moving and pressing the stick are distinct")
	var previous_pad := Controls._active_pad
	Controls._active_pad = -1
	Controls._pick_up(true, Controls.SCRIPTED_PAD)
	_equal(Controls._pad_names, Controls.XBOX_NAMES, "switching pads updates icons without a keyboard event")
	Controls._active_pad = previous_pad
	Controls._pad_names = previous_names
	for action: String in Controls.CHANGEABLE:
		_check(Controls.name_of(action) != "?", "%s has a button" % action)
	Controls.is_pad = false
	var press := InputEventJoypadButton.new()
	press.pressed = true
	press.device = Controls.SCRIPTED_PAD
	press.button_index = JOY_BUTTON_A
	_check(press.is_action_pressed("ui_accept"), "A presses a menu button")
	press.button_index = JOY_BUTTON_B
	_check(press.is_action_pressed("ui_cancel"), "B closes a page")
	var motion := InputEventJoypadMotion.new()
	motion.device = Controls.SCRIPTED_PAD
	motion.axis_value = 1.0
	motion.axis = JOY_AXIS_TRIGGER_LEFT
	_check(motion.is_action_pressed("right_tool"), "the left trigger can select the fishing rod")
	motion.axis = JOY_AXIS_TRIGGER_RIGHT
	_check(motion.is_action_pressed("use_tool"), "the right trigger can cast and reel")
	motion.axis = JOY_AXIS_RIGHT_X
	motion.axis_value = -1.0
	motion.device = 100
	Controls._bind_axes(100, true)
	_check(motion.is_action("look_left"), "a mapped gamepad can turn left")
	motion.device = 101
	_check(not motion.is_action("look_left"), "an unrelated joystick cannot turn the camera")
	Controls._bind_axes(100, false)
	motion.device = 100
	_check(not motion.is_action("look_left"), "a disconnected gamepad frees its device number")
	# A sim shifter or throttle holds buttons down all day.
	press.button_index = JOY_BUTTON_B
	press.device = 101
	_check(not press.is_action("take_back"), "an unrelated device cannot take pieces back")
	Controls._bind_buttons(101, true)
	_check(press.is_action("take_back"), "a mapped gamepad can take pieces back")
	Controls._bind_buttons(101, false)
	_check(not press.is_action("take_back"), "a disconnected gamepad lets go of its buttons")


## Every key named in the game's text is one that exists.
func _test_no_mark_is_left() -> void:
	var mark := RegEx.create_from_string("\\{[a-z_0-9]+\\}")
	for folder: String in ["garden", "ui", "player"]:
		for file in DirAccess.get_files_at("res://src/%s" % folder):
			if file.ends_with(".gd"):
				for found in mark.search_all(FileAccess.get_file_as_string("res://src/%s/%s" % [folder, file])):
					_check(not Controls.fill(found.get_string()).contains("{"), "%s in %s is filled in" % [found.get_string(), file])


## The morning's news must not slip away before it has been read.
func _test_news_card() -> void:
	var card := preload("res://src/ui/news_card.gd").new()
	add_child(card)
	card.show_news("This morning", ["One.", "Two.", "Three."] as Array[String])
	card.visible = true
	_check(card.is_open() and card.is_unread(), "fresh news shows open")
	card.pass_time(card.OPEN_SECONDS + 1.0)
	_check(card.is_unread() and not card.is_open(), "it folds down and waits")
	card.mark_read()
	_check(not card.is_unread(), "reading it puts it away")
	card.queue_free()


func _test_journal_ui() -> void:
	var card := SettingsCard.new()
	add_child(card)
	var original := Settings.main_volume
	var slider: HSlider = card._pages[0].find_children("*", "HSlider", true, false)[0]
	Settings.main_volume = 0.35
	card.open()
	_check(is_equal_approx(slider.value, 0.35), "opening settings reads changes made from a different menu")
	Settings.main_volume = original
	card.free()
	_equal(SettingsCard._display_value("main_volume", 0.8), "80%", "volume readout")
	_equal(SettingsCard._display_value("grass_density", 0.35), "35%", "grass readout")
	_equal(SettingsCard._display_value("field_of_view", 75.0), "75°", "camera angle")
	_equal(SettingsCard._display_value("stick_speed", 1.25), "1.25×", "controller speed")
	var current := Place.new()
	current.id = Place.here.id
	_equal(TravelCard.state_text(current, Market.new()), "You are here", "travel identifies the current garden by ID")
	_equal(CozyTheme.REGIONS.size(), CozyTheme.Art.size(), "one region for each painted sprite")


func _test_inventory() -> void:
	Session.start_solo(GnomeProfile.create("Fern", 0))
	var market := Session.garden.market
	market.materials = {"stone": 5, "wood": 3, "pinecone": 2}
	var menu := GardenMenu.new()
	add_child(menu)
	menu.open("inventory", "materials")
	var craft := menu._craft
	_equal(craft._tiles.size(), RawMaterial.all().size(), "every material is listed")
	craft._look_at("wool")
	_equal([craft._act.disabled, craft._facts.text.contains("Alpine Ledge")], [true, true], "with where to find what is not here")
	craft._look_at("beeswax")
	_equal(craft._act.text, "Comes with honey", "and wax comes from the bees")
	# A first find marks its recipes, and Craft starts at them, one after the other.
	market.materials["straw"] = 1
	CraftPage.unseen.clear()
	CraftPage.announce(market.recipes_brought_by("straw"))
	CraftPage.announce(market.recipes_brought_by("straw"))
	_equal(CraftPage.unseen.size(), 5, "five recipes are new, each once")
	menu._turn_to("craft")
	for i in 3:
		await get_tree().process_frame
	_equal([craft._chosen["craft"], craft._act.text], ["straw_bale", "Gather more"], "the first of them is looked at")
	_equal(craft._tiles.filter(func(tile: Button) -> bool: return tile.has_node("New")).size(), 5, "all five have a ribbon")
	_check(craft._needs.get_children().any(func(line: Node) -> bool: return line is Label and line.text == "Found at Prairie Rise"), "a missing ingredient says where it is found")
	craft._look_at("bench")
	for i in 2:
		await get_tree().process_frame
	_equal(craft._tiles.filter(func(tile: Button) -> bool: return tile.has_node("New")).size(), 4, "one that was looked at is no longer new")
	menu._turn_to("materials")
	menu._turn_to("craft")
	_check(craft._chosen["craft"] in ["corn_dolly", "straw_skep", "skep_lamp"], "and the next visit starts at another")
	CraftPage.unseen.clear()
	market.materials.erase("straw")
	menu._turn_to("materials")
	craft._look_at("wood")
	_check(not craft._act.disabled, "the hatchet can be taken for wood")
	menu._turn_to("decorations")
	_equal([craft._act.text, craft._empty.visible], ["Go to Craft", true], "nothing to place leads to crafting")
	craft._on_act()
	_equal(menu.page, "craft", "and opens it")
	craft._by_mouse = false
	craft._pick("fire_ring")
	_check(craft._act.has_focus(), "Enter on a recipe goes on to its button")
	_check(not craft._act.disabled, "a fire ring can be made")
	craft._on_act()
	_equal([market.crafted, market.materials["stone"]], [{"fire_ring": 1}, 0], "crafting uses the materials")
	_check(craft._act.disabled, "there is not enough for another")
	_check(craft._place.has_focus(), "but the one just made can be placed from here")
	menu._turn_to("decorations")
	var asked: Array[String] = []
	menu.decoration_chosen.connect(func(id: String) -> void: asked.append(id))
	craft._on_act()
	_equal(asked, ["fire_ring"] as Array[String], "placing it opens the plans")
	_check(not menu.visible, "and closes the menu")
	for kind in PieceKind.all():
		_check(ToolIcons.item(kind.id, 32) != null, "there is a picture of a %s" % kind.title)
	# Decorations stand under a heading for each sort, and a vase asks which flower it is for.
	menu.open("inventory", "craft")
	var recipes := PieceKind.all().filter(func(kind: PieceKind) -> bool: return not kind.craft.is_empty())
	_equal(craft._tiles.size(), recipes.filter(market.is_discovered).size() + PieceKind.paints().size(), "recipes are listed")
	_check(not "wool_rug" in craft._ids, "but not those with something nobody has found yet")
	for kind in RawMaterial.all():
		market.materials[kind.id] = market.materials.get(kind.id, 0)
	menu.open("inventory", "craft")
	_check(not "willow_basket" in craft._ids and not "dog_cushion" in craft._ids, "nothing is made for a companion you have not met")
	market.befriend("zen")
	market.befriend("junior")
	market.befriend("pebble")
	market.befriend("hazel")
	market.befriend("puddle")
	market.clover_days = maxi(market.clover_days, 1)
	menu.open("inventory", "craft")
	_equal(craft._tiles.size(), recipes.size() + PieceKind.paints().size(), "every recipe is listed once all materials and companions are known")
	_check(craft._list.get_child_count() > 12, "in sorts, each with a heading")
	market.materials = {"clay": 2}
	market.stores = {}
	menu.open("inventory", "craft")
	craft._pick("flower_vase")
	_equal([craft._act.disabled, craft._act.text, craft._flower_row.visible], [true, "Harvest more", false], "a vase needs flowers")
	market.add_produce("marigold", 4, 1.0)
	market.add_produce("tulip", 3, 1.0)
	market.requests = {Neighbor.all()[0].id: {"species": "tulip", "count": 3}}
	menu.open("inventory", "craft")
	craft._pick("flower_vase")
	_equal([craft._flower_name.text, craft._act.disabled], ["Marigolds", false], "it takes the flowers nobody asked for first")
	craft._step_filling(1)
	_equal(craft._flower_name.text, "Tulips", "but offers all of them")
	_check(craft._facts.text.contains("wants"), "and says who hopes for them")
	craft._step_filling(1)
	craft._on_act()
	_equal([market.crafted.get("flower_vase/marigold"), market.count_of("marigold")], [1, 1], "the flowers go into the vase")
	menu.free()
	Session.leave()


## A visit across the stores with a request, a special packet and a second player using stock.
func _test_seed_packets() -> void:
	Session.start_solo(GnomeProfile.create("Fern", 0))
	var market := Session.garden.market
	market.seeds.clear()
	market.seeds["radish"] = 2
	market.seeds["tomato"] = 1
	var belt := ToolBelt.new()
	belt.packet = "radish"
	var bar := Toolbar.new()
	add_child(bar)
	bar.use_belt(belt)
	var slip := bar._packet
	_check(slip._art.texture != null and "2 in apart" in slip._note.text, "shovel previews the selected crop's spacing")
	belt.tool = Garden.Tool.TROWEL
	belt.picked_tool.emit()
	var menu := GardenMenu.new()
	add_child(menu)
	menu.remember_packet(belt.packet)
	menu.open("inventory", menu.inventory_for(belt.tool, belt.packet))
	var stock := menu._craft
	var taken: Array[String] = []
	menu.packet_chosen.connect(func(packet: String) -> void: taken.append(packet))
	await get_tree().process_frame
	stock._look_at("tomato")
	var tile := stock._tiles[1]
	_check(stock._tiles[0].get_meta("tag") == "In hand" and stock._held_name.text == "Radish", "the preview leaves the equipped packet marked")
	_check(tile.get_theme_stylebox("hover") == tile.get_theme_stylebox("normal"), "hover keeps the preview stitching")
	_check(stock._name.text == "Tomato" and stock._act.text == "Take tomato seed" and taken.is_empty(), "looking at another crop never takes it")
	_check(tile.get_meta("tag") == "Frost risk" and "Frost risk" in stock._facts.text, "the tile agrees with the growing advice")
	stock.catalog._choose("Plant now")
	_equal(stock._ids, ["radish"], "early spring filters out frost-sensitive tomatoes")
	stock.catalog._choose("All")
	stock._pick("tomato")
	stock._on_act()
	_equal(taken, ["tomato"], "a gardener can still take an early packet")
	belt._next_packet()
	belt.picked_tool.emit()
	_check(slip._name.text == "Tomato" and slip._quantity.text == "Last seed" and "Frost risk" in slip._note.text, "cycling updates the name, warning and last seed")
	menu.remember_packet(belt.packet)
	menu.open("inventory", menu.inventory_for(belt.tool, belt.packet))
	stock.catalog._choose("Plant now")
	_check(stock._held_name.text == "Tomato" and stock._name.text == "Radish", "a filtered-out packet stays in hand")
	market.seeds["tomato"] = 0
	Session.garden_changed.emit({"market": {}})
	_check(slip._quantity.text == "Empty" and stock._held_count.text == "Empty" and belt.packet == "tomato", "a friend can empty the packet without switching this player's selection")
	_check(slip.fit(120, true) and not slip._note.visible and slip._art.visible and slip._name.visible, "an existing plant folds the slip to its illustration, name and stock")
	_check(slip.fit(120, false) and slip._keys.visible and "Next packet" in slip._keys.text, "the next stocked packet is offered")
	belt._next_packet()
	_equal(belt.packet, "radish", "cycling skips the empty packet")
	market.seeds["radish"] = 0
	stock._on_act()
	_check(menu.visible and stock._begin.text == "Find Pip" and taken.size() == 1, "a stale take cannot equip an exhausted packet")
	menu.close()
	menu.free()
	bar.free()
	belt.free()
	Session.leave()


func _test_shared_stock() -> void:
	Session.start_solo(GnomeProfile.create("Fern", 0))
	var market := Session.garden.market
	var menu := GardenMenu.new()
	add_child(menu)
	var stock := menu._craft
	var red := "saved:red_velvet"
	var mystery := Cross.all()[0].packet
	market.seeds.clear()
	market.seeds[red] = 4
	market.seeds["lettuce"] = 0
	market.seeds[mystery] = 2
	menu.open("wardrobe", "tops")
	menu.close()
	menu.remember_packet(red)
	menu.open("inventory", menu.inventory_for(Garden.Tool.TROWEL, red))
	_equal([menu.page, stock._chosen.seeds, menu._count_text("seeds", market)], ["seeds", red, "6"], "the trowel opens its saved packet and counts each seed")
	_equal(stock._ids, [red, mystery], "All includes both varieties and mysteries, without empty packets")
	var homebred := "own.dahlia.c8385a.f4e0a0.cactus"
	market.names[homebred] = "Birthday cake"
	market.seeds[Species.SAVED + homebred] = 2
	stock.refresh()
	stock.catalog._choose("Varieties")
	_check(Species.SAVED + homebred in stock._ids and stock.catalog.title(Species.SAVED + homebred) == "Birthday cake", "homebred packets are included under their own names")
	stock._by_mouse = false
	stock._pick(red)
	_check(stock._act.has_focus(), "accepting a packet leads to its action")
	stock._more.pressed.emit()
	for i in 3:
		await get_tree().process_frame
	_equal([menu.section, menu.page, menu._journal._variety.packet], ["journal", "plants", red], "the growing guide really opens the matching journal entry")
	menu._step_back()
	for i in 3:
		await get_tree().process_frame
	_check(menu.page == "seeds" and stock.catalog.filtered() and stock._chosen.seeds == red, "Back restores the filtered packet")
	stock._pick(red)
	menu._step_back()
	_check(menu.visible and get_viewport().gui_get_focus_owner() in stock._tiles, "Back from Equip returns to the tile")
	market.stores.clear()
	market.jars["clover"] = 2
	menu.open("inventory", menu.inventory_for(Garden.Tool.BASKET, red))
	_equal([menu.page, menu._count_text("harvest", market)], ["harvest", "2"], "a basket with just honey is not empty")
	_check(GardenWords.stores_text(Session.garden).contains("2 jars") and stock._kind.text.contains("a jar"), "basket and Harvest both include honey")
	market.stores["radish"] = [6, 5.1]
	market.requests = {"pip": {"species": "radish", "count": 2, "coins": 21, "gift": ""}}
	menu._find_crop("radish")
	_check(stock._facts.text.contains("Pip wants 2") and stock._facts.text.contains("4 spare · %d coins" % market.quote("radish", 4)), "only spares are quoted at today's declining prices")
	stock.catalog._choose("Requested")
	_equal(stock._ids, ["radish"], "the request filter excludes honey")
	stock._on_act()
	_equal([menu.page, menu._places.selected], ["neighbors", "pip"], "the basket links to the right neighbor")
	menu.open("inventory", "materials")
	stock._look_at("wood")
	stock._more.pressed.emit()
	_check(not stock._ids.is_empty() and stock._ids.all(func(id: String) -> bool: return PieceKind.find(id).craft.has("wood")), "material links filter by ingredient")
	menu.open_recipe("bench")
	_check(not stock._sources.is_empty(), "a missing ingredient has a direct link")
	if not stock._sources.is_empty():
		stock._sources[0].pressed.emit()
		_check(menu.page == "materials" and PieceKind.find("bench").craft.has(stock._chosen.materials), "Find opens the exact ingredient")
	market.stores["tulip"] = [3, 2.7]
	market.requests["wren"] = {"species": "tulip", "count": 2, "coins": 12, "gift": ""}
	market.materials["clay"] = 3
	menu.open_recipe("flower_vase/tulip")
	stock._on_act()
	_equal(market.count_of("tulip"), 3, "the first press leaves requested flowers alone")
	_check(stock.confirming(), "confirmation belongs to the recipe")
	menu._turn_to("harvest")
	_check(not stock.confirming() and not menu._hint.text.contains("Press again"), "the warning is gone when leaving the recipe")
	menu._turn_to("craft")
	stock._on_act()
	Session.craft("flower_vase/tulip")
	_equal(market.count_of("tulip"), 3, "an unconfirmed craft cannot spend a newly reserved ingredient")
	stock._on_act()
	_equal(market.crafted.get("flower_vase/tulip", 0), 1, "a deliberate second press makes the chosen filling")
	market.crafted["hopping_round"] = 2
	market.crafted["bench"] = 1
	market.crafted["pressed_bloom/tulip"] = 1
	var player := Gnome.new()
	player.setup(Session.own_id(), Session.roster[Session.own_id()], true, Vector3.ZERO)
	add_child(player)
	player.take_tools(null, null, {})
	player.belt.is_reading = true
	stock.catalog.placement_check = player.builder.placement_problem
	player.position = MapData.ROOM
	menu._turn_to("decorations")
	_equal(stock._list.get_child_count(), 1, "finished pieces share a single grid")
	stock._look_at("hopping_round")
	_check(stock._act.disabled and stock._act.text == "Outdoors only", "outdoor pieces stay in the inventory while inside")
	stock._more.pressed.emit()
	_check(stock._place.visible and stock._place.disabled, "the same restriction applies beside Craft")
	menu._turn_to("decorations")
	stock.catalog._choose("Fits here")
	_check("hopping_round" not in stock._ids and "pressed_bloom/tulip" in stock._ids, "the indoor shelf includes hanging pieces")
	stock._look_at("pressed_bloom/tulip")
	stock._focus_chosen()
	var at := stock._ids.find("pressed_bloom/tulip")
	market.crafted.erase("pressed_bloom/tulip")
	Session.garden_changed.emit({"market": {}})
	_check(stock._tiles[mini(at, stock._tiles.size() - 1)].has_focus() and menu._news.contains("no longer"), "using the last shared decoration preserves nearby focus and explains the change")
	player.position = Vector3.ZERO
	_check(player.builder.placement_problem(PieceKind.find("pressed_bloom/tulip")).contains("wall"), "wall decorations cannot be opened outdoors")
	player.free()
	menu.close()
	menu.free()
	market.stores["radish"] = [2, 1.7]
	Session.trade("sell", "radish", 1)
	_equal(market.count_of("radish"), 2, "a stale sale cannot use the last requested radishes")
	var stall := StallCard.new()
	add_child(stall)
	stall.open("bramble")
	var deals := stall._rows.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.get_meta("deal", "") == "sell radish one")
	_check(deals.size() == 1, "Bramble offers a single sale")
	if deals:
		deals[0].pressed.emit()
		_check(stall._speech.text.contains("Pip") and market.count_of("radish") == 2, "Bramble names the request before selling the last two")
		deals[0].pressed.emit()
		_equal(market.count_of("radish"), 1, "a second press explicitly sells one")
	stall.free()
	Session.leave()


func _test_build_collection() -> void:
	Session.start_solo(GnomeProfile.create("Fern", 0))
	var player := Gnome.new()
	player.setup(Session.own_id(), Session.roster[Session.own_id()], true, Vector3.ZERO)
	add_child(player)
	player.take_tools(null, null, {})
	var builder := player.builder
	var market := Session.garden.market
	builder.group = Builder.groups.find("decor")
	for id: String in ["log_stool", "twin_sconce", "teacup_chandelier", "flower_vase/tulip"]:
		market.store(id, 1)
	var stool := PieceKind.find("log_stool")
	var sconce := PieceKind.find("twin_sconce")
	var ceiling := PieceKind.find("teacup_chandelier")
	_check(sconce not in builder.options() and ceiling not in builder.options(), "skip wall and ceiling pieces on the lawn")
	builder._step_choice(1)
	_equal(builder.kind(), stool, "the wheel selects a second seat")
	builder._step_shelf(1)
	builder._step_shelf(-1)
	_equal(builder.kind(), stool, "returning to Seats remembers the stool")
	builder._step_shelf(1)
	market.store(stool.id, -1)
	builder._step_shelf(-1)
	_equal(builder.kind().id, "bench", "the first available seat replaces a missing one on return")
	player.position = MapData.ROOM
	_check(sconce in builder.options() and ceiling in builder.options(), "wall and ceiling pieces return in the cottage")
	player.position = Vector3.ZERO
	var menu := GardenMenu.new()
	add_child(menu)
	var stock := menu._craft
	stock.catalog.placement_check = builder.placement_problem
	menu.browse_build("bench")
	_check(stock._chosen.build == "bench" and stock._tiles[stock._ids.find("bench")].has_focus(), "Browse all focuses the current plan")
	_check(sconce.id not in stock._ids and "flower_vase/tulip" in stock._ids, "Browse all starts with the same location check and keeps filled variants")
	stock.catalog._choose("All")
	stock._look_at(sconce.id)
	_check(stock._act.disabled and stock._act.text == "Cottage wall only", "All explains an incompatible piece")
	stock.catalog._choose("Owned")
	_check("bench" not in stock._ids and sconce.id in stock._ids, "Owned excludes purchasable plans")
	stock.catalog._choose("Fits here")
	stock._look_at("bench")
	var purse := market.coins
	var picked: Array[String] = []
	menu.decoration_chosen.connect(func(id: String) -> void: picked.append(id))
	stock._on_act()
	_check(picked == ["bench"] and market.coins == purse and not menu.visible, "previewing a purchase closes the browser without spending")
	market.store("flower_vase", 1)
	menu.open_recipe(stool.id)
	_equal(stock._chosen.craft, stool.id, "opening a depleted piece's recipe from Build selects it")
	_check("" not in CraftPage.fillings(PieceKind.find("flower_vase")), "an unfilled plan cannot be used as a recipe ingredient")
	market.store("flower_vase", -1)
	menu.close()
	menu.open("inventory", "decorations")
	_check("bench" not in stock._ids and sconce.id in stock._ids, "ordinary Decorations keeps its own stock and filters")
	menu.free()
	player.free()
	Session.leave()


func _test_nodes_view() -> void:
	Session.start_solo(GnomeProfile.create("Fern", 0))
	var view := NodesView.new()
	add_child(view)
	view.build(Place.here.map())
	var wilds := Session.garden.wilds
	_equal(view._shown.size(), wilds.standing.size(), "every node is in the garden")
	var id: int = wilds.standing.keys()[0]
	var kind: String = wilds.standing[id]["kind"]
	var at: Vector2 = wilds.standing[id]["at"]
	_equal(wilds.looked_at(at + Vector2(1.5, 0.0), Vector2.LEFT), id, "it can be looked at")
	_equal(wilds.looked_at(at + Vector2(1.5, 0.0), Vector2.RIGHT), 0, "but not with your back to it")
	while wilds.standing.has(id):
		Session.gather(id, RawMaterial.find(kind).tool, at)
	_check(Session.garden.market.materials[kind] >= RawMaterial.find(kind).least, "it gives materials")
	_check(not view._shown.has(id), "and then it is gone")
	Session.skip_hours(24.0)
	_equal(view._shown.size(), wilds.standing.size(), "the next morning brings a new set")
	_check(not wilds.standing.has(id), "in other places")
	view.free()
	Session.leave()


## The longest recipes fit too, and the keys reach the arrows that choose a flower.
func _test_craft_card(menu: GardenMenu, small: SubViewport, room: Vector2) -> void:
	var market := Session.garden.market
	var kept := [market.stores.duplicate(true), market.crafted.duplicate(), market.requests.duplicate(true)]
	for flower: String in ["marigold", "tulip"]:
		market.stores[flower] = [4, 4.0]
	market.crafted["flower_vase/tulip"] = 1
	market.requests = {"bramble": {"species": "tulip", "count": 4}, "pip": {"species": "marigold", "count": 3}}
	menu.open("inventory", "craft")
	market.stores["rosemary"] = [4, 4.0]
	for id: String in ["barrow_planter", "flower_vase", "herb_spiral", "drying_rack", "willow_tunnel",
			"photo_board", "peapod_seesaw", "pinecone_skittles", "pressed_bloom", "bark_slide", "willow_lookout", "ring_toss",
			"bee_and_snail", "seed_pairs", "pie_safe", "copper_pans", "jam_crocks", "bread_board", "dough_trough",
			"pie_stand", "umbrella_crock", "snail_theatre", "play_stall", "wooden_scales", "crown_pegs", "thimble_planter",
			"twig_washline", "matchbox_cart", "mouse_gate", "walnut_porch", "boot_scraper", "patchwork_quilt",
			"bedside_crate", "wishing_well"]:
		menu._craft._look_at(id)
		for i in 3:
			await get_tree().process_frame
		_check(menu._card.get_combined_minimum_size() <= room, "%s fits, at %s" % [id, menu._card.get_combined_minimum_size()])
	_equal([menu._craft._act.text, menu._craft._act.disabled], ["See Wren", false], "a showpiece says that it has to be learned")
	_check(menu._craft._kind.text.contains("Wren"), "and from whom")
	var ways := menu._craft
	menu.open_recipe("pressed_bloom/tulip")
	for i in 4:
		await get_tree().process_frame
	menu._turn_to("materials")
	menu._turn_to("craft")
	for i in 4:
		await get_tree().process_frame
	var picked := ways._tiles[ways._ids.find("pressed_bloom")]
	_check(ways._scroll.get_global_rect().encloses(picked.get_global_rect()), "returning to Craft reveals the selected recipe")
	menu._enter_page()
	_check(picked.has_focus() and ways._to_craft("pressed_bloom") == "pressed_bloom/tulip", "entering the list preserves recipe and filling")
	var shelves := ways.catalog.shelves
	for i in shelves.item_count:
		if shelves.get_item_metadata(i) == "play":
			shelves.select(i)
			shelves.item_selected.emit(i)
	_check("peapod_seesaw" in ways._ids and "bench" not in ways._ids, "the shelf picker reaches Play without typing")
	ways.catalog._choose("Can make")
	_check("peapod_seesaw" not in ways._ids, "unlearned recipes do not appear in Can make")
	ways.catalog.search.text = "no matching recipe"
	ways.catalog.search.text_changed.emit(ways.catalog.search.text)
	_check(ways._empty.visible and not ways._place.visible, "empty searches have no stale actions")
	ways._on_act()
	for i in 4:
		await get_tree().process_frame
	var ids := ways._ids.duplicate()
	ways._tiles[ids.find("willow_mat")].grab_focus()
	for next: String in ["flower_vase", "cone_garland"]:
		small.push_input(_key(KEY_RIGHT))
		_equal(ways._chosen[ways._page], next, "the arrow keys go past the vase")
	ways._tiles[0].grab_focus()
	small.push_input(_key(KEY_PAGEDOWN))
	_equal(PieceKind.find(ways._chosen[ways._page]).shelf, "tables", "Page Down goes to the next sort")
	for i in 3:
		await get_tree().process_frame
	_check(absf(ways._tiles[ids.find("picnic_table")].global_position.y - ways._scroll.global_position.y) < 60.0, "and brings all of it into view")
	small.push_input(_key(KEY_PAGEUP))
	_equal(ways._chosen[ways._page], ids[0], "and Page Up back")
	menu._craft._look_at("drying_rack")
	menu._craft._focus_chosen()
	for step: Array in [[KEY_RIGHT, 0], [KEY_RIGHT, 1], [KEY_LEFT, 0]]:
		small.push_input(_key(step[0]))
		_equal(small.gui_get_focus_owner(), menu._craft._turns[step[1]], "the arrow keys reach the flower arrows")
	menu._craft._look_at("flower_vase")
	menu._craft._filling["flower_vase"] = "marigold"
	menu._craft._show_details()
	_check(not menu._craft._place.visible, "only what is shown can be placed")
	menu._craft._filling["flower_vase"] = "tulip"
	menu._craft._show_details()
	_check(menu._craft._place.visible, "and the vase of tulips is ready")
	menu._craft._turns[0].grab_focus()
	small.push_input(_key(KEY_DOWN))
	_check(small.gui_get_focus_owner() in [menu._craft._act, menu._craft._place], "down goes on to the buttons: %s" % small.gui_get_focus_owner())
	market.stores = kept[0]
	market.crafted = kept[1]
	market.requests = kept[2]


func _test_album(menu: GardenMenu, room: Vector2) -> void:
	var book := menu.photos
	var album := book.album
	var image := Image.create_empty(96, 64, false, Image.FORMAT_RGB8)
	for i in 30:
		album.keep(image, i + 1, "hollow", "Clover" if i == 0 else "")
	menu.open("journal", "photos")
	_check(book._is_sheet and book._tiles.all(func(tile: Button) -> bool: return tile.get_child(0).texture != null), "the album opens on small prints")
	_check("30 photos" in book._number.text and "Page 1 of 3" in book._number.text, "the album says how much there is")
	book._turn(1)
	book._turn(1)
	book._turn(1)
	_equal(book._first(), 24, "turning stops at the last page")
	_equal(book._tiles.filter(func(tile: Button) -> bool: return not tile.disabled).size(), 6, "the last page is part full")
	book._tiles[5].pressed.emit()
	_check(not book._is_sheet and book._page == 29 and "Clover" in book._caption.text, "a small print opens its photo")
	for i in 3:
		await get_tree().process_frame
	_check(menu._card.get_combined_minimum_size() <= room, "an open photo fits, at %s" % menu._card.get_combined_minimum_size())
	var back := InputEventAction.new()
	back.action = "ui_cancel"
	back.pressed = true
	book._unhandled_input(back)
	_check(menu.visible and book._is_sheet and book._first() == 24 and book._tiles[5].has_focus(), "going back returns to the same small print")
	_equal(menu._rail_buttons.photos.get_child(0).text, "30", "the list of pages counts the photos")
	album.remove(0)
	book.open("Could not save the photo.")
	_equal(book._caption.text, "Could not save the photo.", "a problem is not talked over by the first small print")
	_equal(menu._rail_buttons.photos.get_child(0).text, "29", "the count follows a deleted photo")
	_equal(book._previous.focus_mode, Control.FOCUS_NONE, "the focus skips a button that does nothing")
	book._tiles[2].mouse_entered.emit()
	book._turn(1)
	_equal(book._caption.text, book._describe(14), "the caption stays with the print under the mouse")
	for push: float in [0.7, 0.9, 0.1, 0.8]:
		var stick := InputEventJoypadMotion.new()
		stick.device = Controls.SCRIPTED_PAD
		stick.axis = JOY_AXIS_RIGHT_Y
		stick.axis_value = push
		book._unhandled_input(stick)
	_equal(book._first(), 24, "each push of the stick turns one page")
	while not album.pictures.is_empty():
		album.remove(0)
	book.open()
	_check(book._tiles.all(func(tile: Button) -> bool: return tile.disabled), "an empty album has nothing to open")
	DirAccess.remove_absolute(album.folder().path_join(album.LIST))
	DirAccess.remove_absolute(album.folder())


func _test_visitor_groups(journal: JournalCard) -> void:
	var market := Session.garden.market
	var met := Market.COMPANIONS.keys().filter(market.has_companion).size()
	journal._wildlife_group(JournalCard.Group.VISITORS)
	_equal(journal._grid.get_child_count(), 6, "Visitors has just the six companions")
	_equal(journal._groups.get_child(0).text, "Visitors\n%d / 6" % met, "Visitors counts friends already met")
	_equal(journal._habitat, "clover", "Visitors opens on its first companion")
	var before := market.portraits.duplicate()
	market.portraits.clear()
	for habitat: String in Market.VISITOR_NAMES:
		var group := JournalCard._group_of(habitat)
		_check(group in [JournalCard.Group.BUGS, JournalCard.Group.BIRDS, JournalCard.Group.REPTILES], habitat + " belongs with wildlife")
		var animals := JournalCard._animals(group)
		_equal(animals.count(habitat), 1, habitat + " appears once")
		journal._wildlife_group(group)
		var tab: Button = journal._groups.get_child(group)
		var count := tab.text.get_slice("\n", 1).get_slice(" / ", 0).to_int()
		journal._show_visitor(habitat)
		var hidden: Button = journal._grid.get_child(animals.find(habitat))
		_equal(hidden.text.get_slice("\n", 0), "Not photographed yet", habitat + " tile hides its name")
		_equal(journal._name.text, "Not photographed yet", habitat + " preview hides its name")
		_check(not journal._facts.text.containsn(Market.VISITOR_NAMES[habitat]), habitat + " clue keeps the name hidden")
		market.portraits[habitat] = true
		journal._refresh_list(true)
		_equal(tab.text, "%s\n%d / %d" % [JournalCard.GROUPS[group], count + 1, animals.size()], habitat + " photo advances the correct group")
		var tile: Button = journal._grid.get_child(animals.find(habitat))
		_equal(tile.icon, ToolIcons.visitor(habitat, 42), habitat + " portrait is revealed")
		_equal(journal._name.text, Market.VISITOR_NAMES[habitat], habitat + " photo reveals the name")
	market.portraits = before


func _test_wildlife_pictures(journal: JournalCard) -> void:
	var market := Session.garden.market
	var before := [market.butterflies, market.birds]
	for group: JournalCard.Group in [JournalCard.Group.BUGS, JournalCard.Group.BIRDS]:
		var bird := group == JournalCard.Group.BIRDS
		var id: String = "bird_0" if bird else Market.WINGS.IDS[0]
		var original := ToolIcons.songbird(0) if bird else ToolIcons.insect(0)
		var index := JournalCard._animals(group).find(id)
		var title: String = Market.WINGS.GUIDE.BIRD_NAMES[0] if bird else Market.WINGS.NAMES[0]
		var latin: String = Market.WINGS.GUIDE.BIRD_SCIENTIFIC[0] if bird else Market.WINGS.GUIDE.BUG_SCIENTIFIC[0]
		for seen: bool in [false, true]:
			market.birds = int(seen)
			market.butterflies = int(seen)
			journal._wildlife_group(group)
			var tile: Button = journal._grid.get_child(index)
			_equal(tile.icon == original, seen, id + " shows its painted icon only after a photo")
			tile.pressed.emit()
			_equal(tile.text.get_slice("\n", 0), title if seen else "Not photographed yet", id + " tile follows photo status")
			_equal(journal._name.text, title if seen else "Not photographed yet", id + " preview follows photo status")
			_equal(journal._facts.text.contains(latin), seen, id + " scientific name follows photo status")
			_check(journal._facts.text.contains("Lives in"), id + " location hint remains available")
			var part: MeshInstance3D = journal._visitor_model.find_children("*", "MeshInstance3D", true, false)[0]
			_equal(part.material_override is StandardMaterial3D and part.material_override.albedo_color == JournalCard.SHADOW, not seen, id + " preview matches its icon")
	market.butterflies = before[0]
	market.birds = before[1]


## Every page has to open and to fit the smallest screen, at the largest text.
func _test_garden_menu() -> void:
	var small := SubViewport.new()
	small.size = Vector2i(1280, 720)
	add_child(small)
	var menu := GardenMenu.new()
	small.add_child(menu)
	menu.photos.use(PhotoBook.ALBUM.new(), null)
	menu.photos.album.path = "user://test-polish-photos.dat"
	var room := Vector2(small.size) - GardenMenu.MARGIN
	for section: String in GardenMenu.SECTIONS:
		for page: String in GardenMenu.SECTIONS[section][2]:
			menu.open(section, page)
			for i in 3:
				await get_tree().process_frame
			var shown := menu._views.filter(func(view: Control) -> bool: return view.visible)
			_equal(shown.size(), 1, page + " is the only page showing")
			_check(menu._card.get_combined_minimum_size() <= room, "%s fits, at %s" % [page, menu._card.get_combined_minimum_size()])
			if page != "wildlife":
				continue
			_test_wildlife_pictures(menu._journal)
			_test_visitor_groups(menu._journal)
			for group in menu._journal._groups.get_child_count():
				menu._journal._wildlife_group(group)
				for i in 3:
					await get_tree().process_frame
				_check(menu._card.get_combined_minimum_size() <= room, "wildlife group %d fits, at %s" % [group, menu._card.get_combined_minimum_size()])
			var needed := menu._scrolled.get_combined_minimum_size().x
			_check(needed <= room.x - 56.0 - GardenMenu.RAIL_WIDTH - 22.0, "%s is not cut off at %d wide" % [page, needed])
	await _test_album(menu, room)
	await _test_craft_card(menu, small, room)
	menu.open("today", "overview")
	menu.set_morning("Today’s news", ["A note that can wrap onto another line without running into the next item.", "Two.", "Three."] as Array[String])
	_equal(menu._today._left.find_children("*", "HSeparator", true, false).size(), 2, "news has a divider between entries")
	menu.set_morning("Today’s news", ["One."] as Array[String])
	_equal(menu._today._left.find_children("*", "HSeparator", true, false).size(), 0, "one entry needs no divider")
	_check(Session.is_talking, "time waits behind the menu")
	menu.open("journal", "fish")
	menu.open("today")
	menu.open("journal")
	_equal(menu.page, "fish", "a section opens on the page it was left on")
	menu._press_key(_key(KEY_1))
	_equal(menu.section, "today", "1 opens the first section")
	menu._press_key(_key(KEY_E))
	_equal(menu.page, "calendar", "E turns to the next page")
	menu._step_page(-1)
	menu._step_page(-1)
	_equal(menu.page, "guide", "pages wrap to the garden guide")
	_equal(menu._guide_book.get_child_count(), 2, "both columns of lessons are available")
	for lessons: Array in GuideCard.LESSONS:
		for lesson: Array in lessons:
			_check(not Controls.fill(lesson[1]).contains("{"), lesson[0] + " uses known controls")
	menu._step_page(-1)
	_equal(menu.page, "letters", "letters are beside the guide")
	menu._press_key(_key(KEY_M))
	_equal(menu.section, "places", "M goes to Places")
	menu._press_key(_key(KEY_M))
	_check(not menu.visible, "the same key closes it")
	_check(not Session.is_talking, "and time goes on")
	menu.open("game", "leave")
	menu.close()
	menu.open("game")
	_check(menu.page != "leave", "the way out is not where the menu opens")
	for page: String in ["sound", "comfort", "controls"]:
		menu.open("game", page)
		await get_tree().process_frame
		small.push_input(_key(KEY_RIGHT))
		var focused := small.gui_get_focus_owner()
		_check(focused != null and menu._view_of(page).is_ancestor_of(focused), "right goes from the list into " + page)
	menu.open("places", "gardens")
	for i in 3:
		await get_tree().process_frame
	_check(menu._is_long(), "the gardens are longer than the page at the largest text")
	small.push_input(_key(KEY_PAGEDOWN))
	_check(menu._scroll.scroll_vertical > 0, "Page Down shows the rest")
	Session.start_solo(GnomeProfile.create("Fern", 0))
	Session.roster[55] = {"name": "Merry"}
	Session.trip = {"to": "prairie", "by": 55, "agreed": {55: true}}
	Session.trip_changed.emit()
	menu.tell("Gathered wood")
	_check(menu._trip.visible and menu._trip._question.text.contains("Merry") and menu._trip._yes.visible, "news leaves the invitation and replies in view")
	var back := InputEventAction.new()
	back.action = "ui_cancel"
	back.pressed = true
	menu._unhandled_input(back)
	_check(not menu.visible and Session.is_asked_along(Session.own_id()), "Back closes without answering")
	Session.trip = {}
	Session.roster.erase(55)
	Session.trip_changed.emit()
	menu.open("places", "gardens")
	small.push_input(_key(KEY_TAB))
	_check(not menu.visible, "Tab closes the menu again")
	Session.leave()
	small.free()


func _test_decisions() -> void:
	Session.start_solo(GnomeProfile.create("Fern", 0))
	var market := Session.garden.market
	market.coins = 4200
	var prairie := Place.find("prairie")
	var listing := TravelCard.make_row(prairie, market)
	var price := TravelCard.grouped(prairie.cost)
	_check(listing.find_children("*", "Label", true, false).any(func(label: Label) -> bool: return price in label.text), "Places still shows the price once we can afford a garden")
	listing.free()
	var road := TravelCard.new()
	add_child(road)
	road.open()
	for i in 3:
		await get_tree().process_frame
	_check(road._scroll.size.y > 100, "Mole Road leaves space for the list")
	for change in ["focus", "coins", "back"]:
		var offer := road._rows.find_children("*", "Button", true, false)[0] as Button
		offer.grab_focus()
		offer.pressed.emit()
		var cancel := get_viewport().gui_get_focus_owner() as Button
		_check(road._asked != "" and cancel and cancel.text == "Not yet", "a purchase starts on the safe reply")
		if change == "focus":
			road._stay.grab_focus()
			await get_tree().process_frame
		elif change == "coins":
			market.coins -= 1
			road.refresh()
		else:
			road._unhandled_input(_key(KEY_ESCAPE))
		_check(road.visible and road._asked == "", "purchase canceled on " + change)
	road.close()
	road.free()
	var stall := TalkCard.new()
	add_child(stall)
	stall.open("pip")
	stall._open_story()
	stall.skip()
	var story := stall._speech.text
	stall.say("A receipt")
	_check(stall._speech.text == story and not stall._bye.visible, "a receipt leaves the story alone")
	stall._unhandled_input(_key(KEY_ESCAPE))
	_check(stall.visible and stall._topic == "" and stall._shop.has_focus(), "Back leaves the story at the stall")
	stall.close()
	stall.free()
	var post := market.post
	post.letters.assign([{"id": "welcome", "day": 2, "place": Place.HOME}])
	post.pending["calendula"] = 3
	_check(post.body(post.letters[0]).contains("blue feather") and post.is_only_gift(0), "Pip’s clue and gift travel with her letter")
	Session.leave()


## Keys chosen before the menu had any must go on working.
func _test_older_keys() -> void:
	var before := Settings.keys.duplicate()
	Controls.reset_keys({"wave": KEY_M})
	_equal(Controls.key_name("wave"), "M", "a chosen key stays")
	_equal(Controls.key_name("places"), "G", "and the menu takes the one it left")
	Controls.reset_keys(before)


func _key(code: Key) -> InputEventKey:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = true
	return event


func _test_guide() -> void:
	var garden := Garden.new()
	var far := Vector3(-9.5, 0.0, -15.0)
	var bed := garden.layout.beds()[0]
	var near := MapData.area_middle(garden.layout.area_of(bed))
	var spot := Vector2(garden.layout.area_of(bed).position) + Vector2.ONE * 0.25
	_equal(GuideCard.step_of(garden, 1, far), 0, "the guide starts at the gate")
	_equal(GuideCard.step_of(garden, 1, near), 1, "the bed is found")
	for i in 3:
		garden.use(Garden.Tool.SHOVEL, spot + Vector2(0.6 * i, 0.0), "radish")
	_equal(GuideCard.step_of(garden, 1, far), 2, "then planting")
	garden.use(Garden.Tool.TROWEL, spot, "radish")
	_equal(GuideCard.step_of(garden, 1, far), 3, "then watering")
	garden.use(Garden.Tool.CAN, spot, "radish")
	_equal(GuideCard.step_of(garden, 1, far), 4, "then explore past the gate")
	var invitation: String = GuideCard.STEPS[4][1]
	_check("{interact}" in invitation and "radish" in invitation and "sleep" not in invitation.to_lower(), "the first outing teaches picking before bedtime")
	_check("far gate" in GardenWords.next_step(garden, Weather.new(1).on(1)), "the outing still leads the way with the guide off")
	var directions: String = GuideCard.LESSONS[1][1][1]
	_check("Mole Road" in directions and "{interact}" in directions, "the guide sends players to the round door to buy gardens")
	_check("garden bed" in Market.ZEN_TASK, "Zen waits for a harvest from a bed")
	garden.first_days.pulled = true
	_equal(GuideCard.step_of(garden, 1, far), GuideCard.STEPS.size(), "no repeat invitation after finding the planter")
	_equal(GuideCard.step_of(garden, 2, far), GuideCard.STEPS.size(), "and then the guide is done")
	_equal(GuideCard.step_of(Garden.new(), 40, far), GuideCard.STEPS.size(), "no guide in an old garden")


func _test_medal_shortcut() -> void:
	var profile := GnomeProfile.create("Fern", 0)
	Session.start_solo(profile)
	# Exercise the real menu and tool belt without running a world or loading a save.
	var player := Gnome.new()
	player.process_mode = Node.PROCESS_MODE_DISABLED
	player.setup(Session.own_id(), profile, true, Vector3.ZERO)
	add_child(player)
	player.take_tools(null, null, profile)
	var hud := Hud.new()
	hud.process_mode = Node.PROCESS_MODE_DISABLED
	add_child(hud)
	hud.begin(player)
	hud._news.fold_note("New discovery", null)
	var crop := Species.find("carrot")
	var record := Session.garden.market.measure(crop, crop.biggest)
	hud._medal_card.celebrate(record)
	Controls._pick_up(true, Controls.SCRIPTED_PAD)
	_check(Controls.fill("{menu}") in hud._medal_card._where.text, "a medal follows a switch to the controller")
	hud.open_menu()
	_equal([hud.menu.page, hud.menu._journal._species, hud._news.is_unread()], ["records", crop, true], "View opens the matching record and keeps unread news")
	hud.menu.close()
	hud.open_menu()
	_equal(hud.menu.page, "overview", "View returns to unread news after the medal")
	hud.menu.close()
	Controls._pick_up(false, 0)
	hud._medal_card.celebrate(record)
	hud.open_menu("journal")
	_equal(hud.menu.page, "records", "the keyboard journal shortcut opens the record too")
	hud.menu.close()
	await get_tree().process_frame
	hud.free()
	player.free()
	Session.leave(false)


func _test_opening_to_friends() -> void:
	Session.start_solo(GnomeProfile.create("Fern", 0))
	Session.skip_hours(2.0)
	var hour := Session.clock.hour
	_equal(Session.open_to_friends(24777), OK, "a garden can be opened while you play")
	_equal([Session.mode, Session.clock.hour, Session.roster.size()], [Session.Mode.HOST, hour, 1], "and stays as it was")
	Session.leave()
	_equal(Session.door_key, 0, "a closed garden has no code")


func _test_door() -> void:
	_equal(Session._why_not_enter(Session.PROTOCOL, 0, true), "", "friends at home need no code")
	_check(Session._why_not_enter(Session.PROTOCOL - 1, 0, true) != "", "another version stays out")
	_check(Session._why_not_enter(Session.PROTOCOL, 0, false) != "", "nobody comes in from the internet uninvited")
	Session.door_key = 77
	_equal(Session._why_not_enter(Session.PROTOCOL, 77, false), "", "the right code opens the door")
	for i in Session.WRONG_CODES:
		_check(Session._why_not_enter(Session.PROTOCOL, i, false) != "", "a wrong code does not")
	_check(Session._why_not_enter(Session.PROTOCOL, 77, false) != "", "after many wrong codes the door stays shut for a while")
	_equal(Session._why_not_enter(Session.PROTOCOL, 0, true), "", "but not for friends at home")
	Session._shut_until = 0
	Session.door_key = Session.OPEN_DOOR
	_equal(Session._why_not_enter(Session.PROTOCOL, 0, false), "", "a door opened by hand needs no code")
	Session.leave()


## A bow stops when its note is over, and a bell rings on.
func _test_held_notes() -> void:
	var bow := Sounds._placed[Sounds._next_placed]
	Sounds.play_note("note_fiddle", Vector3.ZERO, 7.0, 0.0, 0.1)
	var bell := Sounds._placed[Sounds._next_placed]
	Sounds.play_note("note_box", Vector3.ZERO, 7.0)
	_check(bow.playing and bell.playing and is_equal_approx(bow.pitch_scale, pow(2.0, 7.0 / 12.0)), "both notes start, in tune")
	await get_tree().create_timer(0.1 + Sounds.NOTE_FADE + 0.15).timeout
	_check(not bow.playing, "a held note ends with its beat")
	_check(bell.playing, "a struck note rings on")
	# The same player may be needed again before its note has died away.
	Sounds._next_placed = Sounds._placed.find(bow)
	Sounds.play_note("note_organ", Vector3.ZERO, 0.0, 0.0, 0.1)
	Sounds._next_placed = Sounds._placed.find(bow)
	Sounds.play_note("note_box", Vector3.ZERO, 0.0)
	await get_tree().create_timer(0.1 + Sounds.NOTE_FADE + 0.15).timeout
	_check(bow.playing and bow.volume_db > -10.0, "an old fade does not silence the next note")
