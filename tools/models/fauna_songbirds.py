"""The thirty songbirds that visit at dawn and dusk, and the robin of the birdhouse. They share the
build of fauna_birds.py. src/world/perching_bird.gd poses them. See critter.py for how to run it.

A coat gets "q", a place on the head in the bird's own size (y up, z back, the bill at -.12), "u"
along the body from the rump at -.5 to the neck at .36, "a" round it from 0 on the back to 1 on the
breast, "across" round it from -.5 to .5, and how much of the point belongs to the head.
"""
from critter import Vector, blend, cos, dabs, sin, sqrt
from fauna_birds import songbird as small_bird
from kit.core import smooth, tone

INK = "322d35"
WHITE = "f5efe2"


def songbird(name, k, coat, wing, tail, top, under, *args, **also):
    # Their wing bars are narrow.
    small_bird(name, k, coat, wing, tail, top, under, *args, crisp=(84, 52), **also)


def line(d, wide):
    """1 on a line and 0 beside it, with a clean edge."""
    return 1 - smooth(wide * .75, wide * 1.25, abs(d))


def spot(q, y, z, high, long):
    """A patch on both sides of the head."""
    return (1 - smooth(.85, 1.12, sqrt(((q.y - y) / high) ** 2 + ((q.z - z) / long) ** 2))) * smooth(.018, .040, abs(q.x))


def bib(q, wide=.060, low=-.012, slant=.10):
    """The chin and throat right behind the bill. It is narrow at the bill and widens downward."""
    down = low - q.y - slant * (q.z + .06)
    half = wide * (.35 + .65 * sqrt(max(0, min(1, down / .045))))
    return smooth(0, .012, down) * (1 - smooth(half - .004, half + .010, abs(q.x))) * smooth(.03, -.01, q.z)


def cap(q, low=.030, slant=.10):
    return smooth(low - .006, low + .006, q.y + slant * q.z)


def soft(c, across, u, much=.35):
    """Quiet rows of feathers."""
    return blend(c, tone(c, .84), much * dabs(across, u, 10, 8, .40, .30))


def quills(near, far, edge, bars=(), bar=WHITE, wide=.026, at=.36, patch=None):
    """A closed wing. The coverts are "near" and the long feathers "far", each with a fine "edge".
    "bars" are pale lines across it, by how far down they lie."""
    def paint(t, c):
        col = blend(near, far, smooth(at - .06, at + .06, t))
        col = blend(col, edge, .60 * smooth(.82, .96, abs(sin(c * 13 + t * 2.2))) * smooth(at, at + .10, t) * smooth(.97, .85, t))
        for k in bars:
            col = blend(col, bar, .95 * line(t - k - .07 * (c - .5) ** 2, wide) * smooth(.98, .88, c))
        return patch(col, t, c) if patch else col
    return paint


def spread_wing(near, far, bars=(), bar=WHITE, tip=None, shoulder=None):
    """The open wing seen from above. Its bars are the pale ends of rows of feathers."""
    def paint(t, c):
        col = blend(near, far, smooth(.30, .42, c))
        for k in bars:
            col = blend(col, bar, .95 * line(c - k + .012 * sin(t * 70), .042) * smooth(.74, .62, t))
        if shoulder:
            col = blend(col, shoulder, smooth(.19, .13, c) * smooth(.52, .42, t))
        return blend(col, tip, smooth(.70, .84, t)) if tip else col
    return paint


def below(near, far):
    return lambda t, c: blend(near, far, smooth(.36, .58, c))


def plain(color, dark=None):
    return lambda j, t, u: blend(color, dark or tone(color, .8), .35 * smooth(.55, .95, abs(u)))


def whole(c, belly, a, at=.50):
    return blend(c, belly, smooth(at - .06, at + .06, a))


# --- Red, rose and orange -------------------------------------------------------------------------

def robin():
    olive, orange, gray, white = "8d7355", "d97a45", "a3a5a8", "f1e7d6"

    def coat(q, u, a, across, head):
        c = whole(soft(olive, across, u), blend(white, "c9b493", smooth(.78, .58, a)), a)
        breast = smooth(-.02, .05, u - .10 * smooth(.85, .5, a)) * smooth(.52, .60, a)
        # A band of blue gray between the orange and the olive.
        c = blend(c, gray, .8 * smooth(-.04, .06, u) * smooth(.44, .50, a) * smooth(.62, .54, a))
        c = blend(c, orange, breast)
        face = max(smooth(.012, -.006, q.y - .30 * max(0, -q.z - .055)) * smooth(.035, .010, q.z), smooth(.047, .040, sqrt(q.x ** 2 + (q.y - .025) ** 2)) * smooth(-.07, -.09, q.z))
        h = blend(blend(olive, gray, .85 * smooth(.055, .035, q.y) * smooth(.06, .02, q.z)), orange, max(face, spot(q, .010, -.070, .040, .046)))
        return blend(c, h, head)
    songbird("robin", .98, coat, quills(olive, "6f5a47", "a98d6b"), plain("7d654c"), spread_wing(olive, "6f5a47"), below(white, "a08a74"),
             .046, .0155, bill_color="4d4240", claws="9a6f58", girth=.162, head=(.515, -.165), skull=(.119, .112, .120), fan=(.25, .13, 5), eye=.027, legs=.085)


def northern_cardinal():
    red, deep, dusk = "c2453b", "943a37", "7d3b3c"

    def coat(q, u, a, across, head):
        c = soft(blend(red, deep, .45 * smooth(.42, .2, a)), across, u)
        # The mask closes round the bill and runs down over the chin.
        d = sqrt((q.x / 1.05) ** 2 + ((q.y + .012) / (1.0 if q.y > -.012 else 1.25)) ** 2)
        mask = (1 - smooth(.050, .060, d)) * smooth(-.045, -.065, q.z)
        return blend(blend(c, red, head), INK, mask * head)
    songbird("northern_cardinal", 1.24, coat, quills(red, deep, "a8605a"), plain(deep), spread_wing(red, dusk), below("cf6a5c", "8f5450"),
             .036, .036, bill_color="dd7a45", claws="7d5a50", hook=.010, girth=.156, fan=(.38, .15, 5), crest=((.055, .012), (.185, .125), .070, .016), eye=.0235, legs=.075)


