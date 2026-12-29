"""The butterflies, moths, bees and dragonflies of the field guide, and the bee, the butterfly, the
ladybug and the snail that live with the gnomes. See critter.py for how to run it.

Each flier is two still shapes: a body with its thorax at the origin and its head toward -Z, and one
sheet with the fore and hind wing of its right side. src/world/butterfly_flight.gd hangs that sheet
on both sides and beats it. See wings.py for the marks on them.
"""
from critter import FAUNA, Creature, Vector, blend, calm, cos, dabs, pi, sin, sqrt, tau
from fauna_bugs import ladybug as bug_ladybug
from kit.core import smooth, tone
from wings import CREAM, FORE, FORE_MOTH, HIND, HIND_MOTH, INK, disc, rim, rings, row, sheet, veins

FOLDER = FAUNA.parent / "wildlife"
## Legs without the mark of finished paint are the ones that insect_tuck folds in flight. The
## others are lit a little less.
BARE, BARE_LIGHT = (0, 0), .80


# --- Build ----------------------------------------------------------------------------------------

class Wing:
    """The fore and the hind wing of the right side in one sheet."""
    def __init__(self, name, k, pairs, *, bow=.016, across=54, along=20):
        """"pairs" lists the outline of a wing and its paint from above and from below. The first
        one lies on top."""
        self.model = Creature(name + "_wing", {"core": (None, (0, 0, 0))})
        for order, (outline, top, under) in enumerate(pairs):
            sheet(self.model, "core", k, outline, calm(top), calm(under), order=order, bow=bow, across=across, along=along)
        self.model.save(FOLDER, still=True)


class Body:
    """Head, thorax and abdomen in one skin, with its fur, eyes, feelers and six legs."""
    def __init__(self, name, balls, coat, voxel=.0030, triangles=5200):
        self.model = m = Creature(name, {"core": (None, (0, 0, 0))})
        for at, r, stretch in balls:
            m.ball("core", at, r, stretch)
        m.flesh(voxel, triangles, lambda p, n, own: calm(coat)(p, n), grip=90)

    def fur(self, first, last, long, color, gap=.0050, thick=.0013, low=-9.0, lean=(0, .1, .9), seed=5):
        self.model.fuzz(lambda p, n: first < p.z < last and p.y > low, long, thick, lambda p, t: tone(calm(color)(p, None), .84 + .22 * t), gap, lean, seed)

    def eyes(self, x, y, z, radii, color, shine=.7):
        for s in (-1, 1):
            self.model.orb("core", (s * x, y, z), radii, lambda out: blend(blend(color, tone(color, .7), smooth(.2, -.6, out.y)), "ffffff", shine * smooth(.92, .97, out.dot(Vector((-.35, .75, -.5)).normalized()))), n=18)

    def _bare(self, first):
        """Marks what was added since as legs."""
        rows = self.model.rows
        for i in range(first, len(rows["POSITION"])):
            rows["TEXCOORD_0"][i] = BARE
            rows["COLOR_0"][i] = tuple(round(v * BARE_LIGHT) for v in rows["COLOR_0"][i][:3]) + (255,)

    def legs(self, color, r, low, places, wide=1.0, foot=None):
        """"places" lists [z of the hip, z of the foot, how far out it stands]."""
        first = len(self.model.rows["POSITION"])
        for s in (-1, 1):
            for z, end, out in places:
                hip = Vector((s * .012 * wide, -.014, z))
                knee = Vector((s * (.012 * wide + (out - .012) * .52), -.010 + .12 * low, z + (end - z) * .45))
                ankle = Vector((s * out * .92, low * .74, z + (end - z) * .86))
                tip = Vector((s * out, low + r * .4, end))
                m = self.model
                m.tube("core", [hip, hip.lerp(knee, .5), knee], [r * 1.05, r * 1.25, r], color, 8)
                m.tube("core", [knee, knee.lerp(ankle, .55), ankle], [r, r * .95, r * .7], color, 8)
                m.tube("core", [ankle, tip, tip + Vector((s * r * 2.2, 0, (end - z) * .10))], [r * .62, r * .55, r * .20], foot or color, 7)
        self._bare(first)

    def pollen(self, z, out, low, color, r=.0085):
        first = len(self.model.rows["POSITION"])
        for s in (-1, 1):
            self.model.orb("core", (s * out, low, z), (r * .72, r * 1.25, r), lambda n: tone(color, 1 + .07 * sin(n.x * 9 + n.y * 13) * sin(n.z * 11)), n=12)
        self._bare(first)

    def feelers(self, root, path, radii, color, comb=0.0, comb_color=None):
        for s in (-1, 1):
            spots = [Vector((s * (root[0] + x), root[1] + y, root[2] + z)) for x, y, z in path]
            self.model.tube("core", spots, radii, color, 7)
            if comb:
                # Feathered on both sides, longest in the middle.
                for i in range(13):
                    t = (i + .6) / 13.6
                    k = min(len(spots) - 2, int(t * (len(spots) - 1)))
                    a = spots[k].lerp(spots[k + 1], t * (len(spots) - 1) - k)
                    along = (spots[k + 1] - spots[k]).normalized()
                    across = along.cross(Vector((0, 1, .3))).normalized()
                    for side in (-1, 1):
                        tip = a + (across * side + along * .55).normalized() * comb * sin(pi * (.12 + .82 * t))
                        self.model.tube("core", [a, tip], [.0011, .0004], comb_color or color, 5)

    def save(self):
        self.model.save(FOLDER, still=True)


# --- Butterflies and moths ------------------------------------------------------------------------

def butterfly(name, k, fore, hind, *, fur, belly, eye="3a2b2b", outline=FORE, rear=HIND, feeler=INK, club=INK, legs=INK, thick=1.0):
    """"fore" and "hind" are pairs of paints from above and below. "belly" paints its abdomen."""
    body = Body(name, [((0, .000, -.050), .0135 * thick, (1.05, 1, .95)), ((0, .001, -.026), .0165 * thick, (1, 1, 1)), ((0, .001, -.008), .0155 * thick, (1, 1, 1.2)),
                       *(((0, -.002 - .004 * i / 9, .012 + .0085 * i), (.0112 - .0042 * (i / 9) ** 2) * thick, (1, .96, 1.1)) for i in range(10))],
                lambda p, n: blend(tone(fur), blend(belly(p, n), tone(belly(p, n), .72), .6 * smooth(.35, .9, sin(p.z * 560))), smooth(.002, .010, p.z)), voxel=.0020, triangles=4200)
    body.fur(-.044, .004, .0100, lambda p, _: tone(fur), gap=.0036, thick=.0011)
    body.eyes(.0095 * thick, .003, -.056, (.0058, .0068, .0064), eye)
    body.legs(legs, .0015, -.042, ((-.030, -.056, .036), (-.018, -.016, .044), (-.006, .026, .042)))
    body.feelers((.004, .009, -.058), ((0, 0, 0), (.010, .014, -.024), (.022, .026, -.052), (.026, .029, -.060), (.028, .030, -.066)), (.0013, .0010, .0011, .0026, .0014), lambda t: blend(feeler, club, smooth(.75, .82, t)))
    # Its tongue, rolled up.
    body.model.tube("core", [(0, -.006, -.062), (0, -.013, -.068), (0, -.019, -.063), (0, -.016, -.058), (0, -.012, -.060)], [.0016, .0014, .0012, .0011, .0008], "6b5648", 6)
    body.save()
    Wing(name, k, ((outline, *fore), (rear, *hind)))


