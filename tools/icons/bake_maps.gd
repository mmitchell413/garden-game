extends Node
## Paint the six static maps after changing terrain or trails.
## godot --headless --path . tools/icons/bake_maps.tscn [-- hollow ...]
## The live overlay uses the same 168-unit square and covers the cut edge with the rim.

const OUT := "res://assets/ui/maps/"
const SPAN := 168
const DETAIL := 6
const SIZE := SPAN * DETAIL
const CENTER := Vector2.ONE * SIZE * 0.5
const GROUNDS := preload("res://src/garden/grounds.gd")
enum { APPLE, TREE, FIR, PALM, STONE, FLOWERS, GRASS, WAVE, WHEAT, CAPS, LAVENDER, PEAK, MILL, LOG, HAY, POOL,
	PUMPKIN, CANOE, CORAL, POST }
# Shadow, sun, deep and shallow water.
const PAINT := {
	"hollow": [Color("78a657"), Color("d5df82"), Color("4399a6"), Color("99d9c1")],
	"prairie": [Color("c39b4e"), Color("fbe197"), Color("44979b"), Color("a3dbc4")],
	"mossy": [Color("397b5b"), Color("aec769"), Color("3a8590"), Color("8bd7bb")],
	"alpine": [Color("6e9e82"), Color("c7d78e"), Color("3c86b0"), Color("90dedb")],
	"seaside": [Color("9aaa62"), Color("eed389"), Color("3c91bb"), Color("8edfd6")],
	"lagoon": [Color("53a65c"), Color("d1e479"), Color("267eac"), Color("75e3d2")],
}

var map: MapData
var place: Place
var sheet: Image
var rng := RandomNumberGenerator.new()
var noise := FastNoiseLite.new()
var paper: Image


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	sheet = Image.new()
	sheet.load_svg_from_string(FileAccess.get_file_as_string("res://tools/icons/map_stamps.svg"))
	noise.frequency = 0.083
	noise.fractal_octaves = 4
	for garden in Place.all():
		var wanted := OS.get_cmdline_user_args()
		if not wanted.is_empty() and not garden.id in wanted:
			continue
		place = garden
		map = place.map()
		rng.seed = place.id.hash()
		noise.seed = rng.seed
		_paint()
		_scenery()
		# Trim the trees that reach beyond the rim.
		for y in SIZE:
			var h := (y + 0.5 - CENTER.y) / DETAIL
			var trim := roundi(CENTER.x - DETAIL * sqrt(maxf(0.0, 77.0 * 77.0 - h * h)))
			for x in [0, SIZE - trim]:
				paper.fill_rect(Rect2i(x, y, trim, 1), Color.TRANSPARENT)
		var result := paper.save_webp(OUT + place.id + ".webp", true, 0.94)
		if result != OK:
			push_error(error_string(result))
			get_tree().quit(1)
			return
		print("Painted ", place.title)
	get_tree().quit()


