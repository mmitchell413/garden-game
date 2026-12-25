class_name PlantForms
extends RefCounted
## Draws most plants from a dozen basic shapes, using the measurements and colors in
## data/plant_looks.json. The five first plants have drawings of their own in PlantShapes.
##
## Each entry gives a "shape", full "height" and "spread", and usually a "leaf", "bloom" and
## "fruit". Blooms show while fruit is young, or stay and open if there is no fruit.

const LOOKS_PATH := "res://data/plant_looks.json"
## Shares of a leaf's greatest width, from base to tip.
const OUTLINES: Dictionary[String, Array] = {
	"oval": [0.12, 0.72, 1.0, 0.86, 0.5, 0.0],
	"lance": [0.2, 0.75, 1.0, 0.75, 0.38, 0.0],
	"strap": [0.75, 1.0, 1.0, 0.92, 0.7, 0.35, 0.0],
	"round": [0.35, 0.86, 1.0, 0.97, 0.7, 0.15],
	"heart": [0.5, 1.0, 0.98, 0.76, 0.4, 0.0],
	"toothed": [0.1, 0.72, 0.62, 1.0, 0.76, 0.84, 0.5, 0.5, 0.2, 0.0],
	"lobed": [0.12, 0.5, 0.36, 0.86, 0.5, 1.0, 0.7, 0.75, 0.2],
	"spoon": [0.14, 0.2, 0.36, 0.8, 1.0, 0.9, 0.35],
	"petal": [0.26, 0.59, 0.86, 1.0, 0.97, 0.77, 0.34],
	"ray": [0.33, 0.75, 0.94, 1.0, 0.82, 0.28],
	"pointed": [0.3, 0.8, 1.0, 0.6, 0.0],
}
const GREEN := Color("6f9a52")
const BARK := Color("8a6a50")
## A colored rib tints the middle of a leaf.
const VEIN_SHARE := 0.35
const GOLDEN_TURN := 2.4
## Fruit shows its true color only in the last part of its growth, and fully once ripe.
const COLOR_FROM := 0.72
const UNPICKED_COLOR := 0.35
const FRUIT_FROM := 0.4
const CUT_SIZE := 0.125
const CUT_SPIKE := 0.34

static var _looks: Dictionary[String, Dictionary] = {}

var _species_id: String
var _produce: PackedScene
var _mesh: PlantMesh
var _rng: RandomNumberGenerator
var _data: Dictionary
var _leaf: Dictionary
var _color := GREEN
var _stem_color := GREEN
var _size := 1.0
var _reach := 1.0
## From bud (0) to ripe (1), or -1 when there is nothing.
var _fruit := -1.0
var _is_bare := false
## Whether it was left unpicked and now flowers.
var _is_bolted := false
## How much bigger than usual the fruit is.
var _girth := 1.0
var _height := 1.0
var _spread := 1.0


## The entry of a plant, with the changes that make it one of its varieties.
static func look_for(species_id: String, variety := "") -> Dictionary:
	if _looks.is_empty():
		var raw: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(LOOKS_PATH))
		_looks.assign(raw)
	var usual: Dictionary = _looks.get(species_id, {})
	if variety == "" or usual.is_empty():
		return usual
	var key := "%s/%s" % [species_id, variety]
	if not _looks.has(key):
		var changed := usual.duplicate(true)
		var changes := Variety.find(variety).looks
		for part: String in changes:
			if changes[part] is Dictionary and changed.has(part):
				changed[part].merge(changes[part], true)
			else:
				changed[part] = changes[part]
		_looks[key] = changed
	return _looks[key]


static func full_size(species_id: String) -> Vector2:
	var data := look_for(species_id)
	return Vector2(data["height"], data["spread"])


func draw(mesh: PlantMesh, rng: RandomNumberGenerator, species_id: String, size: float, reach: float, fruit: float, is_bare: bool, girth := 1.0, variety := "", is_bolted := false) -> void:
	_mesh = mesh
	_girth = girth
	_rng = rng
	_species_id = species_id
	_data = look_for(species_id, variety)
	_leaf = _data.get("leaf", {})
	if _data["shape"] != "cactus":
		_mesh.foliage(species_id, size)
	if _data.has("fruit") or _data.has("root") or _data.has("heart") or _data.has("sprouts"):
		_produce = PlantMesh.crop_scene(_data.get("fruit", {}).get("produce", species_id))
	_color = Color(_leaf.get("color", "6f9a52"))
	_stem_color = Color(_data.get("stem", _color.lightened(0.12).to_html(false)))
	_size = size
	_reach = reach
	_fruit = fruit
	_is_bare = is_bare
	_is_bolted = is_bolted
	_height = _data["height"] * reach
	_spread = _data["spread"] * reach
	if size < 0.12 and not is_bare and _data["shape"] in ["rosette", "bush", "stalk", "vine", "sprawl"]:
		for side in 2:
			_mesh.leaf(Vector3(0.0, 0.06, 0.0), PI * side + 0.4, 0.6, -0.1, 0.13, 0.08, _outline("round"), _color.lightened(0.1))
	match _data["shape"]:
		"rosette": _rosette()
		"blades": _blades()
		"bush": _bush()
		"stalk": _stalk()
		"vine": _vine()
		"sprawl": _sprawl()
		"tree": _tree()
		"palm": _palm()
		"lotus": _lotus()
		"arum": _arum()
		"orchid": _orchid()
		"cactus": _cactus()


## Gets ready to draw single blooms of a plant. Returns the color of its stems.
func hold(mesh: PlantMesh, rng: RandomNumberGenerator, species_id: String, variety := "") -> Color:
	_mesh = mesh
	_rng = rng
	_species_id = species_id
	_data = look_for(species_id, variety)
	_leaf = _data.get("leaf", {})
	_color = Color(_leaf.get("color", "6f9a52"))
	_stem_color = Color(_data.get("stem", _color.lightened(0.12).to_html(false)))
	# Woody stems are cut where they are still green.
	if _stem_color.r > _stem_color.g:
		_stem_color = _color.lightened(0.12)
	return _stem_color


## One ripe fruit or root, whatever its plant grows. Call hold first.
func add_sample() -> void:
	_produce = PlantMesh.crop_scene(_data.get("fruit", {}).get("produce", _species_id))
	_fruit = 1.0
	if _data.has("root"):
		var root: Dictionary = _data["root"]
		_mesh.crop_part(_produce, Vector3.UP * 0.1, root["size"], Color(root["color"]), 0, 0, PlantMesh.RIGID,
			Basis.from_scale(Vector3(1, root.get("tall", 0.95), 1)), Color(root.get("tip", root["color"])))
	else:
		_add_fruit(Vector3.UP * 0.2, 1.0)


## One open bloom on a cut stem, the size of a gnome's fist whatever the plant.
func add_cut_bloom(at: Vector3, axis: Vector3) -> void:
	var bloom: Dictionary = _data["bloom"]
	if bloom["form"] == "orchid":
		# They look to the side, as they do on the plant.
		_add_orchid(at, Vector3(axis.x, 0.2, axis.z + 0.25).normalized(), CUT_SIZE)
		return
	if bloom["form"] == "spike":
		# As long as fits above the rim, with flowers to match.
		var kept := _data
		_data = _data.duplicate(true)
		var shrink: float = minf(CUT_SPIKE / bloom["long"], 1.0)
		# Lavender and other bushes have many small ones.
		var is_fine: bool = _data["shape"] == "bush"
		_data["bloom"]["long"] = bloom["long"] * shrink
		_data["bloom"]["size"] = clampf(bloom["size"] * shrink, 0.055, 0.09) * (0.62 if is_fine else 1.0)
		_data["bloom"]["count"] = 22 if is_fine else mini(bloom.get("count", 14), 14)
		_add_bloom(at + Vector3.UP * 0.16, axis, 1.0)
		_mesh.stem([at, at + Vector3.UP * 0.15], 0.008, 0.005, _stem_color)
		_data = kept
		return
	_add_bloom(at, axis, 1.0, CUT_SIZE / bloom["size"])


## The leaves on one stem of a bunch that hangs upside down, and its flowers at the tip.
func add_hung_leaves(from: Vector3, to: Vector3, heading: float) -> void:
	const PAIRS := 4
	const SPIKE := 0.1
	var form: String = _leaf.get("form", "oval")
	var is_spike: bool = _data.has("bloom") and _data["bloom"]["form"] == "spike" and _species_id != "rosemary"
	if is_spike:
		to -= (to - from).normalized() * SPIKE
	if form in ["tube", "strap"]:
		for i in 3:
			_mesh.blade(from, heading + i * 2.1, -1.3, -1.52, from.distance_to(to) * (1.0 - 0.13 * i), 0.016 if form == "strap" else 0.011, _shade(_color))
	else:
		# Small leaves stay small, but no leaf is larger than a gnome's thumb.
		var length := clampf(_leaf.get("length", 0.5) * 0.17, 0.05, 0.1) * (1.35 if form == "feather" else 1.0)
		for i in PAIRS:
			var at := from.lerp(to, 0.32 + 0.68 * i / (PAIRS - 1))
			for side in 2:
				_add_leaf(at, heading + i * 1.57 + side * PI, -0.35, -1.15, length * (1.0 - 0.12 * i))
	if _data.has("bloom") and _species_id != "rosemary":
		var bloom: Dictionary = _data["bloom"]
		var kept := _data
		_data = _data.duplicate(true)
		if is_spike:
			_data["bloom"]["long"] = SPIKE
			_data["bloom"]["size"] = 0.04
			_data["bloom"]["count"] = 14
			_add_bloom(to + (to - from).normalized() * SPIKE, (to - from).normalized(), 1.0)
		else:
			_add_bloom(to, (to - from + Vector3(cos(heading), 0.0, sin(heading)) * 0.2).normalized(), 1.0, 0.062 / bloom["size"])
		_data = kept


