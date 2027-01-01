#!/usr/bin/env bash
# Runs every automated test. Needs Godot 4.8 as "godot", or set GODOT to its path.
set -uo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"
LOGS="$(mktemp -d)"
trap 'rm -rf "$LOGS"' EXIT

# Godot only knows new scripts by name after an import.
if ! timeout 120 "$GODOT" --headless --path . --import > "$LOGS/import" 2>&1; then
	cat "$LOGS/import"
	exit 1
fi

declare -A jobs
failed=0
launch() {
	local name="$1"
	shift
	local seconds=150
	# The gallery builds every exhibit and can take several minutes on a cold cache.
	if [[ "$name" == gallery ]]; then seconds=360; fi
	timeout "$seconds" "$GODOT" --headless --path . "$@" > "$LOGS/$name" 2>&1 &
	jobs[$name]=$!
}

# Waits for everything launched so far and prints how it went.
finish() {
	local name result
	for name in "${!jobs[@]}"; do
		result=0
		wait "${jobs[$name]}" || result=$?
		# A script error does not change Godot's exit code, so look for one too.
		if [ "$result" -ne 0 ] || grep -q "SCRIPT ERROR" "$LOGS/$name"; then
			failed=1
			echo "--- $name failed (exit $result)"
			grep -vE "leaked|^ *at: |^$" "$LOGS/$name"
		else
			echo "$name passed: $(grep -E 'checks|: ok' "$LOGS/$name")"
		fi
	done
	jobs=()
}

launch unit res://tests/unit_tests.tscn
launch polish res://tests/polish_tests.tscn
launch garden res://tests/garden_tests.tscn
launch album res://tests/album_tests.tscn
launch release res://tests/release_tests.tscn
launch discoveries res://tests/discovery_tests.tscn
launch daily res://tests/daily_tests.tscn
launch species res://tests/species_tests.tscn
launch weather res://tests/species_tests.tscn -- weather
launch places res://tests/place_tests.tscn
launch village res://tests/village_tests.tscn
launch gallery res://tests/gallery_tests.tscn
launch devnotes res://tests/devnotes_tests.tscn
launch devconsole res://tests/devconsole_tests.tscn
launch sets --fixed-fps 60 res://tests/sets_tests.tscn
launch zen --fixed-fps 60 res://tests/zen_tests.tscn
launch junior --fixed-fps 60 res://tests/junior_tests.tscn
finish

# Long ones, in parts. All at once with those above they would run out of time.
launch fauna-models res://tests/fauna_tests.tscn -- models
for place in hollow prairie mossy seaside alpine lagoon; do
	launch "fauna-$place" res://tests/fauna_tests.tscn -- "garden=$place"
done
for part in nose pets pebble hazel puddle; do
	launch "friends-$part" --fixed-fps 60 res://tests/friends_tests.tscn -- "$part"
done
finish

# Four players in real time need the processor to themselves.
launch coop-host res://tests/coop_peer.tscn -- role=host slot=0
for slot in 1 2 3; do
	launch "coop-guest-$slot" res://tests/coop_peer.tscn -- role=guest "slot=$slot"
done
launch coop-extra res://tests/coop_peer.tscn -- role=extra
finish

# These keep a processor busy each, so they wait until the co-op players are done.
for place in hollow prairie mossy; do
	launch "walk-$place" res://tests/place_tests.tscn -- walk "$place"
done
finish
for place in seaside alpine lagoon; do
	launch "walk-$place" res://tests/place_tests.tscn -- walk "$place"
done
finish
for place in prairie mossy seaside alpine lagoon; do
	launch "weather-$place" res://tests/species_tests.tscn -- weather "garden=$place"
done
finish
exit "$failed"
