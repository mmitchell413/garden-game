#!/usr/bin/env python3
"""MCP server (stdio, standard library only) for the game's dev bridge.

Registered in .mcp.json. Tools: game, state, act, screenshot, log. "mine" is a
copy of the game this server starts in a sandbox user folder
(.devnotes/sandbox), which it can play; "user" is the game the person is
running from the project, which it can only watch. See docs/DEV_NOTES.md.

Without MCP, call a tool from the command line:
  python tools/devmcp.py call state '{"sections": ["player", "garden"]}'
Arguments can also come from a file: call act @steps.json
"""
import base64
import glob
import json
import os
import re
import shutil
import socket
import subprocess
import sys
import time
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import devnotes  # noqa: E402

ROOT = Path(__file__).resolve().parents[1]
NOTES = ROOT / ".devnotes"
SANDBOX = NOTES / "sandbox"
TIMEOUT = 300.0


class Fail(Exception):
    pass


# --- Finding and talking to a game -------------------------------------------

def instances():
    """Running games, newest first: the bridge files whose port answers."""
    out = []
    # From a worktree, the person's own game is still in the main checkout.
    folders = {NOTES, devnotes.notes_dir()}
    files = [path for folder in folders for path in (folder / "bridge").glob("*.json")]
    for path in sorted(files, key=lambda p: p.stat().st_mtime, reverse=True):
        try:
            info = json.loads(path.read_text(encoding="utf-8"))
            with socket.create_connection(("127.0.0.1", info["port"]), timeout=1.0):
                pass
        except (OSError, ValueError, KeyError):
            path.unlink(missing_ok=True)  # left by a game that has gone
            continue
        out.append(info)
    return out


def find(target):
    for info in instances():
        if bool(info.get("control")) == (target == "mine"):
            return info
    if target == "mine":
        raise Fail("your own game is not running: call game with action start")
    raise Fail("the person's game is not running (it has to be run from the project, not an export)")


def call(info, cmd, args=None):
    with socket.create_connection(("127.0.0.1", info["port"]), timeout=5.0) as s:
        s.settimeout(TIMEOUT)
        line = json.dumps({"token": info["token"], "id": 1, "cmd": cmd, "args": args or {}})
        s.sendall(line.encode() + b"\n")
        buf = b""
        while b"\n" not in buf:
            chunk = s.recv(65536)
            if not chunk:
                raise Fail("the game closed the connection")
            buf += chunk
    reply = json.loads(buf.split(b"\n")[0])
    if not reply.get("ok"):
        raise Fail(reply.get("error", "failed"))
    return reply.get("result")


# --- Starting a sandboxed game ------------------------------------------------

def godot_path():
    if os.path.isfile(os.environ.get("GODOT", "")):
        return os.environ["GODOT"]
    # The one the game was last run with. The game writes this.
    for folder in (NOTES, devnotes.notes_dir()):
        if (folder / "godot.json").exists():
            exe = json.loads((folder / "godot.json").read_text(encoding="utf-8")).get("godot", "")
            if os.path.isfile(exe):
                return exe
    wanted = re.search(r'config/features=PackedStringArray\("([\d.]+)"',
                       (ROOT / "project.godot").read_text(encoding="utf-8"))
    version = wanted.group(1) if wanted else ""
    found = glob.glob(str(Path.home() / "Downloads" / "**" / f"Godot_v{version}*win64*.exe"), recursive=True)
    found = [f for f in found if os.path.isfile(f) and "console" not in f.lower()]
    if found:
        return sorted(found)[-1]
    for name in ("godot", "godot4"):
        for folder in os.environ.get("PATH", "").split(os.pathsep):
            if Path(folder, name).is_file():
                return str(Path(folder, name))
    raise Fail('Godot not found: set GODOT, or write {"godot": "path"} to .devnotes/godot.json')