static func _outline(name: String) -> Array[float]:
	var widths: Array[float] = []
	widths.assign(OUTLINES[name])
	return widths


static func _out(heading: float, rise := 0.0) -> Vector3:
	return Vector3(cos(heading) * cos(rise), sin(rise), sin(heading) * cos(rise))


func _shade(color: Color) -> Color:
	return color.lightened(_rng.randf() * 0.09)


func _has_blooms() -> bool:
	return _fruit >= 0.0 and _data.has("bloom") and (not _data.has("fruit") or _fruit < FRUIT_FROM)


func _has_fruit() -> bool:
	return _fruit >= FRUIT_FROM and _data.has("fruit")


## --- Leaves ---

func _add_leaf(at: Vector3, heading: float, rise: float, fall: float, length: float, flop := 0.0, tone := _color) -> void:
	var form: String = _leaf.get("form", "oval")
	var width: float = length * _leaf.get("width", 0.5)
	var color := _shade(tone)
	var vein := color.lightened(0.14)
	if _leaf.has("vein"):
		vein = color.lerp(Color(_leaf["vein"]), VEIN_SHARE)
	match form:
		"feather":
			_add_feather(at, heading, rise, fall, length, width, flop, color)
		"palm":
			var lobes: int = _leaf.get("lobes", 5)
			for i in lobes:
				var turn := lerpf(-1.35, 1.35, float(i) / (lobes - 1))
				var share := 1.0 - 0.3 * absf(turn) / 1.35
				_mesh.blade(at, heading + turn, rise, fall, length * share, width, color, flop, vein)
		"trap":
			_mesh.blade(at, heading, rise, fall, length * 0.65, width * 0.5, color, flop, vein)
			var jaw := at + _out(heading, (rise + fall) / 2.0) * length * 0.6
			var side := Vector3(-sin(heading), 0.0, cos(heading))
			for way: float in [-1.0, 1.0]:
				_mesh.petal(jaw, _out(heading, 0.5), (side * way + Vector3.UP * 0.5).normalized(), length * 0.38, length * 0.36,
					_outline("round"), Color("c8484c"), 0.2, {"tip": Color("e8857a"), "healthy": 0.0})
				for tooth in 4:
					var root := jaw + _out(heading, 0.5) * length * (0.1 + tooth * 0.08) + side * way * length * 0.13
					_mesh.stem([root, root + Vector3.UP * length * 0.14 + side * way * 0.02], 0.008, 0.002, Color("b9cf7a"), 0.05, 0.2, 1.0, 3)
		_:
			_mesh.blade(at, heading, rise, fall, length, width, color, flop, vein)


## Leaflets in pairs along a stalk, and one at the tip.
func _add_feather(at: Vector3, heading: float, rise: float, fall: float, length: float, width: float, flop: float, color: Color) -> void:
	var pairs: int = _leaf.get("pairs", 4)
	var slim: float = _leaf.get("slim", 0.4)
	var points := PackedVector3Array([at])
	for i in pairs + 1:
		points.append(points[i] + _out(heading, lerpf(rise, fall, float(i) / pairs)) * length * 0.8 / (pairs + 1))
	_mesh.stem(points, 0.006 + length * 0.008, 0.005, color, flop + length * 0.6, 0.35, PlantMesh.LEAFY, 3)
	var bare := int(pairs * _leaf.get("stalk", 0.2))
	for i in range(1 + bare, pairs + 2):
		var taper := 1.0 - 0.45 * absf(float(i) / (pairs + 1) - 0.45)
		for side: float in [-1.0, 1.0]:
			_mesh.blade(points[i], heading + side * 1.0, 0.25, -0.3, width * taper, width * taper * slim, color, flop + length * 0.6 * i / pairs)
	_mesh.blade(points[pairs + 1], heading, fall, fall - 0.4, width, width * slim, color, flop + length * 0.6)


## A leaf held out on a stalk of its own.
func _add_stalked(at: Vector3, heading: float, rise: float, stalk: float, length: float, color := _stem_color, thick := 0.02) -> void:
	var end: Vector3 = at + _out(heading, rise) * stalk
	_mesh.stem([at, at.lerp(end, 0.5) + Vector3.UP * stalk * 0.05, end], thick, thick * 0.7, color, stalk * 0.4, 0.2, PlantMesh.LEAFY, 5)
	_add_leaf(end - _out(heading, rise) * 0.02, heading, rise * 0.6, rise * 0.6 - 1.0, length, stalk * 0.4)


## --- Flowers ---

## Petals in a ring around an axis. Tilt is how far they close up, from flat (0) to shut.
func _add_petals(at: Vector3, axis: Vector3, count: int, length: float, width: float, tilt: float, bend: float,
		color: Color, form := "petal", turn := 0.0, tip := color.lightened(0.1), flame := Color.TRANSPARENT, streaks := Color.TRANSPARENT) -> void:
	var across: Vector3 = axis.cross(Vector3(0.31, 0.2, 0.93)).normalized()
	for i in count:
		var radial := across.rotated(axis, turn + TAU * i / count)
		var along := (radial * cos(tilt) + axis * sin(tilt)).normalized()
		var face := (axis * cos(tilt) - radial * sin(tilt)).normalized()
		var reach := length * (1.0 + 0.045 * sin(2.4 * i + turn))
		_mesh.petal(at, along, face, reach, width, _outline(form), color, bend, {"tip": tip, "flame": flame, "streaks": streaks})


static func _rim(bloom: Dictionary) -> Dictionary:
	return {"rim": Color(bloom["rim"])} if bloom.has("rim") else {}


static func _flame(bloom: Dictionary) -> Color:
	return Color(bloom["flame"]) if bloom.has("flame") else Color(bloom["heart"]) if bloom.has("heart") else Color.TRANSPARENT


