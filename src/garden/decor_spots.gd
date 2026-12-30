class_name DecorSpots
extends RefCounted
## Where decorations and wildlife homes can stand: anywhere that is dry, free and within reach,
## turned any way, in the garden or in the cottage. They follow no grid.
##
## Such a piece has a "stand" instead of a square: a point in the world, or in the cottage when
## it is "inside", counted from the middle of the floor. "turn" is in radians. A fence panel
## also has a "length", or the "sides" it had when fences still followed the grid.

const Plot := preload("res://src/garden/layout.gd")
const NEW_PIECE := {"kind": "", "stand": Vector3.ZERO, "turn": 0.0, "inside": false, "by": 1, "paid": 0}
## A piece turns this much with each press.
const TURN_STEP := PI / 12.0
## Panels of a fence are about this long, and stretch a little to end where the drag does.
const PANEL := 1.6
const PANEL_DEPTH := 0.2
const SHORTEST_PANEL := 0.6
const LONGEST_PANEL := 2.6
const MOST_PANELS := 14
## A fence begun or ended this close to another one joins it.
const JOIN_REACH := 0.5
## Pieces can touch, and even overlap by this much on each side.
const LEEWAY := 0.05
## No two pieces this far apart can touch.
const FAR_APART := 7.0
## The ground below a building can fall away by this much from one corner to another.
const LEVEL := 0.16
## How far above or below the ground a floor to stand on can be, such as a bridge.
const HIGHEST := 3.2
const CHANNEL := "water_channel"
## How much of the length of an arched bridge has room for water below it.
const UNDER_ARCH := 1.5
const LOWEST := -0.5
## Something this far above the ground stands on boards or a rock.
const RAISED := 0.2
## Above the reach of the tide.
const STRAND := 0.35
const FROM_EDGE := 0.4
const FROM_NODE := 0.75
## Room for a gnome to pass through a gate, and to see and use what turns up around the garden.
const GATE_ROOM := 1.5
const LANDMARK_ROOM := 0.35
## Half of the floor inside the cottage, and the parts of it that have to stay clear: the way
## in, and the bed. Middle and size.
const ROOM_HALF := Vector2(3.88, 2.88)
const ROOM_HEIGHT := 2.4
## Where the walls are, and how high up things can hang on them. Ways along each wall and
## heights that are taken by windows, the door, the ribbons and the shelf, by the way the wall
## faces in quarter turns. X counts along the wall in the room's own coordinates.
const WALLS := Vector2(4.0, 3.0)
const HANG_LOW := 0.97
const HANG_HIGH := 2.85
const HUNG_ALREADY: Array[Array] = [
	[Rect2(-1.0, 0.9, 2.0, 1.9), Rect2(-3.75, 1.38, 2.05, 1.27), Rect2(1.35, 1.48, 2.4, 1.07)],
	[Rect2(-0.85, 1.05, 1.7, 1.6)],
	[Rect2(-1.35, 0.0, 2.7, 3.0)],
	[Rect2(-0.85, 1.05, 1.7, 1.6)],
]
## What of that sticks out into the room, such as a flower box or a shelf, in the same order, and how
## far tall furniture stays away from the wall to go in front of it.
const STICKS_OUT: Array[Array] = [
	[Rect2(-1.0, 0.9, 2.0, 1.9), Rect2(1.35, 1.48, 2.4, 1.07)],
	[Rect2(-0.85, 1.05, 1.7, 1.6)],
	[],
	[Rect2(-0.85, 1.05, 1.7, 1.6)],
]
const PAST_SHELF := 0.36
## The curtains of the back window hang further out, in front of its shutters.
const PAST_CURTAINS := 0.54
## The ceiling, and the three beams under it that things hang from where they would be in the way.
const CEILING := 3.24
const BEAMS: Array[float] = [-2.7, 0.0, 2.7]
const BEAM_HALF := 0.13
## The two lanterns of the cottage, and what they need around them.
const LANTERNS: Array[float] = [-2.0, 2.0]
const LANTERN_ROOM := 0.24
const BEAM_LOW := 2.985
## What wades goes this far into a pond, which is as far as gnomes can walk, and its foot stays
## this close below the surface.
const WADE := 2.3
const WADE_DEPTH := 0.3
## What stands on something is this close to the height of its top.
const ON_TOP := 0.06
const ROOM_WAY_IN := Rect2(-0.55, 1.4, 1.1, 1.6)
const ROOM_BED := Rect2(-3.72, -2.9, 1.54, 2.24)


