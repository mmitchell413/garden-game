class_name Toolbar
extends VBoxContainer
## The tools along the bottom, with the seed packet or basket contents above them.

var _belt: ToolBelt
## The resource node in view, or 0.
var _node := 0
## Out past the garden, where there is nothing to plant, water or feed.
var _is_away := false
var _slots: Array[PanelContainer] = []
var _icons: Array[TextureRect] = []
var _labels: Array[Label] = []
var _ribbon := CozyTheme.painted(CozyTheme.Art.GREEN, 0)
var _pins: Array[TextureRect] = []
var _has_detail := false
var _detail := PanelContainer.new()
var _detail_title := Label.new()
var _detail_note := CozyTheme.note()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	alignment = BoxContainer.ALIGNMENT_END
	add_theme_constant_override("separation", 10)
	var words := VBoxContainer.new()
	words.add_theme_constant_override("separation", 2)
	_detail.add_child(words)
	_detail.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_detail.custom_minimum_size.x = 440.0
	_detail.add_theme_stylebox_override("panel", CozyTheme.slip())
	_detail_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_detail_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	words.add_child(_detail_title)
	words.add_child(_detail_note)
	add_child(_detail)
	_ribbon.set_expand_margin_all(3)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	add_child(row)
	for i in Garden.TOOL_NAMES.size():
		row.add_child(_make_slot(i))
	Session.garden_changed.connect(func(_patch: Dictionary) -> void: refresh())
	Session.garden_replaced.connect(refresh)


## Where it begins on the screen, with what it says about the tool in hand.
func top() -> float:
	return _detail.global_position.y if _detail.visible else _slots[0].global_position.y


func use_belt(belt: ToolBelt) -> void:
	_belt = belt
	belt.picked_tool.connect(refresh)
	refresh()


## With the right tool in hand, the words above it turn to what this node gives.
func look_at_node(node: int) -> void:
	if node != _node:
		_node = node
		refresh()


## The words above the tools are about the beds, so they stay behind when the gnome walks off.
func set_away(is_away: bool) -> void:
	if is_away != _is_away:
		_is_away = is_away
		refresh()


## Measure from the fixed foot of the belt, even while a detail is folded.
## Otherwise a hidden slip would appear to fit again on the very next frame.
func fit_above(prompt_bottom: float, has_plant: bool) -> void:
	var slots_top: float = get_parent_control().size.y + offset_bottom - _slots[0].get_parent().get_combined_minimum_size().y
	var room := slots_top - get_theme_constant("separation") - prompt_bottom
	var spacing := _belt.tool in [Garden.Tool.SHOVEL, Garden.Tool.TROWEL]
	var heading := _detail_title.get_combined_minimum_size().y + _detail.get_theme_stylebox("panel").get_minimum_size().y
	_detail.visible = _has_detail and not (has_plant and spacing) and room >= heading
	_detail_note.visible = room >= heading + 2 + _detail_note.get_combined_minimum_size().y


func refresh() -> void:
	_refresh_tool()
	_has_detail = _detail.visible