## "open" runs from a tight bud (0) to full bloom (1).
func _add_bloom(at: Vector3, axis: Vector3, open: float, scale := 1.0) -> void:
	var bloom: Dictionary = _data["bloom"]
	var size: float = bloom["size"] * scale
	var colors: Array = bloom["colors"] if bloom.has("colors") else [bloom["color"]]
	var color := _shade(Color(colors[_rng.randi() % colors.size()]))
	var center := Color(bloom.get("center", "e9b93c"))
	var form: String = bloom["form"]
	var is_long := form in ["spike", "tassel", "umbel", "globe"]
	if open < 0.25 and not is_long:
		_mesh.crop_part(PlantMesh.BUD, at + axis * size * 0.19, size * 0.28, color, 0.1, 0.25, PlantMesh.PETAL,
			Basis(Quaternion(Vector3.UP, axis)) * Basis.from_scale(Vector3(0.9, 1.45, 0.9)), _stem_color)
		return
	var spread := smoothstep(0.2, 1.0, open)
	match form:
		"daisy":
			var droop: float = bloom.get("droop", 0.0)
			var petals: int = bloom.get("petals", 12)
			for ring: int in bloom.get("rings", 1):
				_add_petals(at + axis * 0.02 * ring * scale, axis, petals, size * (1.0 - ring * 0.18), size * 5.25 / petals,
					lerpf(1.3, 0.1 + ring * 0.3 - droop, spread), 0.25, color.darkened(ring * 0.05), "ray", ring * 0.3, color.lightened(0.1), _flame(bloom))
			var disc: float = size * bloom.get("disc", 0.32)
			_mesh.crop_part(PlantMesh.DISC, at + axis * disc * 0.18, disc, center, 0.1, 0.3, PlantMesh.PETAL,
				Basis(Quaternion(Vector3.UP, axis)) * Basis.from_scale(Vector3(1, 1.0 + bloom.get("cone", 0.0), 1)))
		"double":
			var heart := Color(bloom["heart"]) if bloom.has("heart") else color
			if bloom.get("head", "") != "":
				# Full heads open from a tight, tall bud.
				var is_ruffled: bool = bloom["head"] == "rosette"
				var full := size * lerpf(0.55, 0.86, spread)
				_mesh.crop_part(PlantMesh.ROSETTE if is_ruffled else PlantMesh.POMPOM, at + axis * full * (0.5 if scale > 0.8 else 0.38), full, color, 0.1, 0.25,
					PlantMesh.PETAL, Basis(Quaternion(Vector3.UP, axis)) * Basis.from_scale(Vector3(1, lerpf(1.25, 0.95, spread), 1)),
					color.darkened(0.1), {"core": heart} if bloom.has("heart") else {})
				return
			for ring in 5:
				var count := 11 - ring * 2
				var length := size * lerpf(0.75, 1.0, spread) * (1.0 - ring * 0.16)
				_add_petals(at + axis * size * 0.05 * ring, axis, count, length, length * bloom.get("wide", 0.62),
					lerpf(1.35, 0.12 + ring * 0.32, spread), lerpf(-0.5, bloom.get("bend", 0.2), spread), color.lerp(heart, ring / 4.0).darkened(0.05 * ring), "petal", ring * 0.5)
		"cup":
			for ring in 2:
				_add_petals(at, axis, 3, size, size * bloom.get("wide", 0.62), lerpf(1.3, bloom.get("tilt", 0.95), spread) + ring * 0.08,
					lerpf(-0.6, bloom.get("bend", -0.5), spread), color.darkened(ring * 0.06), "petal", ring * PI / 3.0, Color(bloom.get("tip", color.lightened(0.12).to_html(false))),
					_flame(bloom), Color(bloom["streaks"]) if bloom.has("streaks") else Color.TRANSPARENT)
			_mesh.ball(at + axis * size * 0.3, size * 0.1, center, Vector3.ONE + axis.abs() * 1.4, 0.1, 0.3, center, 4, 6)
		"trumpet":
			_add_petals(at, axis, 6, size, size * 0.42, lerpf(1.3, 0.25, spread), 0.25, color, "pointed")
			_add_petals(at, axis, 6, size * 0.6, size * 0.44, 1.35, 0.7 * spread, center, "ray")
		"lily":
			_add_petals(at, axis, 6, size, size * 0.36, lerpf(1.45, 0.75, spread), 1.3 * spread, color, "pointed", 0.0, Color(bloom.get("tip", "fff2f5")))
			for i in 5:
				var stamen := at + axis * size * 0.75 + axis.cross(Vector3(0.3, 0.2, 0.9)).normalized().rotated(axis, TAU * i / 5.0) * size * 0.16
				_mesh.stem([at, stamen], 0.008, 0.006, Color("d9e3a8"), 0.1, 0.3, 0.0, 3)
				_mesh.ball(stamen, size * 0.045, center, Vector3.ONE, 0.1, 0.3, center, 3, 5)
		"star":
			var petals: int = bloom.get("petals", 5)
			_add_petals(at, axis, petals, size, size * bloom.get("wide", 0.8), lerpf(1.2, bloom.get("tilt", 0.15), spread), 0.2, color, "petal", 0.0, color.lightened(0.1), _flame(bloom))
			_mesh.ball(at + axis * size * 0.08, size * 0.24, center, Vector3.ONE, 0.1, 0.3, center, 4, 7)
		"globe":
			# Many small flowers in a ball, as on chives and hydrangeas, or the scales of an artichoke.
			var count: int = bloom.get("count", 26)
			var budded := _stem_color.lightened(0.2).lerp(color, spread)
			if count < 30:
				var head := PlantMesh.FLORETS if bloom.has("petals") else PlantMesh.POSY
				_mesh.crop_part(head, at, size * lerpf(0.7, 1.05, spread), budded.lightened(0.08), 0.1, 0.3, PlantMesh.PETAL,
					Basis(Quaternion(Vector3.UP, axis)), budded.darkened(0.12))
				return
			_mesh.ball(at, size * 0.8, budded.darkened(0.12), Vector3.ONE, 0.1, 0.3, budded.darkened(0.12), 6, 9)
			for i in count:
				var up := 1.0 - 1.7 * (i + 0.5) / count
				var out := Vector3(cos(i * GOLDEN_TURN) * sqrt(1.0 - up * up), up, sin(i * GOLDEN_TURN) * sqrt(1.0 - up * up))
				_mesh.petal(at + out * size * 0.7, out, out.cross(Vector3(0.3, 0.9, 0.1)).normalized(), size * 0.42, size * 0.22, _outline("pointed"), _shade(budded), 0.0)
		"umbel":
			var rays := 7
			for i in rays:
				var out := _out(i * GOLDEN_TURN, lerpf(1.3, 0.75, spread * float(i) / rays + 0.2)) * size
				_mesh.stem([at, at + out], 0.008, 0.006, _stem_color, 0.1, 0.35, 1.0, 3)
				_mesh.ball(at + out, size * 0.22, _stem_color.lerp(color, spread), Vector3(1.3, 0.5, 1.3), 0.1, 0.35, color, 4, 7)
		"tassel":
			for i in 7:
				var out := _out(i * GOLDEN_TURN, 1.0 if i else 1.5)
				_mesh.stem([at, at + out * size * 0.6, at + out * size + Vector3(out.x, -0.1, out.z) * size * 0.3], 0.03, 0.012, color, 0.1, 0.5, 0.0, 4)
		"spike":
			_add_spike(at, size, spread, bloom, color)
		"pea":
			var edge := _rim(bloom)
			_mesh.petal(at, (axis + Vector3.UP * 0.8).normalized(), axis, size, size * 1.3, _outline("round"), color, 0.6 * spread, edge)
			for way: float in [-0.5, 0.5]:
				_mesh.petal(at, (axis + axis.cross(Vector3.UP) * way).normalized(), Vector3.UP, size * 0.75, size * 0.6, _outline("petal"), color.lightened(0.18), -0.4, edge)
		"pansy":
			var edging := _rim(bloom)
			var side := axis.cross(Vector3.UP).normalized()
			var up := side.cross(axis).normalized()
			for i in 5:
				var angle: float = [PI / 2.0 - 0.45, PI / 2.0 + 0.45, 0.05, PI - 0.05, -PI / 2.0][i]
				var tone := color if i < 2 else Color(bloom.get("face", "f3d25a"))
				_mesh.petal(at + axis * (0.02 if i >= 2 else 0.0), (side * cos(angle) + up * sin(angle)).normalized(), axis, size, size * (1.1 if i != 4 else 1.35),
					_outline("round"), tone.darkened(0.3) if i >= 2 else tone, 0.2, edging.merged({"tip": tone}))
			_mesh.ball(at + axis * 0.03, size * 0.13, center, Vector3.ONE, 0.1, 0.3, center, 3, 6)
		"bird":
			# A beak-like sheath with flames of orange and a blue tongue.
			_mesh.petal(at, axis, Vector3.UP, size * 1.3, size * 0.3, _outline("pointed"), Color("6f8f5a"), 0.0, {"tip": Color("c0505a"), "cup": 0.8})
			for i in 5:
				var rise := lerpf(0.5, 1.5, i / 4.0)
				_mesh.petal(at + axis * size * 0.25, (axis * cos(rise) + Vector3.UP * sin(rise)).normalized(), axis.cross(Vector3.UP).normalized(),
					size * spread, size * 0.26, _outline("pointed"), color, 0.0)
			_mesh.petal(at + axis * size * 0.3, (axis + Vector3.UP * 0.7).normalized(), axis.cross(Vector3.UP).normalized(), size * 0.9, size * 0.14, _outline("pointed"), center)
		"bat":
			for way: float in [-1.0, 1.0]:
				_mesh.petal(at, (Vector3.UP * 0.7 + axis.cross(Vector3.UP) * way).normalized(), axis, size, size * 0.85, _outline("oval"), color.lightened(0.05), 0.3 * way * 0.0 + 0.2)
			for i in 6:
				var hang := at - Vector3.UP * size * 0.3 + axis.rotated(Vector3.UP, (i - 2.5) * 0.4) * size * 0.35
				_mesh.stem([at, hang], 0.012, 0.01, color, 0.1, 0.3, 0.0, 4)
				_mesh.ball(hang, size * 0.13, color.darkened(0.15), Vector3(1.0, 1.2, 1.0), 0.1, 0.3, color, 4, 6)
			for i in 10:
				var side := axis.rotated(Vector3.UP, lerpf(-1.4, 1.4, i / 9.0))
				_mesh.stem([at, at + side * size * 0.6 - Vector3.UP * size * 0.4, at + side * size * 0.75 - Vector3.UP * size * _rng.randf_range(1.3, 2.0)],
					0.008, 0.003, center, 0.2, 0.5, 0.0, 3)


## Small flowers all the way up a stem, opening from the bottom.
func _add_spike(top: Vector3, size: float, open: float, bloom: Dictionary, color: Color) -> void:
	var length: float = bloom["long"] * lerpf(0.5, 1.0, _reach)
	var count: int = bloom.get("count", 14)
	for i in count:
		var share := (i + 0.5) / count
		var at := top - Vector3.UP * length * (1.0 - share)
		var own := clampf(open * 1.7 - share * 0.8, 0.0, 1.0)
		var heading := i * GOLDEN_TURN
		var big := size * lerpf(1.0, 0.45, share)
		if own < 0.3:
			_mesh.ball(at + _out(heading) * big * 0.35, big * 0.32, _stem_color.lerp(color, own * 2.0), Vector3(1.0, 1.3, 1.0), 0.1, 0.3, color, 4, 5)
		elif bloom.get("bells", false):
			# Hanging bells, as on foxgloves.
			var axis := _out(heading, -0.45)
			_add_petals(at, axis, 5, big, big * 0.62, 1.2, 0.35, color, "ray", 0.0, color.lightened(0.25))
		elif bloom.get("wide", false):
			_add_petals(at, _out(heading, 0.2), bloom.get("petals", 5), big, big * 0.95, 0.35, 0.2, Color(bloom["eye"]) if bloom.has("eye") else color, "petal", 0.0,
				color if bloom.has("eye") else color.lightened(0.1))
			_mesh.ball(at + _out(heading, 0.2) * big * 0.15, big * 0.16, Color("f3e6a0"), Vector3.ONE, 0.1, 0.3, Color("f3e6a0"), 3, 5)
		else:
			_mesh.ball(at + _out(heading) * big * 0.4, big * 0.55, _shade(color), Vector3(1.0, 1.1, 1.0), 0.1, 0.35, color.lightened(0.15), 4, 6)


## --- Fruit ---