def purple_finch():
    rose, brown, pale, dark = "b2566a", "8a5f57", "f0e2d6", "5f4546"

    def coat(q, u, a, across, head):
        c = blend(blend(brown, rose, .55), dark, .5 * dabs(across, u, 14, 9, .16, .46))
        belly = blend(rose, pale, smooth(.10, -.16, u))
        belly = blend(belly, rose, .5 * dabs(across, u, 16, 8, .20, .42) * smooth(.86, .62, a))
        c = whole(c, belly, a)
        h = blend(rose, "9d4459", .6 * cap(q, .050))
        h = blend(h, "8d4a57", .85 * spot(q, .000, -.030, .020, .055))
        h = blend(h, "dfa3a4", .85 * line(q.y - .036 + .08 * q.z, .009) * smooth(.035, .055, abs(q.x)))
        return blend(c, h, head)
    songbird("purple_finch", .98, coat, quills("99606a", dark, "c08a86", (.24, .36), "cf9490", .020), plain(dark, "8a6664"), spread_wing("99606a", dark, (.22, .38), "cf9490"), below(pale, "a58a86"),
             .034, .036, bill_color="9d8478", claws="8a6a5e", hook=.007, girth=.166, skull=(.120, .112, .120), fan=(.25, .14, 6), spread=.10)


def house_finch():
    brown, red, pale, dark = "917760", "c4584a", "eadcc8", "5f4b41"

    def coat(q, u, a, across, head):
        c = blend(brown, dark, .5 * dabs(across, u, 13, 9, .16, .44))
        belly = blend(red, pale, smooth(.16, .02, u))
        # Brown streaks along the pale flanks.
        belly = blend(belly, "8d6f58", .85 * dabs(across, u, 17, 8, .17, .52) * smooth(.14, .02, u))
        c = whole(c, belly, a)
        h = blend(brown, red, max(smooth(.058, .046, abs(q.y - .058) + .5 * max(0, q.z)) * smooth(.05, -.02, q.z), smooth(-.010, -.030, q.y) * smooth(.03, -.02, q.z), smooth(-.030, -.052, q.z)))
        return blend(c, h, head)
    songbird("house_finch", .94, coat, quills(brown, dark, "b79d83", (.24, .36), "cdb79c", .018), plain(dark), spread_wing(brown, dark, (.22, .38), "cdb79c"), below(pale, "a39080"),
             .030, .034, bill_color="8d7b6c", claws="8a6a5e", hook=.009, girth=.156, fan=(.29, .13, 6), spread=.06)


def scarlet_tanager():
    red, deep = "cb4634", "a83c30"

    def coat(q, u, a, across, head):
        c = soft(blend(red, deep, .35 * smooth(.42, .2, a)), across, u, .30)
        return blend(c, red, head)
    songbird("scarlet_tanager", 1.02, coat, quills("37323a", INK, "57515c"), plain(INK, "4c4650"), spread_wing("37323a", INK), below("8d8488", "5a535c"),
             .042, .030, bill_color="b8ab96", claws="7b7078", hook=.008, girth=.158, fan=(.26, .14, 5))


def rose_breasted_grosbeak():
    black, rose = INK, "c9475a"

    def coat(q, u, a, across, head):
        c = blend(soft(black, across, u), WHITE, smooth(-.34, -.42, u) * smooth(.4, .3, a))
        c = whole(c, WHITE, a, .54)
        # The rose hangs down the white breast in a point.
        width = .40 * smooth(-.20, .34, u)
        c = blend(c, rose, smooth(-.18, -.13, u) * smooth(width + .03, width - .03, 1 - a) * smooth(.52, .60, a))
        return blend(c, black, head)

    def patch(c, t, v):
        return blend(c, WHITE, .95 * line(t - .50, .035) * smooth(.10, .20, v) * smooth(.75, .60, v))
    songbird("rose_breasted_grosbeak", 1.15, coat, quills(black, black, "4f4954", (.20, .33), WHITE, .036, patch=patch), lambda j, t, u: tone(WHITE if j > 1.8 and t > .35 else black), spread_wing(black, black, (.26, .44)), below("e08f92", "6a626a"),
             .036, .043, bill_color="e6d6c0", claws="8d8790", hook=.011, girth=.166, skull=(.124, .114, .124), fan=(.27, .15, 5))


def baltimore_oriole():
    orange = "cf8743"

    def coat(q, u, a, across, head):
        c = blend(INK, orange, smooth(-.12, -.18, u))
        c = whole(soft(c, across, u, .25), soft(orange, across, u, .22), a, .46)
        c = blend(c, INK, smooth(.235, .265, u + .06 * smooth(.7, 1, a)))
        return blend(c, INK, head)

    def patch(c, t, v):
        return blend(c, orange, smooth(.17, .13, t) * smooth(.12, .2, v))
    songbird("baltimore_oriole", 1.06, coat, quills(INK, INK, "e8e0d2", (.27,), WHITE, .028, patch=patch), lambda j, t, u: blend(INK, orange, smooth(.42, .50, t) * (j > .8)), spread_wing(INK, INK, (.27,), shoulder=orange), below("e8b060", "746c70"),
             .064, .021, bill_color="727a86", claws="6d7480", girth=.146, fan=(.31, .14, 5), tilt=48)