## A turned rectangle on the ground.
class Foot:
	var middle: Vector2
	var half: Vector2
	var turn: float

	func _init(at: Vector2, size: Vector2, turned := 0.0) -> void:
		middle = at
		half = size / 2.0
		turn = turned

	func right() -> Vector2:
		return Vector2(cos(turn), -sin(turn))

	func back() -> Vector2:
		return Vector2(sin(turn), cos(turn))

	func corners() -> PackedVector2Array:
		var across := right() * half.x
		var along := back() * half.y
		return PackedVector2Array([middle + across + along, middle + across - along, middle - across - along, middle - across + along])

	func grown(by: float) -> Foot:
		return Foot.new(middle, (half + Vector2.ONE * by).max(Vector2.ONE * 0.02) * 2.0, turn)

	func overlaps(other: Foot) -> bool:
		var between := other.middle - middle
		for axis: Vector2 in [right(), back(), other.right(), other.back()]:
			if absf(between.dot(axis)) >= _reach_along(axis) + other._reach_along(axis):
				return false
		return true

	func has_point(point: Vector2) -> bool:
		var offset := point - middle
		return absf(offset.dot(right())) <= half.x and absf(offset.dot(back())) <= half.y

	func distance_to(point: Vector2) -> float:
		var offset := point - middle
		return (Vector2(absf(offset.dot(right())), absf(offset.dot(back()))) - half).max(Vector2.ZERO).length()

	func _reach_along(axis: Vector2) -> float:
		return absf(axis.dot(right())) * half.x + absf(axis.dot(back())) * half.y


static func is_free(piece: Dictionary) -> bool:
	return piece.has("stand")


static func flat(stand: Vector3) -> Vector2:
	return Vector2(stand.x, stand.z)


static func foot_of(piece: Dictionary) -> Foot:
	var size := PieceKind.find(piece["kind"]).foot
	if piece.has("length"):
		size.x = piece["length"]
	elif piece.has("sides"):
		size = Vector2.ONE * PANEL * 0.6
	return Foot.new(flat(piece["stand"]), size, piece["turn"])


static func foot_of_area(area: Rect2i) -> Foot:
	var middle := MapData.area_middle(area)
	return Foot.new(Vector2(middle.x, middle.z), Vector2(area.size) * MapData.SQUARE)


## Where it is in the world.
static func place_of(piece: Dictionary) -> Vector3:
	return piece["stand"] + (MapData.ROOM if piece["inside"] else Vector3.ZERO)


static func create(kind: PieceKind, stand: Vector3, turn: float, inside: bool) -> Dictionary:
	var piece := NEW_PIECE.duplicate()
	piece.merge({"kind": kind.id, "stand": stand, "turn": wrapf(turn, -PI, PI), "inside": inside}, true)
	if kind.placing == PieceKind.Placing.LINE:
		piece["length"] = PANEL
	if kind.is_ceiling:
		piece["stand"] = under_ceiling(stand)
	if kind.is_building and not inside:
		piece["stand"] = on_level(piece)
	return hung(piece) if kind.hangs else piece


## Up at the ceiling above or below this point, or at the beam that runs there.
static func under_ceiling(stand: Vector3) -> Vector3:
	var is_beam := BEAMS.any(func(beam: float) -> bool: return absf(stand.x - beam) < BEAM_HALF)
	return Vector3(stand.x, BEAM_LOW if is_beam else CEILING, stand.z)


## A building stands on the highest ground below it, and its foot hides the rest.
static func on_level(piece: Dictionary) -> Vector3:
	var stand: Vector3 = piece["stand"]
	stand.y = _heights_below(piece).y
	return stand


## The lowest and the highest ground below a piece.
static func _heights_below(piece: Dictionary) -> Vector2:
	var map := Place.here.map()
	var foot := foot_of(piece)
	var found := Vector2(INF, -INF)
	for x in range(-2, 3):
		for y in range(-2, 3):
			var at := foot.middle + foot.right() * foot.half.x * x / 2.0 + foot.back() * foot.half.y * y / 2.0
			var height := map.height_at(at.x, at.y)
			found = Vector2(minf(found.x, height), maxf(found.y, height))
	return found


## Pieces that wade never sink deeper than their legs are long.
static func waded(kind: PieceKind, stand: Vector3) -> Vector3:
	if kind.wades and Place.here.map().pond_distance(flat(stand)) < 0.0:
		# A lily lies on the water, however deep it is.
		stand.y = maxf(stand.y, MapData.WATER_LEVEL - (WADE_DEPTH if kind.id != "lily_lamp" else 0.0))
	return stand


