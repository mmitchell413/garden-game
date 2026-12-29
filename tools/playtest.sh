#!/usr/bin/env bash
# Plays the game from a list of steps and saves screenshots.
#
#   tools/playtest.sh OUTPUT_FOLDER "step" "step" ...
#
# Steps:
#   click TEXT          press the button with this text (swatches in the wardrobe: "Wide blue hat", "Sky top")
#   buttons             list the buttons on screen
#   type TEXT           type into the focused text box
#   key ACTION          tap a key: jump, wave, pass_hour, pause, tool_1 to tool_9, right_tool,
#                       next_seed, interact, menu, calendar, inventory, journal, places, build, move_piece, take_back
#   aim X Y             look at a spot in the first bed, X from 0 to 6 and Y from 0 to 3, such as
#                       2.35 1.6
#   plant SPECIES X Y SHARE  put a plant in the first bed for a picture, this share of the way to
#                       its harvest, such as "plant tomato 3 1.5 0.6". A variety goes by its
#                       packet, such as "plant saved:red_velvet 3 1.5 1". A share of 2 leaves
#                       it unpicked past its best, when a cabbage flowers
#   square X Y          look at square X (0 to 17), Y (0 to 11) of the lawn, for building. The
#                       first bed covers squares 6 to 11 across and 2 to 4 down. After "key
#                       build", wait a second for the view to rise.
#   build PIECE X Y X Y  build a bed or a path at once, from one square of the lawn to another
#   drag X Y X Y        press at one square of the lawn, look to another and let go
#   use [SECONDS]       click, or hold the button, with the tool in hand
#   tend X Y X Y ...    walk to each of these spots in turn and click it
#   hold ACTION SECONDS hold a key: move_forward, move_back, move_left, move_right, skip_along
#   look RIGHT UP       turn the view by degrees with the mouse
#   face X Y Z          look directly at a world position
#   sit PIECE           sit down on the first piece of this kind
#   play PIECE [CHOICE] use the first toy or instrument of this kind, such as "play log_drum 2"
#   piece PIECE KEY VALUE [all]  change what is remembered about the first piece of this kind, such as
#                       "piece topiary_hare since -60" for a hedge that is 60 nights old
#   view X Y Z X Y Z [FOV]  take pictures from the first point towards the second from now on, without
#                       the screen or a gnome that does not sit. In the cottage, both count from the middle of its floor
#   neighbor NAME       print where bramble, pip, burdock or wren is now, and look at them from the front
#   evening SEASON [HOUR] the festival evening of spring, summer, autumn or winter, just after the bell
#   letter ID           stand at the mailbox with this letter in it, such as "letter teasel_2"
#   signal [SMM]        stand at Wren's wind wheels by the bell. The flag says this: S for sun, M for moon
#   ground X Z          look at the ground at this place
#   zen [POSE]          look at Zen the cat, first in this pose: stand, sit, lie, sleep, stretch or groom
#   junior [POSE]       the same for Junior the dog: stand, sit, lie, sleep, stretch, sniff, bow, shake or belly
#   friends STEP        make friends with Zen and Junior, from 1 to 5; both help from 3 on
#   walk_to X Z         walk in a straight line; says so if something is in the way
#   stand X Z           be at this place at once, without walking there
#   room X Z            be in the cottage, this far from the middle of its floor
#   choose PIECE        while building, take up this kind of piece, such as "choose bench"
#   fence X Z X Z       while building, press at one place, look to another and let go
#   decorate PIECE X Z TURN UP  put a decoration down at once, turned by degrees and raised, such as
#                       "decorate flower_vase/tulip 3 14 0 0.7" on a table. "furnish" does it in
#                       the cottage. Says so if it cannot stand there.
#   alone               ask the companions to stay away, for a picture
#   paper NAME [WALL]   hang a wallpaper from data/wallpapers.json in the cottage: on every wall, or on
#                       the one by the bed (0), the left one (1), the door's (2) or the right one (3)
#   brew [PAINT ...]    brew every paint, or only these, such as "brew paint_red"
#   paint PIECE PAINT [all]  paint the first unpainted piece of this kind, or its whole fence
#   open GROUND         open the gate to a part of this garden, such as "open wood"
#   roamers             print the animals that wander here today, and where they are
#   roamer KIND STEPS [DOING]  stand near one of them, such as "roamer rabbit 4", and look at it. Moves
#                       the clock on until it does something: rest, walk, fly, hop, climb, or an
#                       act of its own such as "dig"
#   nodes               print today's resource nodes
#   node KIND           stand beside today's first node of a kind: wood, stone, clay, willow, pinecone
#   luck SHARE          how lucky the next picking of every plant is in size, from 0 to 1
#   materials N         put N of each material in the inventory
#   trophies N          put N wild finds in the journal, and a record pumpkin
#   wait SECONDS        let the game run
#   hour HOUR           jump forward to this time of day, such as 19.5
#   day NUMBER          jump to this day, counted from Spring 1 of Year 1 (Summer 1 is 29)
#   find WEATHER        jump to the next day with this weather: Sunny, Cloudy, Foggy, Drizzle,
#                       Rain, Storm, Windy, Hail, Snow or Heatwave
#   switch_away         act as if the player went to another window, which pauses the game
#   shot NAME           save NAME.jpg
#   state               print position, date, time and players
#   forecast_seed N     use a repeatable forecast on the first solo day
#   outing              print the current discovery and its progress
#   coins NUMBER        put this many coins in the purse
#   travel GARDEN       open and visit prairie, mossy, seaside, alpine, lagoon or hollow
#   go_to_find          stand in front of today's find, outside Cottage Hollow
#   --unattended        resume after desktop focus loss during long capture runs
#
# The garden is saved in OUTPUT_FOLDER, so a second run there carries on from the first.
#
# Example:
#   tools/playtest.sh /tmp/shots "click Start gardening" "walk_to 0 -11" "shot gate" "state"
#
# Needs Godot 4.8 as "godot" (or set GODOT). Without a screen it also needs Xvfb.
# Options for the game work too: put "--join=127.0.0.1" before the steps to visit a second copy.
# Set SIZE to try another window size, such as SIZE=1280x720.
set -euo pipefail
if [ $# -lt 2 ]; then
	sed -n '2,/^set /p' "$0" | sed '$d; s/^# \{0,1\}//'
	exit 1
fi
FOLDER="$(mkdir -p "$1" && cd "$1" && pwd)"
shift
cd "$(dirname "$0")/.."
SIZE="${SIZE:-1280x720}"

if [ -z "${DISPLAY:-}" ]; then
	exec {display_fd}<> <(:)
	Xvfb -displayfd "$display_fd" -screen 0 "${SIZE}x24" > /dev/null 2>&1 &
	trap 'kill %1 2> /dev/null' EXIT
	read -r -u "$display_fd" number
	export DISPLAY=":$number"
fi
# A fresh checkout has to be imported once.
[ -d .godot/imported ] || "${GODOT:-godot}" --headless --path . --import > /dev/null 2>&1
# Keep the reviewer's settings apart from the player's own.
export XDG_DATA_HOME="$FOLDER/user-data"
"${GODOT:-godot}" --path . --resolution "$SIZE" --fixed-fps 60 --audio-driver Dummy \
	res://tools/playtest.tscn -- "out=$FOLDER" "$@" 2>&1 |
	grep -vE "^$|^Godot Engine|^OpenGL API|V-Sync|set_use_vsync|ObjectDB|at: cleanup" || true
