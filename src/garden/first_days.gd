extends RefCounted
## Cottage Hollow's introductions. The date determines the invitation, so a
## second visit to a saved morning always shows the same find.
const PLANTER := Vector2(0.95, 14.3)
const POT := Vector2(-14.95, -19.45)
const PACKET := Vector2(-4.35, -12.35)
const ROUTE := [Vector2(-11.65, -16.15), Vector2(-9.3, -14.65), Vector2(-6.8, -13.75), Vector2(-3.65, -13.35)]
const REACH := 2.5
const KIT := Vector2(7.75, -17.6)
const SITES := {"cottage": Vector2(-15.6, -15.1), "pond": Vector2(17.8, 1.4)}
const TOASTS := ["friends", "garden"]
const ACTIONS := {
	"kit": "Read Burdock's note and take the perch",
	"cottage": "Fit the perch by the cottage",
	"pond": "Fit the perch by the pond",
	"call": "Call Clover to the perch",
	"pull": "Pull two radishes",
	"lead": "Clover, show me!",
	"lift": "Lift the leaves",
	"cut": "Snip the cress",
}

var enabled := true
var pulled := false
var found := false
var pot := false
var cut := false
var shared := false
var splash := false
var kit := false
var perch := ""
var toast := ""
var offering := ""

func snapshot() -> Dictionary:
	return {"enabled": enabled, "pulled": pulled, "found": found, "pot": pot, "cut": cut, "shared": shared,
		"splash": splash, "kit": kit, "perch": perch, "toast": toast, "offering": offering}


func restore(raw: Variant, day: int) -> void:
	if not raw is Dictionary:
		enabled = day <= 7
		return
	enabled = is_same(raw.get("enabled"), true)
	pulled = is_same(raw.get("pulled"), true)
	found = is_same(raw.get("found"), true)
	pot = is_same(raw.get("pot"), true)
	cut = is_same(raw.get("cut"), true)
	shared = cut and is_same(raw.get("shared"), true)
	splash = is_same(raw.get("splash"), true)
	kit = is_same(raw.get("kit"), true)
	perch = raw.perch if kit and raw.get("perch") in SITES else ""
	toast = raw.toast if raw.get("toast") in TOASTS else ""
	offering = raw.offering if raw.get("offering") is String and Species.find(raw.offering) != null else ""


func has_pot(day: int) -> bool:
	return pot or day >= 2


func clue(day: int, stops := 0) -> String:
	if not enabled:
		return ""
	match day:
		1:
			if not pulled:
				return "Two red tops peek out of a planter just past the far gate."
			if not pot:
				return "Follow the market path. Bramble has a little pot for you."
			return "Look for your cress by the cottage door. It sprouts tomorrow."
		2:
			return "Cress is sprouting by the cottage." if found else "Blue feather! Check the leaves between mailbox and gate."
		3:
			if not cut:
				return "Take the shears to the cress pot beside the cottage door."
			return "Bramble saved you a sandwich." if shared else "Bramble has fresh bread. Bring the cress to his stall if you like."
		4:
			return "Bubbles inside a ring mean you can fish. Every catch swims free." if splash else "Ripples by the reeds! Follow the path past the Mole Road to the pond."
		5:
			if stops == GardenCalendar.ALL_STOPS:
				return "Your blossom bunny is in Build under Decor. Where will it live?"
			var left: Array[String] = []
			for i in GardenCalendar.STOPS.size():
				if (stops & (1 << i)) == 0:
					left.append(GardenCalendar.STOPS[i])
			return "Red flower flags to find near the " + ", ".join(left) + "."
		6:
			if not kit:
				return "Burdock left a bundle to the right of the round Mole Road door."
			if perch == "":
				return "Choose a blue stake by the cottage or pond. Walk up to preview Clover's view."
			return "Clover's perch is by the %s. Visit the other blue stake to move it for free." % perch
		7:
			if toast == "":
				return "Tea at Bramble's stall. Bring a spare crop or just yourself."
			return "Look for the blue bow on the picnic stump." if toast == "friends" else "Look for the daisy on the picnic stump."
	return ""


func stall_action(day: int) -> String:
	if enabled and not has_pot(day):
		return "pot"
	if enabled and cut and not shared:
		return "share"
	return ""


