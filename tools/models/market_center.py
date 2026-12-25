"""Build the stump table on the market green, its posy, Bramble's produce and the weekend tea things.

Run python tools/models/market_center.py, then add the soft shade with
    blender --background --python tools/models/finish.py -- market/stump market/bramble_goods market/tea_

Coordinates are Godot's Y-up frame in metres. MarketGreen stands the table flat at TOP.
"""
from math import cos, exp, pi, sin, tau
from random import Random

from garden_kit import O, Y, add, mul
from interiors import LEAF, LEAF_DEEP, LEAF_NEW, Art, flat_circle, lin, mix

TOP = .446
# Where the roots run out: (compass angle, reach, half width).
ROOTS = ((.25, .25, .17), (1.45, .17, .13), (2.35, .24, .15), (3.5, .19, .14), (4.5, .26, .16), (5.55, .18, .12))


def save(m, name):
    used = sorted({v for f in m.faces for v in f})
    index = {old: new for new, old in enumerate(used)}
    m.points = [m.points[i] for i in used]
    m.colors = [m.colors[i] for i in used]
    m.faces = [tuple(index[v] for v in f) for f in m.faces]
    m.save("market/" + name)


def turn_between(a, b):
    return (a - b + pi) % tau - pi


def girth(a):
    """The trunk is never quite round."""
    return .575 + .022 * sin(2 * a + .7) + .014 * sin(5 * a + 2) + .008 * sin(11 * a)


def root(a, h):
    fall = max(0, 1 - (h + .03) / .33) ** 2
    return sum(reach * exp(-(turn_between(a, at) / (wide * (1.25 - h))) ** 2) for at, reach, wide in ROOTS) * fall


def furrow(a, h):
    """Long plates of bark: -1 deep in a split, 1 on a raised ridge."""
    wander = .55 * sin(h * 17 + a * 3) + .3 * sin(h * 31 - a * 7)
    wave = sin(a * 19 + wander * 1.8) * .75 + sin(a * 29 - wander + 2) * .35
    return max(-1, min(1, wave * 1.35))


def bark(m):
    n = 128
    heights = (-.05, -.02, .015, .05, .09, .14, .19, .245, .3, .35, .39, .42, .442, .452)
    deep, mid, pale, moss = lin("684531"), lin("9a6a46"), lin("c2925f"), lin("87993f")
    rows = []
    for j, h in enumerate(heights):
        row = []
        for i in range(n + 1):
            a = tau * (i % n) / n
            f = furrow(a, h)
            flare = root(a, h)
            lip = (0, 0, -.008, -.022)[max(0, j - 10)]
            r = girth(a) + flare + .015 * f * (1 if j < 12 else .4) + lip + .035 * max(0, .12 - h)
            tone = mix(mid, pale, max(0, f)) if f > 0 else mix(mid, deep, -f)
            # Damp and dark at the foot, sunlit on the shoulder.
            tone = mul(tone, .8 + .5 * max(0, h))
            # Moss creeps up from the shaded side and along the roots.
            green = max(0, sin(a - 3.4)) * max(0, 1 - h / (.17 + .08 * sin(a * 9))) + max(0, flare - .1) * 2.4 * max(0, sin(a * 13 + h * 40))
            tone = mix(tone, moss, min(.85, green * 1.3))
            y = h + (.006 * sin(a * 19) + .004 * sin(a * 7 + 1) if j >= 11 else 0)
            row.append(m.point((r * cos(a), y, r * sin(a)), tone))
        rows.append(row)
    for j in range(1, len(rows)):
        for i in range(n):
            a = tau * (i + .5) / n
            out = (cos(a), .25, sin(a))
            m.tri(rows[j - 1][i], rows[j - 1][i + 1], rows[j][i], out)
            m.tri(rows[j - 1][i + 1], rows[j][i + 1], rows[j][i], out)
    return rows[-1]