## Hangs or rests at a point. "ripe" is this fruit's own progress from set (0) to ripe (1).
func _add_fruit(at: Vector3, ripe: float, heading := 0.0) -> void:
	var fruit: Dictionary = _data["fruit"]
	var full: Array = fruit["size"]
	var grown := lerpf(0.25, 1.0, smoothstep(0.0, 0.8, ripe)) * _girth
	var wide: float = full[0] * grown
	var high: float = full[1] * grown
	var green := Color(fruit.get("unripe", "a3bb62"))
	var color := green.lerp(Color(fruit["color"]), smoothstep(COLOR_FROM, 1.0, ripe) * (1.0 if _fruit >= 1.0 else UNPICKED_COLOR))
	var tip := Color(fruit["tip"]) if fruit.has("tip") else color
	# Patterns come with the color, so young fruit is still plain.
	var pattern := {}
	var shows := smoothstep(COLOR_FROM, 1.0, ripe)
	if fruit.has("stripes"):
		pattern["stripes"] = color.lerp(Color(fruit["stripes"]), shows)
	if fruit.has("seeds"):
		pattern["seeds"] = color.lerp(Color(fruit["seeds"]), shows)
	if fruit.has("specks"):
		var specks: Array = fruit["specks"] if fruit["specks"] is Array else [fruit["specks"]]
		pattern["specks"] = specks.map(func(speck: String) -> Color: return color.lerp(Color(speck), shows))
		pattern["speckled"] = fruit.get("speckled", PlantMesh.SPECKLED)
	if fruit.get("is_split", false):
		tip = color.lerp(tip, shows)
	var stretch := Vector3(1.0, high / wide, 1.0)
	var center := at - Vector3.UP * high
	if fruit.get("is_grounded", false):
		center = Vector3(at.x, high * 0.85, at.z)
	elif fruit.get("is_upright", false):
		center = at + Vector3.UP * high
	var shape := Basis.from_scale(stretch)
	match fruit["form"]:
		"ball", "cone", "pear", "ribbed", "striped":
			var grounded: bool = fruit.get("is_grounded", false)
			var flop := 0.0 if grounded else 0.12
			var sway := 0.0 if grounded else 0.2
			_mesh.crop_part(_produce, center, wide, color, flop, sway, PlantMesh.RIGID, shape, tip, pattern)
			if fruit.has("stars") and shows > 0.0:
				_mesh.stars(_produce, center, wide, shape, color.lerp(Color(fruit["stars"]), shows))
			var shoulder := center + Vector3.UP * high * 0.9
			if fruit["form"] == "cone" or fruit.get("sepals", false) or _species_id in ["bell_pepper", "hot_chili"]:
				_add_petals(shoulder, Vector3.UP, 6, wide * 0.86, wide * 0.4, 0.06, 0.48, _color, "pointed")
			if fruit["form"] == "ribbed" or grounded:
				_mesh.stem([shoulder - Vector3.UP * high * 0.2, shoulder, shoulder + Vector3(0.06, high * 0.33, 0.03)],
					wide * 0.16, wide * 0.08, Color("7f8a4a"), flop, sway, PlantMesh.RIGID)
		"lying":
			var foot := Vector3(at.x, wide, at.z)
			_mesh.crop_part(_produce, foot, wide, color, 0, 0, PlantMesh.RIGID, Basis(Quaternion(Vector3.UP, _out(heading))) * shape, tip, pattern)
		"bunch":
			for i in 16:
				var level := i / 16.0
				var ring := wide * (1.0 - level * 0.75)
				var spot := at + _out(i * GOLDEN_TURN) * ring * 0.75 - Vector3.UP * high * (0.2 + level * 1.7)
				_mesh.crop_part(_produce, spot, wide * 0.36, _shade(color), 0.15, 0.25)
		"cluster":
			for i: int in fruit.get("many", 6):
				var spot := at + _out(i * GOLDEN_TURN) * wide * 1.1 - Vector3.UP * high * (0.6 + 0.35 * (i % 3))
				_mesh.crop_part(_produce, spot, wide, _shade(color), 0.12, 0.25, PlantMesh.RIGID, shape, tip)
		"hand":
			# Rows of bananas around a stalk, curving upwards.
			_mesh.stem([at, at - Vector3.UP * high * 2.0], 0.06, 0.04, _stem_color, 0.0, 0.1, 0.0)
			for row in 3:
				for i in 8:
					var angle := TAU * (i + row * 0.5) / 8.0
					var root := at - Vector3.UP * high * (0.35 + row * 0.6)
					_mesh.crop_part(_produce, root, wide, color, 0, 0.05, PlantMesh.RIGID, Basis(Vector3.UP, -angle))
			_mesh.ball(at - Vector3.UP * high * 2.2, 0.16, Color("7a3550"), Vector3(0.8, 1.6, 0.8), 0.0, 0.1)
		"ear":
			var lean := _out(heading, 1.15)
			var ear := at + lean * high
			_mesh.crop_part(_produce, ear, wide, color, 0, 0.1, PlantMesh.RIGID, Basis(Quaternion(Vector3.UP, lean)) * shape, color, pattern)
			for i in 4:
				_mesh.petal(at, lean.rotated(Vector3.UP, 0.0), _out(heading + TAU * i / 4.0), high * lerpf(1.9, 1.45, float(_fruit >= 1.0)), wide * 2.4, _outline("strap"), _color.lightened(0.12), 0.18, {"healthy": 1.0})
			for i in 6:
				_mesh.stem([ear + lean * high * 0.85, ear + lean * high * 1.2 + _out(i * GOLDEN_TURN, -0.5) * wide], 0.012, 0.006, tip, 0.1, 0.4, 0.0, 3)
		"cactus_fruit":
			_mesh.crop_part(_produce, center, wide, color, 0, 0.1, PlantMesh.RIGID, shape)
			for i in 15:
				var level := 0.76 - 0.11 * i
				var outward := _out(i * GOLDEN_TURN)
				var base := center + outward * wide * sqrt(1.0 - level * level) * 0.86 + Vector3.UP * high * level
				_mesh.petal(base, (outward * 0.6 + Vector3.UP).normalized(),
					(outward - Vector3.UP * 0.6).normalized(), wide * 0.88, wide * 0.49,
					_outline("pointed"), color, 0.38, {"tip": Color("acc454")})


## --- Shapes ---

## Leaves from a crown at the ground: roots, greens, strawberries and many flowers.
func _rosette() -> void:
	var crown := Vector3.ZERO
	if _data.has("root"):
		var root: Dictionary = _data["root"]
		var fat: float = root["size"] * smoothstep(0.3, 1.0, _size)
		if fat > 0.02:
			_mesh.crop_part(_produce, Vector3.UP * fat * 0.4, fat, Color(root["color"]), 0, 0, PlantMesh.RIGID,
				Basis.from_scale(Vector3(1, root.get("tall", 0.95), 1)), Color(root.get("tip", root["color"])))
			crown.y = fat * (0.4 + 0.85 * root.get("tall", 0.95))
	var trunk: float = _data.get("trunk", 0.0) * _reach
	if trunk > 0.0:
		_mesh.stem([Vector3.ZERO, Vector3.UP * trunk], 0.1 * _reach + 0.02, 0.09 * _reach + 0.02, _stem_color)
	var count := 2 + roundi(_size * (_leaf.get("count", 9) - 2))
	var rises: Array = _leaf.get("rise", [0.7, 1.35])
	var stalk_share: float = _leaf.get("stalk", 0.0) if _leaf.get("form", "") != "feather" else 0.0
	var start := _rng.randf() * TAU
	for i in count:
		var inner := float(i) / maxi(count - 1, 1)
		var heading := start + i * GOLDEN_TURN + 0.115 * sin(start + 3.7 * i)
		var length: float = _leaf["length"] * _reach * _rng.randf_range(0.86, 1.1) * lerpf(1.0, _leaf.get("inner", 0.85), inner)
		# The young leaves stand together, with the mature outer blades
		# leaning away from the crown at different angles.
		var rise := lerpf(rises[0], rises[1], inner) + 0.12 * sin(heading * 2.0) * (1.0 - inner)
		var base := crown + Vector3.UP * trunk * lerpf(0.25, 1.0, inner) + _out(heading) * 0.04 * _reach
		var fall: float = rise - _leaf.get("arch", 0.9) * (1.0 + 0.19 * sin(heading + start))
		if stalk_share > 0.0:
			var end: Vector3 = base + _out(heading, rise) * length * stalk_share
			var stalks: Array = _data.get("stalks", [_stem_color.to_html(false)])
			var thick: float = _leaf.get("thick", 0.022) * _reach + 0.006
			_mesh.stem([base, end], thick, thick * 0.7, Color(stalks[i % stalks.size()]), length * 0.2, 0.15, PlantMesh.LEAFY, 6)
			_add_leaf(end - _out(heading, rise) * length * 0.05, heading, rise, fall, length * (1.0 - stalk_share), length * 0.2)
		else:
			_add_leaf(base, heading, rise, fall, length)
	if _data.has("heart") and _size > 0.45:
		_add_heart(crown + Vector3.UP * trunk)
	if _is_bolted:
		_add_bolt(crown + Vector3.UP * (trunk + _data.get("heart", {}).get("size", 0.0) * 0.6))
	if _has_fruit():
		for i: int in _data["fruit"]["count"]:
			var heading := start + i * GOLDEN_TURN * 1.1
			var arm: float = _leaf["length"] * _reach * _rng.randf_range(0.7, 0.95)
			var high: float = _data["fruit"]["size"][1] * 2.0 + 0.06
			var end: Vector3 = _out(heading) * arm + Vector3.UP * high
			_mesh.stem([crown, end * 0.5 + Vector3.UP * 0.35 * _reach, end], 0.012, 0.01, _stem_color, 0.1, 0.2, 1.0, 4)
			_add_fruit(end, clampf(_fruit * 1.25 - i * 0.08, 0.0, 1.0) if _fruit < 1.0 else 1.0 - 0.12 * (i / 3))
	elif _has_blooms():
		_add_flower_stems(crown)


