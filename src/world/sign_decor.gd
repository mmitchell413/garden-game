class_name SignDecor
extends SetDecor
## What is written, chalked and painted on the signs: a plant on its marker, the names of the other
## gardens on a fingerpost, the weather on a chalkboard, and a picture on a sign that hangs.
##
## Where these lie agrees with tools/models/statues.py.

const SIGNS: Array[String] = ["plant_marker", "fingerpost", "chalkboard", "hanging_sign"]
const MARKER := Vector3(0.0, 0.43, 0.017)
const MARKER_PICTURE := 0.235
## A marker shows whatever grows within this reach, until somebody chooses.
const BESIDE := 2.5
## The middle of the words on an arm.
const ARM_WORDS := 0.315
const ARM_TOP := 1.74
const ARM_GAP := 0.185
## Every arm points somewhat to the left or right, so all of them can be read from the front.
const ARM_TURNS: Array[float] = [0.3, 2.85, -0.5, 3.7, 0.05]
const ARM_SORTS := 3
## What a marker shows on its own picture and before it stands.
const ON_SHOW := "strawberry"
const INK := Color("4a3428")
const CHALK := Color("f6efdc")
const SLATE_FOOT := Vector3(0.0, 0.0, 0.16)
const SLATE_TILT := -0.2
const DRAWING := Vector3(0.0, 0.69, 0.02)
const CAPTION := Vector3(0.0, 0.375, 0.021)
const WIDEST := 0.44
const ARM_WIDEST := 0.41
const WEATHERS := 10
## The words below the drawings that can be chalked in place of the weather.
const CAPTIONS: Array[String] = ["Hello, friend!", "Gone fishing", "Tea at four", "Shh, cat nap", "Mind the bees", "Pick a bunch!"]
const SIGN_LOOPS := Vector3(0.12, 1.42, 0.0)
const PICTURE := Vector3(0.0, -0.31, 0.017)

var _shows := ""
var _words: Label3D
var _sprout: MeshInstance3D


## The plants of this garden that a marker can show, in the order of the almanac.
static func growing(garden: Garden) -> Array[String]:
	var found: Dictionary[String, bool] = {}
	for plant in garden.plants.values():
		found[plant["species"]] = true
	var ids: Array[String] = []
	ids.assign(found.keys())
	ids.sort()
	return ids


## What to show after "now". An empty name goes back to whatever grows beside the marker, so that is
## not offered a second time.
static func next_plant(garden: Garden, piece: Dictionary) -> String:
	var now: String = piece.get("shows", "")
	var ids := growing(garden)
	ids.erase(beside(garden, piece))
	return ids[0] if now == "" and not ids.is_empty() else ids[ids.find(now) + 1] if now in ids and now != ids[-1] else ""


static func beside(garden: Garden, piece: Dictionary) -> String:
	var at := DecorSpots.flat(piece["stand"])
	var nearest := BESIDE
	var found := ""
	if piece.get("inside", false):
		return found
	for plant in garden.plants.values():
		var gap: float = at.distance_to(plant["spot"])
		if gap < nearest:
			nearest = gap
			found = plant["species"]
	return found


func _dress() -> void:
	match _kind.base:
		"plant_marker":
			_sprout = _add("plant_marker_sprout", Vector3(0.0, MARKER.y, 0.0135))
			for side: float in [1.0, -1.0]:
				var picture := MeshInstance3D.new()
				picture.mesh = QuadMesh.new()
				picture.mesh.size = Vector2.ONE * MARKER_PICTURE
				picture.position = Vector3(0.0, MARKER.y, MARKER.z if side > 0.0 else -0.0065)
				picture.rotation.y = 0.0 if side > 0.0 else PI
				picture.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				add_child(picture)
				_parts.append(picture)
		"fingerpost":
			_put_up_arms()
		"chalkboard":
			_words = _write("", CHALK, 0.0013)
			_words.transform = _on_slate(CAPTION)
		"hanging_sign":
			_part = _add("hanging_sign_board", SIGN_LOOPS)
	_check()


static func _on_slate(at: Vector3) -> Transform3D:
	return Transform3D(Basis(Vector3.RIGHT, SLATE_TILT), SLATE_FOOT) * Transform3D(Basis.IDENTITY, at)