## Flat against the wall that it faces away from. "stand" is the middle of its lower edge.
static func hung(piece: Dictionary) -> Dictionary:
	var turn := wrapf(roundf(piece["turn"] / (PI / 2.0)) * PI / 2.0, -PI, PI)
	var out := Vector2(sin(turn), cos(turn))
	var stand: Vector3 = piece["stand"]
	var depth := PieceKind.find(piece["kind"]).foot.y / 2.0
	if absf(out.x) > 0.5:
		stand.x = -signf(out.x) * (WALLS.x - depth)
	else:
		stand.z = -signf(out.y) * (WALLS.y - depth)
	return piece.merged({"stand": stand, "turn": turn}, true)


## How much further from the wall of the cottage furniture has to stand here, to go in front of what
## sticks out of it. "at" is a point on the wall, and the piece faces away from it.
static func past_shelves(kind: PieceKind, at: Vector3, turn: float) -> float:
	var quarter := posmod(roundi(turn / (PI / 2.0)), 4)
	var along := at.z if quarter % 2 == 1 else at.x
	var space := Rect2(along - kind.foot.x / 2.0, 0.0, kind.foot.x, kind.tall)
	if quarter == 0 and space.intersects(STICKS_OUT[0][0]):
		return PAST_CURTAINS
	return PAST_SHELF if STICKS_OUT[quarter].any(func(there: Rect2) -> bool: return space.intersects(there)) else 0.0


## Where a gnome sits, in the space of the piece. Pieces face +Z and gnomes -Z.
static func seat_of(kind: PieceKind, seat: int) -> Transform3D:
	var at := kind.seats[seat]
	return Transform3D(Basis(Vector3.UP, at.w + PI), Vector3(at.x, at.y, at.z))


## Whether a piece stands inside a building, on its floor or on something in there.
static func is_within(piece: Dictionary, below: Dictionary) -> bool:
	var kind := PieceKind.find(below["kind"])
	if not kind.is_building or not (kind.open.has_area() or PieceKind.find(piece["kind"]).is_rug) or piece["inside"] != below["inside"] or PieceKind.find(piece["kind"]).is_building:
		return false
	var height: float = piece["stand"].y - below["stand"].y
	if height < kind.floor_height - LEVEL or height > kind.tall:
		return false
	var turn := -float(below["turn"])
	if PieceKind.find(piece["kind"]).is_rug:
		return Building.is_on_floor(kind, flat((piece["stand"] - below["stand"]).rotated(Vector3.UP, turn)))
	var room := kind.open.grow(0.01)
	return Array(foot_of(piece).grown(-LEEWAY).corners()).all(func(corner: Vector2) -> bool:
		var at := Vector3(corner.x - below["stand"].x, 0.0, corner.y - below["stand"].z).rotated(Vector3.UP, turn)
		return room.has_point(flat(at)))


## Whether this stands on something, or in it, and so belongs with it.
static func is_on(piece: Dictionary, below: Dictionary) -> bool:
	return is_within(piece, below) or _is_on_top(piece, below)


## Whether something small stands on this piece.
static func _is_on_top(piece: Dictionary, below: Dictionary) -> bool:
	var kind := PieceKind.find(below["kind"])
	if kind.top == Vector3.ZERO or not PieceKind.find(piece["kind"]).is_small or piece["inside"] != below["inside"]:
		return false
	# In the space of the piece below, because a wall on a slope climbs with it.
	var at := BuildView.pose_of(below).affine_inverse() * place_of(piece)
	return (absf(at.y - kind.top.y) <= ON_TOP and absf(at.x - kind.top_offset.x) <= below.get("length", kind.top.x) / 2.0 + 0.01
			and absf(at.z - kind.top_offset.y) <= kind.top.z / 2.0 + 0.01)


## Whether something small stands on any piece at all.
static func is_on_any(garden: Garden, piece: Dictionary) -> bool:
	return PieceKind.find(piece["kind"]).is_small and garden.layout.pieces.values().any(func(below: Dictionary) -> bool:
		return is_free(below) and _is_on_top(piece, below))


## Everything that stands on a piece or in it, and so moves along with it.
static func riders(garden_layout: Layout, id: int) -> Array[int]:
	var found: Array[int] = []
	var below := garden_layout.pieces[id]
	if not is_free(below) or (garden_layout.kind_of(id).top == Vector3.ZERO and not garden_layout.kind_of(id).is_building):
		return found
	for other in garden_layout.pieces:
		if other != id and is_free(garden_layout.pieces[other]) and is_on(garden_layout.pieces[other], below):
			found.append(other)
	return found