func _add_flower_stems(crown: Vector3) -> void:
	var count: int = _data.get("stems", 3)
	var arch: float = _data.get("lean", 0.35)
	for i in count:
		var heading := i * GOLDEN_TURN + 0.7
		var tall := _height * (1.0 if i == 0 else _rng.randf_range(0.72, 0.95)) * lerpf(0.4, 1.0, smoothstep(0.0, 0.5, _fruit))
		var top: Vector3 = crown + Vector3(cos(heading) * arch * _spread, tall, sin(heading) * arch * _spread)
		if count == 1:
			top = crown + Vector3.UP * tall
		_mesh.stem([crown, crown.lerp(top, 0.5) + Vector3.UP * tall * 0.08, top], _data.get("stem_width", 0.022), _data.get("stem_width", 0.022) * 0.7, _stem_color, 0.15, 0.25)
		_add_bloom(top, (Vector3.UP * _data.get("facing", 1.6) + _out(heading)).normalized(), clampf(_fruit * 1.2 - i * 0.05, 0.0, 1.0))


## The flower stems that rise out of a cabbage or an onion that nobody picked.
func _add_bolt(from: Vector3) -> void:
	var bolt: Dictionary = _data["bolt"]
	var usual: Variant = _data.get("bloom")
	_data["bloom"] = bolt["bloom"]
	var count: int = bolt.get("stems", 5)
	var thick: float = bolt.get("thick", 0.028)
	for i in count:
		var way := _out(i * GOLDEN_TURN + _rng.randf() * 0.4)
		var share := sqrt(float(i) / count)
		var root: Vector3 = from + way * bolt.get("wide", 0.0) * share
		var tall: float = _height + bolt["high"] - from.y
		var top: Vector3 = root + way * bolt.get("lean", 0.5) * share + Vector3.UP * tall * (1.0 - 0.3 * share) * _rng.randf_range(0.93, 1.03)
		_mesh.stem([root - Vector3.UP * 0.1, root.lerp(top, 0.5) + way * 0.06 * share, top], thick, thick * 0.55, _color.lightened(0.18), 0.1, 0.22)
		_add_bloom(top, Vector3.UP, 1.0)
		if bolt.get("is_leafy", true):
			for leaf in 2:
				_mesh.leaf(root.lerp(top, 0.25 + 0.2 * leaf), i * 1.7 + leaf * 2.6, 0.7, -0.2, 0.34, 0.13, _outline("lance"), _color.lightened(0.08))
	if usual == null:
		_data.erase("bloom")
	else:
		_data["bloom"] = usual


## Little onions at the top of the stalks, with green tips of their own.
func _add_topsets(crown: Vector3) -> void:
	var topset: Dictionary = _data["topset"]
	var grown := smoothstep(0.8, 1.0, _size)
	for i: int in topset["stalks"]:
		var way := _out(i * GOLDEN_TURN + 0.5)
		var top: Vector3 = crown + way * 0.32 * float(i > 0) + Vector3.UP * (_height * (1.05 - 0.13 * i))
		_mesh.stem([crown + way * 0.05, crown.lerp(top, 0.6), top], 0.05, 0.035, _color.lightened(0.1), 0.1, 0.2)
		for bulb in 7:
			var out := _out(bulb * GOLDEN_TURN, lerpf(1.2, -0.25, bulb / 6.0))
			var size: float = topset["size"] * grown * _rng.randf_range(0.85, 1.15)
			var at := top + out * size * 1.15
			_mesh.crop_part(PlantMesh.BUD, at, size, _shade(Color(topset["color"])), 0.1, 0.22, PlantMesh.RIGID,
				Basis(Quaternion(Vector3.UP, out)), Color(topset["color"]).darkened(0.2))
			if bulb < 4:
				_mesh.stem([at + out * size * 0.8, at + out * size * 2.4 + Vector3.UP * size * (1.5 + bulb % 3)], 0.016, 0.004, _color.lightened(0.15), 0.1, 0.3)
			if _is_bolted and bulb == 0:
				_mesh.crop_part(PlantMesh.FLORETS, at + out * size * 1.9, size * 1.5, Color("fffaf0"), 0.1, 0.3, PlantMesh.PETAL)


## The part of a cabbage, cauliflower or pineapple that everyone waits for.
func _add_heart(crown: Vector3) -> void:
	var heart: Dictionary = _data["heart"]
	var fat: float = heart["size"] * smoothstep(0.45, 1.0, _size)
	var color := Color(heart["color"])
	match heart["form"]:
		"ball":
			_mesh.crop_part(_produce, crown + Vector3.UP * fat * 0.85, fat, color)
			for i in 6:
				var heading := i * GOLDEN_TURN
				# Wrap the same fluted leaf around the heart from below the equator.
				var base := crown + _out(heading) * fat * 0.76 + Vector3.UP * fat * 0.17
				var leaf_color := _color.lerp(color, 0.46 + 0.08 * i)
				_mesh.blade(base, heading, 0.94, 3.22 + 0.17 * sin(heading),
					fat * (2.24 + 0.09 * cos(heading)), fat * 1.98, leaf_color, 0.0, color.lightened(0.17), 0.0)
			if heart.has("frills"):
				# A looser head, with curly leaves standing away from it.
				for i in 15:
					var heading := i * GOLDEN_TURN
					var high := float(i) / 15.0
					_mesh.leaf(crown + _out(heading) * fat * lerpf(0.75, 0.2, high) + Vector3.UP * fat * lerpf(0.4, 1.35, high), heading,
						lerpf(0.9, 1.45, high), lerpf(0.5, 0.9, high), fat * 1.25, fat * 1.1, _outline("lobed"), color.lerp(Color(heart["frills"]), 0.35),
						{"ruffle": fat * 0.16, "cup": 0.25, "vein": color.lightened(0.2)})
		"curd":
			_mesh.crop_part(_produce, crown + Vector3.UP * fat * 0.35, fat, color, 0, 0.05, PlantMesh.RIGID, Basis.IDENTITY, color,
				{"middle": Color(heart["middle"])} if heart.has("middle") else {})
		"pineapple":
			if _fruit < 0.0:
				return
			var grown := lerpf(0.35, 1.0, _fruit)
			var tall: float = fat * 1.5 * grown
			var base := crown + Vector3.UP * 0.7 * _reach
			var ripe := Color("8fa05a").lerp(color, smoothstep(0.7, 1.0, _fruit))
			_mesh.stem([crown, base], 0.09, 0.09, _stem_color)
			_mesh.crop_part(_produce, base + Vector3.UP * tall, fat * grown, ripe, 0, 0, PlantMesh.RIGID,
				Basis.from_scale(Vector3(1, 1.5, 1)))
			for i in 14:
				_mesh.leaf(base + Vector3.UP * tall * 1.95, i * GOLDEN_TURN, lerpf(0.7, 1.5, i / 14.0), lerpf(0.0, 1.2, i / 14.0), fat * 1.5 * grown, fat * 0.3, _outline("strap"), _color)


## Long narrow leaves from the ground: onions, bulbs, ginger and grasses.
func _blades() -> void:
	var crown := Vector3.ZERO
	if _data.has("root"):
		var root: Dictionary = _data["root"]
		var fat: float = root["size"] * smoothstep(0.4, 1.0, _size)
		if fat > 0.02:
			_mesh.crop_part(_produce, Vector3.UP * fat * 0.45, fat, Color(root["color"]), 0, 0, PlantMesh.RIGID,
				Basis.from_scale(Vector3(1, root.get("tall", 0.9), 1)), Color(root.get("tip", root["color"])))
			crown.y = fat * 0.9
	if _data.has("shaft"):
		var shaft: Dictionary = _data["shaft"]
		var fat: float = shaft["size"] * lerpf(0.4, 1.0, _size)
		_mesh.stem([crown, crown + Vector3.UP * shaft["tall"] * _reach], fat, fat * 0.95, Color(shaft["color"]), 0.0, 0.05, 0.5, 9)
		crown.y += shaft["tall"] * _reach * 0.85
	var clumps: int = _data.get("clumps", 1)
	var count := 2 + roundi(_size * (_leaf.get("count", 7) - 2))
	var rises: Array = _leaf.get("rise", [1.0, 1.5])
	for clump in clumps:
		var middle := crown
		if clumps > 1:
			middle += _out(clump * GOLDEN_TURN) * _spread * 0.5 * sqrt(float(clump) / clumps)
		var start := _rng.randf() * TAU
		for i in count:
			var inner := float(i) / maxi(count - 1, 1)
			var heading := start + (PI * i + 0.2 * _rng.randf() if _leaf.get("is_fan", false) else i * GOLDEN_TURN)
			var rise := lerpf(rises[0], rises[1], inner) + 0.064 * sin(heading * 2.0) * (1.0 - inner) + _rng.randf_range(-0.08, 0.08)
			var length: float = _leaf["length"] * _reach * _rng.randf_range(0.85, 1.1)
			_add_leaf(middle + _out(heading) * 0.03, heading, rise, rise - _leaf.get("arch", 0.5), length, 0.05)
		if _is_bolted and not _data.has("topset"):
			_add_bolt(middle)
	if _has_blooms():
		_add_flower_stems(crown)
	if _data.has("topset") and _size > 0.8:
		_add_topsets(crown)