func nearby(day: int, feet: Vector2, can_lead: bool) -> String:
	if not enabled and day < 6:
		return ""
	if enabled and not pulled and feet.distance_to(PLANTER) <= REACH:
		return "pull"
	if day == 2 and not found:
		if feet.distance_to(PACKET) <= REACH:
			return "lift"
		if can_lead and feet.distance_to(ROUTE[0]) <= REACH:
			return "lead"
	if enabled and day >= 3 and not cut and feet.distance_to(POT) <= REACH:
		return "cut"
	if day >= 6:
		if not kit and feet.distance_to(KIT) <= REACH:
			return "kit"
		if kit:
			for site: String in SITES:
				if feet.distance_to(SITES[site]) <= REACH:
					return "call" if site == perch else site
	return ""


func spot(action: String) -> Vector2:
	match action:
		"kit": return KIT
		"cottage", "pond": return SITES[action]
		"call": return SITES.get(perch, Vector2.INF)
		"pull": return PLANTER
		"lead": return ROUTE[0]
		"lift": return PACKET
		"cut": return POT
	return Vector2.INF


## Called on the host. Only an eligible action at the right landmark can pay out.
func take(action: String, day: int, feet: Vector2, market: Market, shears: bool) -> Dictionary:
	var message := ""
	if action in ["pot", "share"]:
		if action != stall_action(day) or not NeighborDay.can_meet("bramble", feet, Place.here.map()):
			return {}
	elif action != nearby(day, feet, false):
		return {}
	match action:
		"kit":
			kit = true
			message = "“Try the blue stakes by the cottage and pond. Pick the view she'd love.” — Burdock"
		"cottage", "pond":
			perch = action
			message = "A seat by the %s! Call Clover back here any time." % perch
		"call":
			return {"find": "call", "discovery": "Here comes Clover!"}
		"pull":
			pulled = true
			market.add_produce("radish", 2, 1.0)
			message = "Two radishes in the basket! Follow the path to Bramble."
		"pot":
			pot = true
			message = "Bramble set a cress pot by your cottage door."
		"lift":
			found = true
			market.seeds["pansy"] = market.seeds.get("pansy", 0) + 1
			message = "A tiny packet under the leaves! One pansy seed saved."
		"cut":
			if not shears:
				return {}
			cut = true
			message = "A fresh cutting! Bramble's making sandwiches at the market."
		"share":
			shared = true
			message = "A sprig for each sandwich. Bramble saved you a seat!"
		_:
			return {}
	return {"first_days": snapshot(), "market": market.to_dictionary(), "discovery": message, "find": action}


func watch_pond(day: int, feet: Vector2, map: MapData) -> Dictionary:
	if not enabled or day != 4 or splash or feet.distance_to(map.fishing_bank) > MapData.FISH_REACH:
		return {}
	splash = true
	return {"first_days": snapshot(), "find": "splash"}


func memory() -> String:
	if shared:
		return "That first cress you cut gave my sandwiches a proper bite."
	if perch != "":
		return "I saw Clover on her new seat by the %s. Best view in the Hollow." % perch
	if splash:
		return "I heard you saw a petal dace leap. Some folks wait all spring!"
	if found:
		return "One pansy seed tucked under the leaves. Clover knew you'd spot it."
	if pulled:
		return "Those two radishes at the gate were waiting for you."
	return "I remember the morning you moved in. The Hollow feels warmer with you here."


func tea(action: String, day: int, feet: Vector2, market: Market, may_trade: bool) -> Dictionary:
	if day < 7 or toast != "" or not NeighborDay.can_meet("bramble", feet, Place.here.map()):
		return {}
	var message := ""
	if action.begins_with("bring/"):
		var crop := action.trim_prefix("bring/")
		if not may_trade or offering != "" or not market.share_spare(crop):
			return {}
		offering = crop
		message = "One %s for the table. Now, who shall we toast?" % Species.find(crop).item
	elif action in TOASTS:
		toast = action
		message = "To friends! A blue bow for the picnic table." if toast == "friends" else "To the garden! A daisy for the picnic table."
	else:
		return {}
	return {"first_days": snapshot(), "market": market.to_dictionary(), "find": action, "discovery": message}
