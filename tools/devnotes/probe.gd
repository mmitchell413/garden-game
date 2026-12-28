extends RefCounted
## Reads the running game into plain data, for developer notes and the dev bridge: where the
## gnome is, how the garden stands, and what is on screen and which script made it.
## Places on the screen are window pixels, the same as in screenshots.

const Pick := preload("res://tools/devnotes/pick.gd")
const MainScript := preload("res://src/main.gd")

const MOST_ON_SCREEN := 250
const MOST_THINGS := 60
const LONGEST_TEXT := 90
const CLICKABLE: Array[String] = ["BaseButton", "LineEdit", "TextEdit", "ItemList", "Tree", "Slider"]
const SECTIONS: Array[String] = ["game", "player", "garden", "windows", "settings", "perf", "ui", "things"]
## What changes how the game looks or plays. Never names, addresses or keys.
const LOOKS: Array[String] = [
	"third_person", "field_of_view", "text_size", "light_detail", "grass_density", "less_motion", "head_bob",
	"words_on_paper", "tap_to_hold", "skip_toggle", "invert_look", "show_guide", "hat", "look",
]


static func collect(tree: SceneTree) -> Dictionary:
	var found := {}
	for section in SECTIONS:
		found[section] = read(tree, section)
	return found


static func read(tree: SceneTree, section: String, most := 0) -> Variant:
	match section:
		"game": return game(tree)
		"player": return player(tree)
		"garden": return garden()
		"windows": return windows(tree)
		"settings": return settings()
		"perf": return perf()
		"ui": return ui(tree, most if most else MOST_ON_SCREEN)
		"things": return things(tree, most if most else MOST_THINGS)
	return "There is no section %s. There are %s." % [section, ", ".join(SECTIONS)]


## The game's main scene, or null in the gallery.
static func main(tree: SceneTree) -> MainScript:
	var scene := tree.current_scene
	if scene is MainScript or scene == null:
		return scene
	for child in scene.get_children():
		if child is MainScript:
			return child
	return null


static func hud(tree: SceneTree) -> Hud:
	var scene := main(tree)
	return scene._hud if scene else null


static func own_gnome(tree: SceneTree) -> Gnome:
	var scene := main(tree)
	return scene.world.own_gnome() if scene and Session.is_active() else null


static func game(tree: SceneTree) -> Dictionary:
	var scene := tree.current_scene
	var found := {
		"scene": scene.scene_file_path.trim_prefix("res://") if scene else "",
		"commit": commit(),
		"mode": str(Session.Mode.keys()[Session.mode]).to_lower(),
		"garden": Place.here.id,
		"day": Session.clock.day,
		"date": GardenCalendar.label(Session.clock.day),
		"hour": snappedf(Session.clock.hour, 0.01),
		"weather": "%s, high %d, low %d" % [Session.today().name_text(), Session.today().high, Session.today().low],
		"players": Session.roster.size(),
		"paused": tree.paused,
		"screen": [tree.root.size.x, tree.root.size.y],
		"mouse": Pick.numbers2(tree.root.get_final_transform() * tree.root.get_mouse_position()),
		"mouse_is_captured": Controls.mouse_mode == Input.MOUSE_MODE_CAPTURED,
		"controller": Controls.is_pad,
	}
	if Session.snow_depth() > 0.0:
		found["snow"] = snappedf(Session.snow_depth(), 0.01)
	if not Session.trip.is_empty():
		found["trip"] = short(Session.trip)
	if scene and "section" in scene and "chosen" in scene:
		found["gallery"] = {"section": scene.section, "shows": scene.chosen.title if scene.chosen else ""}
	return found


static func player(tree: SceneTree) -> Dictionary:
	var gnome := own_gnome(tree)
	if gnome == null or gnome.belt == null:
		return {}
	var belt := gnome.belt
	var found := {
		"position": Pick.numbers(gnome.global_position),
		"square": Pick.numbers2(MapData.spot_at(gnome.global_position)),
		"yaw": snappedf(rad_to_deg(gnome.rotation.y), 0.1),
		"pitch": snappedf(rad_to_deg(gnome.pitch), 0.1),
		"speed": snappedf(Vector2(gnome.velocity.x, gnome.velocity.z).length(), 0.01),
		"on_floor": gnome.is_on_floor(),
		"view": "third person" if Settings.third_person else "first person",
		"tool": Garden.TOOL_NAMES[belt.tool],
		"prompt": str(belt.offer.get("text", "")),
	}
	if belt.packet != "":
		found["packet"] = belt.packet
	if belt.visiting != "":
		found["inside"] = belt.visiting
	if gnome.builder.is_open:
		found["building"] = gnome.builder.prompt_text()
	if Session.is_in_bed(gnome.peer_id):
		found["in_bed"] = true
	return found


