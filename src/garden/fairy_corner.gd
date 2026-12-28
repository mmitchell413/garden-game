class_name FairyCorner
extends RefCounted
## Somebody small moves in where enough of the fairy garden stands close together. Nobody ever sees
## them. They light their windows, leave prints after rain and now and then a parcel, and they never
## need anything from you.

## Pieces this close to each other belong to one corner.
const NEAR := 4.0
## How many different pieces it takes for windows to be lit, for prints and doors left ajar, and for
## parcels.
const LIT := 3
const LIVELY := 6
const GENEROUS := 9
## Windows are lit from this hour on.
const EVENING := 20.0
const GIFT_NIGHTS := 3
const COMMON: Array[String] = ["wood", "stone", "clay", "willow", "pinecone"]
const NOTES: Array[String] = ["The note has two words on it, too small to read.", "It is tied with a single hair of moss.",
	"It smells of honey and rain.", "Somebody has drawn your hat on the paper.", "The bow took longer to tie than it did to find.",
	"There is a very small muddy footprint on one corner."]
## One pair of prints and the next.
const PACE := 0.104


static func is_fairy(piece: Dictionary) -> bool:
	return DecorSpots.is_free(piece) and PieceKind.find(piece["kind"]).is_fairy


## How many different fairy pieces stand around this one, itself included.
static func size_at(pieces: Dictionary[int, Dictionary], id: int) -> int:
	var here := pieces[id]
	var kinds := {}
	for piece: Dictionary in pieces.values():
		if is_fairy(piece) and piece["inside"] == here["inside"] and piece["stand"].distance_to(here["stand"]) < NEAR:
			kinds[PieceKind.find(piece["kind"]).base] = true
	return kinds.size()


## A flower the garden can spare: the kind there is most of. One is enough for each night.
static func flower_to_leave(garden: Garden) -> String:
	for piece: Dictionary in garden.layout.pieces.values():
		if piece.has("left"):
			return ""
	var best := ""
	var most := 0
	for id: String in garden.market.stores:
		var species := Species.find(id)
		if species and species.picture == "flower" and garden.market.spare(id) > most:
			most = garden.market.spare(id)
			best = id
	return best


## Opens a parcel, leaves a flower or only knocks. Changes the piece, and returns what else is new.
static func call_at(garden: Garden, id: int) -> Dictionary:
	var piece := garden.layout.pieces[id]
	if piece.get("gift", false):
		piece.erase("gift")
		var found := unwrap(garden)
		return {"market": garden.market.to_dictionary(), "say": "%s %s" % [found, NOTES.pick_random()]}
	var flower := flower_to_leave(garden)
	if flower == "":
		return {"say": _answer(size_at(garden.layout.pieces, id))}
	garden.market._take_from_basket(flower, 1)
	piece["left"] = flower
	return {"market": garden.market.to_dictionary(), "say": "One of your %s is on the doorstep now. Somebody will find it." % Species.find(flower).plural}


## What comes back when somebody knocks: more, the livelier it is.
static func _answer(size: int) -> String:
	if size >= GENEROUS:
		return "A very small voice says thank you."
	if size >= LIVELY:
		return "Tiny footsteps, then a giggle. They seem to like it here."
	if size >= LIT:
		return "Something rustles inside. With more fairy pieces close by it would feel like a village."
	return "Nobody home yet. Somebody small might move in if three different fairy pieces stood close together."


## A small surprise, put away at once. Returns what it is.
static func unwrap(garden: Garden) -> String:
	var market := garden.market
	var luck := randf()
	if luck < 0.4:
		var packets: Array[Species] = []
		for species in Species.all():
			if species.start == "seed" and not species.is_pond_plant() and not species.wants_glass and market.is_unlocked(species):
				packets.append(species)
		if not packets.is_empty():
			var species: Species = packets.pick_random()
			market.seeds[species.id] = market.seeds.get(species.id, 0) + 2
			return "Two %s seeds, wrapped in a petal." % species.title
	var kinds: Array[String] = COMMON.duplicate()
	# Sometimes it is something from further away, if you have been there.
	if luck > 0.85:
		var far := RawMaterial.all().filter(func(material: RawMaterial) -> bool: return material.is_special() and market.materials.has(material.id))
		if not far.is_empty():
			kinds.assign([far.pick_random().id])
	var kind: String = kinds.pick_random()
	market.materials[kind] = market.materials.get(kind, 0) + 2
	return "%s, tied up in a leaf." % RawMaterial.list_text({kind: 2}).capitalize()


