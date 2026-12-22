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
launch() {
	local name="$1"
	shift
	timeout 70 "$GODOT" --headless --path . "$@" > "$LOGS/$name" 2>&1 &
	jobs[$name]=$!
}

launch unit res://tests/unit_tests.tscn
launch garden res://tests/garden_tests.tscn
launch species res://tests/species_tests.tscn
launch weather res://tests/species_tests.tscn -- weather
launch places res://tests/place_tests.tscn
launch walks res://tests/place_tests.tscn -- walk
launch coop-host res://tests/coop_peer.tscn -- role=host slot=0
for slot in 1 2 3; do
	launch "coop-guest-$slot" res://tests/coop_peer.tscn -- role=guest "slot=$slot"
done
launch coop-extra res://tests/coop_peer.tscn -- role=extra

failed=0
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
exit "$failed"