## What a press here, or a drag from one point to another, would put down.
static func plan(kind: PieceKind, from: Vector3, to: Vector3, turn: float, inside: bool, map: MapData) -> Array[Dictionary]:
	var line := flat(to) - flat(from)
	if kind.placing != PieceKind.Placing.LINE or line.length() < SHORTEST_PANEL:
		return [create(kind, from, turn, inside)]
	line = line.limit_length(MOST_PANELS * PANEL)
	var count := maxi(roundi(line.length() / PANEL), 1)
	var panels: Array[Dictionary] = []
	for i in count:
		var share := (i + 0.5) / count
		var at := flat(from) + line * share
		var height := lerpf(from.y, to.y, share)
		# Follow the ground between the two ends, unless they stand on something.
		if not inside and absf(from.y - map.height_at(from.x, from.z)) < RAISED and absf(to.y - map.height_at(to.x, to.z)) < RAISED:
			height = map.height_at(at.x, at.y)
		var panel := create(kind, Vector3(at.x, height, at.y), atan2(-line.y, line.x), inside)
		panel["length"] = line.length() / count
		panels.append(panel)
	return panels


## Slides a piece away from the walls of the cottage until it fits.
static func slid_in(piece: Dictionary, half := ROOM_HALF) -> Vector3:
	var foot := foot_of(piece)
	if half != ROOM_HALF:
		foot = foot.grown(-LEEWAY)
	var room := half - Vector2(foot._reach_along(Vector2.RIGHT), foot._reach_along(Vector2.DOWN))
	return Vector3(clampf(piece["stand"].x, -room.x, room.x), piece["stand"].y, clampf(piece["stand"].z, -room.y, room.y))


## The two ends of a panel, or the ends of an older fence piece.
static func ends_of(piece: Dictionary) -> PackedVector3Array:
	var basis := Basis(Vector3.UP, piece["turn"])
	if piece.has("sides"):
		var ends := PackedVector3Array()
		for side in sides_of(piece):
			ends.append(piece["stand"] + basis * Vector3(side.x, 0, side.y) * PANEL / 2.0)
		return ends
	var reach: Vector3 = basis.x * _length_of(piece) / 2.0
	return PackedVector3Array([piece["stand"] - reach, piece["stand"] + reach])


static func _length_of(piece: Dictionary) -> float:
	return piece.get("length", PieceKind.find(piece["kind"]).foot.x)


static func sides_of(piece: Dictionary) -> Array[Vector2i]:
	var sides: Array[Vector2i] = []
	for i in Plot.SIDES.size():
		if piece.get("sides", 0) & (1 << i):
			sides.append(Plot.SIDES[i])
	return sides


## The end of a fence close to a point, and which way it leads on from there, or no direction
## when more panels meet there already. The point itself when there is no fence.
static func joined(garden: Garden, stand: Vector3, inside: bool, reach := JOIN_REACH, moving := 0, is_water := false) -> PackedVector3Array:
	var best := PackedVector3Array([stand, Vector3.ZERO])
	var nearest := reach
	var map := Place.here.map()
	for id in garden.layout.pieces:
		var piece := garden.layout.pieces[id]
		if id == moving or not is_free(piece) or not garden.layout.kind_of(id).is_fence or piece["inside"] != inside or (piece["kind"] == CHANNEL) != is_water:
			continue
		if piece["stand"].distance_to(stand) > LONGEST_PANEL + reach:
			continue
		var is_on_ground: bool = not inside and absf(piece["stand"].y - map.height_at(piece["stand"].x, piece["stand"].z)) < RAISED
		for end in ends_of(piece):
			var onward: Vector3 = piece["stand"].direction_to(end)
			if is_on_ground:
				end.y = map.height_at(end.x, end.z)
			if end.distance_to(best[0]) < LEEWAY and nearest < reach:
				best[1] = Vector3.ZERO
			elif end.distance_to(stand) < nearest:
				nearest = end.distance_to(stand)
				best = PackedVector3Array([end, onward])
	return best


