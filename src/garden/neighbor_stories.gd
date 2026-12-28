extends RefCounted
## Each neighbor contributes one part of the same garden.
enum { INTRO, SEARCH, RETURN, RESTORED }
const REACH := 2.45
const TALES := {
	"bramble": {
		"title": "The last cup",
		"opening": "Mum kept a seat for the last grower back from market. Even on days we sold nothing, there was tea. I packed her bench away when the garden closed.",
		"clue": "Would you look beside the wheelbarrow near the cottage? I left her blue cup there the day I carried the bench home.",
		"item": "blue teacup", "action": "Lift the cup",
		"find_text": "A tiny chair is painted under the cup.",
		"returning": "That chair was my mark! Mum let me paint the china. Shall we put her bench back where anyone can sit?",
		"finish": "The tea bench is back. I sat there this morning with a stranger. By the second cup we were swapping recipes."
	},
	"pip": {
		"title": "A thimbleful of spring",
		"opening": "My first garden fit inside a thimble. Gran said that was plenty of room for the beginning of a meadow.",
		"clue": "Follow the pond path. Look among the grass a few steps before the water for Gran's brass thimble.",
		"item": "brass thimble", "action": "Shake out the seeds",
		"find_text": "Six striped seeds tumble into your palm.",
		"returning": "Those stripes! Gran's lost border flowers. I was going to keep the last seeds in a drawer. What if we sow them all?",
		"finish": "The flower beds are full again. I counted six colors, then a bee flew past wearing a seventh."
	},
	"burdock": {
		"title": "A gate for two",
		"opening": "Built the old entrance too narrow. My brother and I could never walk through it side by side. He used to let me go first.",
		"clue": "My brother left a spool of red measuring thread beside the Mole Road door. Bring me the thread and I'll try again.",
		"item": "red spool", "action": "Unwind the thread",
		"find_text": "Two knots mark the width of two hats.",
		"returning": "He measured us both. Kept the knots all these years. Shall I set the posts that far apart?",
		"finish": "The rose arch is up. We went through together. Didn't even brush hats."
	},
	"wren": {
		"title": "The wind has a color",
		"opening": "My youngest pupil asked what color the wind was. I gave her a lecture on air pressure. She gave me a pinwheel.",
		"clue": "It blew down beside the market sign just outside the garden gate. Follow the path toward the stalls and look for bright sails.",
		"item": "painted pinwheel", "action": "Spin the sails",
		"find_text": "The colors blend into a little sun.",
		"returning": "There it is! Better than any lecture. Shall we plant a pair of these where the children can watch the breeze?",
		"finish": "The wind wheels are turning. Today the wind is mostly apricot, with a little blue around the edges."
	},
}


static func restored(stages: Dictionary) -> int:
	return stages.values().count(RESTORED)


static func advance(market: Market, who: String, expected: int, feet: Vector2, map: MapData) -> Dictionary:
	if not TALES.has(who) or expected != market.stories.get(who, INTRO) or expected >= RESTORED:
		return {}
	if expected == SEARCH:
		if feet.distance_to(map.keepsakes[who]) > REACH:
			return {}
	elif feet.distance_to(map.stalls[who]) > MapData.TALK_DISTANCE + 0.35 and not NeighborDay.can_meet(who, feet, map):
		return {}
	market.stories[who] = expected + 1
	return {"market": market.to_dictionary(), "story": who, "chapter": expected + 1}