def moth(name, k, fore, hind, *, fur, belly, eye="2f2629", outline=FORE_MOTH, rear=HIND_MOTH, feeler="8a7258", comb=0.0, legs="6b5648", stout=1.0, long=1.0, woolly=.0125, streaks=None):
    """Stout and furry. "comb" is how far its feathered feelers reach."""
    coat = lambda p, n=None: tone(fur) if not streaks else streaks(p, n)

    def ringed(p, n):
        return blend(coat(p, n), belly(p, n), smooth(.006, .014, p.z))
    body = Body(name, [((0, -.002, -.046), .0140 * stout, (1.05, 1, .95)), ((0, .002, -.024), .0225 * stout, (1.04, 1, 1.05)), ((0, .001, -.004), .0205 * stout, (1, 1, 1.1)),
                       *(((0, -.002 - .005 * i / 9, .014 + .0078 * long * i), (.0190 - .0105 * (i / 9) ** 1.7) * stout, (1, .92, 1.1)) for i in range(10))], ringed, voxel=.0026, triangles=4600)
    body.fur(-.046, .012, woolly, coat, gap=.0046, thick=.0014)
    body.fur(.012, .10 * long, woolly * .55, belly, gap=.0050, thick=.0012, lean=(0, .0, 1.8), seed=8)
    body.eyes(.0115 * stout, .001, -.053, (.0056, .0066, .0064), eye)
    body.legs(legs, .0021, -.042, ((-.030, -.054, .040), (-.018, -.016, .050), (-.006, .026, .048)))
    if comb:
        body.feelers((.003, .011, -.050), ((0, 0, 0), (.009, .015, -.008), (.023, .027, -.020), (.039, .034, -.032)), (.0016, .0014, .0011, .0006), feeler, comb)
    else:
        body.feelers((.003, .011, -.050), ((0, 0, 0), (.008, .016, -.010), (.024, .032, -.030), (.044, .040, -.046)), (.0019, .0018, .0013, .0005), feeler)
    body.save()
    Wing(name, k, ((outline, *fore), (rear, *hind)), bow=.012)


def striped(a, b, step=360, share=.0):
    """An abdomen in rings of two colors."""
    return lambda p, n: blend(a, b, smooth(share - .25, share + .25, sin(p.z * step)))


def common_blue():
    blue, violet, gray, orange = "7b92cf", "8f8fce", "b3a18c", "d98b4a"

    def top(q):
        c = blend(blend(violet, blue, smooth(.1, .5, q.f)), "a9bce6", .35 * smooth(.4, .9, sin(q.s * 60)) * smooth(.3, .6, q.f))
        c = veins(c, q, "5f70a8", .35)
        c = blend(c, INK, rim(q, .0105, .18, .74))
        return blend(c, "f7f3ea", rim(q, .0058, .20, .72))

    def under(q):
        c = blend(gray, "8fa3bf", .7 * smooth(.38, .12, q.f))
        c = blend(c, orange, .95 * row(q, .017, .0085, .30, .70, 6, .8))
        spots = max(row(q, .040, .0042, .26, .74, 6), row(q, .072, .0042, .34, .70, 3), disc(q, .070, -.030, .0045), disc(q, .055, .030, .0042))
        halo = max(row(q, .040, .0075, .26, .74, 6), row(q, .072, .0075, .34, .70, 3), disc(q, .070, -.030, .0080), disc(q, .055, .030, .0075))
        c = blend(blend(c, "f3ead9", .9 * halo), INK, spots)
        return blend(c, "f7f3ea", rim(q, .005, .20, .72))
    butterfly("common_blue", .86, (top, under), (top, under), fur="8f9cc4", belly=lambda p, n: blend("5f6a8c", "cfc9c0", smooth(.2, -.4, n.y)), feeler="6b5f5c")


def clouded_yellow():
    gold, border, lemon = "e2a93f", "4a3a34", "d9c25e"

    def fore(q):
        c = veins(tone(gold), q, "c98a34", .45)
        c = blend(c, border, rim(q, .034, .36, .80, .05, .10, 5))
        # Yellow veins cross the dark border.
        c = veins(c, q, "ecc873", .7 * rim(q, .030, .42, .72))
        return blend(c, INK, disc(q, .098, -.046, .0085, .0095))

    def hind(q):
        c = veins(blend(gold, "b9983f", .4), q, "c98a34", .4)
        c = blend(c, border, rim(q, .026, .20, .70, .05, .10, 5))
        return blend(c, "e8843a", disc(q, .078, .040, .0125))

    def under(q):
        c = veins(tone(lemon), q, "b9a04a", .35)
        c = blend(c, "a8644a", .8 * row(q, .032, .0032, .28, .72, 6))
        return blend(c, "a8644a", rim(q, .003, .2, .72))
    fore_under = lambda q: blend(blend(under(q), gold, .6 * smooth(.6, .3, q.f)), INK, disc(q, .098, -.046, .0075))
    hind_under = lambda q: rings(under(q), q, .078, .040, .0120, ((1, "a8644a"), (.66, "f6efdc")))
    butterfly("clouded_yellow", .98, (fore, fore_under), (hind, hind_under), fur="b9a55e", belly=lambda p, n: tone("cdb258"), eye="7f9a5a", feeler="b8605a", club="b8605a", legs="c98a6a")


def orange_tip():
    white, orange = "efe7d6", "e58a3c"

    def fore(q):
        c = veins(tone(white), q, "d5cbb8", .45)
        c = blend(c, orange, smooth(.094, .099, q.x - .22 * (q.z + .04)))
        c = blend(c, "5a4a46", smooth(.182, .190, q.x - .45 * q.z - .028 + .003 * sin(q.s * 120)) * smooth(-.02, -.04, q.z))
        c = blend(c, "8a8079", .7 * smooth(.030, .006, q.f * .15))
        return blend(c, INK, disc(q, .094, -.050, .0058))

    def hind(q):
        return blend(veins(tone(white), q, "d5cbb8", .45), "b4b89c", .35 * marbled(q))

    def marbled(q):
        return smooth(-.10, .25, sin(q.x * 118 + 2.2 * sin(q.z * 92)) + sin(q.z * 126 + 2 * sin(q.x * 84)) - .35)
    fore_under = lambda q: blend(blend(fore(q), white, .25), "9aa06a", .8 * smooth(.150, .165, q.x) * marbled(q))
    butterfly("orange_tip", .92, (fore, fore_under), (hind, lambda q: blend(white, "8b9458", .92 * marbled(q))), fur="8e8f88", belly=lambda p, n: blend("6f6d6c", "d9d3c4", smooth(.2, -.4, n.y)), feeler="8a8079", club="e8e0cf")


def peacock():
    red, brown = "b0503a", "6b5a50"
    fore_edge = ((.004, -.012), (.060, -.054), (.118, -.094), (.158, -.116), (.182, -.112), (.180, -.092), (.162, -.062), (.164, -.034), (.154, -.012), (.148, .018), (.100, .022), (.050, .014), (.004, .008))
    hind_edge = ((.004, -.004), (.060, -.014), (.108, -.004), (.136, .024), (.144, .056), (.136, .080), (.140, .098), (.122, .104), (.096, .120), (.062, .118), (.036, .098), (.018, .060), (.004, .014))

    def fore(q):
        c = blend(veins(tone(red), q, "93402f", .45), "7d3a2e", .5 * smooth(.35, .1, q.f))
        c = blend(c, brown, rim(q, .017, .40, .80, .04))
        # Black patches along the front, with straw between them.
        front = smooth(.030, .024, q.d) * smooth(.42, .36, q.s)
        c = blend(c, blend("d9b46c", INK, max(disc(q, .068, -.056, .015), disc(q, .112, -.082, .015, .020))), front)
        c = rings(c, q, .146, -.082, .0290, ((1, "e2bb6d"), (.86, INK), (.74, "a84a3c"), (.48, "56566e")))
        for x, z in ((.168, -.078), (.162, -.064), (.153, -.054)):
            c = blend(c, "cfd9ec", disc(q, x, z, .0036))
        return c

    def hind(q):
        c = blend(veins(tone(red), q, "93402f", .45), "6d4a3e", smooth(.55, .25, q.f))
        c = blend(c, brown, rim(q, .018, .22, .78, .04))
        return rings(c, q, .108, .030, .0270, ((1, "cbbfa8"), (.80, INK), (.56, "6f86c4"), (.30, INK)))

    def under(q):
        c = blend("463c3c", "2e2a30", .5 + .5 * sin(q.f * 34 + 3 * sin(q.s * 40)))
        return blend(c, "6b5d55", .4 * rim(q, .012, .2, .8))
    butterfly("peacock", 1.04, (fore, under), (hind, under), fur="6d4a3a", belly=lambda p, n: tone("4d3a34"), outline=fore_edge, rear=hind_edge, feeler="4a3f40", club="c98a4a")