## Everything that is joined to this piece end to end, along with itself: a fence and its gates.
static func fence_of(garden: Garden, id: int) -> Array[int]:
	var found: Array[int] = [id]
	if not garden.layout.pieces.has(id) or not garden.layout.kind_of(id).is_fence:
		return found
	var fences := garden.layout.pieces.keys().filter(func(other: int) -> bool:
		return other != id and is_free(garden.layout.pieces[other]) and garden.layout.kind_of(other).is_fence and (garden.layout.pieces[other]["kind"] == CHANNEL) == (garden.layout.pieces[id]["kind"] == CHANNEL) and garden.layout.pieces[other]["inside"] == garden.layout.pieces[id]["inside"])
	var next := 0
	while next < found.size():
		var ends := ends_of(garden.layout.pieces[found[next]])
		next += 1
		for other: int in fences.duplicate():
			for end in ends_of(garden.layout.pieces[other]):
				if Array(ends).any(func(here: Vector3) -> bool: return flat(here).distance_to(flat(end)) < LEEWAY * 3.0 and absf(here.y - end.y) < 1.0):
					found.append(other)
					fences.erase(other)
					break
	return found


## A gate beside the end of a fence swings into line with it. The same piece if there is none.
static func gate_joined(garden: Garden, piece: Dictionary, moving := 0) -> Dictionary:
	var half := _length_of(piece) / 2.0
	var join := joined(garden, piece["stand"], piece["inside"], half + JOIN_REACH, moving)
	if join[1] == Vector3.ZERO:
		return piece
	var stand := join[0] + join[1] * half
	var map := Place.here.map()
	if not piece["inside"] and absf(join[0].y - map.height_at(join[0].x, join[0].z)) < RAISED:
		stand.y = map.height_at(stand.x, stand.z)
	# Whichever way round is closer to how it was turned.
	var turn := atan2(-join[1].z, join[1].x)
	if absf(angle_difference(turn, piece["turn"])) > PI / 2.0:
		turn = wrapf(turn + PI, -PI, PI)
	return piece.merged({"stand": stand, "turn": turn}, true)


## Why this cannot stand here, or "" when it can. "moving" is left out of the count.
static func why_not(garden: Garden, piece: Dictionary, map: MapData, market: Market, moving := 0) -> String:
	var kind := PieceKind.find(piece["kind"])
	var foot := foot_of(piece)
	var reason := _why_not_in_room(garden, kind, piece, foot) if piece["inside"] else _why_not_on_land(garden, piece, foot, map, market)
	if reason != "":
		return reason
	var along: Array[int] = [moving]
	if moving:
		along.append_array(riders(garden.layout, moving))
	return why_no_room(garden, piece, along)


## What is in the way of a piece here, leaving out the pieces that move along with it.
static func why_no_room(garden: Garden, piece: Dictionary, along: Array[int]) -> String:
	var kind := PieceKind.find(piece["kind"])
	var foot := foot_of(piece)
	for id in garden.layout.pieces:
		var other := garden.layout.pieces[id]
		if id in along or not is_free(other) or other["inside"] != piece["inside"]:
			continue
		var there := garden.layout.kind_of(id)
		if _is_buried(other, piece):
			return "There is already %s here" % there.with_article()
		var gap := _low(other, there) - _low(piece, kind)
		if gap > kind.tall or -gap > there.tall or kind.is_rug != there.is_rug:
			continue
		if absf(other["stand"].x - foot.middle.x) > FAR_APART or absf(other["stand"].z - foot.middle.y) > FAR_APART:
			continue
		if not foot.grown(-LEEWAY).overlaps(foot_of(other).grown(-LEEWAY)):
			continue
		# Panels meet and cross at any angle, but never lie on top of each other.
		if piece["kind"] == CHANNEL and other["kind"] == CHANNEL:
			if _meet(piece, other):
				continue
			return "Channels only meet end to end"
		if kind.is_fence and there.is_fence and piece["kind"] != CHANNEL and other["kind"] != CHANNEL:
			var are_panels := kind.placing == PieceKind.Placing.LINE and there.placing == kind.placing
			if flat(other["stand"]).distance_to(foot.middle) > PANEL * (0.3 if are_panels else 0.6):
				continue
		if (kind.id == "kite" and there.is_building) or (there.id == "kite" and kind.is_building):
			return "A kite needs open sky"
		if is_on(piece, other) or is_within(other, piece) or _passes_under(piece, other) or _passes_under(other, piece):
			continue
		if [piece["kind"], other["kind"]] in [[CHANNEL, "arched_bridge"], ["arched_bridge", CHANNEL]]:
			return "Lead the water straight through under the middle of the bridge"
		return "There is already %s here" % there.with_article()
	return ""