## Several branching stems with leaves along them and flowers or fruit among the leaves.
func _bush() -> void:
	var stems := 1 + roundi(_size * (_data.get("stems", 6) - 1))
	var pairs := 1 + roundi(_size * (_leaf.get("pairs_up", 4) - 1))
	var thick: float = (_data.get("thick", 0.028)) * _reach + 0.008
	var tops: Array[Vector3] = []
	for i in stems:
		var heading := i * GOLDEN_TURN + _rng.randf() * 0.3
		var lean := _spread * 0.081 if i == 0 else _spread * _rng.randf_range(0.39, 0.76)
		var tall := _height * (0.95 if i == 0 else _rng.randf_range(0.66, 0.9))
		var top: Vector3 = Vector3(cos(heading) * lean, tall, sin(heading) * lean)
		var points := PackedVector3Array([Vector3.ZERO, Vector3(top.x * 0.7, tall * 0.45, top.z * 0.7), top])
		_mesh.stem(points, thick, thick * 0.55, _stem_color, 0.1, 0.2)
		tops.append(top)
		if _is_bare:
			for twig in 3:
				var spot := points[1].lerp(top, twig * 0.3)
				_mesh.stem([spot, spot + _out(heading + twig * 2.2, 0.8) * _spread * 0.3], thick * 0.4, thick * 0.2, _stem_color, 0.0, 0.15, 1.0, 4)
			continue
		for pair in pairs:
			var along := (pair + 0.53 + 0.32 * float(pair == pairs - 1)) / pairs
			var spot := points[0].lerp(points[1], along * 2.0) if along < 0.5 else points[1].lerp(points[2], minf(along * 2.0 - 1.0, 1.0))
			for side in 2:
				var length: float = _leaf["length"] * lerpf(0.4, 1.0, _reach) * lerpf(1.0, 0.7, along) * _rng.randf_range(0.85, 1.1)
				var turn := heading + pair * GOLDEN_TURN + PI * side
				var pitch := 0.48 + 0.18 * sin(turn) + 0.46 * along * along
				_add_leaf(spot, turn, pitch, -0.58 + 0.32 * cos(turn) + 0.38 * along, length, 0.12)
		if not _has_blooms():
			# A folded growing tip hides the cut end of the main stem.
			var tip: float = _leaf["length"] * _reach * 0.39
			_mesh.blade(top - Vector3.UP * thick * 0.4, heading, 1.26, 0.57, tip, tip * 0.52, _color.lightened(0.09))
		if _has_fruit() and i < _data["fruit"]["count"]:
			var radius: float = _data["fruit"]["size"][0]
			var joint := points[1].lerp(top, 0.64)
			var outward := _out(heading + 0.47)
			var hang := joint + outward * (0.12 + radius)
			var tall_fruit: float = _data["fruit"]["size"][1] * 2.0
			hang.y = maxf(hang.y, tall_fruit + 0.05)
			var elbow := joint.lerp(hang, 0.72) + Vector3.UP * (0.04 + radius * 0.32)
			_mesh.stem([joint, elbow, hang, hang - Vector3.UP * tall_fruit * 0.09],
				0.016 + radius * 0.05, 0.013, _stem_color, 0.12, 0.2, 1.0, 5)
			_add_fruit(hang, 1.0 - 0.1 * (i % 3) if _fruit >= 1.0 else clampf(inverse_lerp(FRUIT_FROM, 1.0, _fruit) - 0.06 * (i % 3), 0.0, 1.0), heading)
	if _has_blooms():
		for i in tops.size():
			var more: int = _data["bloom"].get("each", 1)
			for extra in more:
				var offset := Vector3.ZERO if extra == 0 else _out(extra * GOLDEN_TURN + i) * _spread * 0.2 - Vector3.UP * _height * 0.08
				_add_bloom(tops[i] + offset + Vector3.UP * 0.05, (Vector3.UP * _data.get("facing", 1.6) + _out(i * GOLDEN_TURN)).normalized(), clampf(_fruit * 1.15 - 0.05 * (i % 4), 0.0, 1.0))


## Tall upright stems: sunflowers, corn, foxgloves, lilies, Brussels sprouts.
func _stalk() -> void:
	var stems := maxi(1, roundi(_data.get("stems", 1) * lerpf(0.4, 1.0, _size)))
	var thick: float = _data.get("thick", 0.05) * _reach + 0.012
	for i in stems:
		var heading := i * GOLDEN_TURN + _rng.randf()
		var base := Vector3.ZERO if stems == 1 else _out(heading) * _spread * 0.35 * sqrt((i + 0.3) / stems)
		var tall := _height * (1.0 if i == 0 else _rng.randf_range(0.8, 0.97))
		var top: Vector3 = base * 1.5 + Vector3.UP * tall
		_mesh.stem([base, base.lerp(top, 0.5) + _out(heading) * 0.02, top], thick, thick * 0.6, _stem_color, 0.0, 0.15, PlantMesh.LEAFY, 7)
		var levels := 2 + roundi(_size * (_leaf.get("levels", 9) - 2))
		var first: float = _leaf.get("from", 0.05)
		var last: float = _leaf.get("to", 0.95)
		if _is_bare:
			levels = 0
		for level in levels:
			var along := lerpf(first, last, (level + 0.5) / levels)
			var length: float = _leaf["length"] * lerpf(0.35, 1.0, _reach) * lerpf(1.0, _leaf.get("top", 0.5), along) * _rng.randf_range(0.9, 1.1)
			for side: int in _leaf.get("whorl", 1):
				var turn: float = heading + (PI * level + 0.25 * sin(level * 2.0) if _leaf.get("is_fan", false) else level * GOLDEN_TURN) + TAU * side / _leaf.get("whorl", 1)
				var rise: float = _leaf.get("rises", 0.7)
				if _leaf.has("stalk") and _leaf.get("form", "") != "feather":
					_add_stalked(base.lerp(top, along), turn, rise, length * _leaf["stalk"], length)
				else:
					_add_leaf(base.lerp(top, along), turn, rise, rise - _leaf.get("arch", 1.1), length, 0.1)
		if _data.has("sprouts") and _size > 0.5:
			var swell := smoothstep(0.5, 1.0, _size)
			# Open sprouts take more room than round ones.
			var step := 2 if _data.has("frills") else 1
			for bud in range(0, 46, step):
				var spot := base.lerp(top, lerpf(0.12, 0.8, bud / 46.0)) + _out(bud * GOLDEN_TURN) * (thick + 0.06)
				var fat := 0.13 * swell * lerpf(1.1, 0.7, bud / 46.0)
				if _data.has("frills"):
					_add_frilly_sprout(spot, _out(bud * GOLDEN_TURN, 0.35), fat)
				else:
					_mesh.crop_part(_produce, spot, fat, Color(_data["sprouts"]), 0, 0.05)
		if _is_bolted:
			_add_bolt(top)
		if _has_fruit():
			for spot: int in _data["fruit"]["count"]:
				var along := lerpf(_data["fruit"].get("from", 0.4), _data["fruit"].get("to", 0.75), (spot + 0.5) / _data["fruit"]["count"])
				_add_fruit(base.lerp(top, along) + _out(heading + spot * GOLDEN_TURN) * (thick + 0.03), 1.0 if _fruit >= 1.0 else inverse_lerp(FRUIT_FROM, 1.0, _fruit), heading + spot * GOLDEN_TURN)
		if _data.has("tassel") and _size > 0.7:
			var keep: Dictionary = _data["bloom"]
			_data["bloom"] = _data["tassel"]
			_add_bloom(top, Vector3.UP, 1.0)
			_data["bloom"] = keep
		elif _has_blooms():
			var facing: float = _data.get("facing", 1.6)
			_add_bloom(top, (Vector3.UP * facing + _out(heading)).normalized(), clampf(_fruit * 1.1 - 0.06 * i, 0.0, 1.0))
			for extra in range(1, _data["bloom"].get("each", 1)):
				var spot := base.lerp(top, 1.0 - extra * _data["bloom"].get("gap", 0.09))
				var side := heading + extra * GOLDEN_TURN
				var end: Vector3 = spot + _out(side, 0.5) * _data["bloom"]["size"] * 0.9
				_mesh.stem([spot, end], thick * 0.4, thick * 0.35, _stem_color, 0.1, 0.2, 1.0, 4)
				_add_bloom(end, (Vector3.UP * facing * 0.6 + _out(side)).normalized(), clampf(_fruit * 1.1 - 0.12 * extra, 0.0, 1.0), 0.9)


## A sprout that stands open like a tiny kale.
func _add_frilly_sprout(at: Vector3, axis: Vector3, fat: float) -> void:
	_add_petals(at, axis, 6, fat * 1.9, fat * 1.5, 0.35, 0.5, Color(_data["sprouts"]), "lobed")
	_add_petals(at + axis * fat * 0.3, axis, 4, fat * 1.4, fat * 1.2, 0.95, 0.4, Color(_data["frills"]), "lobed", 0.5)