## An arm for every other garden, all around the post.
func _put_up_arms() -> void:
	var i := 0
	for place in Place.all():
		if place.id == Place.here.id:
			continue
		var arm := _put("fingerpost_arm_%d" % (i % ARM_SORTS), Vector3(0.0, ARM_TOP - ARM_GAP * i, 0.0))
		arm.rotation.y = ARM_TURNS[i % ARM_TURNS.size()]
		for side: float in [1.0, -1.0]:
			var words := _write(place.title, INK, 0.00125, arm)
			words.position = Vector3(ARM_WORDS, 0.0, 0.055 + 0.0135 * side)
			words.rotation.y = 0.0 if side > 0.0 else PI
			_fit(words, ARM_WIDEST)
		i += 1


func _write(text: String, color: Color, size: float, parent: Node3D = self) -> Label3D:
	var words := Label3D.new()
	words.text = text
	words.font = CozyTheme.SCRIPT
	words.font_size = 72
	words.pixel_size = size
	words.outline_size = 0
	words.modulate = color
	words.shaded = true
	words.double_sided = false
	words.visibility_range_end = 30.0
	parent.add_child(words)
	return words


## Long names are written smaller.
static func _fit(words: Label3D, widest: float) -> void:
	var wide := words.font.get_string_size(words.text, HORIZONTAL_ALIGNMENT_LEFT, -1, words.font_size).x * words.pixel_size
	words.scale = Vector3.ONE * minf(1.0, widest / maxf(wide, 0.001))


func _check() -> void:
	match _kind.base:
		"plant_marker":
			var plant: String = _piece.get("shows", "")
			if plant == "" and _id:
				plant = beside(Session.garden, _piece)
			_show_plant(plant if _id else ON_SHOW)
		"chalkboard":
			_chalk_up()
		"hanging_sign":
			_hang_picture()


func _show_plant(plant: String) -> void:
	if plant == _shows and _parts[0].has_meta(&"drawn"):
		return
	_shows = plant
	var species := Species.find(plant) if plant != "" else null
	_sprout.visible = species == null
	for picture: MeshInstance3D in _parts:
		picture.set_meta(&"drawn", true)
		picture.visible = species != null
		if species:
			picture.material_override = _picture_of(species)


static var _pictures: Dictionary[String, StandardMaterial3D] = {}

static func _picture_of(species: Species) -> StandardMaterial3D:
	if not _pictures.has(species.id):
		var paint := StandardMaterial3D.new()
		paint.albedo_texture = ToolIcons.plant(species, 128)
		paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		paint.alpha_scissor_threshold = 0.4
		paint.roughness = 1.0
		paint.metallic_specular = 0.0
		_pictures[species.id] = paint
	return _pictures[species.id]


## The weather is chalked up afresh every morning, unless somebody drew something else.
func _chalk_up() -> void:
	var drawing := _step() % SetToys.CHALKINGS
	var number := WEATHERS + drawing - 1
	var words := CAPTIONS[drawing - 1] if drawing else ""
	if drawing == 0:
		var kind: DayWeather.Kind = Session.today().kind if _id else DayWeather.Kind.SUN
		number = int(kind)
		words = DayWeather.NAMES[kind]
	if str(number) == _shows:
		return
	_shows = str(number)
	_clear_parts()
	_put("chalk_%d" % number).transform = _on_slate(DRAWING)
	_words.text = words
	_fit(_words, WIDEST)


func _hang_picture() -> void:
	var number := _step() % SetToys.SIGN_PICTURES
	if str(number) == _shows:
		return
	_shows = str(number)
	_clear_parts()
	_put("hanging_sign_picture_%d" % number, PICTURE, _part)
	_put("hanging_sign_picture_%d" % number, PICTURE * Vector3(1.0, 1.0, -1.0), _part).rotation.y = PI


func _move(_delta: float) -> void:
	if _fresh_cue() >= 0:
		_check()
		Sounds.play_at("creak" if _kind.base == "hanging_sign" else "page", global_position + Vector3.UP * 0.7, -8.0)
	if _kind.base == "hanging_sign":
		# Turning it over to another picture sets it swinging too.
		var game := _game_now()
		var push := maxf(0.0, 1.0 - game.seconds() / 2.5) if game else 0.0
		_part.rotation = Vector3(_swayed(_time, 0.0).x * 1.6 + 0.35 * push * sin(_time * 7.0), 0.0, _swayed(_time * 0.8, 1.0).z * 0.3)
