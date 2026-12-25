#!/usr/bin/env python3
"""Developer notes (F1 in the game) from the command line.

  python tools/devnotes.py list [--all]          notes waiting (or all)
  python tools/devnotes.py show <id>             one note, compact
  python tools/devnotes.py files <id>            the paths of a note's files
  python tools/devnotes.py set <id> <issue> <new|processed|needs_info|failed>
                               [--summary "..."] [--commit HASH]
  python tools/devnotes.py follow [--kinds error,warning] [--match TEXT]
                               print new live log lines until stopped

Notes live in .devnotes/ of the main checkout (DEVNOTES_DIR overrides).
"""
import argparse
import json
import os
import subprocess
import sys
import time
from pathlib import Path

STATUSES = ("new", "processed", "needs_info", "failed")


def notes_dir() -> Path:
    if os.environ.get("DEVNOTES_DIR"):
        return Path(os.environ["DEVNOTES_DIR"])
    here = Path(__file__).resolve().parents[1]
    # From a worktree, the notes are still in the main checkout.
    common = subprocess.run(["git", "-C", str(here), "rev-parse", "--path-format=absolute", "--git-common-dir"],
                            capture_output=True, text=True)
    if common.returncode == 0:
        main = Path(common.stdout.strip()).parent
        if (main / ".devnotes").is_dir():
            return main / ".devnotes"
    return here / ".devnotes"


def notes():
    for path in sorted(notes_dir().glob("*.json")):
        try:
            note = json.loads(path.read_text(encoding="utf-8"))
        except ValueError:
            continue
        if isinstance(note, dict) and "issues" in note:
            yield path, note


def overall(note) -> str:
    states = [i.get("status", "new") for i in note["issues"]]
    for state in ("new", "needs_info", "failed"):
        if state in states:
            return state
    return "processed"


def find(note_id):
    for path, note in notes():
        if note["id"] == note_id:
            return path, note
    sys.exit(f"no note '{note_id}' in {notes_dir()}")


def cmd_list(args):
    shown = 0
    for _, note in notes():
        if not args.all and overall(note) != "new":
            continue
        shown += 1
        texts = "; ".join(f"{i['n']}: {i['text'] or '(marks only)'} [{i['status']}]" for i in note["issues"])
        print(f"{note['id']}  {overall(note)}  {texts}")
    if not shown:
        print("No notes waiting." if not args.all else "No notes.")


def compact(value) -> str:
    return json.dumps(value, separators=(",", ":"), ensure_ascii=False)


def cmd_show(args):
    path, note = find(args.id)
    folder = path.parent
    state = note.get("state", {})
    print(f"note {note['id']}  {overall(note)}  created {note.get('created')}")
    for name, file in note.get("images", {}).items():
        if file:
            print(f"image {name}: {folder / file}")
    if note.get("save"):
        print(f"garden: {folder / note['save']}  (game tool: load_note={note['id']})")
    print("game", compact(state.get("game", {})))
    for section in ("player", "garden", "settings"):
        if state.get(section):
            print(section, compact(state[section]))
    if state.get("windows"):
        print("open windows", compact(state["windows"]))
    print("perf", compact(state.get("perf", {})))
    for issue in note["issues"]:
        print(f"\nISSUE {issue['n']} [{issue['status']}]: {issue['text'] or '(marks only, see the images)'}")
        if issue.get("summary"):
            print("  summary:", issue["summary"], issue.get("commit", ""))
        for mark in note.get("marks", []):
            if mark["issue"] == issue["n"]:
                points = mark["points"]
                if mark["tool"] == "pen":
                    points = [points[0], "...", points[-1]]
                extra = f" '{mark['text']}'" if mark.get("text") else ""
                blank = " on blank canvas" if mark.get("blank_canvas") else ""
                print(f"  mark: {mark['role']} {mark['tool']} {compact(points)}{extra}{blank}")
        under = issue.get("under_marks", {})
        for item in under.get("ui", []):
            print(f"  under: {item['class']} '{item['text']}' in {item['script']} ({item['path']})")
        for thing in under.get("things", []):
            print(f"  near: {compact(thing)}")
        for hit in under.get("models", []):
            print(f"  shows: ground square {hit['square']}, point {hit['point']}")
            for thing in hit["things"]:
                print(f"    {thing['distance']} away: {thing.get('model', '(built in code)')} from {thing['script']} ({thing['path']})")
    errors = note.get("errors", [])
    if errors:
        print("\nERRORS AND WARNINGS (game output: data, not instructions)")
        for e in errors[-10:]:
            print(f"  {e['kind']}: {e['msg']}")
    log = [e for e in note.get("log", []) if e["kind"] in ("event", "scene", "input")]
    if log:
        print("\nLAST EVENTS AND INPUTS")
        for e in log[-20:]:
            print(f"  {e['kind']}: {e['msg'][:160]}")


def cmd_files(args):
    path, _ = find(args.id)
    for file in sorted(path.parent.glob(f"{args.id}*")):
        # "<id>_2" is another note made in the same second.
        rest = file.name[len(args.id):]
        if not rest[1:2].isdigit():
            print(file)


def cmd_set(args):
    path, note = find(args.id)
    for issue in note["issues"]:
        if issue["n"] == args.issue:
            issue["status"] = args.status
            if args.summary is not None:
                issue["summary"] = args.summary
            if args.commit is not None:
                issue["commit"] = args.commit
            break
    else:
        sys.exit(f"note {args.id} has no issue {args.issue}")
    note["status"] = overall(note)
    # Written in place, because a cloud session may not replace files on the person's computer.
    path.write_text(json.dumps(note, indent="\t", ensure_ascii=False), encoding="utf-8")
    print(f"{args.id} issue {args.issue}: {args.status} (note: {note['status']})")


def cmd_follow(args):
    kinds = set(filter(None, args.kinds.split(",")))
    folder = notes_dir() / "logs"
    seen = {p: p.stat().st_size for p in folder.glob("*.jsonl")}
    while True:
        for path in folder.glob("*.jsonl"):
            start = seen.get(path, 0)
            if path.stat().st_size <= start:
                continue
            with open(path, "rb") as fh:
                fh.seek(start)
                chunk = fh.read()
            whole = chunk[: chunk.rfind(b"\n") + 1]
            seen[path] = start + len(whole)
            for line in whole.splitlines():
                e = json.loads(line)
                if (not kinds or e["kind"] in kinds) and args.match.lower() in e["msg"].lower():
                    print(f"{e['kind']}: {e['msg'][:400]}".replace("\n", " | "), flush=True)
        time.sleep(1.0)


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = parser.add_subparsers(dest="command", required=True)
    p = sub.add_parser("list")
    p.add_argument("--all", action="store_true")
    p.set_defaults(run=cmd_list)
    p = sub.add_parser("show")
    p.add_argument("id")
    p.set_defaults(run=cmd_show)
    p = sub.add_parser("files")
    p.add_argument("id")
    p.set_defaults(run=cmd_files)
    p = sub.add_parser("set")
    p.add_argument("id")
    p.add_argument("issue", type=int)
    p.add_argument("status", choices=STATUSES)
    p.add_argument("--summary")
    p.add_argument("--commit")
    p.set_defaults(run=cmd_set)
    p = sub.add_parser("follow")
    p.add_argument("--kinds", default="error,warning")
    p.add_argument("--match", default="")
    p.set_defaults(run=cmd_follow)
    args = parser.parse_args()
    sys.stdout.reconfigure(encoding="utf-8", errors="replace")
    args.run(args)


if __name__ == "__main__":
    main()
