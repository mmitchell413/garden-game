extends RefCounted
## Draws a developer note's pictures off screen: the frame with the marks, the frame with names
## on everything, and the sketches.

const _Marks := preload("res://tools/devnotes/marks.gd")

const LINE := 22
const FONT := 15
## Text and lines are this size on a picture this wide, and grow with it.
const USUAL_WIDTH := 1600.0


## Calls draw(control) on a canvas of this size and returns the picture.
static func canvas(host: Node, size: Vector2i, draw: Callable) -> Image:
	if DisplayServer.get_name() == "headless":
		return null
	var vp := SubViewport.new()
	vp.size = size
	vp.disable_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var c := Control.new()
	c.size = Vector2(size)
	c.draw.connect(func() -> void: draw.call(c))
	vp.add_child(c)
	host.add_child(vp)
	var was_drawing := RenderingServer.render_loop_enabled
	RenderingServer.render_loop_enabled = true
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	RenderingServer.render_loop_enabled = was_drawing
	var img := vp.get_texture().get_image()
	vp.queue_free()
	return img


## Screenshot plus marks, with a text strip below the frame (it covers nothing).
static func marked(host: Node, shot: Image, marks: Array, lines: PackedStringArray) -> Image:
	var tex := ImageTexture.create_from_image(shot)
	var over := marks.filter(func(m: Dictionary) -> bool: return not m.get("blank", false))
	var grow := maxf(1.0, shot.get_width() / USUAL_WIDTH)
	var line_height := roundi(LINE * grow)
	var size := Vector2i(shot.get_width(), shot.get_height() + line_height * lines.size() + 10)
	return await canvas(host, size, func(c: Control) -> void:
		c.draw_rect(Rect2(Vector2.ZERO, c.size), Color(0.07, 0.08, 0.1))
		c.draw_texture(tex, Vector2.ZERO)
		_Marks.draw(c, over, Transform2D.IDENTITY, size.x)
		var y := shot.get_height() + line_height - 4
		for line in lines:
			c.draw_string(ThemeDB.fallback_font, Vector2(8, y), line, HORIZONTAL_ALIGNMENT_LEFT, c.size.x - 16, roundi(FONT * grow), Color(0.85, 0.9, 1.0))
			y += line_height)


## The frame with boxes and names on what can be clicked, on the things of the garden and at the
## mouse.
static func debug(host: Node, shot: Image, state: Dictionary) -> Image:
	var tex := ImageTexture.create_from_image(shot)
	var grow := maxf(1.0, shot.get_width() / USUAL_WIDTH)
	return await canvas(host, Vector2i(shot.get_width(), shot.get_height()), func(c: Control) -> void:
		c.draw_texture(tex, Vector2.ZERO)
		for item: Dictionary in state.get("ui", []):
			if not item["clickable"]:
				continue
			var a: Array = item["rect"]
			c.draw_rect(Rect2(a[0], a[1], a[2], a[3]), Color(0.3, 0.75, 1.0, 0.9), false, grow)
			_tag(c, Vector2(a[0] + 2, a[1] + 11 * grow), str(item["text"]).left(24), Color(0.6, 0.85, 1.0), grow)
		# The nearest last, on top of the others.
		var things: Array = state.get("things", []).duplicate()
		things.reverse()
		for thing: Dictionary in things:
			if not thing.has("screen"):
				continue
			var at := Vector2(thing["screen"][0], thing["screen"][1])
			c.draw_arc(at, 8.0 * grow, 0.0, TAU, 24, Color(1.0, 0.85, 0.2), 1.5 * grow)
			_tag(c, at + Vector2(10, -6) * grow, "%s %s" % [thing["name"], thing.get("id", "")], Color(1.0, 0.92, 0.55), grow)
		if state.get("game", {}).get("mouse_is_captured", false):
			return
		var mouse: Array = state.get("game", {}).get("mouse", [0, 0])
		var m := Vector2(mouse[0], mouse[1])
		c.draw_line(m - Vector2(12, 0) * grow, m + Vector2(12, 0) * grow, Color(1, 0.3, 1), 2.0 * grow)
		c.draw_line(m - Vector2(0, 12) * grow, m + Vector2(0, 12) * grow, Color(1, 0.3, 1), 2.0 * grow)
		_tag(c, m + Vector2(8, 16) * grow, "mouse", Color(1, 0.6, 1), grow))


## Only the sketch, on a plain canvas or over a faint copy of the frame.
static func sketch(host: Node, size: Vector2i, marks: Array, shot: Image = null) -> Image:
	var tex: ImageTexture = ImageTexture.create_from_image(shot) if shot != null else null
	return await canvas(host, size, func(c: Control) -> void:
		c.draw_rect(Rect2(Vector2.ZERO, c.size), Color(0.07, 0.08, 0.1))
		if tex != null:
			c.draw_texture(tex, Vector2.ZERO, Color(1, 1, 1, 0.3))
		_Marks.draw(c, marks, Transform2D.IDENTITY, size.x))


static func _tag(c: Control, at: Vector2, text: String, col: Color, grow: float) -> void:
	text = text.strip_edges()
	if text.is_empty():
		return
	var font := ThemeDB.fallback_font
	var size := roundi(11 * grow)
	var box := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size)
	c.draw_rect(Rect2(at - Vector2(2, 10) * grow, box + Vector2(4, -1)), Color(0, 0, 0, 0.75))
	c.draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)
