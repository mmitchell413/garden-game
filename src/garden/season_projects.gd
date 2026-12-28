extends RefCounted
## An optional shared project can cross a season boundary. Unclaimed starts
## belong to their season and come back next year. IDs are save keys.
const REACH := 2.45
const PROJECTS := {
	"meadow": {
		"from": 10, "who": "pip", "kind": "flowers",
		"start": Vector2(13, -12), "item": "speckled pod", "where": "on the pond path past Mole Road",
		"end": Vector2(-6, -17.7), "site": "behind the cottage flowers",
		"ask": "Gran grew these for the bees. I used to pick them all for her instead. Which shall we sow?",
		"options": ["Golden daisies", "Violet stars"],
		"memory": ["I saved you the first daisy. The bees can have the rest.", "Gran pressed violet stars in her books. I put ours in my seed ledger."]},
	"breeze": {
		"from": 16, "who": "wren", "kind": "kite",
		"start": Vector2(-6, 18), "item": "tangled spool", "where": "at the bend toward market",
		"end": Vector2(4, -19), "site": "left of the Mole Road door",
		"ask": "My pupil wants to fly something without wings. I've got two scraps of silk and no idea where to start.",
		"options": ["Fly a red fish", "Fly a blue diamond"],
		"memory": ["She named our flying fish Puddle. She's teaching him to swim upstream.", "She calls our blue kite a window. She says the sky looks through it at us."]},
	"nest": {
		"from": 22, "who": "burdock", "kind": "house",
		"start": Vector2(-10, -17), "item": "hollow branch", "where": "between the cottage and its path",
		"end": Vector2(17.4, -7), "site": "on the bend before the pond",
		"ask": "My brother and I slept under a leaky roof. Let's give the swallows a better one. You pick the shingles.",
		"options": ["A moss roof", "A copper roof"],
		"memory": ["A swallow tucked a bit of your moss into her nest. Clever little builder.", "My brother polished your copper roof. I caught him checking his whiskers in it."]},
	"lights": {
		"from": 29, "who": "bramble", "kind": "light",
		"start": Vector2(19, -1.8), "item": "empty glow jar", "where": "by the last bend before the pond",
		"end": Vector2(-11, 22), "site": "beside the path just before market",
		"ask": "Mum lit the walk home after midsummer supper. I'm ready to do it myself this year. Will you choose the glass?",
		"options": ["Amber globes", "Blue stars"],
		"memory": ["I saw your amber lamps from the stall and set one more place for Mum.", "Your stars brought three late guests to supper. One was a moth."]},
	"sun": {
		"from": 36, "who": "pip", "kind": "flowers",
		"start": Vector2(-13, 25.3), "item": "striped seed head", "where": "where the path reaches market",
		"end": Vector2(11, -15.7), "site": "past Mole Road on the way to the pond",
		"ask": "Finches raided my sunflower sacks again. What if we grew a supper just for them?",
		"options": ["Tall lemon suns", "Double sunset blooms"],
		"memory": ["A finch fell asleep on your tallest sunflower. I stood guard until dusk.", "I saved the seeds from your twin blooms. Next summer, a whole sunset."]},
	"song": {
		"from": 43, "who": "wren", "kind": "chime",
		"start": Vector2(18, -9), "item": "singing reed", "where": "on the outer bend of the pond path",
		"end": Vector2(-8.5, 22.7), "site": "beside the market path",
		"ask": "It's so hot the children study outside. Can we give the breeze a voice for their afternoon concerts?",
		"options": ["Three high notes", "Two low notes"],
		"memory": ["One pupil whistles your three notes all the way home. Now I do too.", "We use your low notes to start the concert. Even the crickets wait their turn."]},
	"sail": {
		"from": 50, "who": "burdock", "kind": "kite",
		"start": Vector2(2, -15), "item": "scrap of sailcloth", "where": "between the garden gate and Mole Road",
		"end": Vector2(18, 5), "site": "on the pond bank just past the path",
		"ask": "My brother can't come sailing this year. Could we send him a signal he can see from the hill?",
		"options": ["A scarlet fish", "A sky blue diamond"],
		"memory": ["He sent a drawing of your fish. Look close and you'll see two hats riding it.", "He hung a blue diamond in his window. I see it every morning."]},
	"harvest": {
		"from": 57, "who": "bramble", "kind": "light",
		"start": Vector2(-6, 18), "item": "hollow gourd", "where": "at the bend toward market",
		"end": Vector2(-13, -15), "site": "on the cottage path",
		"ask": "The harvest runs late this year. Which light would you like to see coming home?",
		"options": ["Honey lights", "Frost stars"],
		"memory": ["I followed your honey lights home with the last squash.", "Your stars fooled me into thinking it had snowed."]},
	"acorn": {
		"from": 71, "who": "pip", "kind": "house",
		"start": Vector2(13, -12), "item": "hollow acorn", "where": "on the pond path past Mole Road",
		"end": Vector2(-5, 21), "site": "just past the market sign",
		"ask": "A dormouse has moved into my seed box. Will you help me offer a better bed?",
		"options": ["Moss cottage", "Copper cottage"],
		"memory": ["She took all the moss indoors. I patched the roof.", "She taps the copper when she wants breakfast."]},
	"ice": {
		"from": 85, "who": "wren", "kind": "chime",
		"start": Vector2(-10, -17), "item": "ringing icicle", "where": "between the cottage and its path",
		"end": Vector2(13, -12), "site": "past Mole Road toward the pond",
		"ask": "Could we teach ice to sing before it melts? I'll copy its voice in glass.",
		"options": ["A bright trill", "A deep echo"],
		"memory": ["Your trill wakes the robins before dawn.", "Your echo sounds just like the frozen pond."]},
	"shelter": {
		"from": 99, "who": "burdock", "kind": "house",
		"start": Vector2(-13, 25.3), "item": "cedar offcut", "where": "where the path reaches market",
		"end": Vector2(-10, -17), "site": "beside the cottage",
		"ask": "Spotted a wren shivering last night. How should we keep the snow off?",
		"options": ["Soft moss", "Copper tiles"],
		"memory": ["The wren nestled in the moss before I finished.", "The snow slips right off those tiles. Good call."]}
}