def small_copper():
    copper, brown = "dd7f3a", "6d5145"

    def fore(q):
        c = veins(tone(copper), q, "bd6630", .4)
        c = blend(c, brown, rim(q, .018, .38, .80, .04))
        for x, z, r in ((.066, -.034, .0060), (.094, -.050, .0068), (.120, -.074, .0062), (.134, -.076, .0058), (.146, -.072, .0055), (.132, -.044, .0066), (.130, -.026, .0066), (.120, -.008, .0066), (.114, .006, .0055)):
            c = blend(c, INK, disc(q, x, z, r))
        return c

    def hind(q):
        c = blend(brown, "8a6a58", .4 * smooth(.3, .9, sin(q.s * 50)))
        c = blend(c, copper, smooth(.032, .029, q.d) * smooth(.008, .011, q.d) * smooth(.24, .30, q.s) * smooth(.78, .72, q.s))
        return blend(c, INK, row(q, .010, .0048, .28, .74, 6))
    fore_under = lambda q: blend(fore(q), "e2ab74", .55)
    hind_under = lambda q: blend(blend("b49a80", "8d735f", .7 * dabs(q.x * 6, q.z * 6, 4, 4, .14, .14)), "c9714a", .7 * row(q, .012, .0055, .30, .72, 6, .5))
    butterfly("small_copper", .82, (fore, fore_under), (hind, hind_under), fur="7d5f4c", belly=lambda p, n: blend("5f473d", "c4a98c", smooth(.1, -.5, n.y)))


def small_white():
    white, gray = "efe8d8", "6f6a6c"

    def fore(q):
        c = blend(veins(tone(white), q, "d3cbbb", .45), "a9a29a", .5 * smooth(.30, .05, q.f))
        c = blend(c, gray, smooth(.190, .198, q.x - .50 * q.z - .020 + .003 * sin(q.s * 130)) * smooth(-.03, -.05, q.z))
        return blend(c, gray, .95 * max(disc(q, .118, -.034, .0105), disc(q, .112, -.004, .0090)))
    hind = lambda q: blend(blend(veins(tone(white), q, "d3cbbb", .45), "a9a29a", .45 * smooth(.35, .05, q.f)), gray, .9 * disc(q, .092, .002, .0088, .0070))
    hind_under = lambda q: blend(veins(tone("e6dba6"), q, "c4b77e", .4), "a5a07c", .4 * dabs(q.x * 8, q.z * 8, 6, 6, .12, .12))
    fore_under = lambda q: blend(blend(fore(q), white, .30), "e6dba6", .9 * smooth(.188, .198, q.x - .50 * q.z - .020))
    butterfly("small_white", .96, (fore, fore_under), (hind, hind_under), fur="8b8a8c", belly=lambda p, n: blend("7b797c", "e4dcc8", smooth(.2, -.4, n.y)), eye="8fa06a", feeler="6f6a6c", club="e8e0cf")


def butterfly_guest():
    """The one that comes to the dish: a painted lady."""
    orange = "db8d58"

    def fore(q):
        c = blend(veins(tone(orange), q, "b56b42", .4), "8a5f49", .7 * smooth(.40, .15, q.f))
        c = blend(c, INK, smooth(.150, .160, q.x - .40 * q.z - .012))
        for x, z, r in ((.086, -.040, .012), (.108, -.056, .012), (.110, -.022, .010), (.120, -.004, .0085)):
            c = blend(c, INK, disc(q, x, z, r))
        for x, z, r in ((.142, -.088, .0095), (.158, -.074, .0060), (.156, -.058, .0050), (.166, -.098, .0045)):
            c = blend(c, "f6eee0", disc(q, x, z, r))
        return blend(c, "7a5b4b", rim(q, .006, .40, .78))

    def hind(q):
        c = blend(veins(tone(orange), q, "b56b42", .4), "8a5f49", .75 * smooth(.50, .20, q.f))
        c = blend(c, INK, row(q, .032, .0060, .26, .74, 5))
        c = blend(c, INK, row(q, .017, .0048, .26, .74, 7, .8))
        return blend(c, "7a5b4b", rim(q, .007, .22, .78))
    under = lambda q: rings(rings(blend("c9b092", "8f745c", .6 * smooth(.2, .8, sin(q.x * 90 + 3 * sin(q.z * 70)))), q, .110, .050, .0105, ((1, "e6d6b0"), (.7, "5a6f8c"), (.35, INK))), q, .086, .082, .0105, ((1, "e6d6b0"), (.7, "5a6f8c"), (.35, INK)))
    butterfly("butterfly", 1.0, (fore, lambda q: blend(fore(q), "e6b89a", .45)), (hind, under), fur="8f6a4f", belly=lambda p, n: blend("8a6148", "d9b994", smooth(.1, -.5, n.y)), club="e8d6b8")


def luna_moth():
    green, maroon = "b5d6a6", "8a4a5a"
    fore_edge = ((.004, -.012), (.060, -.058), (.120, -.096), (.176, -.112), (.192, -.100), (.180, -.066), (.166, -.024), (.152, .014), (.126, .034), (.080, .028), (.036, .018), (.004, .010))
    hind_edge = ((.004, .000), (.056, .000), (.104, .014), (.126, .044), (.120, .078), (.104, .106), (.096, .140), (.102, .180), (.112, .222), (.106, .240), (.092, .226), (.080, .186), (.072, .146), (.058, .118), (.034, .086), (.014, .048), (.004, .016))

    def spot(c, q, x, z):
        return rings(c, q, x, z, .0100, ((1, INK), (.80, "e6cf86"), (.50, "f7f3e2")))

    def fore(q):
        c = veins(blend(green, "dcebc9", .5 * smooth(.45, .1, q.f)), q, "8fb585", .40, 9)
        c = blend(c, maroon, smooth(.0070, .0055, q.d) * smooth(.46, .42, q.s))
        c = blend(c, "e4d79a", .8 * rim(q, .004, .46, .80))
        return spot(c, q, .108, -.056)

    def hind(q):
        c = veins(blend(green, "dcebc9", .6 * smooth(.35, .1, q.f)), q, "8fb585", .40, 9)
        c = blend(c, "e4d79a", .8 * rim(q, .004, .2, .9))
        return spot(c, q, .070, .046)
    moth("luna_moth", 1.10, (fore, lambda q: blend(fore(q), "cfe2bd", .4)), (hind, lambda q: blend(hind(q), "cfe2bd", .4)), fur="f3eee0", belly=lambda p, n: tone("efe9d8"), outline=fore_edge, rear=hind_edge, feeler="b59a5a", comb=.019, legs=maroon)


def rosy_maple_moth():
    pink, yellow = "e08fa4", "ecd47e"
    # A broad yellow band slants across its pink forewing.
    fore = lambda q: blend(blend(pink, "eab0bb", .4 * smooth(.3, .9, sin(q.s * 46))), yellow, smooth(.055, .068, q.x + .22 * q.z) * smooth(.140, .124, q.x + .12 * q.z))
    hind = lambda q: blend(blend(yellow, "f6e8b4", .5 * smooth(.5, .1, q.f)), pink, .75 * rim(q, .026, .22, .62, .08))
    moth("rosy_maple_moth", .82, (fore, lambda q: blend(fore(q), yellow, .4)), (hind, hind), fur="ecd27a", belly=lambda p, n: blend("ecd27a", "f0dc9c", .5), feeler="cf8a94", comb=.011, legs="d98a9c", woolly=.0165)