def top(m, rim):
    """The sawn face: heartwood, wandering growth rings, pale sapwood and the bark's edge."""
    n = len(rim) - 1
    heart, wood, sap, line, skin = lin("b97f4a"), lin("dcab6c"), lin("f0cd92"), lin("a8713f"), lin("80543a")
    pith = (.055, -.035)
    # (share of the way out, colour)
    steps = [(.025, line), (.07, heart)]
    for k, share in enumerate((.15, .235, .31, .41, .49, .595, .665, .76, .84)):
        body = mix(heart, wood, min(1, share * 1.5)) if share < .7 else mix(wood, sap, (share - .7) * 6)
        steps += [(share - .022, body), (share, mix(line, body, .15 if k % 2 else .35)), (share + .014, mix(body, sap, .45))]
    steps += [(.885, sap), (.925, sap), (.94, skin), (.962, mix(skin, wood, .25))]
    hub = m.point((pith[0], TOP, pith[1]), line)
    rows = []
    for share, tone in steps:
        row = []
        for i in range(n):
            a = tau * i / n
            wobble = 1 + (.03 * sin(3 * a + share * 7) + .016 * sin(7 * a - share * 13)) * (1 - share * .7)
            r = (girth(a) - .016) * share * wobble
            fade = 1 + .05 * sin(a * 3 + 1) + .025 * sin(a * 41 + share * 30)
            row.append(m.point((pith[0] * (1 - share) + r * cos(a), TOP, pith[1] * (1 - share) + r * sin(a)), mul(tone, fade)))
        rows.append(row)
    for i in range(n):
        q = (i + 1) % n
        m.tri(hub, rows[0][i], rows[0][q], Y)
        for a, b in zip(rows, rows[1:]):
            m.tri(a[i], a[q], b[i], Y)
            m.tri(a[q], b[q], b[i], Y)
        # Turn down into the bark.
        m.tri(rows[-1][i], rows[-1][q], rim[i], Y)
        m.tri(rows[-1][q], rim[i + 1], rim[i], Y)
    # Drying splits that open towards the bark.
    for at, start, width in ((.9, .35, .016), (2.75, .55, .012), (4.05, .2, .011), (5.3, .66, .009)):
        rows = []
        for k in range(9):
            t = k / 8
            share = start + (.95 - start) * t
            a = at + .035 * sin(k * 2.3) * (1 - t * .5)
            r = (girth(a) - .016) * share
            centre = (pith[0] * (1 - share) + r * cos(a), TOP + .0015, pith[1] * (1 - share) + r * sin(a))
            side = mul((-sin(a), 0, cos(a)), width * t ** 1.3 + .0006)
            rows.append([m.point(add(centre, side), line), m.point(add(centre, mul(side, -1)), lin("5a3720"))])
        m.grid(rows, Y)


def toadstools(m, angle):
    out = (cos(angle), 0, sin(angle))
    side = (-sin(angle), 0, cos(angle))
    for along, away, tall, wide, lean in ((0, .08, .17, .085, .1), (.11, .12, .105, .058, .3), (-.085, .14, .068, .042, -.25)):
        foot = add(mul(out, girth(angle) + away), mul(side, along))
        axis = (out[0] * .2 + side[0] * lean, 1, out[2] * .2 + side[2] * lean)
        m.turn(foot, [(-.02, wide * .4, .8), (.02, wide * .34), (tall * .6, wide * .25, 1.1), (tall, wide * .28)],
               "f3dfb6", 14, axis)
        head = add(foot, mul(axis, tall))
        m.turn(head, [(-.008, wide * .3, .6), (-.006, wide * .9, .75), (.004, wide, 1.15), (wide * .3, wide * .88),
                      (wide * .55, wide * .55, 1.1), (wide * .66, wide * .12, 1.2)], "c8553a", 24, axis)
        for i in range(6):
            a = i * 2.4
            r, h = wide * (.66 if i % 2 else .42), wide * (.45 if i % 2 else .6)
            m.ball(add(head, mul(axis, h), (cos(a) * r, 0, sin(a) * r)), (wide * .11, wide * .065, wide * .11),
                   "ffefd0", 8)


def tuft(m, at, rng, high):
    for i in range(7):
        a = i * 2.4
        way = (cos(a) * .55, 1, sin(a) * .55)
        m.leaf(add(at, (cos(a) * .018, -.02, sin(a) * .018)), way, (cos(a), -.2, sin(a)), high * rng.uniform(.65, 1.05),
               .026, rng.choice(("6f9345", "8fae50", "7da04a")), cup=.5, droop=.28, rows=5)