func _refresh_tool() -> void:
	if not is_instance_valid(_belt):
		return
	for i in _slots.size():
		var chosen := i == _belt.tool
		_icons[i].texture = ToolIcons.tool(i as Garden.Tool, 62 if chosen else 51)
		if chosen:
			_labels[i].add_theme_stylebox_override("normal", _ribbon)
			_labels[i].add_theme_color_override("font_color", CozyTheme.PAPER)
		else:
			_labels[i].remove_theme_stylebox_override("normal")
			_labels[i].remove_theme_color_override("font_color")
		_slots[i].add_theme_stylebox_override("panel", CozyTheme.slip(chosen))
		_slots[i].custom_minimum_size.y = 114 if chosen else 96
		_pins[i].visible = chosen
	var node: Dictionary = Session.garden.wilds.standing.get(_node, {})
	if not node.is_empty() and RawMaterial.find(node["kind"]).tool == _belt.tool:
		_show_material(node["kind"])
		return
	match _belt.tool:
		Garden.Tool.TROWEL:
			var species := _belt.seed_species()
			var left: int = Session.garden.market.seeds.get(_belt.packet, 0)
			_detail_title.text = Controls.fill("%s, %s left     {next_seed}  next     {inventory}  choose") % [Species.capitalized(GardenWords.packet_title(_belt.packet)), left if left else "none"]
			_detail_note.text = GardenWords.seed_note(species, Session.clock.day)
			_detail.visible = true
		Garden.Tool.SHOVEL:
			var seed := _belt.seed_species()
			_detail_title.text = Controls.fill("Spacing for %s     {next_seed}  next     {inventory}  choose") % GardenWords.packet_title(_belt.packet)
			_detail_note.text = "Keep the circles from crossing. In a real garden, %s apart." % seed.spacing_text()
			if _belt.dig_choices().size() > 1:
				_detail_note.text += " Digging %s." % ("one at a time" if _belt.dig_count == 1 else "up to %d at once" % _belt.dig_count)
			_detail.visible = true
		Garden.Tool.HOE:
			var scoops := Session.garden.market.compost
			_detail_title.text = "Compost: %s" % ("none" if scoops == 0 else "1 scoop" if scoops == 1 else "%d scoops" % scoops)
			_detail_note.text = "Feeds tired soil and fills in holes. Finished plants dug in make more."
			_detail.visible = true
		Garden.Tool.BASKET:
			_detail_title.text = Controls.fill("Shared basket     {inventory}  harvest")
			_detail_note.text = GardenWords.stores_text(Session.garden)
			_detail.visible = true
		Garden.Tool.HATCHET:
			_show_material("wood")
		Garden.Tool.PICK:
			_show_material("stone")
		Garden.Tool.ROD:
			_detail_title.text = "Fishing rod"
			_detail_note.text = "Follow the pond path and look for bubbles inside a ripple ring."
			_detail.visible = true
		_:
			_detail.visible = false
	if _is_away:
		_detail.visible = false


func _show_material(id: String) -> void:
	var material := RawMaterial.find(id)
	var today := Session.garden.wilds.count_of(id)
	_detail_title.text = Controls.fill("%s: %d     {inventory}  inventory") % [material.title.capitalize(), Session.garden.market.materials.get(id, 0)]
	_detail_note.text = "%s %s in this garden today." % [today if today else "No", material.node if today == 1 else material.nodes]
	_detail.visible = true


## Numbers only mean something on a keyboard.
static func slot_name(index: int, title: String) -> String:
	return title.capitalize() if Controls.is_pad else "%s  %s" % [Controls.keycap((KEY_1 + index) as Key), title.capitalize()]


func _make_slot(index: int) -> Control:
	var slot := PanelContainer.new()
	slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot.custom_minimum_size = Vector2(116, 96)
	slot.size_flags_vertical = Control.SIZE_SHRINK_END
	var column := VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 1)
	slot.add_child(column)
	var icon := TextureRect.new()
	_icons.append(icon)
	icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	column.add_child(icon)
	var label := Label.new()
	var title := Garden.TOOL_NAMES[index].trim_prefix("watering ").trim_prefix("fishing ")
	label.text = slot_name(index, title)
	Controls.changed.connect(func() -> void: label.text = slot_name(index, title))
	label.add_theme_font_size_override("font_size", 19)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(label)
	_labels.append(label)
	var pin := TextureRect.new()
	pin.texture = CozyTheme.art(CozyTheme.Art.PIN, 19)
	pin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pin.set_anchors_preset(Control.PRESET_CENTER_TOP)
	# An overlay keeps the tack out of the label's layout.
	var overlay := Control.new()
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot.add_child(overlay)
	overlay.add_child(pin)
	pin.offset_left = -9
	pin.offset_top = -16
	pin.offset_right = 10
	pin.offset_bottom = 3
	_pins.append(pin)
	_slots.append(slot)
	return slot