def cinnabar_moth():
    dark, red = "4b464e", "c24a43"

    def fore(q):
        c = blend(dark, "5d5660", .4 * smooth(.3, .9, sin(q.s * 50)))
        c = blend(c, red, smooth(.018, .015, q.d) * smooth(.0055, .0075, q.d) * smooth(.07, .12, q.s) * smooth(.40, .36, q.s))
        c = blend(c, red, max(disc(q, .163, -.052, .0120, .0100), disc(q, .140, .010, .0115, .0100)))
        return blend(c, red, .85 * smooth(.012, .009, q.d) * smooth(.004, .006, q.d) * smooth(.80, .86, q.s))
    hind = lambda q: blend(blend(red, "a63d3a", .3 * smooth(.4, .9, sin(q.s * 44))), dark, rim(q, .0065, .02, .74))
    moth("cinnabar_moth", .84, (fore, fore), (hind, hind), fur="3f3b42", belly=lambda p, n: tone("3f3b42"), feeler="37333a", legs="37333a", stout=.80, woolly=.0085)


def white_ermine():
    white = "efe7d8"
    dots = [(.052, -.026), (.078, -.050), (.108, -.068), (.140, -.082), (.070, -.012), (.096, -.030), (.126, -.050), (.154, -.060), (.084, .012), (.112, -.006), (.140, -.024), (.128, .018), (.106, .026), (.056, .010)]
    fore = lambda q: blend(veins(tone(white), q, "ddd2c0", .45), INK, max(disc(q, x, z, .0042) for x, z in dots))
    hind = lambda q: blend(veins(tone(white), q, "ddd2c0", .45), INK, max(disc(q, .080, .040, .0050), disc(q, .112, .074, .0038), disc(q, .090, .092, .0034)))

    def belly(p, n):
        # Yellow, with a row of black spots down its back.
        c = blend("e2b04c", white, smooth(-.1, -.5, n.y if n else 1))
        return blend(c, INK, smooth(.15, .5, sin(p.z * 470)) * smooth(.0085, .0060, abs(p.x)) * smooth(-.002, .004, p.y))
    moth("white_ermine", .84, (fore, fore), (hind, hind), fur=white, belly=belly, feeler=INK, comb=.006, legs="4a4248", woolly=.0165)


def garden_tiger():
    brown, cream, orange, blue = "6b4a3c", "f0e4cb", "d9713c", "3b4561"

    def fore(q):
        # Cream rivers between brown patches.
        lines = [abs(q.x - .052 + .25 * (q.z + .01) + .006 * sin(q.z * 90)), abs(q.x - .092 + .30 * (q.z + .02) + .007 * sin(q.z * 80 + 1)), abs(q.x - .132 - .10 * (q.z + .03) + .007 * sin(q.z * 84 + 2)),
                 abs(q.z + .016 + .34 * (q.x - .10) + .006 * sin(q.x * 90)) + max(0, .092 - q.x) + max(0, q.x - .175), abs(q.z - .024 - .3 * (.12 - q.x) + .003 * sin(q.x * 80))]
        return blend(blend(brown, "553a32", .4 * smooth(.3, .9, sin(q.s * 50))), cream, 1 - smooth(.0038, .0058, min(lines)))

    def hind(q):
        c = veins(tone(orange), q, "bd5c33", .35)
        for x, z, r in ((.066, .020, .0125), (.106, .034, .0130), (.092, .068, .0140), (.062, .076, .0110), (.116, .066, .0100)):
            c = blend(blend(c, INK, disc(q, x, z, r)), blue, disc(q, x, z, r * .74))
        return c
    moth("garden_tiger", 1.0, (fore, lambda q: blend(fore(q), "c99a72", .4)), (hind, hind), fur="634538", belly=lambda p, n: blend(orange, INK, .9 * smooth(.35, .6, sin(p.z * 430)) * smooth(.010, .007, abs(p.x)) * smooth(-.003, .004, p.y)), feeler=cream, legs="b5563a", stout=1.12)


def light_emerald():
    green, line = "c3d2a6", "8a9a6c"
    hind_edge = ((.004, .000), (.054, -.006), (.102, .006), (.132, .034), (.136, .062), (.146, .080), (.122, .096), (.090, .112), (.056, .108), (.030, .084), (.014, .048), (.004, .016))
    fore_edge = ((.004, -.012), (.060, -.048), (.120, -.082), (.170, -.106), (.192, -.104), (.180, -.070), (.166, -.028), (.152, .014), (.128, .036), (.080, .032), (.036, .020), (.004, .010))

    def lines(c, q, *at):
        for x, lean in at:
            d = q.x - x - lean * q.z
            c = blend(c, line, .80 * (1 - smooth(.0018, .0046, abs(d))))
        return c
    fore = lambda q: blend(lines(veins(tone(green), q, "a5b888", .3), q, (.074, -.15), (.130, -.10)), "a85c48", disc(q, .188, -.102, .0085))
    hind = lambda q: lines(veins(tone(green), q, "a5b888", .3), q, (.098, -.18))
    moth("light_emerald", .96, (fore, fore), (hind, hind), fur="dfe3c6", belly=lambda p, n: tone("d8ddbe"), outline=fore_edge, rear=hind_edge, feeler="b3a27a", stout=.74, legs="b3a27a", woolly=.0080)


def elephant_hawk_moth():
    olive, pink = "9a8f56", "cf6f88"
    fore_edge = ((.004, -.014), (.060, -.052), (.126, -.080), (.184, -.092), (.204, -.082), (.182, -.050), (.148, -.014), (.112, .014), (.074, .024), (.036, .018), (.004, .010))
    hind_edge = ((.004, .002), (.044, .000), (.084, .008), (.108, .024), (.104, .044), (.080, .060), (.050, .064), (.026, .052), (.012, .034), (.004, .016))

    def fore(q):
        c = blend(olive, "b1a668", .5 * smooth(.3, .9, sin(q.s * 40)))
        c = blend(c, pink, smooth(.0085, .0065, q.d) * smooth(.40, .36, q.s))
        c = blend(c, pink, .95 * smooth(.0055, .0035, abs(q.x - .108 - .95 * (q.z + .02))) * smooth(.30, .34, q.f))
        c = blend(c, pink, .95 * rim(q, .017, .42, .72, .04))
        return blend(c, "f3ead9", disc(q, .076, -.036, .0036))
    hind = lambda q: blend(blend(pink, INK, smooth(.066, .054, q.x + .2 * q.z)), "f3e3dc", rim(q, .0035, .2, .8))

    def streaks(p, n):
        # Rosy lines run down an olive back.
        c = blend(olive, pink, smooth(.0030, .0018, abs(abs(p.x) - .0100)) * smooth(-.010, -.002, p.y))
        c = blend(c, pink, smooth(.0022, .0012, abs(p.x)) * smooth(.012, .018, p.z) * smooth(0, .004, p.y))
        return blend(c, pink, smooth(-.004, -.012, p.y))
    moth("elephant_hawk_moth", 1.06, (fore, lambda q: blend(fore(q), pink, .45)), (hind, lambda q: blend(pink, olive, .45 * smooth(.7, .3, q.f))), fur=olive, belly=streaks, streaks=streaks, outline=fore_edge, rear=hind_edge, feeler="efe0d2", stout=1.02, long=1.22, legs="efe0d2", woolly=.0070)


def magpie_moth():
    white, yellow = "efe7d8", "e2ab4c"

    def fore(q):
        c = veins(tone(white), q, "ded4c2", .35)
        c = blend(c, yellow, max(1 - smooth(.0055, .0085, abs(q.x - .116 + .10 * q.z)), smooth(.026, .018, q.x)))
        spots = max(row(q, .008, .0072, .42, .74, 6), row(q, .010, .0085, .10, .40, 4, .9),
                    *(disc(q, .1045 - .10 * z, z, .0068, .0074) for z in (-.066, -.048, -.030, -.012, .006, .024)),
                    *(disc(q, .1285 - .10 * z, z, .0060, .0074) for z in (-.074, -.056, -.038, -.020, -.002, .016)), disc(q, .062, -.022, .0110, .0085), disc(q, .034, -.008, .0065))
        return blend(c, INK, spots)
    hind = lambda q: blend(veins(tone(white), q, "ded4c2", .35), INK, max(row(q, .008, .0064, .26, .74, 7), row(q, .038, .0052, .28, .72, 6), disc(q, .062, .034, .0070)))

    def belly(p, n):
        return blend(yellow, INK, max(smooth(.2, .5, sin(p.z * 480)) * smooth(.0055, .0036, abs(p.x)) * smooth(0, .004, p.y), smooth(.2, .5, sin(p.z * 480)) * smooth(.0040, .0024, abs(abs(p.x) - .0115))))
    moth("magpie_moth", .92, (fore, fore), (hind, hind), fur=yellow, belly=belly, streaks=lambda p, n=None: blend(yellow, INK, smooth(.0090, .0070, sqrt(p.x ** 2 + (p.z + .020) ** 2)) * smooth(.004, .008, p.y)), feeler=INK, stout=.78, legs=INK, woolly=.0075)