def stump():
    m, rng = Art(), Random(12)
    top(m, bark(m))
    toadstools(m, 2.85)
    # New growth from the old wood.
    for at, high in ((5.95, .2), (1.95, .13)):
        foot = mul((cos(at), 0, sin(at)), girth(at) + .03)
        tip = add(foot, mul((cos(at), 0, sin(at)), .07), (0, high + .08, 0))
        m.pipe([foot, add(foot, (cos(at) * .06, high * .6, sin(at) * .06)), tip], .008, "6f8a3a", 6)
        for k, spread in enumerate((-1.1, .2, 1.2)):
            way = (cos(at + spread), .35 + .25 * k, sin(at + spread))
            m.leaf(tip, way, (cos(at) * .5, 1, sin(at) * .5), .11, .062, (LEAF, LEAF_NEW, "8aa648")[k], cup=.3,
                   droop=.2, veins=3, vein="c6d684")
    for angle, reach in ((.5, .8), (1.3, .72), (2.6, .82), (3.75, .7), (4.35, .84), (5.2, .7)):
        tuft(m, (cos(angle) * reach, 0, sin(angle) * reach), rng, .14)
    # A few fallen leaves rest against the roots.
    for angle, reach, color in ((.75, .85, "c98a3a"), (3.15, .8, "a9783c"), (5.0, .82, "b9a24a")):
        m.leaf((cos(angle) * reach, .012, sin(angle) * reach), (-sin(angle), .05, cos(angle)), Y, .13, .085, color,
               cup=.35, droop=.06, veins=3, vein="e8c073")
    save(m, "stump")


def posy():
    """A mixed bunch for the terracotta pot of radius one from interiors.py."""
    m, rng = Art(), Random(6)
    soil = 1.28
    for i in range(16):
        a = i * 2.4
        base = (cos(a) * .36, soil + rng.uniform(0, .45), sin(a) * .36)
        m.pipe([(cos(a) * .2, soil - .06, sin(a) * .2), base], .032, "5f7d34", 4)
        size = rng.uniform(.75, 1.05)
        m.leaf(base, (cos(a), rng.uniform(.15, 1.1), sin(a)), (-cos(a) * .4, 1, -sin(a) * .4), size, size * .55,
               rng.choice((LEAF_DEEP, LEAF, LEAF_NEW)), cup=.4, droop=.32, rows=5, veins=3)
    colors = ("ffc23c", "fff0d0", "ee8279", "fff0d0", "ffc23c", "f49a8c", "c98ad0", "ffc23c", "fff0d0")
    for i, color in enumerate(colors):
        a = i * 2.4 + .7
        r = ((i + .25) / 9) ** .5 * 1.08
        head = (cos(a) * r, soil + 1.85 - .55 * r * r + rng.uniform(-.14, .2), sin(a) * r)
        m.pipe([(cos(a) * r * .2, soil, sin(a) * r * .2), (cos(a) * r * .65, soil + 1.0, sin(a) * r * .65), head],
               .03, "5f7d34", 5)
        face = (cos(a) * r * .75, 1, sin(a) * r * .75)
        m.bloom(head, face, rng.uniform(.42, .54), color, (11, 8, 5)[i % 3], rng.random() * tau,
                "c8742a" if color == "ffc23c" else "f2b63c", rng)
    # Two sprays of buds lift above the rest.
    for a, color in ((1.2, "a98ad0"), (4.4, "f49a8c")):
        tip = (cos(a) * .72, soil + 2.25, sin(a) * .72)
        m.pipe([(0, soil, 0), (cos(a) * .3, soil + 1.4, sin(a) * .3), tip], .024, "6f8a3a", 5)
        for k in range(4):
            at = add(mix((cos(a) * .3, soil + 1.4, sin(a) * .3), tip, .45 + .18 * k), (cos(k * 2.4) * .1, 0, sin(k * 2.4) * .1))
            m.ball(at, (.085, .11, .085), color, 8)
    save(m, "stump_posy")