def orchard_oriole():
    chestnut = "8f4a2c"

    def coat(q, u, a, across, head):
        c = blend(INK, chestnut, smooth(-.12, -.18, u))
        c = whole(c, soft(chestnut, across, u, .25), a, .46)
        c = blend(c, INK, smooth(.20, .23, u + .05 * smooth(.7, 1, a)))
        return blend(c, INK, head)

    def patch(c, t, v):
        return blend(c, chestnut, smooth(.18, .14, t) * smooth(.12, .2, v))
    songbird("orchard_oriole", .96, coat, quills(INK, INK, "8d857e", (.27,), "e8dcc8", .018, patch=patch), plain(INK, "4a444e"), spread_wing(INK, INK, (.27,), "e8dcc8", shoulder=chestnut), below("a8694a", "6d656a"),
             .058, .019, bill_color="6a7280", claws="6d7480", girth=.142, fan=(.31, .13, 5), tilt=48)


def common_redstart():
    gray, orange, brown = "8b909b", "d5793f", "83715f"

    def coat(q, u, a, across, head):
        c = blend(soft(gray, across, u), orange, smooth(-.30, -.36, u))
        c = whole(c, blend(orange, "f0dcc0", smooth(-.06, -.28, u)), a)
        c = blend(c, INK, smooth(.23, .26, u) * smooth(.48, .56, a))
        # A black face under a white forehead.
        h = blend(gray, INK, smooth(.036, .028, q.y - .15 * q.z) * smooth(.045, .030, q.z))
        h = blend(h, WHITE, smooth(.022, .032, q.y + .10 * (q.z + .10)) * smooth(-.035, -.052, q.z) * smooth(.080, .070, q.y))
        return blend(c, h, head)
    songbird("common_redstart", .90, coat, quills(brown, "6b5c50", "a8937c"), lambda j, t, u: blend(orange, "7a4f38", .8 * (j < .5)), spread_wing(brown, "6b5c50"), below("e3b58c", "a08c7a"),
             .042, .0145, bill_color="3b353a", claws="4d444a", girth=.142, fan=(.31, .12, 5), eye=.0245, legs=.090)


# --- Yellow and green -----------------------------------------------------------------------------

def great_tit():
    green, yellow, blue = "7f8b4c", "dcc066", "7f93a8"

    def coat(q, u, a, across, head):
        c = blend(soft(green, across, u), blue, smooth(-.26, -.34, u))
        c = whole(c, soft(yellow, across, u, .2), a)
        # The black tie runs from the throat to the legs.
        c = blend(c, INK, smooth(.885, .915, a + .03 * smooth(-.2, .3, u)) * smooth(-.44, -.36, u))
        c = blend(c, INK, smooth(.26, .30, u) * smooth(.44, .52, a))
        cheek = 1 - smooth(.90, 1.08, sqrt(((q.y + .022) / .040) ** 2 + ((q.z + .012) / .062) ** 2))
        h = blend(INK, WHITE, cheek * smooth(.035, .055, abs(q.x)))
        # A pale spot on the nape, where the cap meets the green.
        h = blend(h, "d9d9a0", .8 * smooth(.095, .115, q.z) * smooth(.02, .0, abs(q.y)))
        return blend(c, h, head)
    songbird("great_tit", .92, coat, quills("8a98a0", "5c6a7c", "9fb2c4", (.27,), WHITE, .026), lambda j, t, u: blend(blue, WHITE, .95 * (j > 1.8)), spread_wing(blue, "5c6a7c", (.27,)), below("ece6c4", "9aa0a8"),
             .032, .0185, bill_color="3b373e", claws="7d8794", girth=.158, skull=(.119, .112, .118), fan=(.27, .13, 5))


def american_goldfinch():
    yellow = "dfbd55"

    def coat(q, u, a, across, head):
        c = blend(soft(yellow, across, u, .22), WHITE, smooth(-.34, -.42, u))
        # Only the forehead is black.
        crown = smooth(.026, .036, q.y) * smooth(.000, -.016, q.z)
        return blend(blend(c, yellow, head), INK, crown * head)

    def patch(c, t, v):
        return blend(c, yellow, smooth(.15, .11, t))
    songbird("american_goldfinch", .86, coat, quills(INK, INK, "d8d2c6", (.28,), WHITE, .030, patch=patch), lambda j, t, u: blend(INK, WHITE, .9 * smooth(.35, .8, abs(u)) * smooth(.3, .5, t)), spread_wing(INK, INK, (.28,), shoulder=yellow), below("efe2a8", "857d80"),
             .032, .030, bill_color="dc9a58", claws="b88a68", hook=.004, girth=.160, fan=(.23, .13, 5), spread=.12)


def european_greenfinch():
    green, moss, yellow, gray = "8f9450", "b0b360", "ecce4c", "969788"

    def coat(q, u, a, across, head):
        c = whole(soft(green, across, u), blend(moss, "dcd9a8", smooth(-.10, -.34, u)), a)
        h = blend(blend(green, moss, smooth(.01, -.04, q.y)), gray, .55 * spot(q, -.005, .015, .034, .050))
        h = blend(h, "6d7040", .8 * spot(q, .012, -.086, .012, .022))
        return blend(c, h, head)

    def patch(c, t, v):
        # A yellow edge along the closed wing.
        return blend(c, yellow, smooth(.74, .84, v) * smooth(.30, .38, t) * smooth(.92, .80, t))
    songbird("european_greenfinch", 1.0, coat, quills("8f9464", "6a6a5a", "b0b088", patch=patch), lambda j, t, u: blend("5f5d52", yellow, (j > .8) * smooth(.60, .50, t)), lambda t, c: blend(blend(green, "5f5d52", smooth(.30, .42, c)), yellow, .9 * smooth(.50, .60, t) * smooth(.12, .20, c) * smooth(.62, .52, c)), below("d8d6a0", "9a9888"),
             .036, .039, bill_color="e0bfa4", claws="d0a28a", hook=.006, girth=.168, skull=(.122, .113, .122), fan=(.25, .15, 5), spread=.10)


