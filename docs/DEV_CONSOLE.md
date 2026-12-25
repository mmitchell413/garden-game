# Developer console

Cheats for testing. Press **`** (the key above Tab) in a garden to open it, and **`** or **Esc** to
close it. Like the [developer notes](DEV_NOTES.md), it exists only when the game runs from the
project, in the editor or with `godot --path .`. `tools/` is left out of every release.

The garden goes on behind the console, and your gnome stands still. **Tab** completes commands and
names, or lists what fits. **Up** and **Down** bring back earlier lines.

| Command | What it does |
| --- | --- |
| `give coins 500` | Adds coins. A number below 0 takes away |
| `give compost 10`, `give wood 20`, `give materials 50` | Compost, one material, or every material |
| `give radish 10`, `give seeds 5` | Seeds of one plant, or of all 100, locked or not |
| `give crop radish 10` | Produce in the basket, at its best |
| `give bench 2`, `give decorations 1` | Crafted decorations, waiting in the inventory |
| `unlock all` | Everything below |
| `unlock regions` | Every garden and every gate in them |
| `unlock prairie`, `unlock prairie/creek` | One garden, or one gate |
| `unlock plants`, `unlock tools`, `unlock plans` | The seed stall, the best tools and the almanac, and decorations that have to be earned |
| `go lagoon` | Travels there now, and unlocks it if need be |
| `sleep`, `sleep 10` | Passes nights, with growth, weather and mail |
| `date summer 5` | Jumps ahead to the next such date. Nothing grows on the way |
| `time 18:30`, `time 9pm` | Changes the hour, earlier or later on the same day |
| `weather rain` | Gives today this weather, if the season has it |
| `grow`, `water` | Makes every plant here ready, or waters and feeds all the soil |
| `list gates` | Names of gardens, gates, plants, materials, decorations or weather |
| `help`, `clear` | The commands, and an empty window |

`coins 500`, `compost 10`, `seeds 5` and `materials 50` work without `give`. Without a number, you
get 1,000 coins or 10 of anything else.

Good to know:

- **It changes your saved garden.** There is no undo.
- Only the host can use it. Friends see what changes, but `weather` works only while you are alone.
- `unlock plants` marks some plants as grown in the journal, because that is what puts others in
  stock. It can earn ribbons too. `give seeds` leaves the journal alone.
- `weather` picks a new forecast for the garden you are in.

## Where things are

`tools/devconsole/commands.gd` holds the commands, and `devconsole.gd` the window. To add a command,
give it a line in `HELP` and a branch in `run()`, and its choices for Tab in `endings()`.
`tests/devconsole_tests.tscn` checks all of it and is part of `tests/run.sh`.