## Whether two panels share an end, without one lying on the other.
static func _meet(piece: Dictionary, other: Dictionary) -> bool:
	for end in ends_of(piece):
		for there in ends_of(other):
			if flat(end).distance_to(flat(there)) < WaterDecor.MEETS:
				return flat(end.direction_to(piece["stand"])).dot(flat(there.direction_to(other["stand"]))) < 0.8
	return false


## Whether a water channel runs through below an arched bridge, clear of both of its ends.
static func _passes_under(low: Dictionary, bridge: Dictionary) -> bool:
	if low["kind"] != CHANNEL or bridge["kind"] != "arched_bridge" or absf(cos(low["turn"] - bridge["turn"])) < 0.7:
		return false
	var across := foot_of(bridge)
	var arch_room := Foot.new(across.middle, Vector2(across.half.x * 2.0 + 2.0 * LONGEST_PANEL, UNDER_ARCH), across.turn)
	return Array(foot_of(low).grown(-LEEWAY).corners()).all(func(corner: Vector2) -> bool: return arch_room.has_point(corner))


## Whether the raised floor of a building would swallow this.
static func _is_buried(piece: Dictionary, building: Dictionary) -> bool:
	var kind := PieceKind.find(building["kind"])
	return (kind.is_building and kind.floor_height > 0.0 and piece["stand"].y < building["stand"].y + kind.floor_height - 0.02
			and piece["stand"].y > building["stand"].y - LEVEL - 0.1 and foot_of(piece).grown(-LEEWAY).overlaps(foot_of(building).grown(-LEEWAY)))


## How high up the lowest part of it is.
static func _low(piece: Dictionary, kind: PieceKind) -> float:
	return piece["stand"].y - (kind.tall if kind.is_ceiling else 0.0)


static func _why_not_in_room(garden: Garden, kind: PieceKind, piece: Dictionary, foot: Foot) -> String:
	if not kind.goes_inside:
		return "This one belongs outdoors"
	if kind.hangs:
		return _why_not_on_wall(kind, piece)
	if kind.is_ceiling:
		for corner in foot.corners():
			if absf(corner.x) > WALLS.x or absf(corner.y) > WALLS.y:
				return "Too close to the wall"
		for x: float in LANTERNS:
			if foot.distance_to(Vector2(x, 0.0)) < LANTERN_ROOM:
				return "The lantern hangs here. Try a little to one side"
		return "" if piece["stand"] == under_ceiling(piece["stand"]) else "Hang this from the ceiling"
	# What stands on a shelf or a table can touch the wall behind it.
	var is_raised := is_on_any(garden, piece)
	var room := WALLS if is_raised else ROOM_HALF
	for corner in foot.grown(-LEEWAY).corners():
		if absf(corner.x) > room.x or absf(corner.y) > room.y:
			return "Too close to the wall"
	if piece["stand"].y < -0.1 or piece["stand"].y > ROOM_HEIGHT:
		return "Out of reach"
	if piece["stand"].y > RAISED and not is_raised:
		return "There is nothing here to stand on"
	for clear: Array in [[ROOM_WAY_IN, "Leave the way in free"], [ROOM_BED, "The bed is for sleeping"]]:
		var space: Rect2 = clear[0]
		if foot.overlaps(Foot.new(space.get_center(), space.size)):
			return clear[1]
	return ""


static func _why_not_on_wall(kind: PieceKind, piece: Dictionary) -> String:
	if piece != hung(piece):
		return "Hang this on a wall"
	var stand: Vector3 = piece["stand"]
	var quarter := posmod(roundi(piece["turn"] / (PI / 2.0)), 4)
	var is_side := quarter % 2 == 1
	var along := stand.z if is_side else stand.x
	if absf(along) + kind.foot.x / 2.0 > (WALLS.y if is_side else WALLS.x) - 0.2:
		return "Too close to the corner"
	if stand.y < HANG_LOW:
		return "A little higher"
	if stand.y + kind.tall > HANG_HIGH:
		return "A little lower"
	var space := Rect2(along - kind.foot.x / 2.0, stand.y, kind.foot.x, kind.tall)
	for taken: Rect2 in HUNG_ALREADY[quarter]:
		if space.intersects(taken):
			return "There is something on this wall already"
	return ""