def willow_warbler():
    olive, pale, dark = "929468", "f0e6b4", "6b6a50"

    def coat(q, u, a, across, head):
        c = whole(soft(olive, across, u, .25), blend(pale, WHITE, smooth(.05, -.30, u)), a)
        h = blend(olive, pale, smooth(-.010, -.030, q.y))
        h = blend(h, dark, .85 * line(q.y - .012 + .10 * (q.z + .08), .007) * smooth(.035, .050, abs(q.x)))
        h = blend(h, pale, line(q.y - .044 + .14 * (q.z + .03), .0085) * smooth(.030, .046, abs(q.x)))
        return blend(c, h, head)
    songbird("willow_warbler", .80, coat, quills(olive, "77745a", "b3b180"), plain("7d7a5c"), spread_wing(olive, "77745a"), below("ede8c4", "a8a48c"),
             .046, .0115, bill_color="8d7458", claws="b98f70", girth=.134, skull=(.106, .101, .116), fan=(.27, .11, 5), eye=.0245, legs=.085, tilt=40)


def budgerigar():
    green, yellow, blue, dark = "84b050", "e4d070", "5c79b8", "3c3a3a"

    def coat(q, u, a, across, head):
        c = soft(green, across, u, .22)
        # Dark scallops down the nape and back.
        bars = smooth(.10, .60, sin(u * 62 + .8 * sin(across * 50)))
        c = blend(c, blend(yellow, dark, bars), smooth(.48, .40, a) * smooth(-.18, -.08, u))
        nape = smooth(.10, .60, sin(q.y * 190 - q.z * 120))
        h = blend(yellow, dark, .85 * nape * smooth(-.010, .025, q.z) * smooth(-.08, -.05, q.y))
        h = blend(h, blue, spot(q, -.052, -.052, .013, .019))
        for x in (.018, .050):
            h = blend(h, dark, 1 - smooth(.0065, .0095, sqrt((abs(q.x) - x) ** 2 + (q.y + .072 - .1 * (x - .018)) ** 2) + 9 * max(0, q.z + .02)))
        return blend(c, h, head)

    def wing(t, c):
        bars = smooth(.0, .55, sin(t * 74 + 1.2 * sin(c * 16)))
        return blend(blend(yellow, dark, .9 * bars), blend(green, "5a7a4a", .6), smooth(.52, .64, t))
    songbird("budgerigar", .98, coat, wing, lambda j, t, u: tone(blue if j < 1 else "8fae5a"), lambda t, c: blend(blend(yellow, dark, .85 * smooth(.0, .6, sin(c * 60))), "6d8a50", smooth(.34, .46, c)), below(green, "8a9478"),
             .016, .032, bill_color="d3bf82", claws="9aa0b4", hook=.036, girth=.136, tilt=66, head=(.565, -.125), skull=(.112, .112, .112), fan=(.46, .08, 5), spread=-.45, eye=.020, iris="1f1a1c", drop=.004,
             after=lambda b, k: [b.model.orb("head", b.head + Vector((s * .012, .010, -.113)) * k, tuple(r * k for r in (.013, .010, .010)), "7f9ad0", n=12) for s in (-1, 1)])


# --- Blue -----------------------------------------------------------------------------------------

def common_kingfisher():
    blue, bright, orange = "3b7c90", "68b0bf", "cc8850"

    def coat(q, u, a, across, head):
        c = blend(blue, bright, .9 * smooth(.16, .05, a) + .5 * dabs(across, u, 16, 11, .18, .24))
        c = whole(c, soft(orange, across, u, .2), a, .47)
        h = blend(blue, bright, .85 * dabs(q.x * 7, q.z * 7 + q.y * 3, 5, 5, .22, .24))
        lower = smooth(.004, -.006, q.y - .10 * (q.z + .08))
        h = blend(h, WHITE, bib(q, .050, -.030, .05))
        # Orange before and behind the eye, then white, over a blue stripe from the bill.
        h = blend(h, orange, max(spot(q, .000, .000, .022, .050), spot(q, .012, -.098, .010, .018)))
        h = blend(h, WHITE, spot(q, -.012, .074, .026, .026))
        h = blend(h, blue, .95 * line(q.y + .034 - .12 * q.z, .012) * smooth(.045, .060, abs(q.x)) * smooth(.06, .04, q.z) * min(1, .4 + lower))
        return blend(c, h, head)

    def wing(t, c):
        col = blend(blue, "2b6680", smooth(.35, .5, t))
        return blend(col, bright, .9 * dabs(c, t, 6, 13, .20, .24) * smooth(.38, .28, t))
    songbird("common_kingfisher", 1.0, coat, wing, plain("2f6f95"), spread_wing(blue, "2b5f78"), below("e0a878", "8a8a92"),
             .150, .023, bill_color="37333a", claws="cf5a40", girth=.150, tilt=60, head=(.535, -.150), skull=(.112, .108, .132), fan=(.13, .11, 5), legs=.045, eye=.024, tuck=(-.44, .30))


