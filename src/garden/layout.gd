class_name Layout
extends RefCounted
## Where everything built stands. The lawn is a grid of squares, and each square can hold one
## piece in each layer, such as a bed with a trellis in it and a net above. Decorations and
## wildlife homes are here too, but stand free of the grid: see DecorSpots.
## Knows nothing about plants or soil, which are the garden's business.

const SQUARES := Vector2i(18, 12)
const LAWN := Rect2i(Vector2i.ZERO, SQUARES)
## Every new garden begins with this one bed, just inside the gate.
const FIRST_BED := Rect2i(6, 2, 6, 3)
const NEW_PIECE := {"kind": "", "at": Vector2i.ZERO, "size": Vector2i.ONE, "by": 1, "paid": 0}
const SIDES: Array[Vector2i] = [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP]

## Piece id -> the entries of NEW_PIECE. "at" is its first square, "by" who placed
## it, and "paid" the coins that taking it back returns. Free pieces have the entries of
## DecorSpots.NEW_PIECE.
var pieces: Dictionary[int, Dictionary] = {}
var next_id := 1

## For each layer, square -> piece id. Kept in step by put() and drop().
var _maps: Array[Dictionary] = [{}, {}, {}, {}]


static func squares_in(area: Rect2i) -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	for y in range(area.position.y, area.end.y):
		for x in range(area.position.x, area.end.x):
			found.append(Vector2i(x, y))
	return found


func kind_of(id: int) -> PieceKind:
	return PieceKind.find(pieces[id]["kind"])


## Where a piece is in the world, on the ground.
func place_of(id: int) -> Vector3:
	return DecorSpots.place_of(pieces[id]) if DecorSpots.is_free(pieces[id]) else MapData.area_middle(area_of(id))


## The free piece that covers this point of the lawn, or 0.
func free_at(point: Vector3, inside := false) -> int:
	for id in pieces:
		var piece := pieces[id]
		if DecorSpots.is_free(piece) and piece["inside"] == inside and DecorSpots.foot_of(piece).has_point(DecorSpots.flat(point)):
			return id
	return 0


## Where decorations stand in the garden.
func decorated() -> PackedVector2Array:
	var spots := PackedVector2Array()
	for piece: Dictionary in pieces.values():
		if DecorSpots.is_free(piece) and not piece["inside"]:
			spots.append(DecorSpots.flat(piece["stand"]))
	return spots


## Only for pieces on the squares of the lawn.
func area_of(id: int) -> Rect2i:
	return Rect2i(pieces[id]["at"], pieces[id]["size"])


## The piece in this layer covering a square, or 0.
func piece_at(layer: PieceKind.Layer, square: Vector2i) -> int:
	return _maps[layer].get(square, 0)


func bed_at(square: Vector2i) -> int:
	var id := piece_at(PieceKind.Layer.GROUND, square)
	return id if id and kind_of(id).is_bed() else 0


func beds() -> Array[int]:
	var found: Array[int] = []
	for id in pieces:
		if kind_of(id).is_bed():
			found.append(id)
	return found


## The host may change anything, and guests what they placed themselves this visit.
func belongs_to(id: int, player: int) -> bool:
	return player == 1 or pieces[id]["by"] == player


## The supports and covers standing in a bed.
func fittings_of(bed: int) -> Array[int]:
	var found: Array[int] = []
	for id in pieces:
		if kind_of(id).needs_bed() and area_of(bed).encloses(area_of(id)):
			found.append(id)
	return found


func put(id: int, piece: Dictionary) -> void:
	if pieces.has(id):
		drop(id)
	pieces[id] = piece
	if DecorSpots.is_free(piece):
		return
	for square in squares_in(area_of(id)):
		_maps[kind_of(id).layer][square] = id


func drop(id: int) -> void:
	if DecorSpots.is_free(pieces[id]):
		pieces.erase(id)
		return
	var map := _maps[kind_of(id).layer]
	for square in squares_in(area_of(id)):
		if map.get(square) == id:
			map.erase(square)
	pieces.erase(id)


## The squares a drag from one square to another would fill with this kind of piece.
func area_for(kind: PieceKind, from: Vector2i, to: Vector2i) -> Rect2i:
	from = from.clamp(Vector2i.ZERO, SQUARES - Vector2i.ONE)
	to = to.clamp(Vector2i.ZERO, SQUARES - Vector2i.ONE)
	var offset := to - from
	match kind.placing:
		PieceKind.Placing.BED:
			var bed := bed_at(from)
			return area_of(bed) if bed else Rect2i(from, Vector2i.ONE)
		PieceKind.Placing.FIXED:
			# Slide inside the bed or the lawn, so its edge is never in the way.
			var bed := bed_at(from) if kind.needs_bed() else 0
			var room := area_of(bed) if bed else LAWN
			var corner := from.clamp(room.position, (room.end - kind.size).max(room.position))
			return Rect2i(corner, kind.size)
		PieceKind.Placing.LINE:
			offset = Vector2i(offset.x, 0) if absi(offset.x) >= absi(offset.y) else Vector2i(0, offset.y)
		PieceKind.Placing.AREA:
			offset = offset.clamp(Vector2i.ONE - kind.most, kind.most - Vector2i.ONE)
	return Rect2i(from.min(from + offset), offset.abs() + Vector2i.ONE)


