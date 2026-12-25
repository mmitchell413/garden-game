extends RefCounted
## The marks drawn on a developer note's picture. A mark is
## {"issue": int, "role": "problem"|"sketch", "tool": "arrow"|"circle"|"box"|
## "pen"|"text", "points": Array[Vector2] (screenshot pixels), "text": String,
## "blank": bool (drawn on the blank canvas, not over the screenshot)}.

## What every line of a note asks for.
const ASK := "Issue %d: what is wrong, or what should change?"
const PROBLEM := Color(1.0, 0.27, 0.2)
const SKETCH := Color(0.25, 0.95, 0.45)


static func color_of(mark: Dictionary) -> Color:
	return SKETCH if str(mark.get("role", "")) == "sketch" else PROBLEM


static func bbox(mark: Dictionary) -> Rect2:
	var pts: Array = mark["points"]
	var r := Rect2(pts[0], Vector2.ZERO)
	for p: Vector2 in pts:
		r = r.expand(p)
	if str(mark["tool"]) == "circle" and pts.size() >= 2:
		var rad: float = (pts[0] as Vector2).distance_to(pts[pts.size() - 1])
		r = Rect2((pts[0] as Vector2) - Vector2.ONE * rad, Vector2.ONE * rad * 2.0)
	return r


## Where the mark points: an arrow's head, otherwise the middle of its area.
static func focus(mark: Dictionary) -> Vector2:
	var pts: Array = mark["points"]
	match str(mark["tool"]):
		"arrow": return pts[pts.size() - 1]
		"circle", "text": return pts[0]
	return bbox(mark).get_center()


static func serialize(mark: Dictionary) -> Dictionary:
	var pts: Array = []
	for p: Vector2 in mark["points"]:
		pts.append([roundi(p.x), roundi(p.y)])
	var out := {"issue": mark["issue"], "role": mark["role"], "tool": mark["tool"], "points": pts}
	if not str(mark.get("text", "")).is_empty():
		out["text"] = mark["text"]
	if mark.get("blank", false):
		out["blank_canvas"] = true
	return out


## What the marks of one issue point at: the controls and garden things in "state" (probe.gd)
## under each mark. pick.gd finds the 3D models.
static func under(marks: Array, issue: int, state: Dictionary) -> Dictionary:
	var ui: Array = []
	var things: Array = []
	for mark: Dictionary in marks:
		if int(mark["issue"]) != issue or mark.get("blank", false):
			continue
		var at := focus(mark)
		var area := bbox(mark)
		var hits: Array = []
		for item: Dictionary in state.get("ui", []):
			var a: Array = item["rect"]
			var r := Rect2(a[0], a[1], a[2], a[3])
			var encircled: bool = str(mark["tool"]) in ["circle", "box", "pen"] and area.has_point(r.get_center())
			if r.has_point(at) or encircled:
				hits.append([r.get_area(), item])
		hits.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
		for h: Array in hits.slice(0, 4):
			var item: Dictionary = h[1]
			var short := {"text": item["text"], "class": item["class"], "script": item["script"], "path": item["path"]}
			if not ui.has(short):
				ui.append(short)
		var near: Array = []
		var grown := area.grow(24.0)
		for e: Dictionary in state.get("things", []):
			if not e.has("screen"):
				continue
			var s := Vector2(e["screen"][0], e["screen"][1])
			if grown.has_point(s) or s.distance_to(at) < 80.0:
				near.append([s.distance_to(at), e])
		near.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
		for h: Array in near.slice(0, 4):
			if not things.has(h[1]):
				things.append(h[1])
	return {"ui": ui, "things": things}


## Draws the marks on a canvas. "xf" goes from pixels of the picture to the canvas, and "width"
## is how wide the picture is, so lines are as easy to see on a large screen.
static func draw(ci: CanvasItem, marks: Array, xf: Transform2D, width: float) -> void:
	var scale := xf.get_scale().x * maxf(1.0, width / 1600.0)
	var w := maxf(2.0, 4.0 * scale)
	var font := ThemeDB.fallback_font
	var numbered := {}
	for mark: Dictionary in marks:
		var col := color_of(mark)
		var pts: Array = mark["points"]
		var a: Vector2 = xf * (pts[0] as Vector2)
		var b: Vector2 = xf * (pts[pts.size() - 1] as Vector2)
		match str(mark["tool"]):
			"arrow":
				ci.draw_line(a, b, col, w, true)
				var dir := (b - a).normalized()
				var head := maxf(10.0, 22.0 * scale)
				ci.draw_colored_polygon(PackedVector2Array([b + dir * 2.0,
					b - dir.rotated(0.45) * head, b - dir.rotated(-0.45) * head]), col)
			"circle":
				ci.draw_arc(a, a.distance_to(b), 0.0, TAU, 64, col, w, true)
			"box":
				ci.draw_rect(Rect2(a, b - a).abs(), col, false, w)
			"pen":
				if pts.size() >= 2:
					var line := PackedVector2Array()
					for p: Vector2 in pts:
						line.append(xf * p)
					ci.draw_polyline(line, col, w, true)
				else:
					ci.draw_circle(a, w, col)
			"text":
				_label(ci, font, a, str(mark.get("text", "")), col, maxi(12, roundi(24.0 * scale)))
		var n := int(mark["issue"])
		if not numbered.has(n):
			numbered[n] = true
			var at := a + Vector2(-18.0, -18.0) * scale
			var rad := maxf(9.0, 15.0 * scale)
			at = at.max(Vector2.ONE * rad)
			ci.draw_circle(at, rad, col)
			var size := maxi(11, roundi(20.0 * scale))
			var tw := font.get_string_size(str(n), HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
			ci.draw_string(font, at + Vector2(-tw / 2.0, size * 0.36), str(n), HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color.BLACK)


static func _label(ci: CanvasItem, font: Font, at: Vector2, text: String, col: Color, size: int) -> void:
	var box := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size)
	ci.draw_rect(Rect2(at - Vector2(4, size), box + Vector2(8, 6)), Color(0, 0, 0, 0.8))
	ci.draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)