def blue_jay():
    blue, light, black, gray = "5b82b4", "87a9cf", "343540", "e4e2e0"

    def coat(q, u, a, across, head):
        c = whole(soft(blue, across, u), blend(gray, WHITE, smooth(0, -.3, u)), a)
        # A thin necklace joins the line behind the crest.
        c = blend(c, black, line(u - .185 - .16 * smooth(.85, .40, a), .019) * smooth(.30, .40, a))
        h = blend(WHITE, blue, cap(q, .034, .32))
        h = blend(h, black, line(q.y - .010 + .05 * q.z, .0065) * smooth(-.055, -.068, q.z))
        h = blend(h, black, line(q.z - .070 - .30 * (q.y - .02), .0085) * smooth(.045, .035, q.y))
        return blend(c, h, head)

    def wing(t, c):
        col = blend(blue, light, .5 * smooth(.34, .44, t))
        col = blend(col, black, .9 * smooth(.62, .82, sin(t * 74)) * smooth(.34, .40, t) * smooth(.10, .2, c))
        return blend(col, WHITE, max(line(t - .33, .020), line(t - .52, .020) * smooth(.75, .6, c)))
    songbird("blue_jay", 1.42, coat, wing, lambda j, t, u: blend(blend(light, black, .9 * smooth(.70, .88, sin(t * 48))), WHITE, smooth(.84, .88, t) * (j > .8)), lambda t, c: blend(blend(blue, black, .85 * smooth(.6, .85, sin(t * 60)) * smooth(.3, .4, c)), WHITE, .9 * smooth(.88, .94, c) * smooth(.6, .5, t)), below("d5d8de", "8d93a0"),
             .060, .026, bill_color="3b3940", claws="4b4850", girth=.146, fan=(.42, .17, 6), crest=((.055, .015), (.160, .120), .060, .012), legs=.085, eye=.0215)


def stellers_jay():
    blue, deep, black = "3f69a3", "35527f", "34333f"

    def coat(q, u, a, across, head):
        c = blend(soft(blue, across, u), black, smooth(.02, .24, u - .10 * smooth(.6, .9, a)))
        h = blend(black, "8fb4dc", .9 * line(abs(q.x) - .020, .0045) * smooth(.045, .060, q.y) * smooth(-.030, -.050, q.z))
        return blend(c, h, head)

    def wing(t, c):
        # Fine dark bars, as if drawn with a pen.
        return blend(blend(blue, deep, .5 * smooth(.3, .5, t)), black, .8 * smooth(.72, .92, sin(t * 88)) * smooth(.34, .40, t))
    songbird("stellers_jay", 1.45, coat, wing, lambda j, t, u: blend(blue, black, .7 * smooth(.76, .94, sin(t * 62))), lambda t, c: blend(blend(blue, deep, smooth(.3, .5, c)), black, .7 * smooth(.7, .9, sin(t * 70)) * smooth(.3, .4, c)), below("6d7f9a", "5a5f70"),
             .066, .027, bill_color="37353c", claws="403d46", girth=.148, fan=(.40, .17, 6), crest=((.055, .010), (.215, .085), .062, .010), legs=.088, eye=.0215)


def indigo_bunting():
    blue, indigo, dark = "4c78bc", "4657a0", "39415c"

    def coat(q, u, a, across, head):
        c = soft(blend(blue, indigo, .35 * smooth(.45, .25, a)), across, u, .30)
        h = blend(indigo, blue, smooth(.05, -.02, q.y))
        return blend(c, blend(h, dark, .8 * spot(q, .006, -.092, .011, .018)), head)
    songbird("indigo_bunting", .88, coat, quills(blue, dark, "6f90c4"), plain(dark, "5a78b4"), spread_wing(blue, dark), below("8fa3c8", "6d7488"),
             .031, .030, bill_color="8b8f9a", claws="5d555c", hook=.004, girth=.156, fan=(.25, .13, 5))


def red_breasted_nuthatch():
    slate, rust, black = "7389a3", "c98452", "35323c"

    def coat(q, u, a, across, head):
        c = whole(soft(slate, across, u, .3), blend(rust, "dba878", smooth(.16, .34, u)), a, .52)
        h = blend(WHITE, black, smooth(.050, .056, q.y + .10 * q.z))
        h = blend(h, black, line(q.y - .012 + .06 * q.z, .0125) * smooth(.030, .042, abs(q.x)))
        # The stripes stop where the slate of the back begins.
        h = blend(h, slate, smooth(.082, .098, q.z) * smooth(-.03, .0, q.y))
        return blend(c, h, head)
    songbird("red_breasted_nuthatch", .82, coat, quills(slate, "66748a", "93a5ba"), lambda j, t, u: blend(slate if j < 1 else black, WHITE, (j > .8) * line(t - .68, .06)), spread_wing(slate, "5b6678"), below("d8b090", "8d8f98"),
             .058, .0155, bill_color="4a4c56", claws="8a7a62", girth=.156, tilt=24, head=(.440, -.235), skull=(.108, .102, .122), fan=(.15, .13, 6), legs=.070)


# --- Brown, gray and black ------------------------------------------------------------------------

def carolina_wren():
    rust, dark, buff = "a5653f", "643f2e", "e3b67e"

    def coat(q, u, a, across, head):
        c = whole(soft(rust, across, u), soft(buff, across, u, .2), a)
        h = blend(rust, WHITE, smooth(-.008, -.022, q.y))
        h = blend(h, "8d5638", spot(q, .008, -.005, .013, .062))
        # A long white brow from the bill to the nape.
        h = blend(h, WHITE, line(q.y - .042 + .05 * q.z, .0098) * smooth(.028, .044, abs(q.x)) * smooth(.095, .07, q.z))
        return blend(c, h, head)

    def wing(t, c):
        return blend(rust, dark, .75 * smooth(.35, .75, sin(t * 78)) * smooth(.30, .38, t))
    songbird("carolina_wren", .92, coat, wing, lambda j, t, u: blend(rust, dark, .75 * smooth(.3, .7, sin(t * 44))), lambda t, c: blend(rust, dark, .7 * smooth(.2, .7, sin(t * 64))), below("e6c69c", "a98a70"),
             .070, .0150, hook=.012, bill_color="6d5549", claws="b58d74", girth=.160, tilt=32, head=(.485, -.195), fan=(.27, .13, 6), legs=.085, droop=-.75, wing_size=(.54, .28, 5, .18), tuck=(-.46, .20))