func _paint() -> void:
	# Sample the same distances as the ground shader. Bending the strokes a
	# little at the edges leaves the centers of paths and crossings intact.
	var corner := int((map.size - SPAN) * MapData.FIELD_DETAIL / 2.0)
	var land := map.field.get_region(Rect2i(Vector2i.ONE * corner, Vector2i.ONE * SPAN * MapData.FIELD_DETAIL))
	land.resize(SIZE, SIZE, Image.INTERPOLATE_BILINEAR)
	var rows := []
	rows.resize(SIZE)
	var task := WorkerThreadPool.add_group_task(func(y: int) -> void:
		var row := PackedColorArray()
		for x in SIZE:
			var p := (Vector2(x, y) + Vector2.ONE * 0.5 - CENTER) / DETAIL
			row.append(_color(p, land.get_pixel(x, y)) if p.length() < 78.0 else Color.TRANSPARENT)
		rows[y] = row, SIZE)
	WorkerThreadPool.wait_for_group_task_completion(task)
	paper = Image.create_empty(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	for y in SIZE:
		var row: PackedColorArray = rows[y]
		for x in SIZE:
			paper.set_pixel(x, y, row[x])


func _color(p: Vector2, field: Color) -> Color:
	var palette: Array = PAINT[place.id]
	var wash := noise.get_noise_2dv(p)
	var dab := noise.get_noise_2dv(p * 4.2)
	var tooth := noise.get_noise_2dv(p * 23.0)
	var wobble := dab * 0.32 + tooth * 0.17
	var shade := 0.5 + wash * 0.65 + dab * 0.22
	var away := p.length()
	var ground := map.ground_at(p)
	var ink: Color = palette[0].lerp(palette[1], shade)
	match ground:
		"wood", "giant", "glade": ink = ink.lerp(Color("42724f"), 0.33)
		"meadow", "creek": ink = ink.lerp(Color("a2ca61"), 0.28)
		"scree": ink = Color("838685").lerp(Color("e6dac2"), shade)
		"windmill": ink = ink.lerp(Color("acc860"), 0.6)
		"lavender": ink = ink.lerp(Color("b09abd"), 0.36)
	# Relief and faint bands around slopes.
	var h := field.a
	var slope := h - map.height_at(p.x - 0.75, p.y - 0.9)
	var contour := smoothstep(0.86, 1.0, fposmod(h + wobble * 0.29, 1.45) / 1.45)
	ink = ink.lightened(clampf(slope * 0.13, -0.12, 0.2)).darkened(contour * 0.064)
	if place.id == "alpine" and away > map.edge_at(p.angle()):
		ink = ink.lerp(Color("abcdd5").lerp(Color("fff4d4"), shade), 0.92)
	var sea := h - map.sea
	if sea < 1.7:
		var sand := Color("eac082").lerp(Color("fff1b5"), shade)
		ink = sand.lerp(ink, smoothstep(0.68, 1.62, sea + wobble))
	# Light surf and a narrow bank of ochre around freshwater.
	var bank := minf(field.b, map.stream_distance(p)) + wobble
	if bank < 0.84:
		ink = Color("ebc78c").lerp(ink, smoothstep(0.15, 0.84, bank))
	if sea < 0.0 or bank < 0.0:
		var depth := maxf(-sea * 0.68, -bank * 0.48)
		ink = palette[3].lerp(palette[2], smoothstep(0.0, 1.6, depth + wash * 0.25))
		ink = ink.lerp(Color("fffaca"), 0.78 * (1.0 - smoothstep(0.0, 0.21, depth)))
		ink = ink.lightened(dab * 0.08 + wash * 0.12)
	var path := field.r + wobble
	if path < 1.5:
		var board := place.id == "lagoon" and map.is_on_boards(p)
		var track := Color("dba265") if board else Color("ffe3a5")
		if board:
			track = track.darkened(0.24 * smoothstep(0.7, 1.0, fposmod((p - Vector2(9, -57)).angle() * 8, 1.0)))
		track = track.lerp(Color("b7804c"), smoothstep(0.72, 1.2, path) * 0.78)
		ink = track.lightened(dab * 0.12).lerp(ink, smoothstep(1.1, 1.5, path))
	if field.g < 0.65:
		ink = Color("b2ce66").lightened(wash * 0.16).lerp(ink, smoothstep(-0.6, 0.65, field.g))
		if absf(field.g) < 0.5 and absf(p.x) > 1.65:
			ink = Color("996237") if field.g > 0.0 else Color("ffdf93")
	var edge := 0.12 * smoothstep(68.0, 77.0, away)
	return ink.darkened(edge + tooth * 0.07)


func _stamp(tile: int, at: Vector2, wide: float) -> void:
	var cell := sheet.get_width() / 4
	var image := sheet.get_region(Rect2i(Vector2i(tile % 4, tile / 4) * cell, Vector2i.ONE * cell))
	var pixels := roundi(wide * DETAIL)
	image.resize(pixels, pixels, Image.INTERPOLATE_BILINEAR)
	paper.blend_rect(image, Rect2i(0, 0, pixels, pixels), Vector2i(CENTER + at * DETAIL - Vector2.ONE * pixels * 0.5))


func _scenery() -> void:
	for i in 1450:
		var p := Vector2.from_angle(rng.randf() * TAU) * sqrt(rng.randf()) * 76.0
		if MapData.garden_distance(p) < 1.0 or (place.id == "alpine" and p.length() > map.edge_at(p.angle())):
			continue
		var h := map.height_at(p.x, p.y)
		if minf(h - map.sea, minf(map.stream_distance(p), map.pond_distance(p))) < -0.3:
			if rng.randf() < 0.16:
				_stamp(WAVE, p, rng.randf_range(2.5, 5.0))
			continue
		if map.path_distance(p) < 1.7 or not map.is_dry(p):
			continue
		var ground := map.ground_at(p)
		var tile := FLOWERS if rng.randf() < 0.14 else GRASS
		match ground:
			"scree": tile = STONE
			"lavender": tile = LAVENDER
			"tallgrass": tile = WHEAT
		_stamp(tile, p, rng.randf_range(1.0, 3.4))
	_boundaries()
	for boulder: Array in map.land["boulders"]:
		_stamp(STONE, MapData.point_of(boulder), 2.3 + boulder[2] * 1.6)
	for bush: Array in map.land["bushes"]:
		_stamp(TREE, MapData.point_of(bush), 3.9)
	var tree: int = {"pine": FIR, "fir": FIR, "palm": PALM}.get(map.land.get("tree", ""), TREE)
	for item: Array in map.land["trees"]:
		var point := MapData.point_of(item)
		_stamp(tree, point, clampf(item[2] * 0.92, 5.0, 10.0))
	var grounds: Dictionary = map.land.grounds
	match place.id:
		"hollow":
			for number in 8:
				_stamp(APPLE, GROUNDS.WORK.hollow.SPOTS["tree/%d" % number][1], 8.4)
			for number in 4:
				_stamp(HAY, GROUNDS.WORK.hollow.SPOTS["hay/%d" % number][1], 5.2)
		"prairie":
			for bale in MapData.BALES:
				_stamp(HAY, bale, 5.5)
			_stamp(PUMPKIN, MapData.point_of(map.land.landmark), 8.5)
			_stamp(MILL, MapData.point_of(grounds.windmill.top), 15.0)
		"seaside":
			for number in 6:
				_stamp(POOL, GROUNDS.WORK.seaside.SPOTS["pool/%d" % number][1], 6.5)
			for radius in MapData.SHAPE.TERRACES:
				for turn in range(98, 193, 10):
					_stamp(TREE, Vector2.from_angle(deg_to_rad(turn)) * (radius + 2.8), 5.2)
		"alpine":
			for turn in range(40, 140, 11):
				_stamp(PEAK, Vector2.from_angle(deg_to_rad(turn)) * rng.randf_range(53, 69), rng.randf_range(14, 26))
		"mossy":
			# The trail runs through the trunk. Keep its symbol in the gap beside it.
			var ends: Array = grounds.giant.log
			var middle := MapData.point_of(ends[0]).lerp(MapData.point_of(ends[1]), 0.5)
			_stamp(LOG, middle.lerp(map.walks["giant"][-1], 0.5), 9.5)
			for number in [0, 2, 4]:
				_stamp(CAPS, GROUNDS.WORK.mossy.SPOTS["log/%d" % number][1], 7.0)
		"lagoon":
			for pool: Array in grounds.mangroves.pools:
				_stamp(TREE, MapData.point_of(pool), 5.7)
			_stamp(CANOE, map.canoe_spot(), 9.5)
			for number in [0, 3, 4]:
				_stamp(CORAL, GROUNDS.WORK.lagoon.SPOTS["bed/%d" % number][1], 5.6)


func _boundaries() -> void:
	var barrier: int = {"hedge": TREE, "wall": STONE, "rail": POST, "rocks": STONE, "none": POST}[map.land.edge]
	for id: String in map.land.grounds:
		var ground: Dictionary = map.land.grounds[id]
		if ground.cost == 0:
			continue
		for turn in range(ground.from, ground.to, 2):
			if absf(angle_difference(deg_to_rad(turn), deg_to_rad(ground.gate))) > 0.044:
				_stamp(barrier, Vector2.from_angle(deg_to_rad(turn)) * MapData.EDGE_RADIUS, 2.6)
	for side: Array in map.land.sides:
		for r in range(int(MapData.EDGE_RADIUS), int(map.outer) + 2, 2):
			if not side[3] or absf(r - GROUNDS.SIDE_GATE) > 1.8:
				_stamp(barrier, Vector2.from_angle(deg_to_rad(side[0])) * r, 2.9)
