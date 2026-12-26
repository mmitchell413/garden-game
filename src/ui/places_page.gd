class_name PlacesPage
extends VBoxContainer
## The gardens of the Mole Road, or the neighbors and how you get on with each.

signal crop_wanted(id: String)

var selected := ""
var entries: Dictionary[String, Control] = {}

const STORIES := preload("res://src/garden/neighbor_stories.gd")
const STORY_WORDS: Array[String] = ["Has a story to tell you", "Hoping you will find something", "Waiting to hear what you found", "Story complete"]


func _ready() -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 9)


func show_gardens() -> void:
	MenuParts.clear(self)
	add_child(CozyTheme.note("Take the round door of the Mole Road to travel or to open a new garden."))
	for place in Place.all():
		add_child(TravelCard.make_row(place, Session.garden.market))


func show_neighbors() -> void:
	var focused := get_viewport().gui_get_focus_owner()
	var keep: String = focused.get_meta("wish", "") if focused and is_ancestor_of(focused) else ""
	entries.clear()
	MenuParts.clear(self)
	var market := Session.garden.market
	add_child(CozyTheme.note("Grand Botanical Garden   ·   %d of %d parts restored" % [STORIES.restored(market.stories), STORIES.TALES.size()]))
	for neighbor in Neighbor.all():
		var rows := MenuParts.slip(self, neighbor.id == selected)
		entries[neighbor.id] = rows
		var favors: int = market.favors.get(neighbor.id, 0)
		var friendship := "Old friends" if favors >= Neighbor.FRIEND_AFTER else ("Getting to know you" if favors else "New neighbors")
		var stage: int = market.stories.get(neighbor.id, STORIES.INTRO)
		MenuParts.line(rows, null, "%s, %s" % [neighbor.title, neighbor.role], STORY_WORDS[stage],
			"%s   ·   %d %s" % [friendship, favors, "favor" if favors == 1 else "favors"])
		var tale: Dictionary = STORIES.TALES[neighbor.id]
		if stage == STORIES.SEARCH:
			rows.add_child(CozyTheme.note(tale.clue))
		elif stage == STORIES.RETURN:
			rows.add_child(CozyTheme.note("Bring the %s back to %s." % [tale.item, neighbor.title]))
		var lessons: Array[String] = []
		for kind in PieceKind.all():
			if kind.teacher == neighbor.id:
				lessons.append(kind.title)
		if lessons:
			var when := "Learned" if favors >= Neighbor.FRIEND_AFTER else "At %d favors" % Neighbor.FRIEND_AFTER
			rows.add_child(CozyTheme.note("%s · %s" % [when, " and ".join(lessons)]))
		if market.requests.has(neighbor.id):
			var button := TodayPage.add_request(rows, neighbor.id, market, crop_wanted.emit, false)
			if keep == neighbor.id:
				button.grab_focus()