var current := ""
var found := 0
var decided := 0
var choice := -1
var completed := {}
var last_day := 0


func snapshot() -> Dictionary:
	return {"current": current, "found": found, "decided": decided, "choice": choice,
		"completed": completed.duplicate(), "last_day": last_day}


func restore(raw: Variant) -> void:
	if not raw is Dictionary:
		return
	completed.clear()
	if raw.get("completed") is Dictionary:
		for key in raw.completed:
			if key in PROJECTS and raw.completed[key] in [0, 1]:
				completed[key] = raw.completed[key]
	current = raw.current if raw.get("current") in PROJECTS and not completed.has(raw.current) else ""
	last_day = raw.last_day if raw.get("last_day") is int else 0
	found = raw.found if current != "" and raw.get("found") is int and raw.found > 0 else 0
	decided = raw.decided if found and raw.get("decided") is int and raw.decided > found and raw.get("choice") in [0, 1] else 0
	choice = raw.choice if decided else -1


func morning(day: int) -> void:
	if found or day <= last_day:
		return
	var date := (day - 1) % GardenCalendar.DAYS_PER_YEAR + 1
	# Offer the most recent start first. A skipped pod should not hide all
	# later finds, and is still available after newer projects are finished.
	current = ""
	var latest := 0
	for key in PROJECTS:
		var start: int = PROJECTS[key].from
		if latest < start and start <= date and GardenCalendar.season_of(start) == GardenCalendar.season_of(day) and not completed.has(key):
			current = key
			latest = start


