"""Makes the animals that wander through the gardens. Names after "--" choose some of them:
    python3 tools/models/fauna.py -- barn_owl mole
See critter.py for how to run it.
"""
import importlib
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))

if __name__ == "__main__":
    wanted = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    for kind in ("fauna_birds", "fauna_mammals", "fauna_bugs", "fauna_prairie", "fauna_mossy", "fauna_cold", "fauna_seaside", "fauna_alpine", "fauna_lagoon", "fauna_sea", "fauna_songbirds", "fauna_fish", "fauna_insects"):
        for make in importlib.import_module(kind).ALL:
            if not wanted or make.__name__ in wanted:
                make()