def polyphemus_moth():
    tan, pale, rose = "c09468", "dcbb91", "bd7d78"

    def lines(c, q, at, a=.0, b=1.0):
        d = q.d - at
        return blend(blend(c, "5f463f", (1 - smooth(.0022, .0042, abs(d))) * smooth(a, a + .04, q.s) * smooth(b, b - .04, q.s)), rose, .9 * (1 - smooth(.0020, .0036, abs(d + .0062))) * smooth(a, a + .04, q.s) * smooth(b, b - .04, q.s))

    def fore(q):
        c = blend(blend(tan, pale, .6 * smooth(.55, .85, q.f)), "a98a7a", .6 * smooth(.024, .010, q.d) * smooth(.44, .38, q.s))
        c = blend(c, "a5705c", .6 * (1 - smooth(.0022, .0048, abs(q.x - .052 - .010 * sin(q.z * 70)))))
        c = lines(c, q, .026, .42, .76)
        return rings(c, q, .104, -.044, .0105, ((1, INK), (.82, "e6c064"), (.56, "f3ead2")))

    def hind(q):
        c = blend(tan, pale, .5 * smooth(.6, .9, q.f))
        c = lines(c, q, .022, .20, .84)
        c = blend(c, INK, disc(q, .070, .040, .0270, .0220, -.5))
        c = blend(c, "7d90b5", .85 * disc(q, .064, .036, .0180, .0130, -.5))
        return rings(c, q, .074, .044, .0135, ((1, INK), (.84, "e6c064"), (.52, "f3ead2")))
    dusty = lambda q: blend(blend("b99a80", "8c6f60", .7 * smooth(.2, .8, sin(q.f * 30 + 2 * sin(q.s * 30)))), rose, .3 * smooth(.6, 1, q.f))
    moth("polyphemus_moth", 1.12, (fore, dusty), (hind, dusty), fur="b58b63", belly=lambda p, n: tone("bd946b"), feeler="b58b55", comb=.017, stout=1.05, woolly=.0150)


def cecropia_moth():
    gray, brick, white = "6d5c57", "b5533f", "efe3cd"

    def base(q, first, last):
        c = blend(blend(gray, "8a7770", .5 * smooth(.3, .9, sin(q.s * 60 + q.f * 9))), "7b4238", .55 * smooth(.35, .1, q.f))
        # One red and white band runs across every wing.
        at = q.f - .66
        c = blend(c, white, smooth(-.040, -.030, at) * smooth(.012, .004, at) * smooth(first, first + .05, q.s) * smooth(last, last - .05, q.s))
        c = blend(c, brick, smooth(.000, .010, at) * smooth(.085, .070, at) * smooth(first, first + .05, q.s) * smooth(last, last - .05, q.s))
        c = blend(c, "c9b290", .85 * smooth(.014, .011, q.d) * smooth(.0045, .0065, q.d) * smooth(first, first + .05, q.s) * smooth(last, last - .05, q.s))
        return c

    def moon(c, q, x, z, turn):
        c = blend(c, INK, disc(q, x, z, .0165, .0095, turn))
        c = blend(c, brick, disc(q, x, z, .0140, .0074, turn))
        return blend(c, white, disc(q, x, z, .0112, .0050, turn))

    def fore(q):
        c = blend(base(q, .28, .84), "a06a55", .6 * disc(q, .030, -.012, .030))
        c = moon(c, q, .092, -.040, -1.0)
        return rings(c, q, .166, -.080, .0088, ((1, "c5b7c9"), (.72, INK)))
    hind = lambda q: moon(base(q, .10, .90), q, .070, .040, .5)

    def belly(p, n):
        return blend(brick, white, smooth(.25, .55, sin(p.z * 430)))
    moth("cecropia_moth", 1.16, (fore, lambda q: blend(fore(q), "93807a", .35)), (hind, lambda q: blend(hind(q), "93807a", .35)), fur=brick, belly=belly, streaks=lambda p, n=None: blend(brick, white, smooth(-.040, -.044, p.z) * smooth(-.052, -.048, p.z)), feeler="5b4a40", comb=.019, stout=1.15, legs=brick, woolly=.0150)


# --- Bees -----------------------------------------------------------------------------------------

BEE_FORE = ((.002, -.006), (.038, -.020), (.080, -.026), (.112, -.018), (.124, -.002), (.114, .016), (.080, .024), (.038, .016), (.002, .006))
BEE_HIND = ((.002, .006), (.032, .010), (.058, .018), (.076, .032), (.070, .045), (.046, .046), (.022, .034), (.002, .016))


def bee(name, coat, *, fur=(-.056, .012), long=.0085, belly_fur=0.0, big=1.0, tail=1.0, slim=1.0, face=1.0, legs="3d3338", pollen=None, eye="2f2628", pale="d6cfc3", vein="8d7863", smoky=None, tongue=False, shin=None, gap=.0050, k=1.0):
    """"coat" gets a place and paints fur and skin alike. "tail" is how long the abdomen is."""
    parts = [((0, -.006, -.066), .0205 * big, (1.10, 1.04, .84 * face)), ((0, -.012, -.066 - .006 * face), .0150 * big, (1, 1.15, .9 * face)),
             ((0, .002, -.024), .0330 * big, (1.02, 1, 1.0)), ((0, .000, .002), .0165, (1, 1, 1))]
    for i in range(9):
        t = i / 8
        r = (.0215 + .0135 * sin(pi * min(1, .18 + t * .62))) * (1 - .62 * smooth(.55, 1, t)) * slim * big
        parts.append(((0, -.001 - .012 * t * t, .016 + .072 * tail * t), r, (1.04, .94, 1)))
    body = Body(name, parts, lambda p, n: blend(coat(p, n), "4a3a3c", .55 * smooth(.45, .9, -n.y) * smooth(.01, .02, p.z)), voxel=.0032, triangles=5200)
    if long:
        body.fur(fur[0], fur[1], long, lambda p, _: coat(p, None), gap=gap, thick=.0016, low=-.032)
    if belly_fur:
        body.fur(.012, .10 * tail, belly_fur, lambda p, _: coat(p, None), gap=gap, thick=.0015, low=-.030, lean=(0, .0, 1.7), seed=9)
    # Tall oval eyes at the sides of its face.
    body.eyes(.0175 * big, -.003, -.071 * (.5 + .5 * big), (.0068, .0130, .0088), eye, .6)
    body.legs(legs, .0034 * (.6 + .4 * big), -.060, ((-.040, -.066, .046), (-.026, -.018, .056), (-.010, .036, .054)), 1.3, shin)
    if pollen:
        body.pollen(.026, .0520, -.040, pollen)
    body.feelers((.0060, .004, -.084 * (.5 + .5 * big)), ((0, 0, 0), (.007, .013, -.010), (.013, .008, -.030), (.017, .000, -.046)), (.0024, .0021, .0024, .0014), "3a3034")
    if tongue:
        body.model.tube("core", [(0, -.026, -.074), (0, -.038, -.060), (0, -.044, -.030), (0, -.044, .010)], [.0026, .0020, .0016, .0008], "6b4c3a", 6)
    body.save()

    def clear(q):
        c = tone(pale) if not smoky else smoky(q)
        c = veins(c, q, vein, .75, 7, .034)
        # Two cross veins, and a small dark mark on the front edge.
        c = blend(c, vein, .60 * (1 - smooth(.010, .026, abs(q.f - .52 - .05 * sin(q.s * 24)))) * smooth(.14, .2, q.s) * smooth(.86, .8, q.s))
        c = blend(c, vein, .60 * (1 - smooth(.010, .024, abs(q.f - .76 + .04 * sin(q.s * 19)))) * smooth(.2, .26, q.s) * smooth(.8, .74, q.s))
        return blend(c, vein, .85 * smooth(.0040, .0022, q.d) * smooth(.50, .44, q.s))
    Wing(name, k, ((BEE_FORE, clear, clear), (BEE_HIND, clear, clear)), bow=.007, across=40, along=16)