static func garden() -> Dictionary:
	if not Session.is_active():
		return {}
	var here := Session.garden
	var market := here.market
	var built := {}
	for piece: Dictionary in here.layout.pieces.values():
		built[piece["kind"]] = built.get(piece["kind"], 0) + 1
	return {
		"coins": market.coins,
		"seeds": market.seeds,
		"basket": short(here.stores),
		"materials": market.materials,
		"crafted": market.crafted,
		"tool_levels": market.levels,
		"harvested": market.total_harvest(),
		"nights": market.nights,
		"gardens": market.gardens.keys(),
		"requests": short(market.requests),
		"plants": here.plants.size(),
		"holes": here.holes.size(),
		"built": built,
		"nodes": here.wilds.standing.size(),
		"outing": short(here.outing.snapshot()),
		"first_days": short(here.first_days.snapshot()),
	}


static func settings() -> Dictionary:
	var found := {}
	for key in LOOKS:
		found[key] = Settings.get(key)
	return found


## The pages and modes that are open, over or instead of play.
static func windows(tree: SceneTree) -> Array:
	var found: Array[String] = []
	var scene := main(tree)
	if scene:
		var on_screen := scene._hud
		if scene._menu.visible:
			found.append("main menu")
		if scene._photos.visible:
			found.append("camera")
		if on_screen.visible:
			if on_screen.menu.visible:
				found.append("menu: %s, %s" % [on_screen.menu.section, on_screen.menu.page])
			if on_screen._stall.visible:
				found.append("stall")
			if on_screen._talk.visible:
				found.append("talk")
			if on_screen._travel.visible:
				found.append("travel")
			if on_screen._mail.visible:
				found.append("mail")
			if on_screen.is_building():
				found.append("build mode")
	for window in tree.get_nodes_in_group("dev_note"):
		found.append("developer note")
	return found


static func perf() -> Dictionary:
	return {
		"fps": Engine.get_frames_per_second(),
		"draw_calls": int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
		"nodes": int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
		"memory_mb": int(Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0),
		"graphics": "%s, %s" % [RenderingServer.get_video_adapter_name(), RenderingServer.get_current_rendering_method()],
	}


## Every button, field and text that can be seen, with its path, the script that made it and
## where it is: [x, y, width, height].
static func ui(tree: SceneTree, most := MOST_ON_SCREEN) -> Array:
	var found: Array[Dictionary] = []
	var to_window := tree.root.get_final_transform()
	var screen := Rect2(Vector2.ZERO, Vector2(tree.root.size))
	for control: Control in tree.root.find_children("*", "Control", true, false):
		if found.size() >= most:
			break
		if not control.is_visible_in_tree():
			continue
		var text := text_of(control)
		var is_clickable := CLICKABLE.any(func(type: String) -> bool: return control.is_class(type))
		if (not is_clickable and text == "") or _is_faded(control):
			continue
		var box: Rect2 = to_window * control.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, control.size)
		if not screen.intersects(box) or _is_scrolled_away(control):
			continue
		var item := {
			"text": text, "class": control.get_class(), "clickable": is_clickable, "script": Pick.owner_script(control),
			"path": str(control.get_path()).trim_prefix("/root/"),
			"rect": [roundi(box.position.x), roundi(box.position.y), roundi(box.size.x), roundi(box.size.y)],
		}
		if control is BaseButton and control.disabled:
			item["disabled"] = true
		found.append(item)
	return found


static func _is_faded(control: Control) -> bool:
	var item: Node = control
	while item is CanvasItem:
		if item.modulate.a < 0.05:
			return true
		item = item.get_parent()
	return false


## Outside the part of a scrolling page that shows.
static func _is_scrolled_away(control: Control) -> bool:
	var middle := control.get_global_rect().get_center()
	var parent := control.get_parent()
	while parent is Control:
		if parent is ScrollContainer and not parent.get_global_rect().has_point(middle):
			return true
		parent = parent.get_parent()
	return false


