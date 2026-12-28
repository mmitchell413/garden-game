class_name CatalogEntry
extends Button
## One plant on the page of Pip's seed catalog, with a pencil circle round it once it is picked.

const PENCIL := Color("c2452f")
const LOOP_POINTS := 56

var _is_circled := false


func show_seed(species: Species, is_circled: bool) -> void:
	_is_circled = is_circled
	icon = ToolIcons.plant(species, 40)
	text = Species.capitalized(species.title)
	alignment = HORIZONTAL_ALIGNMENT_LEFT
	size_flags_horizontal = SIZE_EXPAND_FILL
	add_theme_constant_override("h_separation", 12)
	CozyTheme.secondary(self)
	accessibility_name = "%s, %s" % [text, "circled" if is_circled else "not circled"]


## The pencil goes round a little more than once, and doesn't quite meet itself.
func _draw() -> void:
	if not _is_circled:
		return
	var middle := size / 2.0
	var reach := size / 2.0 - Vector2(5.0, 4.0)
	var line := PackedVector2Array()
	for i in LOOP_POINTS:
		var share := i / float(LOOP_POINTS - 1)
		var angle := -2.3 + share * TAU * 1.08
		var loose := 1.0 - 0.07 * share + 0.018 * sin(angle * 3.0)
		line.append(middle + Vector2(cos(angle), sin(angle)) * reach * loose)
	draw_polyline(line, PENCIL, 3.0, true)