func busy(who: String, day: int) -> bool:
	return found > 0 and found < day and not decided and PROJECTS[current].who == who


func memories(who: String) -> Array[String]:
	var lines: Array[String] = []
	for key in completed:
		if PROJECTS[key].who == who:
			lines.append(PROJECTS[key].memory[completed[key]])
	return lines


func question() -> String:
	# A choice made in spring changes what the neighbor asks in summer.
	if current == "sun" and completed.has("meadow"):
		var plant := "daisies" if completed.meadow == 0 else "violet stars"
		return "The bees found your %s. Shall we grow a supper for the finches too?" % plant
	if current == "song" and completed.has("breeze"):
		var kite := "Puddle the fish" if completed.breeze == 0 else "the blue diamond"
		return "Remember %s? My pupils can see the wind now. How shall we make it sing?" % kite
	if current == "sail" and completed.has("nest"):
		var roof := "moss" if completed.nest == 0 else "copper"
		return "My brother asks after the swallows under your %s roof. Could we fly him a signal from the bank?" % roof
	return PROJECTS[current].ask


func clue(day: int) -> String:
	if current == "":
		return ""
	var p: Dictionary = PROJECTS[current]
	if not found:
		var article := "an" if p.item[0] in "aeiou" else "a"
		return "Look for %s %s %s." % [article, p.item, p.where]
	if not decided:
		return "Show the %s to %s at market%s." % [p.item, p.who.capitalize(), " tomorrow" if found == day else ""]
	if decided == day:
		return "%s will have everything ready tomorrow %s." % [p.who.capitalize(), p.site]
	match p.kind:
		"kite": return "Wave %s to launch the kite." % p.site
		"house": return "Wave at the new house %s to call its tenant." % p.site
		"light": return "After 8 pm, light the lamps %s." % p.site
		"chime": return "Play the chimes %s." % p.site
	return "Sow %s %s." % [p.options[choice].to_lower(), p.site]


func point() -> Vector2:
	return PROJECTS[current].end if decided else PROJECTS[current].start


func action(day: int, hour: float) -> String:
	if current == "" or (found and (not decided or day <= decided)):
		return ""
	var p: Dictionary = PROJECTS[current]
	if not found:
		return "Examine the " + p.item
	match p.kind:
		"light": return "Light the path" if hour >= Market.FIREFLY_HOUR else ""
		"chime": return "Play the chimes"
		"flowers": return "Scatter the seeds"
	return "Wave"


func token(option := -1) -> String:
	return "project/%s/%d/%d" % [current, found, option]


func _change(line: String) -> Dictionary:
	return {"project": snapshot(), "find": "project", "discovery": line}


func act(request: String, feet: Vector2, map: MapData, day: int, hour: float) -> Dictionary:
	if current == "":
		return {}
	var p: Dictionary = PROJECTS[current]
	if busy(p.who, day) and NeighborDay.can_meet(p.who, feet, map):
		for i in 2:
			if request == token(i):
				choice = i
				decided = day
				return _change("I'll have it ready tomorrow. Look %s." % p.site)
	var verb := action(day, hour)
	if verb == "" or request != ("wave" if verb == "Wave" else token()) or feet.distance_to(point()) > REACH:
		return {}
	if not found:
		found = day
		return _change(clue(day))
	completed[current] = choice
	var line: String = {
		"flowers": "The first petals open. Come tell %s." % p.who.capitalize(),
		"light": "The path home glows. The lamps will wake at dusk.",
		"kite": "A gust catches the silk. Look up!",
		"house": "A tiny face peeks out of the doorway.",
		"chime": "The breeze plays your tune."
	}[p.kind]
	var selected := choice
	last_day = day
	current = ""
	found = 0
	decided = 0
	choice = -1
	var patch := _change(line)
	patch.finished = p.who
	if p.kind == "chime":
		patch.wind_song = selected
		patch.instrument = p.end
	return patch