static func _why_not_on_land(garden: Garden, piece: Dictionary, foot: Foot, map: MapData, market: Market) -> String:
	if PieceKind.find(piece["kind"]).hangs:
		return "Hang this on a wall in the cottage"
	var wades := PieceKind.find(piece["kind"]).wades
	if PieceKind.find(piece["kind"]).is_ceiling:
		return "Hang this from the ceiling of the cottage"
	var at := foot.middle
	var stand: Vector3 = piece["stand"]
	if at.length() > map.reach_towards(at.angle()) - FROM_EDGE:
		return "Keep it inside the garden"
	var ground := map.ground_at(at)
	if ground != "" and not Market.GROUNDS.is_open(Place.here, ground, market):
		return "Open the gate to this part first"
	if PieceKind.find(piece["kind"]).is_building:
		var ground_below := _heights_below(piece)
		if ground_below.y - ground_below.x > LEVEL:
			return "The ground slopes too much here"
		if absf(stand.y - ground_below.y) > 0.01:
			return "This stands on the ground"
	var above := stand.y - map.height_at(at.x, at.y)
	if above < LOWEST or above > HIGHEST:
		return "Out of reach"
	for point: Vector2 in Array(foot.grown(-LEEWAY).corners()) + [at]:
		# Bridges and boardwalks are narrow, and some places have no other way across.
		if map.is_on_boards(point):
			return "Keep the crossing free"
		if wades and map.pond_distance(point) > -WADE and map.stream_distance(point) >= 0.0 and map.pond_distance(point) < 0.6:
			continue
		if map.pond_distance(point) < 0.0 or map.stream_distance(point) < 0.0 or map.height_at(point.x, point.y) < map.sea + STRAND:
			if wades and map.pond_distance(point) < 0.0:
				return "Too deep here. Look closer to the edge"
			return "Too wet here" if above < RAISED else "Keep the crossing free"
	for clear in ways_through(map):
		if foot.distance_to(Vector2(clear.x, clear.y)) < clear.z:
			return "Leave this spot free"
	for id in garden.layout.pieces:
		var other := garden.layout.pieces[id]
		if is_free(other):
			continue
		var there := garden.layout.kind_of(id)
		if there.is_bed() and not (wades and there.is_pond) and foot.grown(-LEEWAY).overlaps(foot_of_area(garden.layout.area_of(id))):
			return "Goes beside a bed, not in it"
		if there.is_fixture() and foot.overlaps(fixture_foot(garden.layout.area_of(id))):
			return "There is already %s here" % there.with_article()
	for id in garden.wilds.standing:
		if foot.distance_to(garden.wilds.standing[id]["at"]) < FROM_NODE:
			return "Gather the %s here first" % RawMaterial.find(garden.wilds.standing[id]["kind"]).title
	return ""


## A tap or sprinkler is much smaller than its square.
static func fixture_foot(area: Rect2i) -> Foot:
	var foot := foot_of_area(area)
	return Foot.new(foot.middle, Vector2.ONE * 0.5)


## Places where gnomes appear, or stand to use something. X and Y are the point, Z how much
## room it needs.
static func ways_through(map: MapData) -> PackedVector3Array:
	if map.kept_clear.is_empty():
		map.kept_clear = _find_ways_through(map)
	return map.kept_clear


static func _find_ways_through(map: MapData) -> PackedVector3Array:
	var clear := PackedVector3Array()
	var step := map.cottage.direction_to(map.door)
	var out := (map.tunnel_stand - map.tunnel).normalized()
	for spot: Array in [[map.door, 0.7], [map.door + step * 0.95, 0.7], [map.spawn, 1.7], [map.mailbox, 0.5],
			[map.tunnel_stand, 0.9], [map.tunnel_stand + out * 0.6 + out.orthogonal() * 0.9, 0.9],
			[map.tunnel_stand + out * 0.6 - out.orthogonal() * 0.9, 0.9], [map.fishing_bank, 0.7]]:
		clear.append(Vector3(spot[0].x, spot[0].y, spot[1]))
	for id in map.homes:
		clear.append(Vector3(map.porch(id).x, map.porch(id).y, 0.7))
	for id in map.stalls:
		clear.append(Vector3(map.stalls[id].x, map.stalls[id].y, 0.7))
	for ground: Dictionary in map.land["grounds"].values():
		if not ground.has("gate"):
			continue
		var gate := Vector2.from_angle(deg_to_rad(ground["gate"])) * MapData.EDGE_RADIUS
		clear.append(Vector3(gate.x, gate.y, GATE_ROOM))
	for side: Array in map.land["sides"]:
		if side[3]:
			var gate := Vector2.from_angle(deg_to_rad(side[0])) * Market.GROUNDS.SIDE_GATE
			clear.append(Vector3(gate.x, gate.y, GATE_ROOM))
	for spot in WildNodes.landmarks_of(map):
		clear.append(Vector3(spot.x, spot.y, LANDMARK_ROOM))
	return clear