def barn_swallow():
    """Only ever seen looking out of its nest house, so its tail is short enough to fit in there."""
    blue, rust, cream = "3f5275", "a9573b", "eddcc0"

    def coat(q, u, a, across, head):
        c = whole(soft(blue, across, u), blend(cream, rust, smooth(.16, .22, u)), a)
        # A dark band parts the red throat from the pale breast.
        c = blend(c, blue, smooth(.15, .17, u) * smooth(.22, .20, u) * smooth(.52, .6, a))
        h = blend(blue, rust, max(smooth(-.006, -.024, q.y), smooth(-.052, -.066, q.z) * smooth(.075, .055, q.y)))
        return blend(c, h, head)
    songbird("barn_swallow", .92, coat, quills("3b4a6b", "2f3548", "5b7096"), plain("333c55"), spread_wing("3b4a6b", "2f3548"), below(cream, "9a8f86"),
             .026, .020, bill_color="463f45", claws="6a5550", girth=.150, tilt=32, head=(.480, -.195), fan=(.16, .10, 6), legs=.080)


def horned_lark():
    brown, dark, yellow, pink = "a98c70", "3d3438", "ecd88a", "b98a74"

    def coat(q, u, a, across, head):
        c = blend(soft(brown, across, u), "6f5a4a", .55 * dabs(across, u, 13, 9, .16, .42))
        c = blend(c, pink, .6 * smooth(.20, .30, u) * smooth(.45, .3, a))
        c = whole(c, blend(WHITE, pink, .6 * smooth(.72, .58, a)), a)
        c = blend(c, dark, smooth(.13, .16, u) * smooth(.25, .22, u) * smooth(.60, .68, a))
        c = blend(c, yellow, smooth(.24, .27, u) * smooth(.60, .68, a))
        h = blend(yellow, brown, max(cap(q, .058, .0) * smooth(-.055, -.035, q.z), smooth(.030, .045, q.z)))
        h = blend(h, dark, line(q.y - .058, .0085) * smooth(-.040, -.052, q.z))
        # The mask runs from the bill under the eye and curves down the cheek.
        drop = q.y - .004 + 3.4 * max(0, q.z + .055) ** 1.25
        h = blend(h, dark, line(drop, .0145) * smooth(.030, .042, abs(q.x)) * smooth(.010, -.004, q.z))
        return blend(c, h, head)

    def horns(b, k):
        # Two fine black feathers that lie back over the crown.
        for s in (-1, 1):
            a = b.head + Vector((s * .052, .080, -.040)) * k
            b.model.tube("head", [a, a + Vector((s * .010, .026, .030)) * k, a + Vector((s * .016, .034, .066)) * k], [.0075 * k, .0060 * k, .0010 * k], dark, 8, .6)
    songbird("horned_lark", 1.06, coat, quills(brown, "7d6654", "c9b094"), lambda j, t, u: tone(brown if j < 1 else WHITE if j > 2.2 else dark), spread_wing(brown, "7d6654"), below(WHITE, "a89a8c"),
             .044, .0170, bill_color="5d555a", claws="4b4348", girth=.144, tilt=30, head=(.490, -.205), skull=(.102, .098, .114), fan=(.27, .15, 7), legs=.075, after=horns)


def waxwing(name, k, brown, belly, under, bar_one, wax):
    dark, yellow = "322c33", "dfbf58"

    def coat(q, u, a, across, head):
        c = blend(soft(brown, across, u, .15), "9a9698", smooth(-.18, -.34, u))
        c = whole(c, blend(blend(brown, belly, smooth(.18, -.06, u)), under, smooth(-.30, -.36, u)), a)
        h = blend(brown, "b98d6c", .45 * smooth(-.05, -.09, q.z))
        # A narrow mask that sweeps up to the crest, over a black chin.
        lift = q.y - .012 - .16 * max(0, q.z + .06)
        h = blend(h, WHITE, .8 * line(lift + .0165, .0045) * smooth(.035, .050, abs(q.x)) * smooth(-.0, -.02, q.z))
        h = blend(h, dark, line(lift, .0125 * smooth(.075, .02, q.z) + .001) * smooth(.075, .055, q.z))
        return blend(c, blend(h, dark, bib(q, .019, -.012, .0)), head)

    def wing(t, c):
        col = blend(brown, "6f6a72", smooth(.30, .42, t))
        if bar_one:
            col = blend(col, WHITE, line(t - .40, .017) * smooth(.45, .6, c))
            col = blend(col, yellow, .9 * line(c - .52, .05) * smooth(.62, .70, t) * smooth(.94, .86, t))
        # The drops of red wax at the ends of the inner feathers.
        return blend(col, wax, .95 * (1 - smooth(.8, 1.2, sqrt(((t - .56) / .035) ** 2 + ((c - .30) / .13) ** 2))))
    songbird(name, k, coat, wing, lambda j, t, u: blend(blend("8b888e", dark, smooth(.62, .78, t)), yellow, smooth(.86, .885, t)), spread_wing(brown, "6f6a72"), below("cfc4bc", "8d868c"),
             .032, .0230, bill_color="3b363c", claws="3f393f", hook=.007, girth=.156, tilt=54, fan=(.24, .13, 6), crest=((.055, .010), (.128, .125), .058, .012), eye=.0225, legs=.060)


def bohemian_waxwing():
    waxwing("bohemian_waxwing", 1.12, "ab9789", "a89c98", "a5623f", True, "c8473a")


def cedar_waxwing():
    waxwing("cedar_waxwing", 1.0, "b48d68", "e6d590", "f3ecd6", False, "c8473a")


