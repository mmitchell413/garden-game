# Making models

Every model in the game is built by a Python script in `tools/models`. The parts that models have in common live in one library, `tools/models/kit`. Start there, so that a new piece is quick to make and looks like it belongs with the rest.

The [style brief](style/style-brief.md#model-and-material-details) says how a model should look. This page says how to make one.

## A first model

```python
"""Build my new pieces: python3 tools/models/my_pieces.py [-- NAME ...]"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from kit.cloth import cushion  # noqa: E402
from kit.core import Z  # noqa: E402
from kit.files import run, save  # noqa: E402
from kit.palette import CREAM, HONEY, OAK, ROSE  # noqa: E402
from kit.place import disc  # noqa: E402
from kit.plants import bloom  # noqa: E402
from kit.relief import Relief  # noqa: E402
from kit.wood import STOUT, planks, turned  # noqa: E402


def cushion_stool():
    m = Relief()
    for x, z in ((-.18, -.18), (.18, -.18), (-.18, .18), (.18, .18)):
        turned(m, (x*1.15, 0, z*1.15), (x, .36, z), .035, OAK, STOUT)
    planks(m, .4, .04, disc(.3), .3, 4, (HONEY, "c98a50"))
    cushion(m, (0, .445, 0), (.42, .13, .42), ROSE, button=CREAM)
    bloom(m, (0, .38, .3), Z, .035, CREAM)
    save(m, "cushion_stool")


if __name__ == "__main__":
    run((cushion_stool,))
```

![A round stool with a rose cushion](modeling/first-model.jpg)

- **Size and direction.** Y is up, a piece faces +Z and stands on the ground at the origin. A gnome is 1.6 units tall. Things that hang have their hook at the origin.
- **Colors** are hex codes painted on the points. Take them from `kit/palette.py` before you mix a new one.
- **Shade** is a number beside many sizes: 1 is the plain color, less is darker. Make feet and undersides darker and upper edges a little lighter.
- **Moving parts, glass and water** are models of their own, with their pivot at the origin.

## From script to game

1. Run the script. Use Blender 5.3, `blender --background --python tools/models/my_pieces.py`, or Python 3.13 after `pip install bpy`. Add `-- NAME` to build only some pieces.
2. Run `tools/models/finish.py` the same way, with the same names. It paints soft shade into the creases. **Without it a model looks flat beside the others.**
3. If the piece takes paint, add a rule to `tools/models/paint_marks.py` and run it last.
4. Let Godot import the models, then run `tools/icons/bake_icons.gd` for the inventory icon.
5. Look at it in the game, by day and at dusk, and from behind.

## What is in the kit

| Module | For |
| --- | --- |
| `core` | Vectors, `paint`, `mix`, `smooth`, `finer`, and `Model`, the plain mesh with `sweep`, `profile` and `cord` |
| `relief` | `Relief`, the mesh to start with. It adds a plane to work on, `slab`, `block`, `mound` and roof `tiles` |
| `palette` | The named colors |
| `marks` | Whether a part is wood, plain or smooth, for the shader |
| `place` | `flat` and `side_on` planes, `put` and `spin`, circles, curves through points |
| `shapes`, `wood`, `plants`, `motifs`, `rope`, `cloth`, `pottery`, `stone`, `shells` | The parts below |
| `files` | `save`, `hung` for what hangs, and `run` |

Each helper says in its first lines what it needs. `cloth` and `stone` need `bpy`, the rest is plain Python.

These pictures show the bare models. The game adds wood grain and brush strokes.

**shapes**

![Examples of the shapes helpers](modeling/shapes.jpg)

**wood**

![Examples of the wood helpers](modeling/wood.jpg)

**plants**

![Examples of the plants helpers](modeling/plants.jpg)

**motifs**

![Examples of the motifs helpers](modeling/motifs.jpg)

**rope**

![Examples of the rope helpers](modeling/rope.jpg)

**cloth**

![Examples of the cloth helpers](modeling/cloth.jpg)

**pottery**

![Examples of the pottery helpers](modeling/pottery.jpg)

**stone**

![Examples of the stone helpers](modeling/stone.jpg)

**shells**

![Examples of the shells helpers](modeling/shells.jpg)

## Good to know

- **Wood grain comes by itself** on long brown parts when a model is saved. Use `plainly` for brown things that are not wood, such as clay, fruit or cloth, and `grained` when the grain should run another way.
- **Glass, china and felt** need `clean`, or they show brush strokes.
- **A shape that looks hollow or dark is inside out.** Swap the two shares in `sheet`, or use `skin`, which turns itself the right way.
- **`beam_inside_out` is only for older pieces.** Its faces look inwards, and changing it would light those pieces differently. Use `beam`.
- **Large flat faces need points in the middle**, or the soft shade turns blotchy.
- **Finish the back.** Gnomes walk around things.
- **Go easy on daisies.** One piece in five is plenty.
- **Let the lawn show** under small garden pieces. A ground skin reads as a mat.

## Adding to the kit

When a second script needs a part, move it into the kit instead of importing it from the first script.

1. Put it in the module for its material, with a line that says what it makes and what its sizes mean.
2. Import only from other kit modules, never from a script that builds models.
3. Add an example to `tools/models/kit_samples.py` and run it. It draws the pictures above, and stops if a helper has no example.

Don't change what an existing helper makes, because every piece built with it would change the next time it is rebuilt. Add an option, or a new helper.

## Not in the kit

Animals, gnomes and rooms have tools of their own:

- `critter.py` builds the wild animals, with `wings.py` for wings
- `pets.py` and `coats.py` build the companions and their fur
- `clothing.py` and `gnome.py` build clothes and the gnome
- `interiors.py` has `Art`, for rugs, shelves and wall decorations in the cottage and the neighbors' homes
