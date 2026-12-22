"""Regenerate the three scales of broken earth with python tools/models/soil.py."""
from math import cos, sin, tau
from random import Random

from garden_kit import Model, OUT, paint


def fragment(mesh, rng, x, z, radius, height, sides, tint):
    # Carry the same fractures through the sides and shoulder. Bury the skirt
    # below the soil so an uneven furrow can't expose the underside.
    rand = rng.uniform
    spokes = [(tau * (i + rand(-.19, .19)) / sides, rand(.73, 1.14),
               rand(.72, 1.16), rand(.84, 1.07)) for i in range(sides)]
    rows = [(-.85, .61, .36), (.13, 1, .58), (.76, .84, .91), (1, .49, 1)]
    if sides <= 6:
        rows = [(-.88, .64, .42), (.29, 1, .74), (.93, .52, 1)]
    last = None
    for y, width, shade in rows:
        ring = []
        for angle, distance, rise, light in spokes:
            r = radius * width * distance * rand(.89, 1.09)
            p = (x + r*cos(angle) + y*radius*.16, y*height*rise, z - r*sin(angle)*.81)
            ring.append(mesh.point(p, paint(tint, shade*light)))
        if last:
            mesh.strip(last, ring)
        else:
            mesh.cap(ring[::-1])
        last = ring
    crown = mesh.point((x+.14*radius, height*1.06, z-.08*radius), paint(tint))
    for i in range(sides):
        mesh.faces.append((last[i-1], last[i], crown))


if __name__ == "__main__":
    (OUT / "soil").mkdir(exist_ok=True)
    # Each handful includes off-centre fragments to break up the silhouette.
    for seed, (name, pieces) in enumerate({
        "clod": [(-.14, 0, .88, .86, 10, "ffe6c8"), (.46, .31, .47, .52, 7, "e8c8ac"),
                 (-.51, -.49, .41, .34, 6, "eac8ad"), (.55, -.38, .27, .32, 5, "fff1db")],
        "chunk": [(.06, -.08, .89, .75, 7, "f4dcc1"), (-.49, .48, .46, .46, 6, "ffeace")],
        "crumb": [(-.27, 0, .72, .69, 5, "ffefd4"), (.56, .32, .38, .43, 4, "ecd2bc")],
    }.items()):
        mesh = Model()
        rng = Random(941 + seed)
        for piece in pieces:
            fragment(mesh, rng, *piece)
        mesh.save("soil/" + name)

