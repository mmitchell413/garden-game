class_name CropSize
extends RefCounted
## How big fruits and vegetables grow. Each picking has one size, for the biggest thing in it.
## Care decides how big it can get, and luck decides the rest. Flowers and herbs have no size.

enum Tier { NONE, BRONZE, SILVER, GOLD }

const TIER_NAMES: Array[String] = ["", "Bronze", "Silver", "Gold"]
## How far from the small end of its range to the big end a crop gets to for each tier. With
## good care about half of all pickings reach bronze, a quarter silver and a tenth gold.
const TIER_SHARES: Array[float] = [0.0, 0.6, 0.74, 0.88]
## What good care is worth. The rest is luck.
const CARE_SHARE := 0.55
## Average care at which a crop stays as small as luck allows, and at which care has done all
## it can. No weather suits a plant every day, so well tended ones average 0.65 to 0.95.
const POOR_CARE := 0.25
const GOOD_CARE := 0.75
## Above 1, so that very big ones are rare.
const LUCK_CURVE := 3.0
## Sizes below this are shown to a hundredth, and others to a tenth.
const FINE_BELOW := 3.0


## How far along its range a crop gets, from 0 to 1.
static func share_for(care: float, luck: float) -> float:
	var grown := clampf(inverse_lerp(POOR_CARE, GOOD_CARE, care), 0.0, 1.0)
	return CARE_SHARE * grown + (1.0 - CARE_SHARE) * pow(clampf(luck, 0.0, 1.0), LUCK_CURVE)


## A size in the unit of its species. It is rounded the way it is shown, so two crops that
## look equal are equal.
static func at(species: Species, share: float) -> float:
	return snappedf(species.smallest * pow(species.biggest / species.smallest, clampf(share, 0.0, 1.0)), _step(species))


## The least size that earns a tier.
static func least(species: Species, tier: Tier) -> float:
	return at(species, TIER_SHARES[tier])


static func tier_of(species: Species, size: float) -> Tier:
	if species.has_size():
		for tier: Tier in [Tier.GOLD, Tier.SILVER, Tier.BRONZE]:
			if size >= least(species, tier) - _step(species) * 0.5:
				return tier
	return Tier.NONE


## Such as "8.4 in" or "0.92 lb".
static func text(species: Species, size: float) -> String:
	return "%s %s" % [String.num(size, 2 if species.biggest < FINE_BELOW else 1), species.size_unit]


static func _step(species: Species) -> float:
	return 0.01 if species.biggest < FINE_BELOW else 0.1