def cut(z, at, soft=.0016):
    return smooth(at - soft, at + soft, z)


def zones(*steps):
    """Colors along the body: the first, and then [from where, color] of each next one."""
    def coat(p, n):
        c = tone(steps[0])
        for at, color in steps[1:]:
            c = blend(c, color, cut(p.z, at))
        return c
    return coat


def banded(thorax, dark, pale, start, step, wide, count, base=None):
    """A furry thorax and an abdomen with narrow pale bands."""
    def coat(p, n):
        c = blend(thorax, dark, cut(p.z, .010))
        for i in range(count):
            c = blend(c, pale, .95 * (1 - smooth(wide * .8, wide * 1.2, abs(p.z - start - step * i))))
        return blend(base, c, cut(p.z, -.052)) if base else c
    return coat


def western_honey_bee():
    amber, brown = "c98f4b", "57403a"

    def coat(p, n):
        if p.z < .010:
            return blend("6b5140", "a98560", smooth(-.004, .016, p.y))
        ring = sin((p.z - .012) * 440)
        return blend(blend(amber, brown, smooth(.050, .085, p.z) * .55), brown, .92 * smooth(.05, .40, ring))
    bee("western_honey_bee", coat, slim=.90, big=.92, tail=1.10, belly_fur=.0, pollen="dfa53f", legs="4d3b36", long=.0080)


def blue_orchard_bee():
    blue, deep = "44608a", "2f4262"
    coat = lambda p, n: blend(blend(blue, deep, smooth(.004, -.02, p.y)), "6d8bb0", .5 * smooth(.2, .7, sin(p.z * 420)) * cut(p.z, .012) * smooth(.004, .014, p.y))
    bee("blue_orchard_bee", coat, slim=.98, tail=.92, long=.0050, big=.94, legs="333a4c", vein="75706e", gap=.0040)


def bumble(name, *steps, **also):
    bee(name, zones(*steps), **({"belly_fur": .0085, "big": 1.12, "slim": 1.08, "fur": (-.060, .014), "long": .0110, "legs": "383138", "pollen": "dd9f3e"} | also))


def red_tailed_bumblebee():
    bumble("red_tailed_bumblebee", INK, (.060, "c4553a"))


def garden_bumblebee():
    yellow = "e0b44c"
    bumble("garden_bumblebee", INK, (-.054, yellow), (-.036, INK), (-.006, yellow), (.026, INK), (.064, "f1ebdc"), face=1.32)


def tree_bumblebee():
    bumble("tree_bumblebee", INK, (-.054, "b87443"), (.010, INK), (.062, "f3eddf"))


def early_bumblebee():
    yellow = "e3b94e"
    bumble("early_bumblebee", INK, (-.054, yellow), (-.034, INK), (.022, yellow), (.036, INK), (.070, "d07a44"), big=1.02)


def green_orchid_bee():
    green, light = "3f8a68", "7cc09a"
    coat = lambda p, n: blend(blend(green, "2b6350", smooth(.0, -.02, p.y)), light, .65 * smooth(.45, .9, sin(p.z * 400 + 1)) * smooth(.002, .014, p.y))
    bee("green_orchid_bee", coat, slim=1.0, tail=.88, long=0, legs="3c7d62", tongue=True, vein="6f7a70", pollen="3c7d62")


def tawny_mining_bee():
    fox, light = "bd6a38", "d98d4e"
    coat = lambda p, n: blend(blend(INK, blend(fox, light, .5 * smooth(.5, .9, sin(p.z * 300))), smooth(-.012, -.002, p.y)), INK, 1 - cut(p.z, -.056))
    bee("tawny_mining_bee", coat, long=.0095, belly_fur=.0085, slim=.98, big=.96)


def blue_banded_bee():
    coat = banded("b98350", "38343d", "a9cfdf", .024, .0155, .0030, 4, "c9a878")
    bee("blue_banded_bee", coat, long=.0090, slim=.98, eye="5f7a55", legs="4a4044")


def violet_carpenter_bee():
    black = "39344a"
    smoky = lambda q: blend("5b4f7d", "86689e", smooth(.3, .9, q.f) * smooth(-.2, .8, sin(q.s * 9 + 1)))
    bee("violet_carpenter_bee", lambda p, n: blend(black, "57507a", .45 * smooth(.010, .028, p.y) * cut(p.z, .012)), big=1.14, slim=1.10, long=.0060, legs="332f3c", smoky=smoky, vein="3d3557", k=1.08)


def bee_guest():
    """The solitary bee of the bee hotel: a red mason bee."""
    rust, dark = "b87244", "55403a"

    def coat(p, n):
        if p.z < -.054:
            return blend(dark, "d9c3a0", .4 * smooth(-.004, .010, p.y))
        return blend(blend("a87a52", "c99a68", smooth(0, .024, p.y)), blend(rust, dark, .75 * smooth(.35, .75, sin(p.z * 420))), cut(p.z, .010))
    bee("bee", coat, belly_fur=.0055, long=.0090, slim=.98)


# --- Dragonflies ----------------------------------------------------------------------------------

DART_FORE = ((.002, -.020), (.060, -.036), (.128, -.046), (.176, -.046), (.193, -.034), (.180, -.016), (.128, -.006), (.066, -.004), (.024, -.008), (.002, -.010))
DART_HIND = ((.002, .008), (.060, -.002), (.128, .000), (.172, .010), (.187, .024), (.168, .042), (.112, .056), (.056, .062), (.022, .056), (.006, .038), (.002, .020))