## Whether anything that stands free is in the way of a new bed, tap or sprinkler here.
static func is_in_way(garden_layout: Layout, kind: PieceKind, area: Rect2i) -> bool:
	var space := foot_of_area(area) if kind.is_bed() else fixture_foot(area)
	return garden_layout.pieces.values().any(func(piece: Dictionary) -> bool:
		return is_free(piece) and not piece["inside"] and space.overlaps(foot_of(piece).grown(-LEEWAY)))


## Whether a gnome with its feet here would be stuck in it.
static func is_over(piece: Dictionary, feet: Vector3) -> bool:
	var kind := PieceKind.find(piece["kind"])
	if kind.is_rug or kind.hangs or kind.is_ceiling:
		return false
	var offset := feet - place_of(piece)
	if kind.open.has_area() and kind.floor_height < 0.1:
		# A building can go up around somebody.
		var at := offset.rotated(Vector3.UP, -float(piece["turn"]))
		if kind.open.grow(-0.2).has_point(flat(at)):
			return false
	return absf(offset.y) < 1.2 and foot_of(piece).distance_to(flat(feet) - flat(place_of(piece)) + flat(piece["stand"])) < 0.25


static func is_piece(raw: Dictionary) -> bool:
	for key: String in NEW_PIECE:
		if typeof(raw.get(key)) != typeof(NEW_PIECE[key]):
			return false
	var kind := PieceKind.find(raw["kind"])
	if kind == null or not kind.is_free() or kind.has_choice() or not raw["stand"].is_finite() or not is_finite(raw["turn"]) or (raw["inside"] and not kind.goes_inside):
		return false
	if raw.has("length") and (not raw["length"] is float or not (raw["length"] >= SHORTEST_PANEL * 0.5 and raw["length"] <= LONGEST_PANEL)):
		return false
	return not raw.has("sides") or (raw["sides"] is int and raw["sides"] > 0 and raw["sides"] < 16)


## Gives the pieces of an older save a place of their own: decorations and wildlife homes that
## stood on squares, and what was on the six mats in the cottage.
static func settle(raw: Dictionary) -> Dictionary:
	var pieces: Dictionary = raw["pieces"].duplicate()
	var next: int = raw["next_piece"]
	var fences := {}
	for id: Variant in pieces:
		if pieces[id] is Dictionary and pieces[id].get("kind") is String and pieces[id]["kind"] == "picket_fence" and pieces[id].get("at") is Vector2i:
			fences[pieces[id]["at"]] = true
	for id: Variant in pieces:
		var old: Variant = pieces[id]
		if not old is Dictionary or is_free(old) or not old.get("kind") is String or not old.get("at") is Vector2i:
			continue
		var kind := PieceKind.find(old["kind"])
		if kind == null or not kind.is_free():
			continue
		var piece: Dictionary = old.duplicate()
		var facing: int = old["facing"] if old.get("facing") is int else 0
		piece.erase("at")
		piece.erase("size")
		piece.erase("facing")
		piece.merge({"stand": MapData.area_middle(Rect2i(old["at"], Vector2i.ONE)), "turn": wrapf(-facing * PI / 2.0, -PI, PI), "inside": false})
		if kind.placing == PieceKind.Placing.LINE:
			var sides := 0
			for i in Plot.SIDES.size():
				if fences.has(old["at"] + Plot.SIDES[i]):
					sides |= 1 << i
			if sides:
				piece["sides"] = sides
				piece["turn"] = 0.0
			else:
				piece["length"] = PANEL
		pieces[id] = piece.merged(NEW_PIECE)
	var room: Variant = raw.get("furnishings")
	if room is Dictionary:
		for slot: Variant in room:
			var kind: PieceKind = PieceKind.find(room[slot]) if room[slot] is String else null
			if not slot is int or slot < 0 or slot >= OLD_MATS.size() or kind == null or not kind.goes_inside:
				continue
			var spot := OLD_MATS[slot]
			var piece := create(kind, spot, atan2(-spot.x, -spot.z), true)
			piece["paid"] = kind.cost
			pieces[next] = piece
			next += 1
	return raw.merged({"pieces": pieces, "next_piece": next}, true)


const OLD_MATS: Array[Vector3] = [
	Vector3(-3.0, 0, 0.52), Vector3(-2.36, 0, 2.05),
	Vector3(-0.92, 0, -2.2), Vector3(1.05, 0, -2.2),
	Vector3(3.1, 0, -1.56), Vector3(3.1, 0, 1.44)]