def european_bee_eater():
    chestnut, gold, teal, yellow = "a4623c", "d3a255", "5fa7a6", "ecc856"

    def coat(q, u, a, across, head):
        c = blend(chestnut, gold, .85 * smooth(.02, -.22, u))
        c = whole(c, soft(teal, across, u, .2), a, .48)
        c = blend(c, INK, line(u - .235, .013) * smooth(.52, .60, a))
        c = blend(c, yellow, smooth(.245, .260, u) * smooth(.52, .60, a))
        h = blend(chestnut, yellow, smooth(-.004, -.014, q.y + .02 * q.z))
        h = blend(h, WHITE, smooth(-.070, -.085, q.z) * smooth(.018, .028, q.y))
        h = blend(h, INK, line(q.y - .008 + .10 * (q.z + .04), .0125) * smooth(.028, .042, abs(q.x)) * smooth(.060, .045, q.z))
        return blend(c, h, head)

    def wing(t, c):
        col = blend(gold, chestnut, line(t - .32, .10))
        return blend(blend(col, teal, smooth(.42, .52, t)), "4a7480", .8 * smooth(.76, .90, t))
    songbird("european_bee_eater", 1.18, coat, wing, plain("4f8f92"), lambda t, c: blend(blend(gold, chestnut, smooth(.2, .3, c)), blend(teal, INK, smooth(.88, .95, c)), smooth(.40, .50, max(c, t * .7))), below("e3b98a", "9a9088"),
             .125, .0190, bill_color="37323a", hook=.042, claws="8a6a62", girth=.128, tilt=52, head=(.535, -.175), skull=(.100, .098, .124), fan=(.40, .12, 5), spread=-.30, legs=.045, eye=.021, iris="8f3a30")


def snow_bunting():
    black, snow = INK, "faf5ea"

    def coat(q, u, a, across, head):
        c = blend(soft(black, across, u), snow, smooth(-.24, -.34, u))
        c = blend(c, snow, smooth(.27, .32, u))
        c = whole(c, snow, a, .44)
        return blend(c, snow, head)

    def wing(t, c):
        # White inside, with a black end.
        return blend(blend(snow, "ddd8d4", .5 * line(sin(t * 26), .35)), black, smooth(.52, .60, t + .10 * (c - .5)))
    songbird("snow_bunting", 1.04, coat, wing, lambda j, t, u: tone(black if j < 1.2 else snow), spread_wing(snow, snow, tip=black), below(snow, "cfcac6"),
             .031, .0245, bill_color="3b353b", claws="3b353b", hook=.003, girth=.160, tilt=34, head=(.490, -.195), fan=(.25, .14, 6), spread=.08, legs=.075)


def white_throated_dipper():
    brown, slate, chestnut = "6b5145", "57504f", "8a4f38"

    def coat(q, u, a, across, head):
        c = soft(blend(brown, slate, smooth(.20, .0, u)), across, u)
        front = smooth(.52, .60, a)
        c = blend(c, blend(chestnut, "4d4240", smooth(-.02, -.16, u)), front)
        c = blend(c, WHITE, front * smooth(.070, .095, u))
        h = blend(brown, WHITE, smooth(-.020, -.030, q.y + .10 * (q.z + .06)) * smooth(.045, .02, q.z))
        return blend(c, h, head)
    songbird("white_throated_dipper", 1.12, coat, quills(slate, "4c4545", "7a6e68"), plain("4f4746"), spread_wing(slate, "4c4545"), below("7d706a", "655c5c"),
             .050, .0160, bill_color="3b3538", claws="6d6468", girth=.178, tilt=36, head=(.500, -.185), skull=(.110, .106, .118), fan=(.19, .16, 6), legs=.095, droop=-.30, wing_size=(.56, .32, 5, .19), tuck=(-.46, .24))


def eurasian_jay():
    pink, black, blue = "bc9080", "332e35", "6fa4cc"

    def coat(q, u, a, across, head):
        c = blend(soft(pink, across, u, .28), WHITE, smooth(-.30, -.38, u))
        c = blend(c, WHITE, .6 * smooth(-.20, -.38, u) * smooth(.6, .8, a))
        h = blend(pink, WHITE, max(.60 * smooth(-.036, -.066, q.y) * smooth(.03, -.01, q.z), .55 * smooth(.050, .065, q.y) * smooth(.0, -.03, q.z)))
        h = blend(h, black, .85 * dabs(q.x * 9, q.z * 4, 5, 3, .16, .40) * smooth(.060, .075, q.y))
        # A broad moustache slants down from each corner of the bill.
        h = blend(h, black, spot(q, -.040, -.066, .021, .032))
        return blend(c, h, head)

    def wing(t, c):
        col = blend(pink, black, smooth(.40, .48, t))
        col = blend(col, WHITE, smooth(.48, .52, t) * smooth(.66, .60, t) * smooth(.34, .42, c) * smooth(.80, .70, c))
        checks = blend(blue, "2f3f5c", .9 * smooth(.2, .6, sin(t * 120)))
        return blend(col, checks, smooth(.22, .26, t) * smooth(.44, .40, t) * smooth(.60, .68, c))
    songbird("eurasian_jay", 1.46, coat, wing, plain(black, "4c444c"), lambda t, c: blend(blend(pink, black, smooth(.32, .42, c)), WHITE, .9 * line(t - .42, .12) * smooth(.45, .55, c)), below("cbb0a4", "857b80"),
             .056, .029, bill_color="3b363c", claws="b08c78", hook=.006, girth=.156, fan=(.34, .17, 6), crest=((.050, .000), (.095, .055), .066, .030), legs=.090, iris="9fb4cc", eye=.0215)


def black_capped_chickadee():
    gray, buff = "8b8d96", "e9cfae"

    def coat(q, u, a, across, head):
        c = whole(soft(gray, across, u, .3), blend(WHITE, buff, smooth(.88, .66, a) + .5 * smooth(-.1, -.3, u)), a)
        c = blend(c, INK, smooth(.215, .24, u) * smooth(.70, .77, a))
        h = blend(WHITE, INK, smooth(.004, .014, q.y - .02 - .16 * q.z + .02))
        return blend(c, blend(h, INK, bib(q, .056, -.004, -.02)), head)
    songbird("black_capped_chickadee", .86, coat, quills(gray, "62636d", "dcdad8"), lambda j, t, u: blend("6a6b75", WHITE, .7 * smooth(.6, .95, abs(u)) * (j > .8)), spread_wing(gray, "62636d"), below("e9e2dc", "9a9aa2"),
             .040, .0225, bill_color="5a565e", claws="6d7480", girth=.160, skull=(.122, .115, .120), fan=(.31, .12, 5))


