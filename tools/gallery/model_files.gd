extends RefCounted
## Every model file in the project, found by looking, so a new one shows up by itself. Each is
## painted the way the game paints it, as far as its folder tells.

const Exhibit := preload("res://tools/gallery/exhibit.gd")
const Places := preload("res://tools/gallery/plants_and_places.gd")
const ROOT := "res://assets/models/"
const MARKET_CANVAS := preload("res://shaders/market_canvas.gdshader")
const ORGANIC_ROOF := preload("res://shaders/organic_roof.gdshader")
const F := GardenKit.Finish
## The first pattern that fits the path decides: a finish, or the name of one of the paints below.
## Folders come last, so they catch what no line above them named.
const LOOKS := [
	["wildlife/moss", F.BOTANICAL], ["wildlife/wood_sorrel", F.BOTANICAL], ["wildlife/blossom", F.BOTANICAL],
	["wildlife/border_spikes", F.BOTANICAL], ["wildlife/twig", F.BARK], ["wildlife/", F.WILDLIFE],
	["*glass", "glass"], ["*pane.", "glass"],
	["homes/stump/roof", "organic"], ["homes/hut/roof", "organic"], ["homes/*roof", F.SLATE],
	["homes/stump/body", F.BARK], ["homes/hut/body", F.JOINERY], ["homes/*body", F.MASONRY], ["homes/", F.JOINERY],
	["cottage/fieldstone", F.MASONRY], ["cottage/slate", F.SLATE], ["cottage/moss", F.BOTANICAL], ["cottage/pot.", F.CLAY], ["cottage/", F.JOINERY],
	["market/*_canvas", "canvas"], ["market/ribbon_rack", F.JOINERY], ["market/ribbon", F.WOOL], ["market/pennant", F.WOOL],
	["market/picnic", F.CLAY], ["market/", F.JOINERY],
	["boundaries/*lantern", "piece"], ["boundaries/*picket", F.PICKET], ["boundaries/field_post", F.PICKET], ["boundaries/*vines", F.BOTANICAL], ["boundaries/", "piece"],
	["landmarks/granite", F.MASONRY], ["landmarks/limestone", F.MASONRY], ["landmarks/log", F.BARK], ["landmarks/lavender", F.BOTANICAL],
	["landmarks/pumpkin", F.GOURD], ["landmarks/spyglass", F.TIN], ["landmarks/", F.JOINERY],
	["landscape/litter", F.BOTANICAL], ["landscape/sedge", F.BOTANICAL], ["landscape/shingle", F.MASONRY], ["landscape/", "path"],
	["scenery/bank", F.MASONRY], ["scenery/boulder", F.MASONRY], ["scenery/soil", F.MASONRY], ["scenery/mole", F.MASONRY],
	["scenery/rainwater", F.TIN], ["scenery/wheelbarrow", F.TOOL], ["scenery/step", "stone"],
	["scenery/reed", F.BOTANICAL], ["scenery/cattail", F.BOTANICAL], ["scenery/lily", F.BOTANICAL], ["scenery/pad", F.BOTANICAL],
	["scenery/stem", F.BOTANICAL], ["scenery/cap", F.BOTANICAL], ["scenery/clover", F.BOTANICAL], ["scenery/daisy", F.BOTANICAL],
	["scenery/tuft", F.BOTANICAL], ["scenery/clipping", F.BOTANICAL], ["scenery/", F.JOINERY],
	["backdrop/pump", F.TIN], ["backdrop/rotor", F.TIN], ["backdrop/hay", F.WICKER], ["backdrop/", "plain"],
	["structures/fish", F.WILDLIFE], ["structures/pond_rod", F.TOOL], ["structures/pond_cork", F.JOINERY], ["structures/mail", F.JOINERY],
	["structures/photo_easel", F.JOINERY], ["structures/honey", "plain"], ["structures/comb", "plain"], ["structures/mooncap", "plain"],
	["structures/glowbug", "plain"], ["structures/nectar", "plain"], ["structures/willow_net", "plain"], ["structures/", "piece"],
	["crops/", "crop"], ["soil/", F.MASONRY],
	["woodland/oak", F.BARK], ["woodland/olive", F.BARK], ["woodland/palm", F.BARK], ["woodland/fir_trunk", F.BARK], ["woodland/pine_trunk", F.BARK], ["woodland/", "leaves"],
	["outings/", "piece"],
	["house/bed_l", F.WOOL], ["house/bed_q", F.WOOL], ["house/hat_band", F.WOOL], ["house/name_board", F.JOINERY], ["house/mole_earth", F.MASONRY], ["house/flower_pot", F.CLAY],
	["house/lamp_hook", F.TOOL], ["house/lighthouse_glass", "glass"], ["house/jar", "plain"], ["house/honey", "plain"], ["house/", F.JOINERY],
	["clothes/arm", F.SKIN], ["clothes/forearm_cuff", F.LEATHER], ["clothes/forearm", F.SKIN], ["clothes/leg", F.SKIN], ["clothes/foot", F.SKIN],
	["clothes/t_shirt", F.COTTON], ["clothes/shorts", F.COTTON], ["clothes/hips", F.COTTON], ["clothes/sweater", F.WOOL], ["clothes/lashes", F.HAIR],
	["clothes/", F.LEATHER],
	["hair/scalp", F.SKIN], ["hair/locs_beads", F.GLOSSY], ["hair/box_braids_beads", F.GLOSSY], ["hair/ponytail_tie", F.FELT], ["hair/side_braid_tie", F.FELT], ["hair/puffs_tie", F.FELT], ["hair/", F.HAIR],
	["gnome_beard", F.HAIR], ["gnome_braids", F.HAIR], ["gnome_bun", F.HAIR], ["gnome_hair", F.HAIR], ["gnome_face", F.SKIN],
	["gnome_hat", F.FELT], ["gnome_belt", F.LEATHER], ["gnome_hand", F.LEATHER], ["gnome_", F.WOOL],
	["grip", F.LEATHER], ["wave", F.LEATHER], ["sleeve", F.WOOL], ["basket", F.WICKER], ["watering_can", F.TIN],
	["calyx", "crop"], ["soft_brush", F.JOINERY], ["radish", "crop"], ["tomato", "crop"], ["oak_", F.JOINERY], ["", F.TOOL],
]