## Why this cannot go here, or "" when it can. "moving" is left out of the count, and
## "player" is who asks, because guests only replace what they built.
func why_not(kind: PieceKind, area: Rect2i, moving := 0, player := 1) -> String:
	if not LAWN.encloses(area):
		return "Keep it on the lawn"
	if kind.placing in [PieceKind.Placing.EACH, PieceKind.Placing.LINE] and not moving:
		if not free_squares(kind, area, player).is_empty():
			return ""
		area.size = Vector2i.ONE
	for square in squares_in(area):
		var reason := _why_not_square(kind, square, moving, player)
		if reason != "":
			return reason
	if kind.layer == PieceKind.Layer.GROUND and not kind.paving and DecorSpots.is_in_way(self, kind, area):
		return "Move the decoration first"
	if kind.needs_bed() and not area_of(bed_at(area.position)).encloses(area):
		return "It has to fit inside one bed"
	return ""


## The squares of an area that can take a single-square piece. The rest are left as they are.
func free_squares(kind: PieceKind, area: Rect2i, player := 1) -> Array[Vector2i]:
	var free: Array[Vector2i] = []
	for square in squares_in(area.intersection(LAWN)):
		if _why_not_square(kind, square, 0, player) == "":
			free.append(square)
	return free


func _why_not_square(kind: PieceKind, square: Vector2i, moving: int, player: int) -> String:
	if kind.needs_bed() and not bed_at(square):
		return "Goes in a bed"
	var there := piece_at(kind.layer, square)
	if there and there != moving:
		var other := kind_of(there)
		# One kind of path can be laid straight over another.
		if kind.paving and other.paving and kind != other and not moving and belongs_to(there, player):
			return ""
		return "There is already %s here" % other.with_article()
	if kind.layer == PieceKind.Layer.HOSE and bed_at(square):
		return "Hoses go around beds"
	if kind.is_bed() and piece_at(PieceKind.Layer.HOSE, square):
		return "There is a hose in the way"
	return ""


## Sprinklers that a hose joins to a tap.
func running_sprinklers() -> Array[int]:
	var wet: Dictionary[Vector2i, bool] = {}
	var to_visit: Array[Vector2i] = []
	for id in pieces:
		if pieces[id]["kind"] == "tap":
			to_visit.append(pieces[id]["at"])
	while not to_visit.is_empty():
		var square: Vector2i = to_visit.pop_back()
		wet[square] = true
		for side in SIDES:
			var next := square + side
			if not wet.has(next) and piece_at(PieceKind.Layer.HOSE, next):
				to_visit.append(next)
	var running: Array[int] = []
	for id in pieces:
		if not kind_of(id).waters:
			continue
		var at: Vector2i = pieces[id]["at"]
		if wet.has(at) or SIDES.any(func(side: Vector2i) -> bool: return wet.has(at + side)):
			running.append(id)
	return running


## The bed squares a sprinkler reaches.
func watered_by(sprinkler: int) -> Array[Vector2i]:
	var reach := kind_of(sprinkler).waters
	var around := Rect2i(pieces[sprinkler]["at"], Vector2i.ONE).grow(reach)
	var found: Array[Vector2i] = []
	for square in squares_in(around):
		if bed_at(square):
			found.append(square)
	return found


static func is_piece(raw: Variant) -> bool:
	if not raw is Dictionary:
		return false
	var is_free := DecorSpots.is_free(raw)
	if is_free and not DecorSpots.is_piece(raw):
		return false
	if not is_free:
		for key: String in NEW_PIECE:
			if typeof(raw.get(key)) != typeof(NEW_PIECE[key]):
				return false
	if raw.has("comb") or raw.has("honey"):
		if raw.kind != "beehive" or not raw.get("comb") is int or raw.comb < 0 or raw.comb > Garden.FULL_COMB:
			return false
		if raw.has("honey") != (raw.comb == Garden.FULL_COMB):
			return false
		if raw.has("honey") and (not raw.honey is String or not Market.HONEY.has(raw.honey)):
			return false
	if raw.has("made") and not raw["made"] is bool:
		return false
	if is_free:
		return true
	var kind := PieceKind.find(raw["kind"])
	return (kind != null and not kind.is_free() and raw["size"].x > 0 and raw["size"].y > 0
		and LAWN.encloses(Rect2i(raw["at"], raw["size"])))
