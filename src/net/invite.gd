class_name Invite
extends RefCounted
## A short code that leads a friend to a garden over the internet. It holds the address, a
## number that changes each time the garden is opened, and a check against typing slips.

## Easy to read aloud: no I, L, O or U.
const LETTERS := "0123456789ABCDEFGHJKMNPQRSTVWXYZ"
const LETTER_BITS := 5
const GROUP := 4
const KEY_BITS := 22
const CHECK_BITS := 6
const LENGTH := 12
## A garden on another port needs a longer code.
const PORT_LETTERS := 4

var address := ""
var port := 0
var key := 0


static func new_key() -> int:
	return Crypto.new().generate_random_bytes(4).decode_u32(0) % ((1 << KEY_BITS) - 1) + 1


static func write(address_now: String, port_now: int, key_now: int) -> String:
	var number := 0
	for part in address_now.split("."):
		number = number << 8 | part.to_int()
	number = number << KEY_BITS | key_now
	var letters := _spell(number << CHECK_BITS | _check(number, port_now), LENGTH)
	if port_now != Session.DEFAULT_PORT:
		letters += _spell(port_now, PORT_LETTERS)
	var groups: Array[String] = []
	for i in range(0, letters.length(), GROUP):
		groups.append(letters.substr(i, GROUP))
	return "-".join(groups)


## Returns null when the text is not an invite code, or has a slip in it.
static func read(text: String) -> Invite:
	var letters := text.to_upper().replace("-", "").replace(" ", "").replace("O", "0").replace("I", "1").replace("L", "1")
	if not letters.length() in [LENGTH, LENGTH + PORT_LETTERS]:
		return null
	for letter in letters:
		if not LETTERS.contains(letter):
			return null
	var found := Invite.new()
	found.port = Session.DEFAULT_PORT if letters.length() == LENGTH else _number(letters.substr(LENGTH))
	var number := _number(letters.left(LENGTH))
	var check := number & (1 << CHECK_BITS) - 1
	number >>= CHECK_BITS
	if check != _check(number, found.port) or found.port > 65535:
		return null
	found.key = number & (1 << KEY_BITS) - 1
	number >>= KEY_BITS
	found.address = "%d.%d.%d.%d" % [number >> 24 & 255, number >> 16 & 255, number >> 8 & 255, number & 255]
	return found


## Whether the text was meant as a code rather than an address.
static func looks_like_code(text: String) -> bool:
	return not text.contains(".") and not text.contains(":") and text.replace("-", "").replace(" ", "").length() >= LENGTH - 2


## Addresses that only work inside a home, or inside an internet provider.
static func is_private(address_now: String) -> bool:
	var parts := address_now.split(".")
	if parts.size() != 4:
		return address_now == "::1" or address_now.begins_with("fe80:") or address_now.begins_with("fd")
	var first := parts[0].to_int()
	var second := parts[1].to_int()
	return first in [0, 10, 127] or (first == 192 and second == 168) or (first == 172 and second in range(16, 32)) \
		or (first == 169 and second == 254) or (first == 100 and second in range(64, 128))


static func _check(number: int, port_now: int) -> int:
	var sum := port_now % 61
	while number > 0:
		sum = (sum * 7 + number % 61) % 61
		number /= 61
	return sum


static func _spell(number: int, length: int) -> String:
	var letters := ""
	for i in length:
		letters = LETTERS[number & 31] + letters
		number >>= LETTER_BITS
	return letters


static func _number(letters: String) -> int:
	var number := 0
	for letter in letters:
		number = number << LETTER_BITS | LETTERS.find(letter)
	return number
