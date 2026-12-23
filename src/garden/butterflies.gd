extends RefCounted
## The cottage flowers host a different visitor each season.
const IDS := ["blue", "lemon", "rose", "peacock", "copper", "snow"]
const NAMES := ["Brook blue", "Lemon skipper", "Rose tip", "Jade peacock", "Maple copper", "Snow veil"]
const COLORS := ["59abde", "f4cd42", "ec7b90", "269d91", "ec7133", "c9dffc"]
const REACH := 2.35


static func species(path: int, day: int) -> int:
	return path - 1 if path > 0 else 2 + GardenCalendar.season_of(day)


static func flying(hour: float) -> bool:
	return hour >= 7.0 and hour < 18.0
