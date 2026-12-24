class_name GardenCalendar
extends RefCounted
## Turns a running day number into seasons and years.
##
## Day 1 is Spring 1 of Year 1. A season is 28 days, so a year is 112 days.
## Real growth times are scaled by the same ratio (see to_game_days).

enum Season { SPRING, SUMMER, AUTUMN, WINTER }

const DAYS_PER_SEASON := 28
const SEASONS_PER_YEAR := 4
const DAYS_PER_YEAR := DAYS_PER_SEASON * SEASONS_PER_YEAR
const REAL_DAYS_PER_YEAR := 365.0
const SEASON_NAMES: Array[String] = ["Spring", "Summer", "Autumn", "Winter"]


const FESTIVALS := ["Blossom Hop", "Sunwheel Fair", "Pumpkin Ramble", "Snowfolk Parade"]
const PRIZES := ["bloom_bunny", "sun_wheel", "pie_pumpkin", "snow_friend"]
const STOPS := ["cottage path", "Mole Road", "market green"]
const ALL_STOPS := 0b111
const FESTIVAL_START := 5
const FESTIVAL_END := 9


static func festival_open(day: int) -> bool:
	var date := day_of_season(day)
	return date >= FESTIVAL_START and date <= FESTIVAL_END


static func season_of(day: int) -> Season:
	return (floori((day - 1) / float(DAYS_PER_SEASON)) % SEASONS_PER_YEAR) as Season


static func season_name(day: int) -> String:
	return SEASON_NAMES[season_of(day)].to_lower()


## Some seasons in a few words, such as "Autumn and Winter" or "Spring to Autumn".
static func span(seasons: Array) -> String:
	if seasons.is_empty() or seasons.size() == SEASON_NAMES.size():
		return "All year"
	if seasons.size() == 3 and seasons == [Season.SPRING, Season.SUMMER, Season.AUTUMN]:
		return "Spring to Autumn"
	return " and ".join(PackedStringArray(seasons.map(func(season: int) -> String: return SEASON_NAMES[season])))


static func day_of_season(day: int) -> int:
	return (day - 1) % DAYS_PER_SEASON + 1


static func year_of(day: int) -> int:
	return floori((day - 1) / float(DAYS_PER_YEAR)) + 1


static func label(day: int) -> String:
	return "%s %d, Year %d" % [SEASON_NAMES[season_of(day)], day_of_season(day), year_of(day)]


## Converts a real growth time to game days. The first real year keeps the calendar's
## ratio, and each later year takes one season so slow plants stay reachable.
static func to_game_days(real_days: float) -> int:
	var first_year := minf(real_days, REAL_DAYS_PER_YEAR) / REAL_DAYS_PER_YEAR * DAYS_PER_YEAR
	var later_years := maxf(real_days - REAL_DAYS_PER_YEAR, 0.0) / REAL_DAYS_PER_YEAR * DAYS_PER_SEASON
	return maxi(1, roundi(first_year + later_years))
