# Garden Game

A cozy first-person gardening game for one to four garden gnomes, made with Godot 4.8. Plants
will follow real biology, scaled so that a season lasts 28 days.

The game is being built in stages. Stage 1 is a place to stand: walk around Cottage Hollow,
watch the day go by, and invite up to three friends on your network.

## Play

Open the folder in [Godot 4.8](https://godotengine.org/download/archive/4.8-stable/) and press
F5.

| Key | Action |
| --- | --- |
| W A S D or arrows | Walk |
| Mouse | Look |
| Shift | Skip along |
| Space | Hop |
| G | Wave |
| T | Let an hour pass (host only, a preview control) |
| Esc | Menu |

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
| `src/net` | `Session`, the only place that sends or receives network messages |
| `src/world` | The map, grass, trees and sky |
| `src/player` | Gnome movement and model |
| `src/ui` | Menus and on-screen text |
| `shaders` | Cartoon lighting, grass, water, sky |

The host owns the garden. Guests send requests, the host checks them, and everyone sees the
result. Playing alone is the same thing with no guests, so new features need only one path.
Walking is the exception: each player moves their own gnome, and the host checks and passes
on where it is.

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