static func all() -> Array[Exhibit]:
	var made: Array[Exhibit] = []
	for path in paths():
		var name := path.trim_prefix(ROOT)
		var folder := name.get_base_dir()
		made.append(Exhibit.of(_heading(folder) if folder != "" else "Gnome parts and tools", name.get_file().get_basename(), path, func() -> Node3D:
			if _look_of(name) is String and _look_of(name) == "leaves":
				return _leaves(load(path))
			var root := Node3D.new()
			var part := GardenKit.part(root, load(path), F.WOOL, Color.WHITE)
			part.material_override = paint_for(name)
			return root))
	return made


static func paths(folder := ROOT) -> Array[String]:
	var found: Array[String] = []
	for file in DirAccess.get_files_at(folder):
		if file.ends_with(".glb"):
			found.append(folder + file)
	for inner in DirAccess.get_directories_at(folder):
		found.append_array(paths(folder + inner + "/"))
	return found


static func _look_of(name: String) -> Variant:
	for line: Array in LOOKS:
		if name.match(line[0] + "*"):
			return line[1]
	return "plain"


## Leaves are white in their files. The game tints each clump, so do the same here.
static func _leaves(scene: PackedScene) -> Node3D:
	var foliage := Foliage.new()
	foliage._place(scene, Transform3D.IDENTITY, Foliage.TREE_GREENS[0])
	foliage._draw(foliage._groups[scene], GardenKit.mesh(scene), Foliage.leaves_for(scene))
	return foliage


static func paint_for(name: String) -> Material:
	var look: Variant = _look_of(name)
	if look is int:
		return GardenKit.painted(look, Color.WHITE)
	match look:
		"glass":
			return Places.lamp_glass()
		"canvas":
			return _shaded(MARKET_CANVAS)
		"organic":
			return _shaded(ORGANIC_ROOF)
		"path":
			return PieceModel.path_finish()
		"stone":
			return PieceModel.stone_finish()
		"piece":
			return PieceModel.painted_finish()
		"crop":
			return PlantShapes.material(name.get_file().get_basename().trim_suffix("_leaf"))
	return Paint.toon(Color.WHITE)


static func _shaded(shader: Shader) -> ShaderMaterial:
	var paint := ShaderMaterial.new()
	paint.shader = shader
	return paint


static func _heading(folder: String) -> String:
	return folder.get_slice("/", 0).capitalize() + (", " + folder.get_slice("/", 1) if "/" in folder else "")