## Takes in the flowers that were left, and puts parcels out. Returns a note for the morning, or "".
static func pass_night(garden: Garden) -> String:
	var pieces := garden.layout.pieces
	var has_left := false
	var generous: Array[int] = []
	for id in pieces:
		var piece := pieces[id]
		if piece["kind"] not in SetToys.DOORS:
			continue
		if piece.has("left"):
			piece.erase("left")
			piece["gift"] = true
			has_left = true
		elif not piece.get("gift", false) and size_at(pieces, id) >= GENEROUS:
			generous.append(id)
	var notes: Array[String] = []
	var news := _moved_in(pieces)
	if news != "":
		notes.append(news)
	if has_left:
		notes.append("The flower on the doorstep is gone. Something else is there instead.")
	elif garden.market.nights % GIFT_NIGHTS == 0 and not generous.is_empty():
		pieces[generous.pick_random()]["gift"] = true
		notes.append("Somebody has left a tiny parcel on a tiny doorstep.")
	return " ".join(notes)


## Said once, when a corner has grown enough for the next thing to happen in it.
static func _moved_in(pieces: Dictionary[int, Dictionary]) -> String:
	var news := ""
	for id in pieces:
		var door := pieces[id]
		if door["kind"] not in SetToys.DOORS:
			continue
		var size := size_at(pieces, id)
		var before := int(door.get("told", 0))
		if size >= LIVELY and before < LIVELY:
			news = "There was giggling by the %s last night. After rain, look for very small footprints." % PieceKind.find(door["kind"]).title
			door["told"] = LIVELY
		elif size >= LIT and before < LIT:
			news = "There was a light in the %s last night. Somebody small has moved in." % PieceKind.find(door["kind"]).title if news == "" else news
			door["told"] = LIT
	return news


## Prints from every lively doorstep to the closest other piece worth a walk, on the ground.
static func trails(pieces: Dictionary[int, Dictionary], map: MapData) -> Array[Transform3D]:
	var prints: Array[Transform3D] = []
	for id in pieces:
		var door := pieces[id]
		if door["kind"] not in SetToys.DOORS or door["inside"] or size_at(pieces, id) < LIVELY:
			continue
		var from := BuildView.pose_of(door) * Vector3(0.05, 0.0, PieceKind.find(door["kind"]).foot.y / 2.0 + 0.1)
		if absf(from.y - map.height_at(from.x, from.z)) > 0.12:
			continue
		var to := Vector3.INF
		var nearest := NEAR
		for other in pieces:
			var piece := pieces[other]
			if other == id or not is_fairy(piece) or piece["inside"] or PieceKind.find(piece["kind"]).is_fence:
				continue
			var gap: float = piece["stand"].distance_to(from)
			var clear := DecorSpots.foot_of(piece).half.length() * 0.75
			if gap - clear > 0.35 and gap - clear < nearest:
				nearest = gap - clear
				to = from.move_toward(piece["stand"], nearest)
		if not to.is_finite():
			continue
		var way := DecorSpots.flat(from).direction_to(DecorSpots.flat(to))
		var count := floori(nearest / PACE)
		for i in range(1, count):
			var t := float(i) / count
			var spot := DecorSpots.flat(from.lerp(to, t)) + way.orthogonal() * 0.09 * sin(TAU * t)
			var foot := map.on_ground(spot)
			var up := (map.on_ground(spot + Vector2.DOWN * 0.04) - foot).cross(map.on_ground(spot + Vector2.RIGHT * 0.04) - foot).normalized()
			var ahead := map.on_ground(spot + way * 0.05) - foot
			prints.append(Transform3D(Basis.looking_at(ahead, up), foot + up * 0.006))
	return prints
