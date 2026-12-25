# Developer notes, the live log and the dev bridge

Tools for Matt and Claude while the game is being made, modeled on the ones in From Nothing,
Empire. They exist only when the game runs from the project, in the editor or with
`godot --path .`. `tools/` is left out of every release.

## F1: send a note

F1 takes a picture of the game and opens a window. A garden you play alone stands still behind it.
With friends it goes on. Write one line for each thing that is wrong or should change, and choose
**Add another issue** for more. Enter or **Send** saves the note, and Esc cancels. It works in the
garden, on any page, on the main menu and in the developer gallery.

Choose **Draw on the picture**, or click it, to draw arrows, circles, boxes, freehand lines and
labels. Ctrl+Z takes back the last one. **Problem (red)** marks what is wrong, **Sketch it
(green)** shows what it should look like, and **Blank canvas** gives a clean page to sketch on.
Pick the number of the issue at the bottom before drawing. Esc goes back to the note.

A note is `.devnotes/<time>.json` and these files beside it:

| File | What it holds |
| --- | --- |
| `<time>.png` | The frame, without the window |
| `<time>_marked.png` | The frame with your marks, and a strip of text below it |
| `<time>_debug.png` | Names on buttons, plants, pieces and places, and the mouse |
| `<time>_sketch.png`, `_sketch_blank.png` | The green lines alone |
| `<time>_garden.save` | The garden at that moment, to try it again |

The JSON has each issue's words and status, and what its marks point at: the button and its script,
the plant with its stage and needs, and the model, script and square of the lawn under the mark. It
also has the date, weather, position, open pages, a few settings, the commit, and the last minute
of the live log.

`.devnotes/` is in `.gitignore`. Pictures and logs can show friends' names or an invite code, so
notes stay out of the repository.

Ask Claude to work through your notes, or type `/devnotes` in Claude Code. From the command line:

```
python tools/devnotes.py list          # what is waiting
python tools/devnotes.py show <id>
python tools/devnotes.py set <id> <issue> processed --summary "..." --commit <hash>
python tools/devnotes.py follow        # errors and warnings, as they happen
```

An issue is `new`, `processed`, `needs_info` (Claude has a question) or `failed`.

## The live log

`.devnotes/logs/<start>_<pid>.jsonl` gets one JSON object a line as things happen: printed text,
warnings and errors with their script and line, the signals of `Session`, scene changes, and presses
of keys and buttons. Text typed into fields is left out. The last eight files are kept.

## The dev bridge and its tools

A running game listens on 127.0.0.1 only, on a random port, and writes the port and a token to
`.devnotes/bridge/<pid>.json`. It drops any line without the token. `tools/devmcp.py` is an MCP
server that uses it. `.mcp.json` registers it as `devbridge`. Claude Code asks you to approve it
once, and it appears in sessions you start after that.

| Tool | What it does |
| --- | --- |
| `game` | Starts, stops and lists copies of the game, and opens the garden of a note |
| `state` | Exact answers: game, player, garden, windows, settings, perf, ui, things, what a pixel shows, or only what changed |
| `act` | Does a whole list of steps in one call, with waits and checks, and gives one summary |
| `screenshot` | The frame 960 pixels wide, or a sharp crop of one part |
| `log` | The live log, filtered |

State costs far less to read than a picture and is exact. Pictures are for overlap, clipping, art
and "this looks wrong".

**Claude only plays the copy it starts itself.** That copy has its own user folder in
`.devnotes/sandbox/`, with its own garden and settings, makes no sound and leaves your mouse alone.
The game refuses to be played anywhere else. The game you run can only be watched.

Without MCP, the same tools work from the command line:

```
python tools/devmcp.py call game '{"action": "start", "load_note": "<id>"}'
python tools/devmcp.py call act @steps.json
```

The steps of `act` are listed at the top of `tools/devnotes/actor.gd`. A `do` step takes any step of
`tools/playtest.sh`, such as `walk_to 0 -11` or `day 29`, and both use `tools/play_steps.gd`.

The copy runs at a fixed step of a sixtieth of a second, so it plays the same on a slow computer.
Without a graphics card it draws only when a picture is wanted. A fast screen can run it faster than
real time, so do not judge speed or frame rate in it.

## Where things are

| File in `tools/devnotes` | What it does |
| --- | --- |
| `devnotes.gd` | F1, the pause, and starting the rest |
| `note_window.gd`, `markup_view.gd`, `marks.gd`, `render.gd` | The window, the drawing and the pictures |
| `probe.gd` | Reads the game into plain data. Add new things worth reporting here |
| `pick.gd` | Which model a pixel shows |
| `live_log.gd`, `bridge.gd`, `actor.gd` | The log, the port, and playing |

`tests/devnotes_tests.tscn` checks all of it and is part of `tests/run.sh`.