def virtual_screen(size):
    """A screen for a computer without one, such as a cloud container. The game ends it when it stops."""
    read, write = os.pipe()
    screen = subprocess.Popen(["Xvfb", "-displayfd", str(write), "-screen", "0", f"{size}x24"], pass_fds=[write],
                              stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    os.close(write)
    number = os.read(read, 16).decode().strip()
    os.close(read)
    (SANDBOX / "screen.pid").write_text(str(screen.pid))
    return f":{number}"


def end_virtual_screen():
    file = SANDBOX / "screen.pid"
    if file.exists():
        try:
            os.kill(int(file.read_text()), 15)
        except (OSError, ValueError):
            pass
        file.unlink()


def start(args):
    for info in instances():
        if info.get("control"):
            return {"already_running": info["pid"]}
    SANDBOX.mkdir(parents=True, exist_ok=True)
    env = dict(os.environ)
    # Godot puts user:// under these: saves, settings and logs stay in the sandbox.
    env["APPDATA"] = str(SANDBOX)
    env["XDG_DATA_HOME"] = str(SANDBOX)
    env["XDG_CONFIG_HOME"] = str(SANDBOX)
    godot = godot_path()
    size = args.get("resolution", "1600x900")
    # A fresh checkout has to be imported once, and Godot only knows a new class_name after an import.
    if args.get("import") or not (ROOT / ".godot" / "imported").is_dir():
        subprocess.run([godot, "--headless", "--path", str(ROOT), "--import"], env=env, stdout=subprocess.DEVNULL,
                       stderr=subprocess.DEVNULL, stdin=subprocess.DEVNULL, timeout=600)
    if sys.platform.startswith("linux") and not env.get("DISPLAY") and shutil.which("Xvfb"):
        env["DISPLAY"] = virtual_screen(size)
    # A fixed step makes a slow computer play the same as a fast one.
    cmd = [godot, "--path", str(ROOT), "--windowed", "--resolution", size, "--fixed-fps", "60",
           "--audio-driver", "Dummy", "--", "--devbridge-control", "--free-mouse"]
    log = open(SANDBOX / "game_stdout.log", "wb")
    proc = subprocess.Popen(cmd, env=env, stdout=log, stderr=subprocess.STDOUT, stdin=subprocess.DEVNULL)
    deadline = time.time() + float(args.get("timeout", 120))
    while time.time() < deadline:
        if proc.poll() is not None:
            raise Fail(f"the game exited with code {proc.returncode}; see {SANDBOX / 'game_stdout.log'}")
        for info in instances():
            if info.get("control"):
                return {"started": info["pid"], "log_file": info.get("log", "")}
        time.sleep(1.0)
    proc.kill()
    end_virtual_screen()
    raise Fail(f"the game did not open its bridge in time; see {SANDBOX / 'game_stdout.log'}")


def tool_game(a):
    action = a.get("action", "status")
    if action == "start":
        note = None
        if a.get("load_note"):
            path, note = devnotes.find(a["load_note"])
            state = note.get("state", {})
            if not note.get("save"):
                raise Fail(f"note {note['id']} was made outside a garden, so there is none to load")
            screen = state.get("game", {}).get("screen")
            if screen:
                a.setdefault("resolution", f"{screen[0]}x{screen[1]}")
        result = start(a)
        if note:
            steps = [{"load": str(path.parent / note["save"]), "settings": state.get("settings", {})}]
            player = state.get("player")
            if player:  # the garden's file does not say where the gnome was
                steps.append({"place": {k: player[k] for k in ("position", "yaw", "pitch", "tool")}})
            result["loaded"] = call(find("mine"), "act", {"steps": steps})
        return result
    if action == "stop":
        mine = find("mine")
        call(mine, "quit")
        deadline = time.time() + 30
        while any(i.get("control") for i in instances()):  # gone before the next start
            if time.time() > deadline:
                raise Fail("the game did not close")
            time.sleep(0.5)
        while Path(f"/proc/{mine['pid']}").exists() and time.time() < deadline:  # still putting things away
            time.sleep(0.2)
        end_virtual_screen()
        return {"stopped": True}
    return {"running": [{"pid": i["pid"], "who": "mine" if i.get("control") else "user",
                         "started": i.get("started"), "log_file": i.get("log")} for i in instances()]}


def tool_screenshot(a):
    shot = call(find(a.get("target", "mine")), "screenshot",
                {k: a[k] for k in ("scale", "crop") if k in a})
    data = base64.b64encode(Path(shot["path"]).read_bytes()).decode()
    note = (f"{shot['path']} {shot['size'][0]}x{shot['size'][1]} "
            f"(scale {shot['scale']}, origin {shot['origin']}; window pixels = image/scale + origin)")
    return [{"type": "image", "data": data, "mimeType": "image/png"}, {"type": "text", "text": note}]


def tool_log(a):
    args = {k: a[k] for k in ("since", "kinds", "match", "limit") if k in a}
    try:
        result = call(find(a.get("target", "mine")), "log", args)
    except Fail as why:
        raise Fail(f"{why}. Past logs are JSON lines in {NOTES / 'logs'}")
    lines = [f"{e['seq']} {e['ms'] / 1000:.1f}s {e['kind']}: {e['msg']}" + (f" (x{e['n']})" if e.get("n") else "")
             for e in result["entries"]]
    return "\n".join(lines + [f"last seq {result['seq']}"])


def run_tool(name, a):
    if name == "game":
        return tool_game(a)
    if name == "screenshot":
        return tool_screenshot(a)
    if name == "log":
        return tool_log(a)
    if name == "state":
        return call(find(a.get("target", "mine")), "state",
                    {k: a[k] for k in ("sections", "match", "limit", "look_at", "changes_only") if k in a})
    if name == "act":
        return call(find("mine"), "act", {"steps": a.get("steps", [])})
    raise Fail(f"unknown tool {name}")


# --- MCP ----------------------------------------------------------------------

TARGET = {"type": "string", "enum": ["mine", "user"],
          "description": "mine (default): your sandboxed game. user: the game the person is running, watch only."}

TOOLS = [
    {"name": "game", "description": "Start, stop or list running copies of the game. start opens your own sandboxed copy "
     "(its own saves, silent) that you can play; load_note opens the garden kept with a developer note, with the gnome "
     "where it stood and the same window size.",
     "inputSchema": {"type": "object", "properties": {
         "action": {"type": "string", "enum": ["start", "stop", "status"]},
         "load_note": {"type": "string", "description": "note id, with action start"},
         "resolution": {"type": "string", "description": "default 1600x900, or the note's"},
         "import": {"type": "boolean", "description": "with start: import first. Needed after adding assets or a class_name"}},
         "required": ["action"]}},
    {"name": "state", "description": "Exact game state as text. Ask only for what you need. sections: game, player, garden, "
     "windows (open pages), settings, perf, ui (buttons and texts with rect [x,y,w,h] and the script that made them), "
     "things (plants with stage and needs, pieces, resource nodes, stalls, nearest first). Screen places are window pixels; "
     "squares count across the lawn. look_at [x,y] says which model, script and square a pixel shows.",
     "inputSchema": {"type": "object", "properties": {
         "sections": {"type": "array", "items": {"type": "string"}},
         "match": {"type": "string", "description": "only ui / things containing this"},
         "look_at": {"type": "array", "items": {"type": "integer"}},
         "limit": {"type": "integer"}, "changes_only": {"type": "boolean"}, "target": TARGET}}},
    {"name": "act", "description": (
        "Play your own game: do a list of steps in one call, stopping at the first that fails; returns errors logged and "
        "where you ended up. Steps: {new_garden:true} {do:'walk_to 0 -11'} {click:'Button text'|{pos:[x,y]}|{node:path},button} "
        "{press:action,seconds} {hold:action} {release:action} {key:'Escape'} {text:'abc'} {scroll:{pos,amount}} {drag:{from,to}} "
        "{place:{position:[x,y,z],yaw,pitch,tool}} {wait:sec} {wait_for:check,timeout} {expect:check} {screenshot:{scale,crop}} "
        "{load:path} {pause:bool}. "
        "do takes the steps listed at the top of tools/playtest.sh: walk_to X Z, stand X Z, face X Y Z, look RIGHT UP, "
        "aim X Y (first bed), use SECONDS, tend X Y.., plant SPECIES X Y SHARE, square X Y, key ACTION, hour H, day N, "
        "ground X Z, room X Z (in the cottage), choose PIECE and fence X Z X Z (while building), find WEATHER, coins N, materials N, node KIND, travel GARDEN, pad BUTTON... "
        "check: {text}|{no_text}|{window}|{log}|{no_errors:true}|{path:'garden.coins',op,value}. "
        "Actions are in project.godot and src/core/controls.gd (move_forward, use_tool, interact, build, menu, pause...)."),
     "inputSchema": {"type": "object", "properties": {"steps": {"type": "array", "items": {"type": "object"}}},
                     "required": ["steps"]}},
    {"name": "screenshot", "description": "The current frame as an image. Use only when looks matter; state is cheaper. "
     "By default it is scaled to 960 px wide (about 600 tokens); crop [x,y,w,h] (window pixels) with scale 1 shows detail cheaply.",
     "inputSchema": {"type": "object", "properties": {
         "scale": {"type": "number"}, "crop": {"type": "array", "items": {"type": "integer"}}, "target": TARGET}}},
    {"name": "log", "description": "The game's live log, filtered: kinds error, warning, print, stderr, event (signals of Session), "
     "scene, input, note. Pass since=<last seq> to see only what is new.",
     "inputSchema": {"type": "object", "properties": {
         "since": {"type": "integer"}, "kinds": {"type": "array", "items": {"type": "string"}},
         "match": {"type": "string"}, "limit": {"type": "integer"}, "target": TARGET}}},
]


def handle(msg):
    method, mid = msg.get("method"), msg.get("id")
    if mid is None:
        return None  # a notification
    if method == "initialize":
        result = {"protocolVersion": msg.get("params", {}).get("protocolVersion", "2025-06-18"),
                  "capabilities": {"tools": {}}, "serverInfo": {"name": "devbridge", "version": "1.0.0"}}
    elif method == "ping":
        result = {}
    elif method == "tools/list":
        result = {"tools": TOOLS}
    elif method == "tools/call":
        params = msg.get("params", {})
        try:
            out = run_tool(params.get("name"), params.get("arguments") or {})
            if not isinstance(out, list):
                text = out if isinstance(out, str) else json.dumps(out, separators=(",", ":"))
                out = [{"type": "text", "text": text}]
            result = {"content": out}
        except (Fail, OSError, ValueError, KeyError, SystemExit) as why:
            result = {"content": [{"type": "text", "text": f"{type(why).__name__}: {why}"}], "isError": True}
    else:
        return {"jsonrpc": "2.0", "id": mid, "error": {"code": -32601, "message": f"unknown method {method}"}}
    return {"jsonrpc": "2.0", "id": mid, "result": result}


def call_once(name, text):
    if text.startswith("@"):
        text = Path(text[1:]).read_text(encoding="utf-8")
    try:
        out = run_tool(name, json.loads(text))
    except (Fail, OSError, ValueError, KeyError) as why:
        sys.exit(f"{type(why).__name__}: {why}")
    if isinstance(out, list):  # a picture: say where it is
        out = "\n".join(part["text"] for part in out if part["type"] == "text")
    print(out if isinstance(out, str) else json.dumps(out, separators=(",", ":"), ensure_ascii=False))


def main():
    sys.stdout.reconfigure(encoding="utf-8", errors="replace")
    if len(sys.argv) >= 3 and sys.argv[1] == "call":
        call_once(sys.argv[2], sys.argv[3] if len(sys.argv) > 3 else "{}")
        return
    for raw in sys.stdin.buffer:
        try:
            msg = json.loads(raw)
        except ValueError:
            continue
        reply = handle(msg)
        if reply is not None:
            sys.stdout.buffer.write(json.dumps(reply).encode() + b"\n")
            sys.stdout.buffer.flush()


if __name__ == "__main__":
    main()