def eurasian_hoopoe():
    sand, black = "d09a6c", "352f36"

    def coat(q, u, a, across, head):
        c = soft(sand, across, u, .22)
        back = smooth(.44, .36, a) * smooth(.12, .02, u)
        c = blend(c, blend(WHITE, black, smooth(-.3, .3, sin(u * 34))), back)
        c = blend(c, WHITE, smooth(-.14, -.34, u) * smooth(.6, .75, a))
        return blend(c, sand, head)

    def wing(t, c):
        # Broad black and white bands all the way down.
        return blend(WHITE, black, smooth(-.35, -.05, sin(t * 38 + .9))) if t > .10 else tone(sand)

    def crown(b, k):
        # A fan of feathers that rises from the crown, each with a black end.
        for i in range(7):
            turn = .95 + .24 * i
            way = Vector((0, sin(turn), -cos(turn))) * k
            root = b.head + Vector((0, .004, .012)) * k + way * .050
            b.plume("head", root, root + way * (.150 - .006 * i), .046 * k, lambda t, u: blend(blend(sand, WHITE, .75 * line(t - .74, .05)), black, smooth(.80, .84, t)), Vector((1, 0, 0)), .16)
    songbird("eurasian_hoopoe", 1.24, coat, wing, lambda j, t, u: blend(black, WHITE, line(t - .52, .085)), lambda t, c: blend(sand, blend(black, WHITE, smooth(-.05, .2, sin(t * 34 + 1.5 * c))), smooth(.10, .16, max(c, t * .5))), lambda t, c: blend(black, WHITE, smooth(-.05, .2, sin(t * 34 + 1.5 * c))),
             .200, .0165, bill_color="4c4248", hook=.050, claws="8a7c78", girth=.140, tilt=38, head=(.505, -.205), skull=(.090, .092, .118), fan=(.32, .15, 6), legs=.065, eye=.0215, wing_size=(.70, .40, 6, .24), after=crown)


def white_wagtail():
    gray = "9a9ea6"

    def coat(q, u, a, across, head):
        c = whole(soft(gray, across, u, .25), blend(WHITE, gray, .5 * smooth(.66, .54, a)), a)
        c = blend(c, INK, smooth(.17, .20, u) * smooth(.70, .78, a))
        # A white face between a black cap and a black bib.
        h = blend(WHITE, INK, max(smooth(.050, .058, q.y - .10 * (q.z + .02)) * smooth(-.068, -.055, q.z), smooth(.045, .058, q.z)))
        return blend(c, blend(h, INK, bib(q, .058, -.024, -.03)), head)
    songbird("white_wagtail", .98, coat, quills(gray, "4f4d57", "f0ece4", (.24, .36), WHITE, .022), lambda j, t, u: tone(WHITE if j > 2.2 else INK), spread_wing(gray, "4f4d57", (.26, .40)), below(WHITE, "9a98a0"),
             .058, .0185, bill_color="4b464e", claws="3b363e", girth=.130, tilt=26, head=(.500, -.200), skull=(.100, .097, .110), fan=(.48, .12, 7), legs=.105, eye=.0215)


def european_starling():
    black, green, violet, gold = "38363f", "46605a", "574a66", "cdb083"

    def coat(q, u, a, across, head):
        # A quiet sheen of green and violet, with a fine pale spot on each feather.
        c = blend(black, green, .55 * smooth(-.1, .5, sin(u * 7 + a * 4)))
        c = blend(c, violet, .60 * smooth(.10, .30, u))
        c = blend(c, gold, .85 * dabs(across, u, 21, 14, .13, .20) * smooth(-.46, -.36, u))
        h = blend(black, violet, .55)
        h = blend(h, gold, .55 * dabs(q.x * 6, q.z * 6 + q.y * 5, 9, 9, .12, .18))
        return blend(c, h, head)

    def wing(t, c):
        col = blend(blend(black, green, .5), "4b454c", smooth(.4, .5, t))
        return blend(col, gold, .75 * smooth(.84, .96, abs(sin(c * 13 + t * 2.2))) * smooth(.36, .46, t) + .7 * dabs(c, t, 6, 12, .13, .20) * smooth(.36, .28, t))
    songbird("european_starling", 1.2, coat, wing, plain("4b454c", "a08a6c"), lambda t, c: blend(blend("40464a", "57505a", smooth(.3, .42, c)), gold, .75 * dabs(t, c, 15, 9, .13, .16)), below("8a7f7c", "6d666c"),
             .078, .0190, bill_color="dcb652", claws="b9786a", girth=.158, tilt=44, head=(.525, -.185), skull=(.106, .101, .124), fan=(.19, .14, 6), legs=.095, eye=.0215)


ALL = [robin, northern_cardinal, carolina_wren, common_kingfisher, blue_jay, european_greenfinch, purple_finch, horned_lark, great_tit, bohemian_waxwing,
       european_bee_eater, orchard_oriole, snow_bunting, rose_breasted_grosbeak, white_throated_dipper, willow_warbler, eurasian_jay, black_capped_chickadee, indigo_bunting,
       american_goldfinch, cedar_waxwing, common_redstart, budgerigar, red_breasted_nuthatch, house_finch, stellers_jay, eurasian_hoopoe, white_wagtail, european_starling,
       baltimore_oriole, scarlet_tanager, barn_swallow]