def dragonfly(name, thorax, tail, *, wing=None, eyes=("8a5a48", "b58a6a"), face="c9a878", stigma="4a3c38", club=None, wide=1.0, flat=1.0, long=1.0, legs="3a3034", vein="9a8c78", pale="ddd8cb", k=1.0, hind=DART_HIND):
    """"thorax" paints by place, "tail" by how far along the abdomen a point is, how far round it,
    from 0 on the back to 1 below, and which side. "club" gives its thickness."""
    # One wide head: the eyes are caps on its sides that meet on top, and the face is a wedge below.
    caps = [Vector((s * .0098, .0035, -.0600)) for s in (-1, 1)]
    balls = [*((at, .0142, (1.0, 1.0, .92)) for at in caps), ((0, -.0065, -.0655), .0096, (1.25, .95, .85)), ((0, -.002, -.046), .0120, (1.1, 1, 1)), ((0, .000, -.022), .0245, (.90, 1.12, 1.05)), ((0, .004, .000), .0225, (.90, 1.02, 1.2)), ((0, .002, .020), .0150, (1, 1, 1))]

    def coat(p, n):
        c = blend(face, thorax(p, n), smooth(-.048, -.044, p.z))
        # The face shows between the eyes in front, and widens downward.
        cap = smooth(-.0465, -.0490, p.z) * smooth(-.0012, .0012, abs(p.x) - max(0, .0042 - .9 * (p.y + .001)) * smooth(-.058, -.064, p.z)) * smooth(-.0105, -.0085, p.y)
        look = blend(eyes[0], eyes[1], smooth(.003, -.008, p.y))
        look = blend(look, tone(eyes[0], .62), .7 * (1 - smooth(.0004, .0014, abs(p.x))))
        side = Vector((-.45 if p.x < 0 else .25, .80, -.42)).normalized()
        return blend(c, blend(look, "fbf6ea", .75 * smooth(.955, .980, n.dot(side))), cap)
    body = Body(name, balls, coat, voxel=.0022, triangles=6200)
    m = body.model
    club = club or (lambda t: 1.0 - .22 * sin(pi * smooth(.05, .55, t)) - .10 * t)
    end = .016 + .212 * long
    coils = []
    for i in range(96):
        t = i / 95
        joint = (t * 9) % 1
        r = .0125 * club(t) * (1 - .06 * smooth(.88, 1.0, joint)) * sqrt(max(.02, 1 - (max(0, t - .955) / .045) ** 2)) * smooth(-.10, .02, t)
        ring = []
        for j in range(30):
            a = tau * j / 30
            c = calm(tail)(t, (1 - cos(a)) / 2, sin(a))
            ring.append((Vector((sin(a) * r * wide, .002 - .010 * t * t + cos(a) * r * flat, .014 + (end - .014) * t)), blend(c, tone(c, .62), .55 * smooth(.90, .99, joint))))
        coils.append(ring)
    m.surface(coils, "core")
    for s in (-1, 1):
        # Claspers.
        m.tube("core", [(s * .0032, -.008, end - .003), (s * .0050, -.008, end + .012)], [.0022, .0009], legs, 6)
    body.legs(legs, .0019, -.060, ((-.042, -.070, .034), (-.034, -.032, .044), (-.024, .012, .046)))
    body.feelers((.0040, .013, -.076), ((0, 0, 0), (.004, .005, -.008), (.007, .007, -.016)), (.0011, .0007, .0003), legs)
    body.save()

    def clear(rear):
        def paint(q):
            c = wing(q, rear) if wing else tone(pale)
            c = veins(c, q, vein, .38, 6, .042)
            c = blend(c, vein, .80 * smooth(.0034, .0018, q.d) * smooth(.50, .44, q.s))
            return blend(c, stigma, .95 * smooth(.0085, .0068, abs(q.x - .160 + .004 * rear)) * smooth(.0064, .0050, q.d) * smooth(.50, .46, q.s))
        return paint
    Wing(name, k, ((DART_FORE, clear(False), clear(False)), (hind, clear(True), clear(True))), bow=.005, across=56, along=22)


def line(d, wide):
    return 1 - smooth(wide * .8, wide * 1.2, abs(d))


def ruddy_darter():
    red = "b5423a"
    dragonfly("ruddy_darter", lambda p, n: blend("8a4a3c", "a86a4e", smooth(-.004, .012, p.y)), lambda t, a, s: blend(red, INK, .9 * line(t - .87, .045) * smooth(.30, .10, a) + .8 * smooth(.86, .98, a)),
              club=lambda t: 1.05 - .50 * smooth(.08, .30, t) * smooth(.62, .40, t) + .10 * smooth(.6, .8, t), eyes=("8f3f36", "a9a06a"), face="b5483c", stigma="7d3f36", legs="322d33", long=.92,
              wing=lambda q, rear: blend("ddd8cb", "d99a4a", .7 * smooth(.032, .014, q.x)))


def broad_bodied_chaser():
    blue, yellow = "93aec6", "dcb64e"

    def tail(t, a, s):
        c = blend(blue, "b5c8d6", .5 * smooth(.3, .0, a))
        c = blend(c, yellow, smooth(.80, .88, abs(s)) * smooth(.14, .18, t) * smooth(.62, .56, t) * smooth(.12, .22, (t * 9) % 1) * smooth(.95, .85, (t * 9) % 1))
        return blend(c, "4a4650", .8 * smooth(.90, .97, t))
    dragonfly("broad_bodied_chaser", lambda p, n: blend(blend("6d5038", "8a6b48", smooth(0, .02, p.y)), "b9c4c4", .8 * line(abs(p.x) - .012, .0035) * smooth(.004, .012, p.y)), tail, wide=1.95, flat=.72, long=.74,
              club=lambda t: .62 + .50 * sin(pi * min(1, .12 + t * .78)) ** .8 - .20 * smooth(.7, 1, t), eyes=("5f4a3e", "8a7a62"), face="6d5a48", wing=lambda q, rear: blend("ddd8cb", "4f3a33", .92 * smooth(.044 + .010 * rear, .030, q.x)))


def common_green_darner():
    green, blue = "78a060", "5f8fb8"
    dragonfly("common_green_darner", lambda p, n: blend(green, "5f8650", .5 * smooth(.0, -.02, p.y)), lambda t, a, s: blend(blend(blend(green, blue, smooth(.04, .10, t)), "6a5a70", .5 * smooth(.6, 1, t)), "3f3a46", .95 * smooth(.14, .07, a)),
              eyes=("6d7a4c", "a9b07c"), face="b9b86a", long=1.12, wing=lambda q, rear: blend("ddd8cb", "e0c98a", .45 * smooth(.05, .14, q.x)), stigma="9a7a48")


def wandering_glider():
    gold = "d9a24c"
    hind = ((.002, .008), (.060, -.002), (.128, .000), (.172, .010), (.187, .026), (.168, .048), (.116, .068), (.060, .080), (.022, .072), (.006, .046), (.002, .020))
    dragonfly("wandering_glider", lambda p, n: blend("b58a4e", "d6b06c", smooth(0, .02, p.y)), lambda t, a, s: blend(blend(gold, "c97a42", .55 * smooth(.25, .05, a)), INK, .85 * line(t - .92, .035) * smooth(.3, .1, a)),
              club=lambda t: 1.05 - .42 * smooth(.2, 1, t), eyes=("a04f3e", "b9a08c"), face="dcb45c", hind=hind, stigma="b5783f", legs="5a4840", long=.94)


def roseate_skimmer():
    pink, plum = "cf6f96", "8f6484"
    dragonfly("roseate_skimmer", lambda p, n: blend(plum, "a87a98", smooth(0, .02, p.y)), lambda t, a, s: blend(pink, "e09ab5", .5 * smooth(.25, .0, a)), eyes=("7d3a4c", "a56a78"), face="8f4a66", stigma="6d4a44",
              club=lambda t: 1.08 - .34 * smooth(.25, 1, t), long=1.0, legs="463843")


def flame_skimmer():
    orange = "d2683a"
    dragonfly("flame_skimmer", lambda p, n: blend("b5603a", "d28450", smooth(0, .02, p.y)), lambda t, a, s: blend(orange, "e39254", .55 * smooth(.25, .0, a)), eyes=("a5452f", "c47a50"), face="cf7044", legs="a5603c", stigma="b5563a",
              club=lambda t: 1.18 - .40 * smooth(.35, 1, t), wide=1.12, long=.92, vein="b57a4a", wing=lambda q, rear: blend("ddd8cb", "dba05a", .92 * smooth(.108, .086, q.x)))


def golden_ringed_dragonfly():
    black, gold = "3a343a", "e0bb55"

    def thorax(p, n):
        # Two slanting stripes on each side and two on its shoulders.
        side = max(line(p.z + .030 + .55 * p.y, .0042), line(p.z + .004 + .55 * p.y, .0046)) * smooth(.010, .013, abs(p.x))
        return blend(black, gold, max(side, line(abs(p.x) - .0085 - .10 * (p.z + .03), .0026) * smooth(.012, .016, p.y) * smooth(-.012, -.018, p.z)))
    dragonfly("golden_ringed_dragonfly", thorax, lambda t, a, s: blend(black, gold, max(line((t * 9) % 1 - .30, .13), .7 * line((t * 9) % 1 - .80, .05)) * smooth(.98, .92, t)), long=1.22, eyes=("5f8a5c", "8aa878"), face="d9bb62",
              club=lambda t: 1.0 - .22 * smooth(.05, .3, t) * smooth(.8, .5, t) + .12 * smooth(.75, .9, t))


def scarlet_darter():
    red = "c8413a"
    dragonfly("scarlet_darter", lambda p, n: blend("a84238", "c65a48", smooth(0, .02, p.y)), lambda t, a, s: blend(red, "8a3a38", .6 * smooth(.05, .02, a)), wide=1.62, flat=.70, club=lambda t: .74 + .34 * sin(pi * min(1, .15 + t * .75)) - .18 * smooth(.7, 1, t),
              eyes=("a83a34", "b8707a"), face="c8413a", legs="9a4038", stigma="b58a55", long=.86, wing=lambda q, rear: blend("ddd8cb", "dc9f50", .85 * smooth(.050, .030, q.x) * (1 if rear else .5)))