def tomato(m, at, r, color, rng):
    """A ribbed fruit with a star of sepals and a crooked stalk."""
    x, y, z = at
    phase = rng.random() * tau
    m.turn(at, [(-r * .86, r * .22, .72), (-r * .9, r * .55, .8), (-r * .62, r * .93, .92), (-r * .08, r * 1.08),
                (r * .42, r * .99, 1.08), (r * .76, r * .68, 1.16), (r * .84, r * .34, 1.05), (r * .72, r * .07, .7)],
           color, 24, shade=lambda t, h: 1 + .075 * cos(t * 6 + phase))
    crown = (x, y + r * .76, z)
    for k in range(5):
        a = phase + k * tau / 5
        m.leaf(crown, (cos(a), .34, sin(a)), Y, r * 1.05, r * .36, "7fa647", cup=.3, droop=.36, rows=4)
    m.pipe([crown, (x, y + r * 1.06, z), (x + r * .24, y + r * 1.3, z)], r * .11, "7a9440", 5)


def bramble_goods():
    """Tomatoes in the right tray and cut flowers in the left. The customer faces +Z."""
    m, rng = Art(), Random(17)
    # The same places as the trays in market.py.
    for row in range(3):
        for i in range(4 - row % 2):
            x = .655 + i * .168 + (row % 2) * .085 + rng.uniform(-.012, .012)
            z = .215 - .15 * row + rng.uniform(-.012, .012)
            tomato(m, (x, .83 + .058 * row, z), rng.uniform(.083, .096),
                   ("cf4330", "dc5a30", "b93b2c", "e8862e", "cf4330", "a9b85a", "d94f2e")[(row * 4 + i) % 7], rng)
    colors = ("ffb934", "ee8279", "fff0d0", "c98ad0", "f08a50", "ffd84a", "e4533f")
    for i in range(13):
        row, k = divmod(i, 5)
        x = -.91 + (k - 2) * .135 + (row % 2) * .06 + rng.uniform(-.02, .02)
        z = .22 - row * .14 + rng.uniform(-.02, .02)
        head = (x + rng.uniform(-.03, .03), .93 + .085 * row + rng.uniform(-.025, .03), z + .025)
        m.pipe([(x, .72, z - .02), head], .009, "5f7d34", 5)
        for side in (-1, 1):
            m.leaf((x, .775 + .02 * row, z), (side, rng.uniform(.3, 1.0), rng.uniform(.1, .7)), (0, .6, 1),
                   rng.uniform(.11, .15), .065, rng.choice((LEAF_DEEP, LEAF, LEAF_NEW)), cup=.35, droop=.2, veins=3)
        color = colors[(i * 3 + row) % len(colors)]
        m.bloom(head, (rng.uniform(-.25, .25), .62, .78), rng.uniform(.072, .092), color, (10, 6, 5)[i % 3],
                rng.random() * tau, "c8742a" if color in ("ffb934", "ffd84a") else "f2b63c", rng)
    save(m, "bramble_goods")


# Cottage Hollow's weekend things: the runner, the bread, the toast token and the tea --------

RED, ROSE, IVORY, BLUE, GOLD = "bf3941", "ef9280", "fff1ca", "308acc", "efab42"


def patch(m, corners, color, out):
    """One square of cloth with its own corners, so the check stays crisp."""
    a, b, c, d = [m.point(p, lin(color, k)) for p, k in zip(corners, (1.0, .97, 1.03, 1.0))]
    m.tri(a, b, c, out)
    m.tri(a, c, d, out)