## Climbers wind up their trellis, two or more vines side by side.
func _vine() -> void:
	var vines: int = _data.get("stems", 2)
	var nodes := 2 + roundi(_size * (_leaf.get("levels", 10) - 2))
	for vine in vines:
		var across: float = (float(vine) / maxi(vines - 1, 1) - 0.5) * _data.get("row", 0.3) if vines > 1 else 0.0
		var start := _rng.randf() * TAU
		var points := PackedVector3Array()
		for i in nodes + 1:
			var along := float(i) / nodes
			var turn := start + along * _height * 1.2
			points.append(Vector3(across + cos(turn) * 0.16 * _reach, along * _height * (1.0 - 0.08 * vine), sin(turn) * 0.16 * _reach))
		_mesh.stem(points, _data.get("thick", 0.03) * _reach + 0.008, 0.012, _stem_color, 0.2, 0.15)
		for i in range(1, nodes + 1):
			var heading := start + i * GOLDEN_TURN
			if not _is_bare:
				for side: int in _leaf.get("each", 1):
					var length: float = _leaf["length"] * lerpf(0.4, 1.0, _reach) * lerpf(1.0, 0.7, float(i) / nodes) * _rng.randf_range(0.85, 1.1)
					_add_stalked(points[i], heading + side * 2.0, 0.5, length * 0.45, length, _stem_color, 0.014)
			if _has_blooms() and i % 2 == 0:
				var spot := points[i] + _out(heading + 1.6, 0.3) * 0.32
				_mesh.stem([points[i], spot], 0.01, 0.008, _stem_color, 0.1, 0.2, 1.0, 4)
				for extra: int in _data["bloom"].get("each", 1):
					_add_bloom(spot + Vector3.UP * 0.16 * extra, _out(heading + 1.6 + extra, 0.35), clampf(_fruit * (1.15 if not _data.has("fruit") else 2.6), 0.0, 1.0))
		if _has_fruit():
			var many: int = _data["fruit"]["count"]
			for i in many:
				var spot := points[clampi(roundi(lerpf(0.25, 0.9, (i + 0.5) / many) * nodes), 1, nodes)]
				var heading := start + i * GOLDEN_TURN + vine
				var hang := spot + _out(heading, 0.1) * 0.3
				hang.y = maxf(hang.y, _data["fruit"]["size"][1] * 2.0 + 0.08)
				_mesh.stem([spot, hang], 0.014, 0.012, _stem_color, 0.1, 0.2, 1.0, 4)
				_add_fruit(hang, 1.0 - 0.1 * (i % 3) if _fruit >= 1.0 else clampf(inverse_lerp(FRUIT_FROM, 1.0, _fruit) - 0.05 * (i % 3), 0.0, 1.0), heading)


## Trailing plants, with leaves held up on stalks and fruit resting on the ground.
func _sprawl() -> void:
	var runners := 1 + roundi(_size * (_data.get("stems", 4) - 1))
	var steps := 1 + roundi(_size * (_leaf.get("levels", 6) - 1))
	var stalk: float = _leaf.get("tall", 0.6) * _reach
	var length: float = _leaf["length"] * lerpf(0.3, 1.0, _reach)
	for i in runners:
		var heading := TAU * i / runners + _rng.randf() * 0.4
		var points := PackedVector3Array([Vector3(0.0, 0.05, 0.0)])
		for step in steps:
			var turn := heading + sin(step * 1.7 + i) * 0.35
			points.append(points[step] + _out(turn) * _spread / steps)
		_mesh.stem(points, 0.045 * _reach + 0.008, 0.02, _stem_color, 0.0, 0.05)
		for step in range(1, steps + 1):
			_add_stalked(points[step], heading + step * GOLDEN_TURN, 1.15, stalk * _rng.randf_range(0.7, 1.05), length * lerpf(1.0, 0.65, float(step) / steps))
			if _has_blooms() and step % 2 == 1:
				var top: Vector3 = points[step] + _out(heading + 1.0) * 0.12 + Vector3.UP * stalk * _data["bloom"].get("lift", 0.8)
				_mesh.stem([points[step], top], 0.016, 0.014, _stem_color, 0.1, 0.2, 1.0, 4)
				_add_bloom(top, _out(heading + step, 0.9), clampf(_fruit * (1.2 if not _data.has("fruit") else 2.6), 0.0, 1.0))
		if _has_fruit() and i < _data["fruit"]["count"]:
			_add_fruit(points[maxi(1, roundi(steps * 0.55))] + _out(heading + 1.3) * 0.2, 1.0 if _fruit >= 1.0 else inverse_lerp(FRUIT_FROM, 1.0, _fruit), heading)
	for i in 1 + roundi(3 * _size):
		_add_stalked(Vector3.ZERO, i * GOLDEN_TURN, 1.2, stalk, length)


## A trunk that forks into branches, with leaves in tufts. Shrubs fork at the ground.
func _tree() -> void:
	var bark := Color(_data.get("bark", "8a6a50"))
	var fork: float = _height * _data.get("fork", 0.3)
	var thick: float = _data.get("thick", 0.16) * _reach + 0.012
	if fork > 0.05:
		_mesh.stem([Vector3.ZERO, Vector3(0.05 * _reach, fork * 0.5, 0.0), Vector3.UP * fork], thick, thick * 0.75, bark, 0.0, 0.0, 0.0, 9)
	var branches := 2 + roundi(_size * (_data.get("stems", 7) - 2))
	var hung := 0
	for i in branches:
		var heading := i * GOLDEN_TURN + _rng.randf() * 0.4
		var inner := float(i) / branches
		var tall := lerpf(0.55, 0.96, inner) * _height
		var wide := _spread * lerpf(0.85, 0.3, inner)
		var base := Vector3.UP * fork * lerpf(0.75, 1.0, inner)
		var end: Vector3 = Vector3(cos(heading) * wide, maxf(tall, fork + 0.1), sin(heading) * wide)
		var knee := base.lerp(end, 0.5) + _out(heading) * wide * 0.12
		_mesh.stem([base, knee, end], thick * 0.5, thick * 0.18, bark, 0.0, 0.08, 0.0, 6)
		for tuft in 3:
			var spot := knee.lerp(end, tuft * 0.5) if tuft else knee
			var twig_heading := heading + (tuft - 1) * 1.5
			var twig := spot + _out(twig_heading, 0.6) * _spread * 0.24
			_mesh.stem([spot, twig], thick * 0.2, thick * 0.1, bark, 0.0, 0.12, 0.0, 4)
			if not _is_bare:
				var leaves: int = _leaf.get("tuft", 6)
				for leaf in roundi(leaves * lerpf(0.5, 1.0, _size)):
					var length: float = _leaf["length"] * lerpf(0.4, 1.0, _reach) * _rng.randf_range(0.8, 1.1)
					_add_leaf(spot.lerp(twig, (leaf + 1.0) / leaves), twig_heading + leaf * GOLDEN_TURN, 0.6, -0.4, length, 0.15)
			if _has_blooms() and tuft >= _data["bloom"].get("ends", 0):
				for extra: int in _data["bloom"].get("each", 1):
					_add_bloom(twig + _out(extra * GOLDEN_TURN) * 0.16 * float(extra > 0) + Vector3.UP * 0.08, (Vector3.UP * _data.get("facing", 1.2) + _out(twig_heading)).normalized(),
						clampf(_fruit * (1.15 if not _data.has("fruit") else 2.6) - 0.04 * tuft, 0.0, 1.0))
			if _has_fruit() and hung < _data["fruit"]["count"] and (tuft + i) % 2 == 0:
				var at := twig - Vector3.UP * 0.06
				# Cacao pods grow straight from the trunk.
				if _data["fruit"].get("on_trunk", false):
					at = Vector3.UP * _height * lerpf(0.22, 0.6, hung / float(_data["fruit"]["count"])) + _out(hung * GOLDEN_TURN) * (thick + 0.12)
				_add_fruit(at, 1.0 - 0.1 * (hung % 3) if _fruit >= 1.0 else clampf(inverse_lerp(FRUIT_FROM, 1.0, _fruit) - 0.05 * (hung % 3), 0.0, 1.0), heading)
				hung += 1


## One trunk with a crown of great leaves, and fruit just beneath: papaya and banana.
func _palm() -> void:
	var trunk: float = _height * _data.get("fork", 0.6)
	var thick: float = _data.get("thick", 0.2) * _reach + 0.02
	# Overlapping leaf sheaths leave broad, slightly slanted collars.
	var bark := Color(_data.get("bark", "a8a878"))
	var sections := 2 + roundi(7.0 * _size)
	var spine := PackedVector3Array([Vector3.ZERO])
	for j in sections:
		var previous := spine[j]
		var t := float(j + 1) / sections
		var joint := Vector3.UP * trunk * t + _out(0.53) * thick * 0.61 * sin(t * PI)
		var radius := thick * (1.0 - 0.2 * t)
		var tint := bark.darkened(0.11 * (1.0 - t) + 0.045 * sin(j * 4.0))
		var collar := previous.lerp(joint, 0.88)
		spine.append(joint)
		_mesh.stem([collar, joint, joint.lerp(previous, -0.04)], radius * 1.05, radius * 1.12,
			tint.lightened(0.11), 0.0, 0.0, 0.3, 10)
	_mesh.stem(spine, thick, thick * 0.8, bark, 0.0, 0.0, 0.3, 10)
	var count := 2 + roundi(_size * (_leaf.get("count", 9) - 2))
	for i in count:
		var inner := float(i) / count
		var length: float = _leaf["length"] * lerpf(0.25, 1.0, _reach) * _rng.randf_range(0.9, 1.05)
		var rise := lerpf(0.35, 1.25, inner)
		if _leaf.has("stalk"):
			_add_stalked(Vector3.UP * trunk, i * GOLDEN_TURN, rise, length * _leaf["stalk"], length, _stem_color, 0.035)
		else:
			_add_leaf(Vector3.UP * trunk * 0.97, i * GOLDEN_TURN, rise, rise - 1.3, length, 0.1)
	var side := _out(0.6)
	if _has_blooms():
		for i in 3:
			_add_bloom(Vector3.UP * (trunk - 0.2 - 0.25 * i) + _out(i * GOLDEN_TURN) * (thick + 0.1), _out(i * GOLDEN_TURN, 0.4), clampf(_fruit * 2.6, 0.0, 1.0))
	elif _has_fruit():
		var ripe := 1.0 if _fruit >= 1.0 else inverse_lerp(FRUIT_FROM, 1.0, _fruit)
		var many: int = _data["fruit"]["count"]
		if many == 1:
			var hang := Vector3.UP * trunk * 0.98 + side * (thick + 0.55)
			_mesh.stem([Vector3.UP * trunk, Vector3.UP * (trunk + 0.3) + side * 0.4, hang], 0.09, 0.07, _stem_color, 0.0, 0.05)
			_add_fruit(hang, ripe)
		else:
			for i in many:
				_add_fruit(Vector3.UP * (trunk - 0.1 - 0.13 * i) + _out(i * GOLDEN_TURN) * (thick + _data["fruit"]["size"][0] * 0.8), ripe if i > 1 or _fruit < 1.0 else 1.0)


