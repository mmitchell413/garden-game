# Garden Game

A cozy first-person gardening game for one to four garden gnomes, made with Godot 4.8. Plants
follow real biology, scaled so that a season lasts 28 days.

The game is being built in stages. So far you can lay out a garden with beds, paths, sprinklers
and supports, tend a hundred kinds of plants through four seasons of weather, sell the harvest
to the neighbors at the market, and invite up to three friends on your network. From Cottage
Hollow, the Mole Road leads to five more gardens, each with a climate of its own.

## Play

Open the folder in [Godot 4.8](https://godotengine.org/download/archive/4.8-stable/) and press
F5.

| Key | Action |
| --- | --- |
| W A S D or arrows | Walk |
| Mouse | Look |
| Shift | Skip along |
| Space | Hop |
| Click | Use the tool in hand (hold to dig up a plant) |
| 1 to 6 or mouse wheel | Change tool |
| Q | Take the right tool for what you are looking at |
| R | Next seed packet, with the trowel in hand |
| B | Build: beds, paths, water, supports and covers |
| J | Journal of all hundred plants, and your seed box |
| C | Calendar and three-day forecast |
| E | Go to bed at the cottage door, talk at the market, or take the Mole Road at the round door |
| Y and N | Agree to a trip a friend suggests, or not yet |
| G | Wave |
| T | Let an hour pass (host only, a preview control) |
| Esc | Menu |

Dig a patch, rake it with the hoe, plant with the trowel, water it, and sleep. The day ends
when everyone is in bed, or at midnight.

Press B to plan the garden. The view rises, and the lawn shows its grid of squares.

| Key while building | Action |
| --- | --- |
| 1 to 5 | Beds, paths, water, supports or covers |
| R or mouse wheel | Next choice |
| Click, or click and drag | Place it, or fill an area |
| F | Move what you are looking at (R turns it, F or Esc leaves it where it was) |
| Hold X | Take it back (keep holding and sweep to clear a path or hose) |
| B or Esc | Finish |

Pieces cost coins from the shared purse, moving them is free, and taking one back returns all
that was paid. The last bed always stays. Moving a bed keeps its soil, plants, supports and cover, and clicking a bed with another kind of bed rebuilds it
around its plants. Sprinklers water nearby beds each morning once a hose
joins them to a tap. Peas need a trellis and tomatoes a stake or cage, or the wind bends them.
Friends can change only what they built during their visit, and the host can switch off
building, buying and selling for them in the pause menu.

The market is along the path beyond the far gate. Press E at a stall: Bramble buys crops, Pip
sells seeds, Burdock makes better tools and Wren watches the weather. Good care earns more, and
selling a lot of one crop lowers its price for a few days. Neighbors sometimes ask for a small
favor, with no deadline. Pip stocks more kinds of seed as you harvest more: common plants
come with crops picked, rare ones with different kinds grown, and exotic ones with rare kinds.

Some plants live as they do in real gardens. Bulbs need a cold winter underground, and fruit
bushes, herbs and trees sleep through winter and crop again every year. The shears also prune:
the plant's card says when, it gives more fruit or flowers, and skipping it does no harm. Finished plants dug
in make compost, which the hoe works into tired soil. Plants from hot countries need a heated
glasshouse over their bed, a lotus needs a pond, and shade plants like shade cloth in summer.

Each day has its own weather. Rain waters the beds, heat dries it, and frost nips tender plants
in early spring and from mid autumn. A hard frost ends them. The forecast is always right.

The garden is saved on the host's computer as `garden.save`, in Godot's user data folder for
the game. Starting a new garden keeps the old file beside it with the date added to its name.

To play together, one person chooses **Host up to three friends**. Their pause menu shows the
address that friends type in to visit. This works on a home network. The host's firewall may
ask to allow the game, which uses UDP port 24560.

To try co-op on one computer, start two copies:

```
godot --path . -- --host --name=Moss
godot --path . -- --join=127.0.0.1 --name=Fern
```

Add `--port=NUMBER` to both to use another port.

## How it fits together

| Folder | What is there |
| --- | --- |
| `src/core` | Rules with no graphics: calendar, clock, gnome profile, settings, palette |
| `src/garden` | Plant, soil, building and weather rules, saving, the words on cards, and generated plant models |
| `data/plants.json` | Growing facts for each plant, with real days to harvest |
| `data/plant_looks.json` | Shape, measurements and colors that `PlantForms` draws each plant from |
| `data/pieces.json` | Everything that can be built, and what it does for plants |
| `data/gardens.json` | Each garden: its climate, prices, land and what it is good for |
| `src/net` | `Session`, the only place that sends or receives network messages |
| `src/world` | The map, grass, trees, sky, seasons and weather effects |
| `src/player` | Gnome movement and model, tools, aiming and building |
| `src/ui` | Menus and on-screen text |
| `shaders` | Cartoon lighting, grass, water, sky, plants, soil |

The host owns the garden. Guests send requests, the host checks them, and everyone sees the
result. Playing alone is the same thing with no guests, so new features need only one path.
Walking is the exception: each player moves their own gnome, and the host checks and passes
on where it is.

The group is always in one garden together. The others are kept by the host, in the same save,
on the date they were left. Coins, seeds, the basket and tools are shared by all of them.

A garden's weather is worked out from one saved number, so every player's computer makes the
same days and only that number is shared. Shaders read the season and weather from the global
values under `[shader_globals]` in `project.godot`, which `WeatherView` keeps up to date.

The project uses Godot's Compatibility renderer, which runs on almost any computer. It mixes
light and color differently from Forward+, so switching would mean retuning the shaders and
the sky colors.

## Test and review

`tests/run.sh` runs every automated test, including a host, three guests and a fifth visitor
who gets turned away.

`tools/playtest.sh` plays the game from a list of steps and takes screenshots.

Two Claude Code agents in `.claude/agents` review each stage before it is merged:
`ux-reviewer` looks at screens, words and controls, and `player-tester` looks at fun, feel and
bugs.

## Credits

The Fredoka font is used under the SIL Open Font License, in
`assets/fonts/Fredoka-OFL.txt`.
