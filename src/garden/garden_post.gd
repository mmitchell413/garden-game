extends RefCounted
## Keep a week of keepsakes. Enclosures wait as long as they need to.

const LETTERS := {
	"welcome": ["Pip", "A little sunshine", "I saved the seeds from the calendula outside my shop. A bee fell asleep in it last summer, dusted yellow right up to her elbows. I hope she finds yours.", "calendula", 3],
	"rain": ["Wren", "A very small umbrella", "It’s raining. A frog has pulled a nasturtium leaf over his head and left both feet sticking out. I’ve given him a good mark for effort.", "compost", 1],
	"snow": ["Burdock", "Tracks in the snow", "Followed a trail of tiny footprints to my woodpile this morning. Somebody’s living in my spare boot. I’ve put the other one out too.", "coins", 4],
	"wind": ["Wren", "Airmail", "Found these tucked in the weather vane. I think the wind meant to deliver them a little farther down the lane.", "sunflower", 2],
	"heat": ["Bramble", "A cool corner", "It’s a day for a shady seat and a jug of water. I’m keeping the lettuce under a damp cloth and considering doing the same for myself.", "lettuce", 3],
	"fog": ["Wren", "Lost in the mist", "I walked into my own washing line in the fog. For a moment I thought I’d met a very tall gnome in a nightshirt.", "coins", 3],
	"spoon": ["Burdock", "A spoonful", "I made a little scoop out of an old pear branch. Had to try it out, of course. Here’s the first scoop from the bottom of my heap.", "compost", 1],
	"change": ["Bramble", "Under the floorboards", "We lifted a loose board at the stall and found a button, a pea and a little pile of change. I’m keeping the pea. Let’s see if it sprouts.", "coins", 5],
	"bird": ["Pip", "Half for the robin", "The robin and I have come to an arrangement. He gets the seeds on the left of the bench. These are from the right.", "sunflower", 2],
	"pie": ["Bramble", "The pie tin", "Sold the last slice of carrot pie just as I was packing up. I promised myself I’d put a little of the takings toward your garden.", "coins", 4],
	"worm": ["Burdock", "Night shift", "My apprentices have been turning leaves into lovely dark soil all night. They work for apple peelings and have no knees.", "compost", 1],
	"red": ["Pip", "A pocket full of red", "My tiniest radish won a ribbon at the fair. There was no prize for smallest, so I made one. Here are a few of its cousins.", "radish", 4],
	"moon": ["Wren", "Moon garden", "I sat up late counting moths. One landed on the page and stayed until I’d drawn it. These flowers would make a fine place to sit and count your own.", "zinnia", 2],
	"hat": ["Burdock", "The old hat", "My straw hat finally gave up the ghost. It’s been on the compost heap for months now. I think this bit was the brim.", "compost", 1],
	"soup": ["Bramble", "Sunday soup", "A pinch of dill makes all the difference to a pot of soup. I’ve tucked a few seeds into the fold. Mind you unfold it over a bed!", "dill", 2],
	"press": ["Pip", "Between the pages", "A pressed pansy fell out of my seed book today. Still purple after all these years. I thought you might like to grow one for your own book.", "pansy", 2],
}
const WEATHER := {
	DayWeather.Kind.DRIZZLE: "rain", DayWeather.Kind.RAIN: "rain", DayWeather.Kind.STORM: "rain",
	DayWeather.Kind.SNOW: "snow", DayWeather.Kind.WIND: "wind", DayWeather.Kind.HEAT: "heat",
	DayWeather.Kind.FOG: "fog",
}
var letters: Array[Dictionary] = []
var pending: Dictionary[String, int] = {}


## A postscript belongs to the original letter, even long after the gift is collected.
static func body(entry: Dictionary) -> String:
	var text: String = LETTERS[entry.id][2]
	if entry.id == "welcome" and entry.place == Place.HOME and entry.day == 2:
		text += "\n\nP.S. I saw a blue feather by your mailbox. Have a peek under the leaves on the way to the gate!"
	return text


func is_only_gift(index: int) -> bool:
	var letter: Array = LETTERS[letters[index].id]
	return index == 0 and pending.size() == 1 and pending.get(letter[3]) == letter[4]


func deliver(day: DayWeather, place: String, night: int) -> String:
	var recent := letters.map(func(entry: Dictionary) -> String: return entry.id)
	var id: String = WEATHER.get(day.kind, "")
	if letters.is_empty():
		id = "welcome"
	elif id == "" or recent.has(id):
		var choices := LETTERS.keys().filter(func(key: String) -> bool:
			return key != "welcome" and not WEATHER.values().has(key) and not recent.has(key))
		id = choices[hash([night, place, day.kind]) % choices.size()]
	letters.push_front({"id": id, "day": day.day, "place": place})
	if letters.size() > 7:
		letters.pop_back()
	var letter: Array = LETTERS[id]
	pending[letter[3]] = pending.get(letter[3], 0) + letter[4]
	return letter[0]


func to_dictionary() -> Dictionary:
	return {"letters": letters.duplicate(true), "pending": pending.duplicate()}


func restore(raw: Variant) -> void:
	if not raw is Dictionary or not raw.get("letters") is Array:
		return
	for entry in raw.letters:
		if entry is Dictionary and LETTERS.has(entry.get("id")) and entry.get("day") is int and entry.get("place") is String and Place.find(entry.place) != null:
			letters.append({"id": entry.id, "day": entry.day, "place": entry.place})
			if letters.size() == 7:
				break
	if not letters.is_empty() and raw.get("pending") is Dictionary:
		for letter: Array in LETTERS.values():
			var amount: Variant = raw.pending.get(letter[3])
			if amount is int and amount > 0:
				pending[letter[3]] = amount