static func text_of(control: Control) -> String:
	var text := ""
	if control is RichTextLabel:
		text = control.get_parsed_text()
	elif control is LineEdit:
		text = control.text if control.text != "" else control.placeholder_text
	elif "text" in control:
		text = str(control.get("text"))
	if text == "" and control is BaseButton:
		text = control.tooltip_text
	return text.replace("\n", " ").strip_edges().left(LONGEST_TEXT)


## Plants, pieces, nodes, neighbors and places to go, the nearest first.
static func things(tree: SceneTree, most := MOST_THINGS) -> Array:
	if not Session.is_active() or main(tree) == null:
		return []
	var found: Array[Dictionary] = []
	var here := Session.garden
	var map := Place.here.map()
	for id in here.plants:
		var plant := here.plants[id]
		var species := here.species_of(id)
		var needs := here.needs(id, Session.today())
		for need: String in needs:
			needs[need] = snappedf(needs[need], 0.01)
		_add(found, "plant", id, species.id, MapData.spot_position(plant["spot"]), {
			"square": Pick.numbers2(plant["spot"]), "stage": Garden.STAGE_NAMES[here.stage_of(id)],
			"growth": "%.1f of %.1f days" % [plant["growth"], species.days], "stress": plant["stress"], "needs": needs,
		})
	for id in here.layout.pieces:
		var piece := here.layout.pieces[id]
		var more := {}
		if DecorSpots.is_free(piece):
			more = {"turn": roundi(rad_to_deg(piece["turn"])), "inside": piece["inside"]}
		else:
			var area := here.layout.area_of(id)
			more = {"square": [area.position.x, area.position.y], "size": [area.size.x, area.size.y]}
		_add(found, "piece", id, piece["kind"], here.layout.place_of(id), more)
	for id in here.wilds.standing:
		var node := here.wilds.standing[id]
		_add(found, "node", id, node["kind"], map.on_ground(node["at"]), {"left": node["left"]})
	for who: String in map.stalls:
		_add(found, "stall", 0, who, map.on_ground(map.stalls[who]))
	for spot: Array in [["mailbox", map.mailbox], ["cottage door", map.door], ["Mole Road", map.tunnel], ["fishing bank", map.fishing_bank], ["ribbon rack", map.ribbon_rack]]:
		_add(found, "place", 0, spot[0], map.on_ground(spot[1]))
	for id in Session.roster:
		var gnome := main(tree).world.gnome(id)
		if gnome and not gnome.is_own:
			_add(found, "gnome", id, "friend", gnome.global_position)
	var own := own_gnome(tree)
	var middle := own.global_position if own else Vector3.ZERO
	for thing in found:
		thing["distance"] = snappedf(middle.distance_to(thing["at"]), 0.1)
	found.sort_custom(func(one: Dictionary, other: Dictionary) -> bool: return one["distance"] < other["distance"])
	found = found.slice(0, most)
	var view := Pick.view_of(tree)
	for thing in found:
		var pixel := Pick.pixel_of(view, thing["at"]) if not view.is_empty() else Vector2.INF
		if pixel != Vector2.INF:
			thing["screen"] = [roundi(pixel.x), roundi(pixel.y)]
		thing["at"] = Pick.numbers(thing["at"])
	return found


static func _add(found: Array[Dictionary], kind: String, id: int, name: String, at: Vector3, more := {}) -> void:
	var thing := {"kind": kind, "name": name, "at": at}
	if id:
		thing["id"] = id
	found.append(thing.merged(more))


## The commit the project is on, read straight from .git. Empty in a worktree.
static func commit() -> String:
	var git := ProjectSettings.globalize_path("res://.git")
	if not DirAccess.dir_exists_absolute(git):
		return ""
	var head := FileAccess.get_file_as_string(git.path_join("HEAD")).strip_edges()
	if not head.begins_with("ref: "):
		return head.left(9)
	var branch := head.trim_prefix("ref: ")
	var loose := git.path_join(branch)
	if FileAccess.file_exists(loose):
		return FileAccess.get_file_as_string(loose).strip_edges().left(9)
	if FileAccess.file_exists(git.path_join("packed-refs")):
		for line in FileAccess.get_file_as_string(git.path_join("packed-refs")).split("\n"):
			if line.ends_with(" " + branch):
				return line.left(9)
	return ""


static func short(value: Variant) -> String:
	return str(value).left(400)