def widow_skimmer():
    slate = "8a94ac"

    def wing(q, rear):
        c = blend("ddd8cb", "f1ede2", smooth(.088, .094, q.x) * smooth(.142, .134, q.x))
        return blend(c, "4b3f45", smooth(.094, .088, q.x))
    dragonfly("widow_skimmer", lambda p, n: blend("6a5a50", "4d4448", smooth(.006, .016, p.y) * smooth(.012, .006, abs(p.x))), lambda t, a, s: blend(slate, "adb5c6", .55 * smooth(.3, .0, a)), wide=1.22, flat=.92, club=lambda t: 1.10 - .40 * smooth(.35, 1, t),
              eyes=("4f4246", "7a6a66"), face="5a4a48", wing=wing, long=.90)


def twelve_spotted_skimmer():
    def wing(q, rear):
        c = tone("ddd8cb")
        c = blend(c, "f3efe5", max(smooth(.052, .058, q.x) * smooth(.086, .080, q.x), smooth(.124, .130, q.x) * smooth(.160, .154, q.x)))
        dark = max(smooth(.046, .040, q.x), smooth(.082, .088, q.x) * smooth(.126, .120, q.x), smooth(.160, .166, q.x))
        return blend(c, "54464a", .95 * dark)
    dragonfly("twelve_spotted_skimmer", lambda p, n: blend(blend("7a6552", "93806c", smooth(0, .02, p.y)), "e0c86a", .8 * max(line(p.z + .026 + .4 * p.y, .003), line(p.z + .002 + .4 * p.y, .003)) * smooth(.012, .015, abs(p.x)) * smooth(.004, -.004, p.y)),
              lambda t, a, s: blend("9fabba", "c3ccd4", .55 * smooth(.3, .0, a)), wide=1.16, flat=.92, club=lambda t: 1.12 - .42 * smooth(.35, 1, t), eyes=("5f463f", "8a7468"), face="7a5f50", wing=wing, long=.92, stigma="54464a")


# --- Ladybug and snail ----------------------------------------------------------------------------

def ladybug():
    """The one of the bug hotel. It walks toward +Z, and "beetle_step" moves its legs."""
    b = bug_ladybug("ladybug", "b3443a", ((.13, .0, .0105), (.34, .56, .0115), (.58, .26, .0118), (.76, .60, .0100)), keep=True)
    m = b.model
    m.scale(2.15)
    m.rows["POSITION"] = [(-x, y, -z) for x, y, z in m.rows["POSITION"]]
    m.rows["NORMAL"] = [(-x, y, -z) for x, y, z in m.rows["NORMAL"]]
    for i, own in enumerate(m.rows["JOINTS_0"]):
        if m.names[own[0]][:3] in ("hip", "kne", "toe"):
            m.rows["TEXCOORD_0"][i] = BARE
            m.rows["COLOR_0"][i] = tuple(round(v * BARE_LIGHT) for v in m.rows["COLOR_0"][i][:3]) + (255,)
    m.save(FOLDER, still=True)


def snail():
    """Its shell and its eyestalks carry their own marks for "snail_pose" in wildlife_motion.gdshaderinc."""
    skin, dark, pale = "b0a078", "8a7a58", "d6c8a0"
    m = Creature("snail", {"core": (None, (0, 0, 0))})
    # One long foot, from the tail to a raised head.
    for i in range(26):
        t = i / 25
        z = .180 - .285 * t
        wide = .042 * sqrt(max(0, 1 - (1 - min(1, t / .55)) ** 2)) + .006
        m.ball("core", (0, .016 * smooth(0, .4, t), z), wide * .62, (1.45, .52 + .25 * smooth(0, .6, t), 1))
    for i in range(12):
        t = i / 11
        m.ball("core", (0, .018 + .062 * smooth(.1, .9, t), -.090 - .062 * t), .0300 - .0040 * t, (1.0, 1.0, 1))
    m.ball("core", (0, .078, -.160), .0275, (1.08, .92, 1))

    def coat(p, n, own):
        c = blend(skin, dark, .55 * dabs(p.x * 9 + p.y * 5, p.z * 8, 7, 7, .30, .30) * smooth(-.2, .3, n.y))
        c = blend(c, pale, .75 * smooth(.012, .002, p.y))
        return blend(c, pale, .45 * smooth(-.1, -.7, n.y))
    flat = lambda p: Vector((p.x, max(p.y, -.002), p.z))
    m.flesh(.0062, 6500, coat, flat, grip=60)
    for s in (-1, 1):
        m.tube("core", [(s * .013, .070, -.176), (s * .017, .062, -.192), (s * .020, .060, -.200)], [.0052, .0042, .0036], skin, 8)
    # The shell coils out from its middle, each turn wider than the last.
    first = len(m.rows["POSITION"])
    turns, count = 3.15, 150
    middle = Vector((0, .106, .014))
    path = []
    for i in range(count + 1):
        t = i / count
        a = -1.50 - tau * turns * (1 - t)
        r = .078 * 2.1 ** (-turns * (1 - t) * .80)
        path.append((t, a, r))
    coils = []
    for t, a, r in path:
        thick = r * .585 * (1 + .10 * smooth(.93, 1, t))
        # The inner turns stand out to one side.
        at = middle + Vector((.012 * (1 - t), sin(a) * r * .86, -cos(a) * r * .86))
        out = Vector((0, sin(a), -cos(a)))
        ring = []
        for j in range(26):
            b = tau * j / 26
            p = at + out * (thick * cos(b)) + Vector((thick * 1.10 * sin(b), 0, 0))
            c = blend("b9824e", "e0bd83", .5 + .5 * cos(b * 2 + .6))
            c = blend(c, "7d4f36", .85 * max(line(b - 1.25, .20), line(b - 5.05, .20), line(b, .13), line(b - tau, .13)))
            c = blend(c, "8f6242", .35 * smooth(.45, .95, sin(a * 21)))
            c = blend(c, "f0dcb4", smooth(.975, .992, t))
            ring.append((p, c))
        coils.append(ring)
    m.surface(coils, "core")
    m.orb("core", middle + Vector((.006, 0, 0)), (.019, .014, .014), "a9744a", n=14)
    for i in range(first, len(m.rows["POSITION"])):
        m.rows["TEXCOORD_0"][i] = (64, 0)
    first = len(m.rows["POSITION"])
    for s in (-1, 1):
        m.tube("core", [(s * .011, .092, -.164), (s * .019, .128, -.176), (s * .027, .160, -.184)], [.0072, .0052, .0046], blend(skin, dark, .2), 10)
        m.orb("core", (s * .0275, .164, -.1855), (.0082, .0084, .0082), lambda out: blend("33292c", "ffffff", .8 * smooth(.90, .96, out.dot(Vector((-.35, .75, -.5)).normalized()))), n=14)
    for i in range(first, len(m.rows["POSITION"])):
        m.rows["TEXCOORD_0"][i] = (65, 0)
    m.save(FOLDER, still=True)


ALL = [common_blue, clouded_yellow, orange_tip, peacock, small_copper, small_white, luna_moth, rosy_maple_moth, cinnabar_moth, white_ermine, garden_tiger, light_emerald, elephant_hawk_moth, magpie_moth,
       polyphemus_moth, cecropia_moth, western_honey_bee, blue_orchard_bee, red_tailed_bumblebee, green_orchid_bee, tawny_mining_bee, blue_banded_bee, garden_bumblebee, violet_carpenter_bee, tree_bumblebee,
       early_bumblebee, ruddy_darter, broad_bodied_chaser, common_green_darner, wandering_glider, roseate_skimmer, flame_skimmer, golden_ringed_dragonfly, scarlet_darter, widow_skimmer, twelve_spotted_skimmer,
       butterfly_guest, bee_guest, ladybug, snail]