## Round leaves held above the water, and one great flower or more.
func _lotus() -> void:
	var count := 2 + roundi(_size * (_leaf.get("count", 9) - 2))
	for i in count:
		var out := _spread * sqrt((i + 0.4) / count)
		var at := _out(i * GOLDEN_TURN) * out
		var tall := _height * (0.12 if i % 3 == 0 else _rng.randf_range(0.4, 0.7))
		var wide: float = _leaf["length"] * lerpf(0.3, 1.0, _reach) * _rng.randf_range(0.8, 1.1)
		_mesh.stem([at, at + Vector3.UP * tall], 0.03, 0.025, _stem_color, 0.0, 0.1)
		var tone := _shade(_color)
		for wedge in 9:
			var heading := TAU * wedge / 9.0
			_mesh.blade(at + Vector3.UP * tall, heading, 0.05, 0.35, wide, wide * 0.76, tone, 0.1, tone.lightened(0.15), 0.12)
	if _fruit < 0.0:
		return
	for i in 3:
		var at := _out(i * 2.1 + 0.5) * _spread * 0.35
		var top: Vector3 = at + Vector3.UP * _height * (1.0 - 0.13 * i) * lerpf(0.5, 1.0, smoothstep(0.0, 0.5, _fruit))
		_mesh.stem([at, top], 0.032, 0.026, _stem_color, 0.0, 0.12)
		var open := clampf(_fruit * 1.1 - 0.12 * i, 0.0, 1.0)
		var size: float = _data["bloom"]["size"]
		if open < 0.3:
			_mesh.ball(top + Vector3.UP * size * 0.2, size * 0.26, Color(_data["bloom"]["color"]), Vector3(1.0, 1.7, 1.0), 0.1, 0.15)
			continue
		for ring in 3:
			_add_petals(top, Vector3.UP, 7, size * (1.0 - ring * 0.14), size * 0.44, lerpf(1.35, 0.35 + ring * 0.38, open), -0.7, Color("fbe3ea"), "petal", ring * 0.45, Color(_data["bloom"]["color"]))
		_mesh.ball(top + Vector3.UP * size * 0.2, size * 0.2, Color("e8c84a"), Vector3(1.0, 0.8, 1.0), 0.1, 0.15)


## Titan arum: for years one leaf as large as a small tree, then the giant bloom.
func _arum() -> void:
	if _fruit < 0.0:
		var stalk := _height * 0.62
		_mesh.stem([Vector3.ZERO, Vector3.UP * stalk], 0.16 * _reach + 0.02, 0.09 * _reach + 0.01, Color("7f9f68"), 0.0, 0.05, 0.3, 9)
		for arm in 3:
			var heading := TAU * arm / 3.0
			var end: Vector3 = Vector3.UP * (stalk + _height * 0.22) + _out(heading) * _spread * 0.6
			_mesh.stem([Vector3.UP * stalk, Vector3.UP * (stalk + _height * 0.16) + _out(heading) * _spread * 0.25, end], 0.07 * _reach + 0.01, 0.03, Color("7f9f68"), 0.0, 0.1)
			for i in 7:
				var at := (Vector3.UP * stalk).lerp(end, (i + 1.0) / 7.0) + Vector3.UP * 0.1 * _reach
				for side: float in [-1.0, 1.0]:
					_add_leaf(at, heading + side * 1.1, 0.25, -0.5, _leaf["length"] * _reach * (0.65 + 0.06 * i), 0.2)
			_add_leaf(end, heading, 0.0, -0.6, _leaf["length"] * _reach, 0.25)
		return
	# The bloom comes up in place of the leaf.
	var rise := smoothstep(0.0, 0.7, _fruit)
	var open := smoothstep(0.6, 1.0, _fruit)
	var tall := 6.2 * lerpf(0.25, 1.0, rise)
	var cup := tall * 0.42
	_mesh.stem([Vector3.ZERO, Vector3.UP * 0.7], 0.3, 0.26, Color("8fa678"), 0.0, 0.0, 0.0, 10)
	_mesh.stem([Vector3.UP * 0.6, Vector3.UP * tall * 0.55, Vector3.UP * tall], 0.42 * rise + 0.08, 0.1, Color("d8bf6a"), 0.0, 0.03, 0.0, 12)
	_mesh.ball(Vector3.UP * tall, 0.1, Color("d8bf6a"), Vector3.ONE, 0.0, 0.03)
	for i in 14:
		var radial := _out(TAU * i / 14.0)
		var tilt := lerpf(1.45, 1.12, open)
		var along := (radial * cos(tilt) + Vector3.UP * sin(tilt)).normalized()
		var face := (Vector3.UP * cos(tilt) - radial * sin(tilt)).normalized()
		_mesh.petal(Vector3.UP * 0.65 + radial * 0.18, along, face, cup * 1.35, cup * lerpf(0.36, 0.5, open), [0.4, 0.7, 0.9, 1.0, 1.02, 0.9] as Array[float], Color("7a2745"), 0.55 * open, {"tip": Color("8f3355"), "flop": 0.0, "sway": 0.03, "vein": Color("6a2040")})


## Moth orchids: broad leaves low down and an arching spray.
func _orchid() -> void:
	var count := 2 + roundi(_size * 4.0)
	for i in count:
		_add_leaf(Vector3(0.0, 0.03, 0.0), PI * i + 0.15 * i, 0.5 + 0.08 * i, -0.3, _leaf["length"] * _reach)
	if _fruit < 0.0:
		return
	for spray in 2:
		var heading := 0.8 + spray * 2.6
		var points := PackedVector3Array([Vector3(0.0, 0.05, 0.0)])
		for i in 8:
			points.append(points[i] + _out(heading, lerpf(1.5, -0.35, i / 7.0)) * _height * 0.19 * lerpf(0.4, 1.0, smoothstep(0.0, 0.5, _fruit)))
		_mesh.stem(points, 0.02, 0.012, _stem_color, 0.05, 0.25)
		for i in 5:
			var at := points[3 + i]
			var axis := (_out(heading + (0.9 if i % 2 == 0 else -0.9)) + Vector3.DOWN * 0.1).normalized()
			var open := clampf(_fruit * 1.4 - 0.12 * i, 0.0, 1.0)
			var size: float = _data["bloom"]["size"]
			var color := Color(_data["bloom"]["color"])
			if open < 0.4:
				_mesh.ball(at - Vector3.UP * 0.05, size * 0.25, color.lerp(_stem_color, 0.5), Vector3.ONE, 0.1, 0.3)
				continue
			_add_orchid(at + axis * 0.06, axis, size)


## Two broad wings, three narrower petals behind them and a small dark lip.
func _add_orchid(at: Vector3, axis: Vector3, size: float) -> void:
	var color := Color(_data["bloom"]["color"])
	var side := axis.cross(Vector3.UP).normalized()
	var up := side.cross(axis).normalized()
	for part: Array in [[PI / 2.0, 0.55], [-PI * 0.22, 0.5], [-PI * 0.78, 0.5], [0.15, 1.15], [PI - 0.15, 1.15]]:
		var is_wing: bool = part[1] > 1.0
		_mesh.petal(at + axis * size * (0.055 if is_wing else 0.0), side * cos(part[0]) + up * sin(part[0]), axis, size, size * part[1], _outline("round" if is_wing else "oval"), color.lightened(0.12), 0.15, {"tip": color, "vein": color.darkened(0.12)})
	_mesh.petal(at + axis * size * 0.11, (axis - up * 0.7).normalized(), (up + axis * 0.4).normalized(), size * 0.55, size * 0.4, _outline("lobed"), Color("b83a78"), -0.5, {"tip": Color("e8b84a")})


## Dragon fruit: a post hidden by three-sided stems that spill over the top.
func _cactus() -> void:
	for i in 2 + roundi(_size * 6.0):
		var heading := i * GOLDEN_TURN
		var foot := _out(heading) * 0.14
		var top: Vector3 = _out(heading) * 0.3 + Vector3.UP * _height * _rng.randf_range(0.85, 1.0)
		var points := PackedVector3Array([foot, foot.lerp(top, 0.5)])
		if _size > 0.5:
			# Let the heavy tips droop over a rounded shoulder.
			var start := top - Vector3.UP * _height * 0.17
			var crest := top + Vector3.UP * _height * 0.13
			var reach := _out(heading + 0.11 * sin(i)) * _spread * (0.8 + 0.09 * cos(i))
			var end_point := top + reach - Vector3.UP * _height * 0.4
			for j in 11:
				points.append(start.bezier_interpolate(crest, crest + reach, end_point, j * 0.1))
		else:
			points.append(top)
		_mesh.stem(points, 0.09 * _reach + 0.02, 0.06, _color.lightened(0.05 * (i % 3)), 0.05, 0.05, PlantMesh.LEAFY, 6)
		var end: Vector3 = points[points.size() - 1]
		if _has_blooms() and i < 5:
			_add_bloom(end, _out(heading, -0.2), clampf(_fruit * 2.6, 0.0, 1.0))
		elif _has_fruit() and i < _data["fruit"]["count"]:
			_add_fruit(end + Vector3.UP * 0.1, 1.0 if _fruit >= 1.0 else inverse_lerp(FRUIT_FROM, 1.0, _fruit))