def tea_runner():
    """A checked cloth across the stump, hanging over both sides. Its origin is on the sawn face."""
    m = Art()
    wide, reach, drop, fold = .48, .625, .19, .035
    cols, flat, hang = 12, 16, 6

    def spot(i, j, side):
        u = -wide / 2 + wide * i / cols
        edge = (reach ** 2 - u ** 2) ** .5
        ripple = .0025 * sin(i * 1.7 + j)
        if j <= flat:
            return (u, .004 + ripple * .5, side * edge * j / flat)
        t = (j - flat) / hang
        swing = .012 * sin(i * 1.3 + 1) * t
        return (u * (1 + .05 * t), .004 - drop * t ** 1.35, side * (edge + fold * min(1, t * 2.2) + swing))

    for side in (-1, 1):
        for j in range(flat + hang):
            out = Y if j < flat else (0, .3, side)
            for i in range(cols):
                color = (IVORY, ROSE, RED)[(i // 2) % 2 + (j // 2) % 2]
                patch(m, [spot(i, j, side), spot(i + 1, j, side), spot(i + 1, j + 1, side), spot(i, j + 1, side)],
                      color, out)
        hem = [spot(i, flat + hang, side) for i in range(cols + 1)]
        m.pipe(hem, .006, IVORY, 6)
        for i, at in enumerate(hem):
            m.pipe([at, add(at, (.004 * sin(i * 2), -.038, side * .002))], .0042, IVORY if i % 2 else ROSE, 4,
                   taper=lambda t: 1.2 - .8 * t)
    save(m, "tea_runner")


def tea_blanket():
    """A patchwork picnic blanket with two saucers, spread on the grass."""
    m = Art()
    step, width, depth, fine = .23, 8, 6, 3

    def spot(i, j):
        x = (i / fine - width / 2) * step
        z = (j / fine - depth / 2) * step
        wrinkle = .007 + .006 * sin(x * 7 + z * 3) * sin(z * 8 - x * 2)
        return (x + .014 * sin(z * 9), wrinkle, z + .014 * sin(x * 8))

    for x in range(width):
        for z in range(depth):
            color = (IVORY, ROSE, RED)[x % 2 + z % 2]
            for i in range(x * fine, (x + 1) * fine):
                for j in range(z * fine, (z + 1) * fine):
                    patch(m, [spot(i, j), spot(i + 1, j), spot(i + 1, j + 1), spot(i, j + 1)], color, Y)
    edge = [spot(i, 0) for i in range(width * fine)] + [spot(width * fine, j) for j in range(depth * fine)]
    edge += [spot(i, depth * fine) for i in range(width * fine, 0, -1)]
    edge += [spot(0, j) for j in range(depth * fine, 0, -1)]
    m.pipe(edge, .014, "a8323c", 6, closed=True)
    for i in range(0, len(edge), 2):
        x, y, z = edge[i]
        sideways = abs(x) / (width * step) > abs(z) / (depth * step)
        out = (1 if x > 0 else -1, 0, 0) if sideways else (0, 0, 1 if z > 0 else -1)
        m.pipe([(x, y, z), add((x, .004, z), mul(out, .06))], .006, IVORY, 4, taper=lambda t: 1 - .6 * t)
    for side in (-1, 1):
        m.turn((.31 * side, .012, .15), [(0, .09, .75), (.008, .16), (.022, .19, 1.15), (.02, .165, .9),
                                         (.012, .1, .8)], BLUE, 32)
    save(m, "tea_blanket")


def tea_cups():
    """A blue cup and a cream one, each with its handle towards +X."""
    for name, color, band in (("blue", BLUE, IVORY), ("cream", IVORY, BLUE)):
        m = Art()
        m.turn(O, [(0, .044, .75), (.008, .058), (.018, .056, .8), (.05, .076), (.1, .083, 1.08), (.13, .088, 1.15)],
               color, 28)
        m.turn(O, [(.13, .088, 1.0), (.14, .084, 1.2), (.134, .076, 1.0), (.118, .072, .6)], GOLD, 28)
        m.turn(O, [(.12, .074, .9), (.123, .04, 1.1), (.124, .005, 1.2)], "8a5630", 20)
        m.pipe(flat_circle(.082, .066, 40), .005, band, 5, closed=True)
        for i in range(3):
            a = i * tau / 3 + pi / 2
            m.bloom((.079 * cos(a), .09, .079 * sin(a)), (cos(a), .15, sin(a)), .017, "e4533f", 5)
        m.pipe([(.072, .108, 0), (.106, .11, 0), (.122, .082, 0), (.108, .048, 0), (.068, .038, 0)], .011, color, 8)
        save(m, "tea_cup_" + name)


def tea_lantern():
    """A little brass-capped lantern frame for the blanket. The glass is lit in game."""
    m = Art()
    m.turn(O, [(-.23, .1, .7), (-.215, .15, 1.0), (-.18, .155, 1.15), (-.155, .12, .8)], "995434", 8)
    m.turn(O, [(.135, .12, .7), (.15, .17, 1.2), (.175, .16), (.215, .08, 1.05), (.245, .04, 1.2), (.262, .012)],
           "995434", 8)
    for i in range(4):
        a = tau * (i + .5) / 4
        m.pipe([(cos(a) * .128, -.17, sin(a) * .128), (cos(a) * .14, 0, sin(a) * .14),
                (cos(a) * .128, .15, sin(a) * .128)], .012, GOLD, 6)
    m.pipe([(cos(pi * k / 10) * .07, .255 + sin(pi * k / 10) * .08, 0) for k in range(11)], .009, GOLD, 6)
    save(m, "tea_lantern")


def tea_bread():
    """Two slices of seeded bread and a curl of butter on a blue-rimmed plate."""
    m, rng = Art(), Random(21)
    m.turn(O, [(-.02, .11, .7), (-.01, .17, .9), (.008, .19, 1.1), (.016, .182, 1.2), (.008, .15, .9),
               (.004, .02)], IVORY, 40)
    m.pipe(flat_circle(.178, .016, 48), .005, BLUE, 5, closed=True)
    # A slice is square at the foot and domed like its loaf.
    outline = [(-.11, -.085), (-.04, -.092), (.04, -.092), (.11, -.085), (.118, -.02), (.108, .035),
               (.128, .062), (.095, .094), (.045, .104), (0, .097), (-.045, .104), (-.095, .094), (-.128, .062),
               (-.108, .035), (-.118, -.02)]
    for k, (dx, y, turn) in enumerate(((-.012, .012, -.14), (.018, .048, .2))):
        def lay(x, z, lift, share=1.0):
            x, z = x * share, z * share
            return (dx + x * cos(turn) - z * sin(turn), y + lift, x * sin(turn) + z * cos(turn))

        rings = []
        for share, lift, color in ((.9, 0, "a5672f"), (1.0, .007, "b4753a"), (1.0, .025, "c98a48"),
                                   (.92, .034, "d9a260"), (.83, .034, "fbe3b0"), (.4, .037, "ffedc4")):
            rings.append([m.point(lay(x, z, lift, share), lin(color)) for x, z in outline])
        m.loft(rings)
        hub = m.point(lay(0, 0, .037), lin("fff0cc"))
        for i in range(len(outline)):
            m.tri(hub, rings[-1][i], rings[-1][(i + 1) % len(outline)], Y)
        for i in range(10):
            m.ball(lay(rng.uniform(-.07, .07), rng.uniform(-.06, .06), .037), (.0045, .0025, .0045), "c99a58", 5)
    m.turn((.02, .085, .0), [(0, .032, .9), (.012, .038, 1.1), (.022, .02, 1.2), (.028, .006, 1.3)], "ffd95a", 14,
           shade=lambda t, h: 1 + .08 * sin(t * 4 + h * 200))
    save(m, "tea_bread")
    m = Art()
    m.pipe([(0, .1, 0), (.01, .14, 0), (0, .165, 0)], .006, "6f8a3a", 5)
    for side in (-1, 1):
        m.leaf((0, .145, 0), (side, .35, .2 * side), Y, .11, .062, LEAF_NEW if side > 0 else LEAF, cup=.35,
               droop=.2, veins=3, vein="d4e68c")
    m.bloom((0, .175, 0), (0, 1, -.4), .045, "fff0d0", 8)
    save(m, "tea_sprig")


def tea_tokens():
    """What hangs from the runner after the first toast: a blue bow or a daisy, facing -Z."""
    front = (0, 0, -1)
    m = Art()
    for side in (-1, 1):
        loop = [(0, 0, 0), (side * .09, .075, -.012), (side * .17, .055, -.018), (side * .175, -.03, -.018),
                (side * .09, -.055, -.012), (0, -.006, 0)]
        for offset, radius, color in ((0, .02, BLUE), (-.012, .009, "63aee0")):
            m.pipe([add(p, (0, 0, offset)) for p in loop], radius, color, 8)
        tail = [(side * .015, -.015, 0), (side * .06, -.09, -.01), (side * .065, -.17, -.004)]
        m.pipe(tail, .024, BLUE, 8, taper=lambda t: .7 + .5 * t)
    m.ball((0, 0, -.015), (.042, .045, .03), GOLD, 14)
    save(m, "tea_bow")
    m, rng = Art(), Random(2)
    for side in (-1, 1):
        m.leaf((0, -.03, .012), (side, -.6, 0), front, .15, .07, LEAF, cup=.2, droop=0, veins=3, vein="c6d684")
    m.bloom(O, front, .14, "fff6dc", 13, .1, "f2b63c", rng)
    save(m, "tea_daisy")


if __name__ == "__main__":
    stump()
    posy()
    bramble_goods()
    tea_runner()
    tea_blanket()
    tea_cups()
    tea_lantern()
    tea_bread()
    tea_tokens()
