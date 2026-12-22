# Garden Game

A cozy first-person gardening game for one to four garden gnomes, made with Godot 4.8. Plants
will follow real biology, scaled so that a season lasts 28 days.

The game is being built in stages. So far you can walk around Cottage Hollow, tend one garden
bed with five kinds of plants through four seasons of weather, and invite up to three friends on your
network.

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
| C | Calendar and three-day forecast |
| E | Go to bed, at the cottage door |
| G | Wave |
| T | Let an hour pass (host only, a preview control) |
| Esc | Menu |

Dig a patch, rake it with the hoe, plant with the trowel, water it, and sleep. The day ends
when everyone is in bed, or at midnight.

Each day has its own weather. Rain waters the bed, heat dries it, and frost nips tender plants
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
| `src/garden` | Plant, soil and weather rules, saving, the words on cards, and generated plant models |
| `data/plants.json` | Growing facts for each plant, with real days to harvest |
| `src/net` | `Session`, the only place that sends or receives network messages |
| `src/world` | The map, grass, trees, sky, seasons and weather effects |
| `src/player` | Gnome movement and model, tools and aiming |
| `src/ui` | Menus and on-screen text |
| `shaders` | Cartoon lighting, grass, water, sky, plants, soil |

The host owns the garden. Guests send requests, the host checks them, and everyone sees the
result. Playing alone is the same thing with no guests, so new features need only one path.
Walking is the exception: each player moves their own gnome, and the host checks and passes
on where it is.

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
