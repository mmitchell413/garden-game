class_name HarvestPage
extends VBoxContainer
## Everything picked and bottled that has not been sold or given away yet.


func _ready() -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 9)


func refresh() -> void:
	MenuParts.clear(self)
	var market := Session.garden.market
	var crops := market.stores.keys().filter(func(id: String) -> bool: return market.count_of(id) > 0)
	var honeys := market.jars.keys().filter(func(id: String) -> bool: return market.jars[id] > 0)
	if crops.is_empty() and honeys.is_empty():
		add_child(CozyTheme.heading("Your basket is empty", 30))
		add_child(CozyTheme.note("Ripe crops go in here when you pick them. Sell them at the market, or keep some for a neighbor who asks."))
		return
	add_child(CozyTheme.note("Sell these at the market, or keep some for a neighbor who asks."))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 9)
	add_child(grid)
	for id: String in crops:
		var species := Species.find(id)
		var count := market.count_of(id)
		var note := "%s   ·   sells for %d coins" % [Species.capitalized(GardenWords.quality_word(market.quality_of(id))), market.quote(id, count)]
		if market.wanted(id):
			note += "\nA neighbor would like %d" % market.wanted(id)
		MenuParts.line(MenuParts.slip(grid), ToolIcons.plant(species, 40), species.label(), note, "× %d" % count)
	for id: String in honeys:
		var honey: Dictionary = Market.HONEY[id]
		MenuParts.line(MenuParts.slip(grid), ToolIcons.honey(honey.cloth), honey.name, "%d coins a jar" % honey.price, "× %d" % market.jars[id])


## Fruit, flowers and jars waiting in the basket.
static func total(market: Market) -> int:
	var sum := 0
	for id: String in market.stores:
		sum += market.count_of(id)
	for id: String in market.jars:
		sum += market.jars[id]
	return sum
