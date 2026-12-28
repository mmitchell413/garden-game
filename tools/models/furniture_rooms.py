"""Build the furniture that keeps things, and what makes a room of them: cupboards, chests and shelves, a
clock, a lamp, a mirror and a hearth.

See furniture.py for how to run it. The hands and the pendulum of the clock are models of their own, see
src/world/moving_decor.gd, and so is the glowing part of the lamp, see PieceModel.PANES.
"""
import sys
from math import atan2, cos, pi, sin, sqrt, tau
from pathlib import Path

import bpy  # noqa: F401  Has to come before mathutils outside Blender.

sys.path.insert(0, str(Path(__file__).resolve().parent))
from boundaries import flower, sprig  # noqa: E402
from cottage import Relief  # noqa: E402
from decorations import CLAY, EARTH, ball, beam, bloom, board, flat, hoop, marigold, pot, side_on, weaver  # noqa: E402
from decorations_finds import puff  # noqa: E402
from decorations_more import cup, pansy, put, rock, spin, tuft  # noqa: E402
from furniture import apple_mark, clean, heart_mark, sun_mark, wheat_mark  # noqa: E402
from furniture import (BRICK, CREAM, DARK, HONEY, LINEN, MULBERRY, MUSTARD, OAK, PINE, ROSE, SAGE, SLATE, STOUT, TAPER, TEAL, TURNED, WALNUT,  # noqa: E402
                       apron, bowed, cushion, daisy_knob, disc, drawer, grained, knob, pad, patched, piping, plainly, planks, run, seam_flower, shaped,
                       span, tone, turned, turned_feet, vine)
from garden_kit import O, X, Y, Z, add, cross, mul, paint, sub, unit  # noqa: E402
from gathering import CLAY_DARK, WILLOW, WILLOW_DARK, grass, log, moss, sawn  # noqa: E402
from outings import bend, blade, sheet, wander  # noqa: E402
from sculpted import GOLDEN, mix, smooth  # noqa: E402
from structures import BRASS, IRON, ROPE, collar, save  # noqa: E402
from wildlife import plume  # noqa: E402

TONES = (HONEY, "c98a50", "d9a062", "c58448")
COVERS = ("a4533f", "5c7f7c", "c99a4a", "7a6488", "7d9472", "b97a58", "4f6a86", "d6c08c", "8c4a4a")


def book(m, x, y, w, h, d, z, color, k=0, lean=0.0):
    """A book that stands with its spine to the front, at z."""
    first = len(m.points)
    m.plane((x, y, z), (cos(lean), sin(lean), 0), (-sin(lean), cos(lean), 0))
    rows = []
    for u, q in ((0, -d), (0, -.012), (w*.2, 0), (w*.5, .005), (w*.8, 0), (w, -.012), (w, -d)):
        rows.append([m.point(m.pos(u, v, q), paint(color, s)) for v, s in ((0, .72), (.01, .96), (h*.5, 1), (h-.01, 1.05), (h, .92))])
    for a, b in zip(rows, rows[1:]):
        for i in range(4):
            m.faces.extend([(a[i], b[i], b[i+1]), (b[i+1], a[i+1], a[i])])
    m.cap([m.point(m.pos(u, h-.004, q), paint("f1e3c4", .97)) for u, q in ((.004, -.008), (w-.004, -.008), (w-.004, -d), (.004, -d))])
    for v in (.16, .84):
        band = [[m.point(m.pos(u, h*v+e, q+.003), paint("e3aa4c", s)) for e, s in ((-.006, .85), (.006, 1.05))]
                for u, q in ((-.001, -.02), (-.001, -.012), (w*.2, 0), (w*.5, .005), (w*.8, 0), (w+.001, -.012), (w+.001, -.02))]
        for a, b in zip(band, band[1:]):
            m.faces.extend([(a[0], b[0], b[1]), (b[1], a[1], a[0])])
    if k % 3 == 0:
        for a in range(4):
            sprig(m, w*.5, h*.6, .005, a*pi/4, min(.016, w*.36), .0032, "f2d48a", .004)
    m.plane()
    plainly(m, first)


def wardrobe():
    m = Relief()
    half, deep, high = .56, .27, 1.72
    for s in (-1, 1):
        side_on(m, (half-.02)*s)
        board(m, 0, .9, deep*2-.03, 1.56, -.022, .022, OAK, .4+.2*s, "upright")
        # A sunk panel on each side.
        m.plane((half*s, 0, 0), (0, 0, -s), Y)
        board(m, 0, .9, .34, 1.2, -.01, .012, "b9774a", .1+.3*s, "upright", .03)
    m.plane()
    board(m, 0, .9, 1.06, 1.56, -deep, -deep+.03, WALNUT, .3, "upright")
    turned_feet(m, half-.07, deep-.07, .13, .055, WALNUT)
    board(m, 0, .165, 1.16, .1, -deep-.005, deep+.02, OAK, .2)
    board(m, 0, .94, .05, 1.46, .2, deep+.004, OAK, .6, "upright")
    # A hood that swells in the middle.
    bowed(m, span(-half-.05, half+.05, 27), lambda x: 1.66, lambda x: 1.74+.12*cos(x*2.55)**2, lambda x: .005, 2*deep+.09, OAK, .7)
    bowed(m, span(-half-.075, half+.075, 27), lambda x: 1.725+.12*cos(x*2.55)**2, lambda x: 1.768+.12*cos(x*2.5)**2, lambda x: .01, 2*deep+.13, HONEY, .15)
    # Two doors with a painted plant that grows across both.
    for s in (-1, 1):
        first = len(m.points)
        board(m, .27*s, .935, .485, 1.4, deep-.02, deep+.018, TEAL, 0, None, .03)
        board(m, .27*s, 1.17, .36, .78, deep, deep+.03, "f0e2bf", 0, None, .045)
        board(m, .27*s, .485, .36, .36, deep, deep+.03, "4a8a7c", 0, None, .035)
        for y in (.36, 1.5):
            for k in (-1, 1):
                m.profile((.515*s, y+.035*k, deep+.012), [(-.022, .013, .8), (-.018, .017, 1), (.018, .017, 1.05), (.022, .013, .9)], BRASS, 12)
        z = deep+.03
        stem = [(.27*s+.05*sin(t*5.2)*s, .83+.6*t) for t in (i/14 for i in range(15))]
        m.plane()
        vine(m, stem, z, .038)
        for (x, y), r, c in ((stem[14], .068, "d98a7c"), (stem[9], .05, CREAM if s > 0 else MUSTARD), (stem[4], .046, MUSTARD if s > 0 else "8fa5c4")):
            flower(m, x+(.0 if r > .06 else .05*s*(-1 if r < .048 else 1)), y+.015, z+.004, r, c)
        # A pot for it, and a bird that looks across at the other door.
        m.slab([(.27*s-.05, .77), (.27*s+.05, .77), (.27*s+.066, .84), (.27*s-.066, .84)], z-.004, z+.014, "c67a52", .006)
        m.slab([(.27*s-.075, .835), (.27*s+.075, .835), (.27*s+.075, .857), (.27*s-.075, .857)], z-.004, z+.019, "c67a52", .005)
        flower(m, .27*s, .485, z, .085, CREAM)
        for k in range(4):
            a = k*pi/2+pi/4
            sprig(m, .27*s+.12*cos(a), .485+.12*sin(a), z, a, .042, .018, "a9c090", .012)
        plainly(m, first)
        knob(m, (.065*s, .83, deep+.016), .024)
        m.profile((.065*s, .9, deep+.018), [(0, .013, .8), (.004, .013, 1), (.0045, .001, .4)], BRASS, 14, Z, ref=Y) if s > 0 else None
    # A daisy in the crown.
    first = len(m.points)
    z = .005+deep+.045
    flower(m, 0, 1.765, z, .06, CREAM)
    for s in (-1, 1):
        for k in range(4):
            sprig(m, s*(.1+.08*k), 1.765-.018*k*k*.5, z-.002, s*(.35*(-1)**k)-(.12*s), .042, .017, (SAGE, "9db285")[k % 2], .012)
    plainly(m, first)
    # A hatbox on top, with a ribbon.
    first = len(m.points)
    at = (.24, 1.86, -.02)
    m.profile(at, [(-.03, .148, .7), (0, .15, .9), (.13, .15, 1), (.131, .16, .8), (.135, .162, 1), (.17, .162, 1.05), (.178, .155, 1.08), (.179, .003, 1.05)], "e2b8a0", 44,
              deform=lambda p, a, i, c: (p, mix(c, paint("f6ead0"), .8*(sin(9*a) > .1)*(1 < i < 4))))
    for w in (X, Z):
        m.sweep([(add(at, mul(w, r), (0, y, 0)), .012, 1) for r, y in ((-.153, 0), (-.153, .12), (-.166, .14), (-.166, .172), (-.15, .184), (0, .184), (.15, .184), (.166, .172), (.166, .14), (.153, .12), (.153, 0))], "4c8a80", 8, cross(w, Y))
    for s in (-1, 1):
        m.sweep([(add(at, p), r, k) for p, r, k in (((0, .186, 0), .012, .8), ((.05*s, .225, .015), .022, 1), ((.095*s, .22, .02), .021, 1.05), ((.085*s, .19, .02), .016, .95), ((0, .188, .005), .01, .85))], "4c8a80", 10, Z, soften=True)
    ball(m, add(at, (0, .197, .005)), (.018, .016, .018), "4c8a80", 14)
    plainly(m, first)
    save(m, "wardrobe")


def matchbox_drawers():
    m = Relief()
    # Six matchboxes glued together in a frame. Each slides open by a bead.
    w, h, deep = .43, .2, .25
    labels = (("c4483a", "sun"), ("3f7f74", "daisy"), ("dfa544", "leaf"), ("5f7f93", "moon"), ("8aa07c", "berry"), ("b5623a", "daisy"))
    for s in (-1, 1):
        side_on(m, s*(w+.028))
        board(m, 0, .47, deep*2+.03, .72, -.02, .02, OAK, .3+.2*s, "upright")
    m.plane()
    board(m, 0, .125, 2*w+.1, .05, -deep-.01, deep+.03, OAK, .5)
    board(m, 0, .835, 2*w+.15, .05, -deep-.035, deep+.05, HONEY, .2)
    turned_feet(m, w-.04, deep-.05, .105, .045, WALNUT)
    board(m, 0, .48, 2*w+.02, .68, -deep-.012, -deep+.01, WALNUT, .6, "upright")
    first = len(m.points)
    for k, (hue, mark) in enumerate(labels):
        i, j = k % 2, k//2
        x, y = (i-.5)*(w+.008), .255+j*(h+.022)
        out = (.0, .02, .015, 0, .0, .085)[k]
        # The sleeve is card, with a striking strip along its side, and the tray slides in it.
        m.plane()
        board(m, x, y, w, h, -deep, deep, "e5cd9f", 0, None, .012)
        board(m, x, y, w-.02, h-.02, deep-.02, deep+.004+out, "f1e2bd", 0, None, .012)
        if out > .03:
            # What can be seen of the inside: buttons.
            m.plane((x, y+h/2-.012, deep+out/2), X, (0, 0, -1))
            m.slab([(-w/2+.02, -out/2+.006), (w/2-.02, -out/2+.006), (w/2-.02, out/2), (-w/2+.02, out/2)], 0, .0035, "8a6a4a", .002)
            for q in range(7):
                m.profile((x-w/2+.06+.052*q, y+h/2-.006, deep+out*.45), [(0, .017, .8), (.006, .019, 1), (.01, .013, 1.05), (.0095, .001, 1)], ("c4483a", "4c8a80", CREAM, "dfa544", "7a6488")[q % 5], 16)
            m.plane()
        z = deep+.004+out
        board(m, x, y, w-.075, h-.065, z-.004, z+.006, hue, 0, None, .012)
        board(m, x, y, w-.11, h-.095, z, z+.0085, mul_mix(hue, "fff4dc", .16), 0, None, .01)
        for s in (-1, 1):
            cx = x+s*.105
            if mark == "daisy":
                flower(m, cx, y, z+.008, .034, CREAM)
            elif mark == "leaf":
                sprig(m, cx, y, z+.008, .8*s, .042, .018, "6d8b50", .008)
            elif mark == "berry":
                for q in range(3):
                    ball(m, (cx+.017*cos(q*tau/3+.5), y+.017*sin(q*tau/3+.5), z+.01), (.0135, .0135, .009), BRICK, 12)
                sprig(m, cx, y+.034, z+.008, .6*s, .02, .01, "5f7f45", .006)
            elif mark == "sun":
                for q in range(8):
                    a = q*tau/8
                    sprig(m, cx+.027*cos(a), y+.027*sin(a), z+.008, a, .012, .005, "f2c45a", .005)
                ball(m, (cx, y, z+.009), (.017, .017, .007), "f2c45a", 16)
            else:
                m.sweep([((cx+.024*cos(b), y+.024*sin(b), z+.01), .0085*sin(pi*(q+.4)/10.8)+.0015, 1) for q, b in ((q, 1.1+4.1*q/10) for q in range(11))], "f6e6b8", 8, Z)
                ball(m, (cx+.012*s, y+.012, z+.01), (.005, .005, .003), "f6e6b8", 8)
        # A glass bead on a loop of thread.
        ball(m, (x, y, z+.026), (.026, .026, .022), ("f2d397", "c4483a", "4c8a80", "f2d397", "dfa544", "7a6488")[k], 20)
        m.profile((x, y, z+.004), [(0, .017, .8), (.006, .014, 1)], BRASS, 14, Z, ref=Y)
    plainly(m, first)
    # Three spent matches make a rail around the top.
    first = len(m.points)
    for a, b in (((-.43, .885, -.235), (.4, .885, -.235)), ((-.455, .885, -.2), (-.455, .885, .2)), ((.455, .885, -.17), (.455, .885, .2))):
        m.sweep([(add(mul(a, 1-t), mul(b, t), (0, .003*sin(9*t+a[0]*7), 0)), .0165, 1.04) for t in (i/8 for i in range(9))], "e2bf80", 4, Y)
        way = unit(sub(b, a))
        m.sweep([(add(b, mul(way, q)), r, 1) for q, r in ((-.03, .017), (-.015, .025), (.015, .029), (.04, .022), (.052, .006))], "b5443a", 14, Y)
    plainly(m, first)
    save(m, "matchbox_drawers")


def mul_mix(a, b, t):
    return "".join("%02x" % round(255*c) for c in mix(paint(a), paint(b), t))


def blanket_chest():
    m = Relief()
    half, deep = .52, .28
    for i in range(3):
        for s in (1, -1):
            m.plane((0, 0, (deep-.03)*s), (s, 0, 0), Y)
            board(m, 0, .155+.125*i, 1.0, .121, 0, .03, (OAK, "b5764a", "a96d44")[i], .2*i+.1*s)
            m.plane(((half-.03)*s, 0, 0), (0, 0, -s), Y)
            board(m, 0, .155+.125*i, .5, .121, 0, .03, ("b5764a", OAK, "a96d44")[i], .3*i+.1*s, "lengthwise")
    m.plane()
    for sx in (-1, 1):
        for sz in (-1, 1):
            board(m, .5*sx, .25, .085, .5, deep*sz-.045, deep*sz+.045, WALNUT, .3+.2*sx, "upright", .02)
    board(m, 0, .085, 1.0, .05, -deep+.02, deep-.02, DARK, .1)
    # The lid is rounded, and stands open a hand's width because of all the blankets.
    lid = Relief()
    first = 0
    count = 7
    for i in range(count):
        a0, a1 = pi*(.12+.76*i/count), pi*(.12+.76*(i+1)/count)
        rings = []
        for x, k, s in ((-.555, .96, .8), (-.54, 1, .98), (0, 1.006, 1), (.54, 1, 1.0), (.555, .96, .82)):
            ring = []
            for a, r in ((a0+.004, 1), (a0*.65+a1*.35, 1.012), (a0*.35+a1*.65, 1.012), (a1-.004, 1), (a1-.004, .87), (a0+.004, .87)):
                ring.append(lid.point((x, .2*sin(a)*r*k-.07, .325*cos(a)*r*k), tone((HONEY, "c98a50", "d9a062")[i % 3], s*(1 if r > .9 else .6))))
            rings.append(ring)
        for a, b in zip(rings, rings[1:]):
            lid.strip(a, b)
        lid.cap(rings[0][::-1])
        lid.cap(rings[-1])
        grained(lid, first, "board", .2*i)
        first = len(lid.points)
    for x in (-.36, .36):
        lid.sweep([((x, .2*sin(a)*1.03-.07, .325*cos(a)*1.03), .02, 1) for a in (pi*(.1+.8*k/20) for k in range(21))], "5a5560", 10, X, deform=lambda p, a, i, c: (p, c))
        for k in range(4):
            a = pi*(.2+.2*k)
            ball(lid, (x, .2*sin(a)*1.13-.07, .325*cos(a)*1.09), (.011, .011, .011), "8a828c", 8)
    # Its ends are closed, and a rail runs along the front and the back.
    lid.plane()
    for side in (-1, 1):
        lid.plane((.515*side, 0, 0), (0, 0, -side), Y)
        q = len(lid.points)
        lid.slab([(-.3, -.05), (.3, -.05), (.3, .0)]+[(.3*cos(a), .178*sin(a)-.07) for a in (pi*(.14+.72*k/14) for k in range(15))]+[(-.3, .0)], -.016, .016, "a96d44", .006, closed=True)
        grained(lid, q, "lengthwise", .3)
        lid.plane((.533*side, .0, 0), (0, 0, -side), Y)
        q = len(lid.points)
        heart_mark(lid, 0, .02, .001, .055)
        plainly(lid, q)
    lid.plane()
    for z in (-.3, .3):
        board(lid, 0, -.02, 1.08, .07, z-.016, z+.016, "a96d44", .4, "board", .012)
    q = len(lid.points)
    lid.plane((0, -.02, .316), X, Y)
    heart_mark(lid, 0, 0, .0, .03)
    for s in (-1, 1):
        sprig(lid, .07*s, 0, 0, .25*s, .034, .013, SAGE, .011)
        sprig(lid, .14*s, -.002, 0, -.3*s, .03, .012, "9db285", .01)
    lid.plane()
    plainly(lid, q)
    hinge = (0, .5, -.27)
    lift = spin(X, -.21)
    put(m, lid, add(hinge, lift((0, .055, .27))), lift)
    # Iron straps hold it to the back.
    first = len(m.points)
    for x in (-.36, .36):
        board(m, x, .45, .045, .17, -.312, -.298, "5a5560", 0, None, .008)
        m.profile((x, .513, -.312), [(-.035, .014, .8), (-.03, .018, 1), (.03, .018, 1), (.035, .014, .8)], "6e6872", 12, X, ref=Y)
        for y in (.39, .44):
            ball(m, (x, y, -.312), (.011, .011, .008), "8a828c", 8)
    plainly(m, first)
    # Folded blankets, one of them hanging out.
    first = len(m.points)
    for i, (x, y, w, color) in enumerate(((-.23, .475, .23, "c9715a"), (-.22, .54, .22, "e9d6ab"), (.2, .475, .25, "5f7f93"), (.2, .535, .235, "8aa07c"))):
        pad(m, (x, y, -.0), (w*.92, .034, .235), color, r=.032, puff=.008, n=(12, 5, 10), seed=i)

    def fall(u, v):
        # Over the edge of the chest and down its front.
        s = u*.62
        x = .02+.36*(v-.5)*(1+.06*u)+.01*sin(9*u)
        if s < .22:
            return x, .585-.02*(s/.22)**2+.006*sin(20*v), .1+s
        b = min(1, (s-.22)/.07)*pi/2
        drop = max(0, s-.29)
        return x+.012*sin(14*v+3)*min(1, drop*5), .565-.045*(1-cos(b))-drop, .3+.035*sin(b)+.016*sin(17*v+1)*min(1, drop*6)

    quilt = patched(("3f7f74", "f0dcb4", "b4553f", "dfa544", "f0dcb4"), 5, 8, 1)
    sheet(m, 80, 50, fall, lambda u, v: quilt(min(v, .999), min(u, .999)), False, back=.018)
    piping(m, [fall(0, i/20) for i in range(21)]+[fall(i/60, 1) for i in range(1, 61)]+[fall(1, 1-i/20) for i in range(1, 21)]+[fall(1-i/60, 0) for i in range(1, 60)], CREAM, .0105)
    # Handles of rope, and iron on the corners.
    for s in (-1, 1):
        for z in (-.1, .1):
            m.profile((.52*s, .37, z), [(-.0, .022, .8), (.01, .027, 1), (.02, .02, 1)], "5a5560", 14, mul(X, s), ref=Y)
        m.sweep([(p, .015, .92+.13*(i % 2)) for i, p in enumerate(bend([(.535*s, .37, -.1), (.56*s, .32, -.07), (.57*s, .295, 0), (.56*s, .32, .07), (.535*s, .37, .1)], 6))], ROPE, 9, X)
    m.plane((-.33, .3, deep+.001), X, Y)
    for s in (-1, 1):
        m.plane()
        x = .345*s
        heart_mark(m, x, .28, deep, .062, ("c4604a", "dfa544")[s > 0])
        for k in range(4):
            a = k*pi/2+pi/4
            sprig(m, x+.095*cos(a), .28+.09*sin(a), deep, a, .036, .015, ("a9c090", SAGE)[k % 2], .011)
    plainly(m, first)
    m.plane()
    save(m, "blanket_chest")


SEEDS = ("carrot", "pea", "beet", "sun", "leaf", "daisy", "berry", "corn", "bean", "pump", "tulip", "onion")


def _seed_mark(m, x, y, z, what):
    """A small painted crop on a drawer label."""
    leaf = "6d8b50"
    if what == "onion":
        ball(m, (x, y-.006, z), (.021, .018, .007), "e3a34e", 16)
        sprig(m, x, y+.016, z+.002, pi/2, .017, .0055, "edc27c", .005)
        for s in (-1, 0, 1):
            m.cord([(x, y-.022, z+.002), (x+.006*s, y-.031, z+.002)], .0014, "f3e4c3", 4)
    elif what in ("carrot", "beet", "pump", "berry"):
        color, w, h = {"carrot": ("dd7a35", .013, .024), "beet": ("9a3f58", .018, .018), "pump": ("dd8238", .022, .016), "berry": ("c4483a", .015, .018)}[what]
        ball(m, (x, y-.006, z), (w, h, .006), color, 16)
        for s in (-1, 0, 1):
            sprig(m, x+.007*s, y+.018, z, pi/2-.5*s, .012, .0045, leaf, .004)
    elif what in ("pea", "bean"):
        sprig(m, x, y, z, .5, .028, .011, "7da04a" if what == "pea" else "b9694a", .008)
        for k in (-1, 0, 1):
            ball(m, (x+.012*k, y+.0065*k, z+.007), (.0055, .0055, .004), "b9d07a" if what == "pea" else "e0a88a", 8)
    elif what in ("sun", "daisy", "tulip"):
        m.cord([(x, y-.026, z), (x, y, z)], .003, leaf, 5)
        sprig(m, x+.01, y-.016, z, .7, .011, .005, leaf, .003)
        if what == "tulip":
            for s in (-1, 1, 0):
                sprig(m, x+.006*s, y+.012, z+.001, pi/2-.25*s, .016, .008, "d0605a", .006)
        else:
            flower(m, x, y+.01, z, .019, "eeb644" if what == "sun" else CREAM, what == "sun")
    elif what == "corn":
        sprig(m, x, y+.003, z, pi/2, .026, .0105, "eebf4e", .009)
        for s in (-1, 1):
            sprig(m, x+.009*s, y-.008, z+.002, pi/2-.5*s, .02, .006, leaf, .005)
    else:
        for s in (-1, 0, 1):
            sprig(m, x+.008*s, y, z, pi/2-.7*s, .022, .009, ("7da04a", "93b25f", "7da04a")[s+1], .006)


def seed_cabinet():
    m = Relief()
    wide, deep = .98, .36
    # Four rows of small drawers on a stand, each with its own label.
    y0, y1 = .34, 1.18
    for s in (-1, 1):
        side_on(m, s*(wide/2-.015))
        board(m, 0, (y0+y1)/2, deep, y1-y0, -.02, .02, OAK, .3+.2*s, "upright")
        for z in (-.13, .13):
            m.plane()
            turned(m, (s*(wide/2-.06), 0, z), (s*(wide/2-.06), y0-.02, z), .038, WALNUT, STOUT, .3+.2*s)
    m.plane()
    board(m, 0, (y0+y1)/2, wide-.04, y1-y0, -deep/2, -deep/2+.02, WALNUT, .5, "upright")
    board(m, 0, (y0+y1)/2, wide-.06, y1-y0-.02, -deep/2+.02, deep/2-.03, "5a3526", .5, None)
    board(m, 0, y0-.015, wide+.05, .05, -deep/2-.01, deep/2+.025, OAK, .1)
    board(m, 0, y1+.02, wide+.09, .05, -deep/2-.02, deep/2+.045, HONEY, .8)
    rows, columns = 4, 5
    w, h = (wide-.06)/columns, (y1-y0-.02)/rows
    hues = ("8fae94", "e3c98f", "d9a48c", "93a9b8", "c9b98a")
    for j in range(rows):
        for i in range(columns):
            k = i+j*columns
            x, y = (i-(columns-1)/2)*w, y0+.018+(j+.5)*h
            z = deep/2+(.055 if k == 8 else .02 if k in (3, 16) else 0)
            first = len(m.points)
            board(m, x, y, w-.014, h-.016, deep/2-.05, z, (HONEY, "c98a50", "d9a062", "cf9152")[(k*3+j) % 4], .17*k, "board", .02)
            first = len(m.points)
            board(m, x, y+.022, .112, .088, z-.004, z+.005, "f6ebd0", 0, None, .012)
            piping(m, [(x+a, y+.022+b, z+.005) for a, b in _box(.056, .044, .012)], hues[(k*2+j) % 5], .0035)
            _seed_mark(m, x, y+.022, z+.005, SEEDS[(k*5+j) % len(SEEDS)])
            plainly(m, first)
            knob(m, (x, y-.055, z), .0135)
    # In the drawer that stands open: paper packets.
    first = len(m.points)
    x, y = (8 % 5-2)*w, y0+.018+(1+.5)*h
    for q in range(5):
        lean = .1*sin(3*q)
        m.plane((x-.052+.026*q, y+.04, deep/2+.012+.008*(q % 2)), (cos(.4), 0, sin(.4)), unit((lean, 1, .1)))
        m.slab([(-.024, 0), (.024, 0), (.024, .085+.012*(q % 2)), (-.024, .085+.012*(q % 2))], -.003, .003, ("e2b8a0", "f3e4c3", "c9d3b0", "f0c878", "b9cbd3")[q], .002, closed=True)
    m.plane()
    # A small gallery around the top.
    plainly(m, first)
    bowed(m, span(-.5, .5, 31), lambda x: y1+.044, lambda x: y1+.09+.07*cos(x*3.1)**4+.03*smooth(.36, .5, abs(x)), lambda x: -deep/2+.005, .026, OAK, .4)
    first = len(m.points)
    z = -deep/2+.018
    flower(m, 0, y1+.1, z, .04, CREAM)
    for s in (-1, 1):
        sprig(m, .075*s, y1+.09, z, .1*s, .036, .014, SAGE, .011)
        sprig(m, .14*s, y1+.074, z, -.2*s, .03, .012, "9db285", .01)
    plainly(m, first)
    save(m, "seed_cabinet")


def _box(w, h, r):
    out = []
    for i, (sx, sy) in enumerate(((1, 1), (-1, 1), (-1, -1), (1, -1))):
        for k in range(4):
            a = (i+k/3)*pi/2
            out.append((sx*(w-r)+r*cos(a), sy*(h-r)+r*sin(a)))
    return out


def log_bookshelf():
    m = Relief()
    # A slice of a hollow log, stood on its edge on two chocks.
    r, inner, deep = .56, .475, .17
    middle = (0, .6, 0)
    wob = lambda a: 1+.022*sin(3*a+1)+.014*sin(5*a)+.008*sin(11*a)
    ripple = lambda a, z: .02*sin(23*a+2*sin(9*z))
    n = 120
    first = len(m.points)
    rows = []
    for z, k, s in ((-deep, .985, .7), (-deep+.02, 1, .9), (-.05, 1.012, 1), (.05, 1.01, .97), (deep-.02, 1, .95), (deep, .985, .9)):
        rows.append([m.point((r*k*wob(a)*(1+ripple(a, z))*cos(a), middle[1]+r*k*wob(a)*(1+ripple(a, z))*sin(a), z), paint("7d5338", s*(1+.13*sin(23*a+2*sin(9*z))))) for a in (i*tau/n for i in range(n))])
    for a, b in zip(rows, rows[1:]):
        m.strip(a, b)
    m.mark("log_bark", first)
    # The sawn ring in front, with its years, and the smooth inside.
    first = len(m.points)
    rows = []
    steps = 9
    for j in range(steps):
        q = r*.985+(inner-r*.985)*j/(steps-1)
        rows.append([m.point((q*wob(a)*(1+ripple(a, deep)*(j == 0))*cos(a), middle[1]+q*wob(a)*(1+ripple(a, deep)*(j == 0))*sin(a), deep+.004*(0 < j < steps-1)), mul(mix(paint("c98d50"), paint("e8c288"), .5+.5*(-1)**j*(.8 if j else 0)), 1+.03*sin(7*a+j))) for a in (i*tau/n for i in range(n))])
    for a, b in zip(rows, rows[1:]):
        m.strip(a, b)
    rows = [[m.point((inner*wob(a)*cos(a), middle[1]+inner*wob(a)*sin(a), z), paint("b9824d", s)) for a in (i*tau/n for i in range(n))] for z, s in ((deep, .98), (.06, .84), (-.06, .7), (-deep+.02, .6))]
    for a, b in zip(rows, rows[1:]):
        m.strip(a, b)
    back = m.point((0, middle[1], -deep+.02), paint("8a5a36", .72))
    for i in range(n):
        m.faces.append((rows[-1][i-1], rows[-1][i], back))
    # Its back shows the same years.
    rows = []
    for j in range(16):
        q = r*.985*(1-j/16)
        rows.append([m.point((q*wob(a)*(1+ripple(a, -deep)*(j == 0))*cos(a), middle[1]+q*wob(a)*(1+ripple(a, -deep)*(j == 0))*sin(a), -deep), mul(mix(paint("a87343"), paint("cf9f62"), .5+.5*(-1)**j), .95)) for a in (i*tau/n for i in range(n))])
    for a, b in zip(rows, rows[1:]):
        m.strip(b, a)
    hub = m.point((0, middle[1], -deep), paint("a87343", .9))
    for i in range(n):
        m.faces.append((rows[-1][i], rows[-1][i-1], hub))
    plainly(m, first)
    reach = lambda y: sqrt(max(.001, inner**2-(y-middle[1])**2))-.004
    levels = (.36, .63, .87)
    for k, y in enumerate(levels):
        board(m, 0, y-.016, 2*reach(y-.016), .034, -deep+.03, deep-.012, (HONEY, PINE, HONEY)[k], .3*k)
    board(m, .06, (levels[0]+levels[1])/2-.008, .03, levels[1]-levels[0]-.03, -deep+.03, deep-.02, PINE, .5, "upright")
    # Books, fitted to the curve.
    k = 0
    for y, start, end, high in ((levels[0]+.002, -.42, .03, .19), (levels[0]+.002, .085, .3, .19), (levels[1]+.002, -.2, .43, .18), (levels[2]+.002, -.3, .1, .13), (.137, -.1, .12, .17)):
        x = start
        while x < end:
            w = .036+.014*(.5+.5*sin(3.7*k+1))
            h = high*(.84+.15*sin(2.3*k+1))
            fits = max(abs(x), abs(x+w))
            roof = middle[1]+sqrt(max(0, inner**2-fits**2))-.012
            h = min(h, roof-y)
            if x+w > end+.008:
                break
            if h > .075 and fits < reach(y)-.004:
                book(m, x, y, w, h, .2, deep-.05+.008*sin(5*k), COVERS[(k*4) % 9], k)
            x += w+.003
            k += 1
    first = len(m.points)
    # A pot of clover, a candle jar, an acorn and a sleeping mouse's nightcap: the things that end up on shelves.
    pot(m, (.21, levels[2]+.002, .03), Y, .055, .085, CLAY)
    tuft(m, (.21, levels[2]+.075, .03), .09, .08, 11, .016)
    m.profile((-.33, levels[1]+.002, .03), [(0, .045, .7), (.01, .053, .95), (.08, .055, 1), (.1, .047, 1.02), (.108, .04, 1), (.12, .042, 1.08)], "9fbfb2", 22)
    m.profile((-.33, levels[1]+.118, .03), [(0, .044, .8), (.012, .046, 1), (.022, .042, 1.05), (.024, .002, 1.05)], "b98456", 18)
    m.plane((-.33, levels[1]+.055, .087), X, Y)
    m.slab([(-.026, -.02), (.026, -.02), (.026, .02), (-.026, .02)], -.02, .002, CREAM, .002)
    sprig(m, 0, 0, .002, .7, .016, .007, "7d9472", .004)
    m.plane()
    from players import acorn
    acorn(m, (.36, levels[0], .06), .034, "cf9450")
    plainly(m, first)
    # Chocks, moss and a twig that is still in leaf.
    for s in (-1, 1):
        flat(m, 0)
        m.plane((0, 0, 0), X, Y)
        first = len(m.points)
        m.slab([(.12*s, 0), (.44*s, 0), (.43*s, .13), (.375*s, .2), (.27*s, .1), (.16*s, .052)][::s], -deep+.02, deep-.02, WALNUT, .012, closed=True)
        grained(m, first, "board", .4+.2*s)
    m.plane()
    first = len(m.points)
    for a, count in ((2.2, 9), (1.9, 8), (.8, 7)):
        at = (r*cos(a), middle[1]+r*sin(a)-.01, .02)
        moss(m, at, .1, count, .042)
    twig = bend([(-.2, 1.12, .06), (-.27, 1.2, .1), (-.37, 1.24, .12), (-.47, 1.22, .13)], 4)
    m.sweep([(p, .016-.0009*i, .95) for i, p in enumerate(twig)], "7d5338", 9, Z)
    for i, p in enumerate(twig[2::2]):
        blade(m, p, add(p, (-.07+.03*(i % 2), .06*(-1)**i+.03, .05)), .034, ("6f9345", "8fae50")[i % 2], curl=.16, veins=3, rows=8, columns=5)
    plainly(m, first)
    save(m, "log_bookshelf")


def _plant(m, at, r, kind, seed):
    """A small pot with something different in each."""
    colors = (CLAY, "5f7f93", "e3c98f", CLAY, "8aa07c", CLAY)
    pot(m, at, Y, r, r*1.7, colors[seed % 6], CREAM if seed % 2 else None)
    top = add(at, (0, r*1.45, 0))
    if kind == "fern":
        tuft(m, top, r*2.1, r*1.7, 17, r*.17, ("5f8a4a", "7a9f56", "6c9450"), seed)
    elif kind == "daisy":
        tuft(m, top, r*1.3, r*1.1, 10, r*.24, start=seed)
        for i in range(5):
            a = i*GOLDEN+seed
            p = add(top, (r*.8*cos(a)*(i > 0), r*(1.7+.25*sin(3*i)), r*.8*sin(a)*(i > 0)))
            m.cord([top, p], r*.05, "6f9345", 5)
            bloom(m, p, unit((.5*cos(a), 1, .5*sin(a)+.45)), r*.52, (CREAM, "e6b0a0", CREAM)[i % 3])
    elif kind == "pansy":
        tuft(m, top, r*1.3, r*.9, 10, r*.26, start=seed)
        for i in range(4):
            a = i*tau/4+.6
            p = add(top, (r*.75*cos(a), r*(1.05+.2*(i % 2)), r*.6*sin(a)+r*.2))
            pansy(m, p, unit((.35*cos(a), .7, 1)), r*.55, ("7a6aa8", "d9a13f", "9c4f70", "7a6aa8")[i])
    elif kind == "succulent":
        for ring, (count, out, up) in enumerate(((9, 1.05, .25), (7, .75, .55), (5, .42, .8))):
            for i in range(count):
                a = i*tau/count+ring*.4
                plume(m, add(top, (0, r*.05*ring, 0)), add(top, (r*out*cos(a), r*up, r*out*sin(a))), r*.3, ("8fb08f", "a5c0a0", "bcd0ae")[ring], normal=unit((-.4*cos(a), 1, -.4*sin(a))), thickness=.5)
    elif kind == "ivy":
        tuft(m, top, r*1.2, r*.8, 9, r*.24, start=seed)
        for i in range(4):
            a = .5+i*.75
            path = bend([top, add(top, (r*1.1*cos(a), r*.15, r*1.1*sin(a))), add(top, (r*1.35*cos(a), -r*.9, r*1.3*sin(a))), add(top, (r*1.3*cos(a), -r*(1.9+.4*(i % 2)), r*1.4*sin(a)))], 4)
            m.sweep([(p, r*.05, 1) for p in path], "6f8a45", 5, Y)
            for k, p in enumerate(path[3::2]):
                b = a+(-1)**k*.9
                plume(m, p, add(p, (r*.42*cos(b), -r*.12, r*.42*sin(b))), r*.17, ("6f9345", "8fae50")[k % 2], normal=unit((cos(a), .6, sin(a))), distant=True)
    else:
        m.sweep([(add(top, (0, r*k, 0)), r*w, s) for k, w, s in ((-.1, .34, .8), (.3, .5, .95), (.9, .56, 1), (1.5, .48, 1.03), (1.9, .28, 1.06), (2.02, .04, 1.08))], "7fa06a", 20,
                deform=lambda p, a, i, c: (add(mul(p, 1), mul((cos(a), 0, -sin(a)), 0)), mul(c, .86+.24*abs(sin(5*a)))))
        bloom(m, add(top, (r*.1, r*2.0, r*.1)), unit((.2, 1, .4)), r*.42, "e08a86")


def plant_ladder():
    m = Relief()
    # Steps against each other, like the ladder in an orchard, with a plant for every tread.
    treads = ((.2, .3, .43), (.55, .16, .39), (.9, .035, .35))
    for s in (-1, 1):
        beam(m, (.46*s, 0, .43), (.36*s, 1.2, -.06), .075, .038, OAK, .3+.2*s, "upright", X)
        beam(m, (.45*s, 0, -.36), (.36*s, 1.16, -.1), .06, .034, WALNUT, .6+.2*s, "upright", X)
        ball(m, (.36*s, 1.215, -.066), (.034, .034, .034), HONEY, 14)
        # A rope keeps the two halves from sliding apart.
        m.sweep([(p, .009, .92+.14*(i % 2)) for i, p in enumerate(bend([(.42*s, .5, .22), (.425*s, .44, .08), (.42*s, .43, -.06), (.415*s, .5, -.24)], 6))], ROPE, 7, X)
    beam(m, (-.4, .3, -.295), (.4, .3, -.295), .05, .03, WALNUT, .2, "board", Y)
    for k, (y, z, w) in enumerate(treads):
        for i in range(2):
            flat(m, 0)
            board(m, 0, -(z-.07+.14*i), 2*w+.08, .132, y-.034, y, TONES[(k*2+i) % 4], .2*k+.3*i, "board", .02)
        m.plane()
        for s in (-1, 1):
            beam(m, (w*s*.93, y-.05, z-.14), (w*s*.93, y-.05, z+.14), .035, .034, WALNUT, .4, "lengthwise", Y)
    beam(m, (-.33, 1.15, -.045), (.33, 1.15, -.045), .06, .03, OAK, .7, "board", Y)
    first = len(m.points)
    for i, (k, x, r, kind) in enumerate(((0, -.28, .088, "fern"), (0, .0, .078, "succulent"), (0, .27, .085, "pansy"), (1, -.22, .08, "daisy"), (1, .2, .085, "ivy"), (2, -.17, .072, "cactus"), (2, .14, .078, "fern"))):
        y, z, _ = treads[k]
        _plant(m, (x, y+.001, z), r, kind, i)
    # A little can for them all.
    y, z = .55, .16
    at = (-.02, y, z+.03)
    m.profile(at, [(0, .045, .7), (.005, .05, .95), (.075, .044, 1), (.08, .047, 1.1), (.086, .044, 1.1), (.08, .036, .5), (.03, .034, .4)], "7fa3a8", 24, caps=False)
    m.sweep([(add(at, (.04, .02, 0)), .014, .9), (add(at, (.085, .06, 0)), .009, 1), (add(at, (.115, .1, 0)), .0075, 1), (add(at, (.13, .108, 0)), .014, 1.1), (add(at, (.134, .11, 0)), .013, .7)], "7fa3a8", 11, Z)
    m.sweep([(p, .0065, 1) for p in bend([add(at, (.03, .08, 0)), add(at, (0, .125, 0)), add(at, (-.06, .11, 0)), add(at, (-.075, .06, 0)), add(at, (-.047, .025, 0))], 4)], "7fa3a8", 8, Z)
    plainly(m, first)
    save(m, "plant_ladder")


def _carrot(m, at, way, size, leafy=True):
    way = unit(way)
    m.sweep([(add(at, mul(way, size*t)), size*r, s) for t, r, s in ((-.02, .05, .7), (0, .14, 1.05), (.08, .175, 1.15), (.35, .14, 1.18), (.7, .08, 1.18), (.95, .03, 1.12), (1.02, .006, 1.05))], "ee7422", 14, X if abs(way[0]) < .8 else Y,
            deform=lambda p, a, i, c: (p, mul(c, 1-.09*(sin(4*a+i*2.1) > .72))))
    if leafy:
        for i in range(5):
            a = i*GOLDEN
            side = unit(cross(way, X if abs(way[0]) < .8 else Y))
            up = cross(side, way)
            tip = add(at, mul(way, -size*(.5+.08*(i % 2))), mul(side, size*.26*cos(a)), (0, size*(.1+.1*sin(a)), 0))
            plume(m, at, tip, size*.075, ("6f9345", "8fae50", "7da04a")[i % 3], normal=up, distant=True)


def harvest_rack():
    m = Relief()
    # Three slatted trays in a frame, tilted forward, for what has to keep until spring.
    high = 1.24
    for sx in (-1, 1):
        for z in (-.2, .2):
            board(m, .47*sx, high/2 if z < 0 else .52, .06, high if z < 0 else 1.04, z-.028, z+.028, OAK, .3+.2*sx+z, "upright", .016)
    board(m, 0, high-.05, .98, .13, -.225, -.19, HONEY, .4, "board", .03)
    first = len(m.points)
    vine(m, [(-.34+.0485*i, high-.05+.01*sin(1.3*i)) for i in range(15)], -.19, .028, blooms=((0, high-.05, .04, apple_mark), (-.24, high-.05, .032, apple_mark), (.24, high-.05, .032, apple_mark)))
    plainly(m, first)
    for k, y in enumerate((.17, .52, .87)):
        back, front = (y+.075, -.2), (y-.02, .22)
        for s in (-1, 1):
            beam(m, (.44*s, y+.09, -.21), (.44*s, y+.005, .235), .09, .026, WALNUT, .2*k, "lengthwise", X)
        for i in range(5):
            t = i/4
            z = -.17+.35*t
            yy = back[0]+(front[0]-back[0])*(z+.2)/.42
            flat(m, 0)
            beam(m, (-.45, yy, z), (.45, yy, z), .068, .02, TONES[(i+k) % 4], .2*i+.1*k, "board", Y)
        m.plane()
        board(m, 0, y+.045, .96, .11, .22, .245, (HONEY, "c98a50", "d9a062")[k], .15+.3*k, "board", .02)
        # A slate that says what is in the tray.
        first = len(m.points)
        board(m, 0, y+.045, .17, .075, .243, .254, "4a5560", 0, None, .012)
        piping(m, [(a, y+.045+b, .2535) for a, b in _box(.085, .0375, .012)], "e0b67c", .006)
        if k == 2:
            apple_mark(m, 0, y+.043, .254, .03)
        else:
            _seed_mark(m, 0, y+.045, .254, ("onion", "carrot")[k])
        plainly(m, first)
    first = len(m.points)
    def floor(y, z):
        return y+.075-.095*(z+.2)/.42+.01
    # Potatoes and onions below, carrots in the middle and apples on top.
    for i in range(22):
        x, z = -.38+.108*(i % 8)+.03*(i//8), -.12+.125*(i//8)
        if x > .42:
            continue
        r = .05+.007*sin(5*i)
        at = (x, floor(.17, z)+r*.85, z)
        if x < -.02:
            ball(m, at, (r*1.15, r*.88, r*.95), ("c99a62", "b98a56", "d3a870")[i % 3], 18)
            for q in range(3):
                a = i+q*2.1
                ball(m, add(at, (r*.95*cos(a)*.8, r*.62, r*.75*sin(a)*.8)), (.0045, .003, .0045), "8a6038", 0)
        else:
            m.profile(add(at, (0, -r*.85, 0)), [(0, r*.25, .7), (r*.2, r*.75, .92), (r*.75, r*1.02, 1), (r*1.2, r*.8, 1.04), (r*1.5, r*.3, 1.05), (r*1.85, r*.12, 1), (r*2.15, r*.05, .95)], ("d99a4e", "c67a5a")[i % 4 == 0], 20,
                      deform=lambda p, a, j, c: (p, mul(c, .93+.12*abs(sin(5*a)))))
    for i in range(15):
        x = -.39+.056*i
        z = .13+.012*sin(5*i)
        y = floor(.52, z)
        _carrot(m, (x, y+.052+.022*(i % 2), -.0+.025*sin(3*i)), (.05*sin(7*i), -.2, 1), .185+.02*sin(3*i))
    from players import apple
    for i in range(16):
        x, z = -.37+.105*(i % 8)+.05*(i//8), .08-.13*(i//8)
        if x > .41:
            continue
        r = .05+.004*sin(3*i)
        apple(m, (x, floor(.87, z)+r*.9, z), r, (BRICK, "c9b84e", "c4603f")[i % 3], i % 2)
    # An onion string and a bundle of herbs hang from the corner posts.
    for i in range(5):
        a = i*2.2
        p = (.53+.022*cos(a), .93-.075*i, .215+.03*sin(a))
        m.profile(p, [(-.032, .012, .7), (-.02, .033, .95), (.006, .04, 1), (.028, .024, 1.05), (.05, .008, 1)], ("d99a4e", "c67a5a", "e3b36a")[i % 3], 16)
    m.sweep([((.53, 1.04-.05*i, .215), .012, .9+.15*(i % 2)) for i in range(10)], "cda766", 7, X)
    m.cord([(.5, 1.03, .2), (.53, 1.05, .215)], .008, ROPE, 7, Z)
    plainly(m, first)
    save(m, "harvest_rack")


def coat_stand():
    m = Relief()
    # A young tree, cut in winter and set into a slice of oak.
    first = len(m.points)
    m.profile(O, [(0, .24, .7), (.012, .25, .9), (.055, .245, 1), (.06, .235, .9)], "7d5338", 40, caps=False, deform=lambda p, a, i, c: ((p[0]*(1+.03*sin(7*a)), p[1], p[2]*(1+.03*sin(7*a))), mul(c, 1+.09*sin(17*a+i))))
    m.mark("log_bark", first)
    sawn(m, (0, .055, 0), .262, .4, Y, "dcaa6c")
    stem = bend([(0, .03, 0), (.015, .35, .01), (-.012, .75, -.005), (.012, 1.15, .008), (0, 1.52, 0), (-.03, 1.74, .01)], 6)

    def bark(p, a, i, c):
        return (p[0], p[1], p[2]), mul(c, 1+.08*sin(5*a+i))
    first = len(m.points)
    m.sweep([(p, .042-.019*i/(len(stem)-1)+.02*max(0, 1-i/3), .88+.16*i/len(stem)) for i, p in enumerate(stem)], "a9754c", 16, X, deform=bark)
    grained(m, first, "upright", .3)
    forks = ((.98, .35, .2), (1.08, 3.9, .19), (1.2, 1.5, .19), (1.36, 2.9, .17), (1.42, 5.4, .17), (1.5, .3, .15))
    tips = []
    for y, a, long in forks:
        i = min(len(stem)-1, round(y/1.74*(len(stem)-1)))
        root = stem[i]
        way = (cos(a), 0, sin(a))
        path = bend([root, add(root, mul(way, long*.5), (0, .045, 0)), add(root, mul(way, long*.92), (0, .13, 0)), add(root, mul(way, long*1.02), (0, .2, 0))], 4)
        first = len(m.points)
        m.sweep([(p, .02-.007*k/len(path), .95+.1*k/len(path)) for k, p in enumerate(path)], "a9754c", 11, Y if abs(way[1]) < .5 else X)
        plainly(m, first)
        ball(m, path[-1], (.021, .021, .021), HONEY, 14)
        tips.append((path[8], way, path[-1]))
    first = len(m.points)
    # New leaves at the top.
    for i in range(6):
        a = i*GOLDEN
        p = stem[-1-(i % 3)]
        blade(m, add(p, (.02*cos(a), .01, .02*sin(a))), add(p, (.15*cos(a), .07, .15*sin(a))), .042, ("7a9f56", "93ad68")[i % 2], curl=.14, veins=3, rows=8, columns=5)
    # A red hat, a long scarf and a satchel.
    _, way, p = tips[3]
    at = add(p, mul(way, .02), (0, -.05, 0))
    lean = unit(add(mul(way, .16), (0, 1, 0)))
    m.sweep([(add(at, mul(lean, h), mul(way, .5*max(0, h-.16)**1.3)), r, s) for h, r, s in ((-.035, .135, .72), (-.03, .148, .95), (0, .147, 1.05), (.012, .128, .85), (.03, .122, .98), (.12, .09, 1), (.22, .056, 1.03), (.3, .03, 1.05), (.35, .012, 1.08), (.356, .002, 1.08))], "bf4436", 26, cross(lean, Z),
            deform=lambda q, a, i, c: (add(q, mul(way, .006*sin(3*a+i)*(3 < i < 8))), mul(c, 1+.03*sin(7*a+i))), soften=True)
    # A patch, sewn on with big stitches.
    m.plane(add(at, mul(lean, .11), (.012, 0, .097)), X, unit((0, 1, -.28)))
    m.slab([(-.03, -.028), (.03, -.028), (.03, .028), (-.03, .028)], -.012, .004, MUSTARD, .003, closed=True)
    for a, b in ((-.03, -.014), (-.03, .014), (.03, -.014), (.03, .014)):
        m.cord([m.pos(a-.008, b, .003), m.pos(a+.008, b, .005)], .0025, CREAM, 5, Y)
    m.plane()
    clean(m, first)
    p, way, _ = tips[0]
    side = (-way[2], 0, way[0])
    for k, (out, drop, w) in enumerate(((.028, .62, .062), (-.026, .5, .058))):
        def fall(u, v, out=out, drop=drop, w=w, k=k):
            b = min(1, u*6)*pi/2
            q = add(p, mul(way, out*sin(b)*(1+.5*u)), mul(side, w*(2*v-1)*(.75+.25*min(1, u*3))+.008*sin(5*u+k)), (0, .026*cos(b)+.004-drop*max(0, u-.1), 0))
            return add(q, mul(way, .008*sin(9*v+4*u)))
        knit = lambda u, v, k=k: mul(paint(("5f7f93", "f0dcb4", "5f7f93", "5f7f93", "dfa544")[int(u*15+k) % 5]), .88+.14*abs(sin(v*22))+.05*sin(u*200))
        sheet(m, 70, 24, fall if k == 0 else lambda u, v, f=fall: f(u, 1-v), knit if k == 0 else lambda u, v: knit(u, 1-v), False, back=.012)
        for i in range(7):
            q = fall(1, (i+.5)/7)
            m.sweep([(q, .007, .95), (add(q, (.003*sin(i), -.03, 0)), .008, 1), (add(q, (.004*sin(i*2), -.055, 0)), .003, 1)], ("f0dcb4", "5f7f93")[i % 2], 6, X)
    p, way, _ = tips[2]
    side = (-way[2], 0, way[0])
    low = add(p, mul(way, .055), (0, -.5, 0))
    for s in (-1, 1):
        m.sweep([(add(mul(p, 1-t), mul(low, t), mul(side, s*.1*t**.7), (0, .02*(1-t)+.09*t, 0)), .009, 1) for t in (k/8 for k in range(9))], "8a5637", 8, way)
    pad(m, low, (.125, .1, .045), "b07a4a", spin(Y, atan2(way[0], way[2])), r=.03, puff=.014, n=(14, 12, 6))
    pad(m, add(low, mul(way, .035), (0, .035, 0)), (.129, .068, .022), "9c6840", spin(Y, atan2(way[0], way[2])), r=.02, puff=.01, n=(14, 8, 4))
    m.plane(add(low, mul(way, .068), (0, -.015, 0)), side if cross(side, Y)[0]*way[0]+cross(side, Y)[2]*way[2] > 0 else mul(side, -1), Y)
    sprig(m, 0, .0, 0, .5, .03, .013, "9db285", .01)
    ball(m, m.pos(0, -.027, .002), (.012, .012, .012), BRASS, 12)
    m.plane()
    plainly(m, first)
    save(m, "coat_stand")


def wall_shelf():
    m = Relief()
    # The board is at .3, and what stands on it goes beside the pot on the left. The wall is at -.13.
    wall, y = -.13, .3
    flat(m, y)
    board(m, 0, -.0, 1.04, .25, -.036, 0, HONEY, .3, "board", .03)
    m.plane()
    bowed(m, span(-.5, .5, 31), lambda x: y-.03, lambda x: y+.05+.075*cos(x*3.1)**2, lambda x: wall+.014, .026, OAK, .6)
    for s in (-1, 1):
        # Brackets that curl like a fiddlehead.
        curl = [(.36*s, .265-.21*t, wall+.03+.16*(1-t)**1.6) for t in (i/8 for i in range(9))]
        spiral = [(.36*s, .075+(.045-.0032*i)*sin(-pi/2-.55*i), wall+.075+(.045-.0032*i)*cos(-pi/2-.55*i)) for i in range(12)]
        first = len(m.points)
        m.sweep([(p, .019, 1) for p in bend(curl, 2)], OAK, 12, X)
        m.sweep([(p, .017-.0007*i, 1) for i, p in enumerate(spiral)], OAK, 11, X)
        board(m, .36*s, .15, .055, .27, wall, wall+.022, OAK, .2, "upright", .02)
        grained(m, first, "upright", .4)
    # Pegs with a bunch of lavender and a small cup.
    board(m, 0, .2, .66, .055, wall, wall+.022, WALNUT, .5, "board", .02)
    first = len(m.points)
    for x in (-.2, 0, .2):
        m.sweep([((x, .2, wall+.02), .013, .85), ((x, .205, wall+.06), .011, 1), ((x, .212, wall+.075), .017, 1.05), ((x, .213, wall+.083), .006, 1.05)], HONEY, 11, X)
    for i in range(15):
        a = i*GOLDEN
        out = .055*sqrt((i+.5)/15)
        p, q = (-.2+.3*out*cos(a), .185, wall+.055+.3*out*sin(a)), (-.2+out*cos(a), .035+.02*sin(3*i), wall+.055+.7*out*sin(a))
        m.cord([p, q], .0035, "7a9663", 5)
        for k in range(4):
            r = add(mul(q, 1-.13*k), mul(p, .13*k))
            ball(m, r, (.0095, .0105, .0095), ("8a78b8", "9d8cc6", "7a68a6")[(i+k) % 3], 7)
    m.profile((-.2, .155, wall+.055), [(-.011, .017, .8), (-.006, .022, 1), (.006, .022, 1.05), (.011, .017, .9)], ROPE, 14)
    # A striped mug, hung by its handle with its mouth to the room.
    part = Relief()
    tall = .1
    part.profile(O, [(0, .003, .8), (.001, .042, .8), (.006, .049, .9), (.03, .052, 1), (.034, .0535, 1), (.056, .0535, 1), (.06, .052, 1), (tall-.004, .053, 1.05), (tall, .049, 1.1), (tall-.006, .0455, 1), (.012, .042, .72), (.01, .003, .7)], "f3e4c3", 36,
                 caps=False, deform=lambda p, a, i, c: (p, tone(TEAL) if i in (4, 5) else c))
    part.sweep([((.05+.04*sin(pi*k/12), .018+.064*k/12, 0), .0085, 1) for k in range(13)], TEAL, 10, Z)
    m.plane()
    put(m, part, (.2, .125, wall+.1), spin(Y, 0), spin(Z, pi/2), spin(Y, .95))
    # On the shelf: a trailing plant and two books that hold each other up.
    _plant(m, (-.38, y, .0), .075, "ivy", 3)
    plainly(m, first)
    first = len(m.points)
    for s in (-1, 0, 1):
        # Painted lavender.
        m.cord([(.0, y+.03, wall+.029), (.05*s, y+.085, wall+.029)], .003, "7a9663", 5, X)
        for k in range(4):
            sprig(m, .05*s*(.55+.18*k), y+.057+.013*k, wall+.028, pi/2-.6*s+.7*(-1)**k, .013, .006, ("8a78b8", "9d8cc6")[k % 2], .008)
        if s:
            sprig(m, .1*s, y+.048, wall+.027, .1*s, .036, .013, SAGE, .011)
    plainly(m, first)
    save(m, "wall_shelf")


def washstand():
    m = Relief()
    wide, deep, high = .84, .46, .72
    # A small cupboard with a hole in its top for the bowl, and a tiled splashback.
    for s in (-1, 1):
        for z in (-1, 1):
            turned(m, (.37*s, 0, .18*z), (.37*s, high-.04, .18*z), .038, OAK, TURNED, .3+.2*s+.1*z)
    apron(m, high-.115, .78, .4, .14, TEAL, .026)
    flat(m, high)
    first = len(m.points)
    board(m, 0, 0, wide+.04, deep+.03, -.04, 0, HONEY, .4, "board", .035)
    m.plane()
    planks(m, .2, .032, lambda v: .4, .2, 3, TONES, .5)
    board(m, 0, high+.16, wide+.02, .34, -deep/2-.005, -deep/2+.025, OAK, .2, "board", .06)
    first = len(m.points)
    for i in range(6):
        for j in range(2):
            x, y = (i-2.5)*.13, high+.085+.128*j
            color = ("f3ead6", "b9d0d3")[(i+j) % 2]
            board(m, x, y, .124, .122, -deep/2+.015, -deep/2+.036, color, 0, None, .012)
            z = -deep/2+.036
            if (i+j) % 2 == 0:
                for k in range(4):
                    a = k*pi/2+pi/4
                    sprig(m, x+.02*cos(a), y+.02*sin(a), z, a, .02, .009, "5f7f93", .006)
                ball(m, (x, y, z), (.008, .008, .006), MUSTARD, 10)
            else:
                for sx in (-1, 1):
                    for sy in (-1, 1):
                        sprig(m, x+.04*sx, y+.04*sy, z, atan2(sy, sx), .012, .006, "f3ead6", .004)
    # The bowl sits in the top, with water in it, and the jug beside it.
    at = (-.12, high-.03, .01)
    m.profile(at, [(0, .12, .7), (.02, .15, .9), (.07, .19, 1), (.115, .215, 1.05), (.125, .222, 1.1), (.13, .216, 1.12), (.12, .2, .98), (.07, .172, .9), (.05, .15, .85)], "f3ead6", 48, caps=False,
              deform=lambda p, a, i, c: ((p[0], p[1]+(.007*abs(sin(5*a)) if i in (3, 4, 5) else 0), p[2]), mix(c, paint("5f7f93"), .8 if i == 4 else 0)))
    m.profile(at, [(.075, .176, .95), (.0755, .1, 1), (.0757, .002, 1.03)], "8fc0c6", 40)
    for q, k in ((.12, 1), (.07, 1.1)):
        hoop(m, [(add(at, (q*cos(a)+.02, .0762, q*sin(a))), .0018, k) for a in (i*tau/40 for i in range(40))], "cfe6e6", 5)
    j = (.26, high, -.06)
    rows = [(0, .055, .7), (.008, .068, .92), (.05, .092, 1), (.1, .097, 1), (.155, .075, 1.02), (.2, .05, 1), (.235, .05, 1.02), (.265, .064, 1.08), (.27, .06, 1.1), (.25, .042, .7), (.2, .04, .5)]

    def lip(p, a, i, c):
        # A spout, at the side towards the bowl.
        k = max(0, -cos(a))**6 if i in (7, 8) else 0
        x = j[0]+(p[0]-j[0])*(1+.45*(max(0, (j[0]-p[0])/.06)**5 if i in (6, 7, 8) and p[0] < j[0] else 0))
        return (x, p[1]+.012*max(0, (j[0]-p[0])/.06)**3*(i in (7, 8)), p[2]), mix(c, paint("5f7f93"), .8 if i in (4, 8) else 0)
    m.profile(j, rows, "f3ead6", 36, deform=lip, caps=False)
    m.sweep([(p, .0125, 1) for p in bend([add(j, (.05, .245, 0)), add(j, (.11, .25, 0)), add(j, (.14, .19, 0)), add(j, (.125, .12, 0)), add(j, (.088, .075, 0))], 5)], "f3ead6", 11, Z)
    m.plane(add(j, (-.02, .085, .093)), unit((1, 0, .2)), Y)
    flower(m, 0, 0, 0, .036, "d98a7c")
    for s in (-1, 1):
        sprig(m, .05*s, .004, -.006, .4*s if s > 0 else pi-.4, .026, .011, SAGE, .008)
    m.plane()
    # Soap in a shell, and a towel over the rail at the side.
    m.profile((.2, high, .14), [(0, .05, .8), (.006, .062, 1), (.014, .068, 1.06), (.012, .055, .9), (.01, .002, .85)], "e2b8a0", 26, deform=lambda p, a, i, c: ((.2+(p[0]-.2)*1.25*(1+.04*abs(sin(6*a))), p[1], p[2]), mul(c, .92+.1*abs(sin(6*a)))))
    pad(m, (.2, high+.03, .14), (.048, .018, .03), "f0dfa8", r=.015, puff=.006, n=(8, 5, 6))
    x = .455
    for z in (-.13, .13):
        m.cord([(.39, high-.09, z), (x+.012, high-.09, z)], .011, BRASS, 9, Y)
    m.profile((x, high-.09, 0), [(-.17, .008, .8), (-.165, .014, 1), (.165, .014, 1), (.17, .008, .8)], BRASS, 12, Z, ref=Y)

    def hang(u, v):
        b = (u*2-1)
        y = high-.072-max(0, abs(b)-.07)*(.36 if b > 0 else .27)
        out = .018*(1 if b > .07 else -1 if b < -.07 else b/.07)
        return x+out+.007*sin(11*v+3*b)*min(1, abs(b)*3), y, -.105*(2*v-1)

    def towel(u, v):
        b = abs(u*2-1)
        c = paint(LINEN)
        if .72 < b < .78 or .82 < b < .85:
            c = paint("5f7f93")
        return mul(c, .94+.05*sin(v*90)*sin(u*260))
    sheet(m, 90, 22, hang, towel, False, back=.01)
    # Below: a stack of folded towels, and a wooden bucket.
    for k, color in enumerate(("e2b8a0", "f3e4c3", "8fae94")):
        pad(m, (-.18, .228+.055*k, .0), (.145-.006*k, .026, .13-.004*k), color, spin(Y, .05*(-1)**k), r=.025, puff=.006, n=(12, 5, 10), seed=k)
    plainly(m, first)
    first = len(m.points)
    b = (.19, .2, .0)
    m.profile(b, [(0, .085, .7), (.006, .09, .9), (.15, .108, 1), (.156, .107, 1.1), (.154, .094, .8), (.03, .078, .5), (.028, .002, .45)], "b98352", 36, caps=False, deform=lambda p, a, i, c: (p, mul(c, .8+.24*abs(sin(8*a))**.3)))
    for h, r in ((.03, .096), (.12, .107)):
        m.profile(add(b, (0, h, 0)), [(-.009, r, .7), (0, r+.004, 1), (.009, r+.001, .9)], "5a5560", 36, caps=False)
    m.sweep([(p, .006, 1) for p in bend([add(b, (-.105, .14, 0)), add(b, (-.08, .2, .05)), add(b, (0, .22, .075)), add(b, (.08, .2, .05)), add(b, (.105, .14, 0))], 5)], "5a5560", 8, Y)
    plainly(m, first)
    save(m, "washstand")


# --- The clock. Its face is at 1.36, and the pendulum hangs from 1.13. ------------------------------

DIAL, SWING = (0, 1.36, .145), (0, 1.12, .06)


def tall_clock():
    m = Relief()
    # Foot, waist and hood, each a little box of its own.
    for s in (-1, 1):
        side_on(m, .235*s)
        board(m, 0, .2, .3, .26, -.02, .02, OAK, .3, "upright")
        side_on(m, .165*s)
        board(m, 0, .69, .22, .76, -.018, .018, OAK, .6, "upright")
    m.plane()
    turned_feet(m, .19, .1, .08, .038, WALNUT)
    board(m, 0, .2, .46, .26, .1, .135, OAK, .2, "upright", .03)
    board(m, 0, .2, .46, .26, -.145, -.115, WALNUT, .2, "upright", .03)
    board(m, 0, .35, .54, .05, -.16, .165, HONEY, .4)
    board(m, 0, .07, .54, .045, -.16, .165, HONEY, .1)
    # The waist, open in front, with the pendulum behind a frame.
    board(m, 0, .69, .32, .76, -.11, -.08, "6b4430", .7, "upright")
    for s in (-1, 1):
        board(m, .148*s, .71, .05, .7, .07, .115, OAK, .3+.2*s, "upright", .014)
        turned(m, (.176*s, .385, .11), (.176*s, 1.06, .11), .02, HONEY, [(0, 1.2, .9), (.05, .9, 1), (.1, 1.15, 1), (.16, .75, 1), (.5, .95, 1), (.84, .75, 1), (.9, 1.15, 1), (.95, .9, 1), (1, 1.2, .9)], .4)
    board(m, 0, .4, .32, .05, .07, .115, OAK, .8)
    bowed(m, span(-.17, .17, 15), lambda x: .985+.045*cos(x*8.5), lambda x: 1.07, lambda x: .09, .045, OAK, .5)
    board(m, 0, 1.085, .5, .05, -.135, .165, HONEY, .9)
    # The hood is a cottage: a round face under a shingled roof.
    for s in (-1, 1):
        side_on(m, .215*s)
        board(m, .01, 1.35, .23, .5, -.02, .02, OAK, .1, "upright")
    m.plane()
    m.slab([(-.225, 1.11), (.225, 1.11), (.225, 1.585), (0, 1.79), (-.225, 1.585)], .09, .125, "b9774a", .012, closed=True)
    m.slab([(-.225, 1.11), (.225, 1.11), (.225, 1.585), (0, 1.79), (-.225, 1.585)], -.12, -.09, WALNUT, .012, closed=True)
    first = len(m.points)
    for s in (-1, 1):
        a, b = (.3*s, 1.545, .185), (.3*s, 1.545, -.155)
        c, d = (0, 1.83, .185), (0, 1.83, -.155)
        eave, head = ((a, b), (c, d)) if s > 0 else ((b, a), (d, c))
        # Boards under the shingles, closed on all sides.
        beam(m, (.3*s, 1.525, .015), (0, 1.81, .015), .34, .02, "69402e", 0, None, unit((.285*s, .3, 0)))
        m.tiles(eave, head, 5, 5, ("68646a", "73685f", "827671", "766961"), .009)
        beam(m, (.305*s, 1.53, .17), (-.012*s, 1.832, .17), .045, .032, HONEY, .3, None, Z)
    m.profile((0, 1.838, 0), [(-.165, .018, .8), (-.16, .026, 1), (.19, .026, 1), (.195, .018, .8)], HONEY, 14, Z, ref=Y)
    ball(m, (0, 1.838, .2), (.024, .024, .016), BRASS, 14)
    # The face, with a leaf for every hour around a painted sun.
    x, y, z = 0, DIAL[1], .125
    m.profile((x, y, z), [(-.01, .185, .7), (.008, .192, .95), (.022, .188, 1.05), (.026, .172, 1.05), (.01, .166, .7)], HONEY, 60, Z, ref=Y, caps=False)
    m.profile((x, y, z), [(.006, .172, .9), (.0085, .17, 1), (.0087, .14, 1.04), (.0088, .11, 1.05), (.0089, .08, 1.05), (.009, .05, 1.05), (.009, .002, 1.05)], "f6ebd2", 60, Z, ref=Y)
    m.plane((x, y, z+.0085), X, Y)
    for i in range(12):
        a = pi/2-i*tau/12
        long = i % 3 == 0
        sprig(m, .135*cos(a), .135*sin(a), -.0015, a, .024 if long else .017, .011 if long else .007, "b9503c" if long else "7a9663", .005)
    for i in range(16):
        a = i*tau/16
        sprig(m, .062*cos(a), .062*sin(a), -.0015, a, .03 if i % 2 else .02, .009, "e6b85c", .003)
    ball(m, m.pos(0, 0, 0), (.026, .026, .006), "e9ae3c", 18)
    m.plane()
    # A door in the gable, where something lives that says cuckoo.
    m.slab([(.034*cos(t), 1.645+.034*sin(t)) for t in (i*tau/24 for i in range(24))], .12, .132, TEAL, .004)
    ball(m, (.018, 1.642, .134), (.005, .005, .004), BRASS, 8)
    hoop(m, [((.037*cos(i*tau/28), 1.645+.037*sin(i*tau/28), .131), .0065, 1) for i in range(28)], HONEY, 7, Z)
    # Painted ivy climbs the foot.
    vine(m, [(-.17+.034*i, .19+.012*sin(1.6*i)) for i in range(11)], .134, .026, blooms=((0, .195, .046, sun_mark),))
    # Two weights on chains.
    for s in (-1, 1):
        low = .62 if s < 0 else .72
        for k in range(int((1.05-low)/.018)):
            hoop(m, [((.07*s+(.006*cos(t) if k % 2 else 0), low+.018*k+.0125*sin(t), -.03+(0 if k % 2 else .006*cos(t))), .0022, 1) for t in (q*tau/8 for q in range(8))], BRASS, 5, Z if k % 2 else X)
        m.profile((.07*s, low-.12, -.03), [(0, .008, .8), (.006, .02, .95), (.05, .025, 1), (.09, .021, 1.03), (.105, .009, 1.05), (.12, .005, 1)], "9b6238", 16, deform=lambda p, a, i, c: (p, mul(c, .8+.3*abs(sin(3*a+(i % 2)*pi/2)))))
    plainly(m, first)
    save(m, "tall_clock")

    # The hands point straight up at noon. Each is drawn around the middle of the face.
    for name, long, wide, color, z in (("clock_hour_hand", .085, .012, "4a2f2a", 0), ("clock_minute_hand", .128, .009, "4a2f2a", .005)):
        m = Relief()
        m.plane((0, 0, z), X, Y)
        m.slab([(-wide*.45, -.022), (wide*.45, -.022), (wide*.5, long*.45), (wide*1.15, long*.68), (0, long), (-wide*1.15, long*.68), (-wide*.5, long*.45)], 0, .004, color, .0015, closed=True)
        m.profile((0, 0, z), [(0, wide*1.1, .8), (.005, wide*1.1, 1), (.0065, wide*.7, 1.1), (.0068, .001, 1.1)], BRASS, 16, Z, ref=Y)
        plainly(m, 0)
        save(m, name)
    m = Relief()
    m.cord([(0, 0, 0), (0, -.52, 0)], .007, BRASS, 8, X)
    m.profile((0, -.55, 0), [(-.012, .02, .7), (-.01, .055, .85), (0, .066, 1), (.01, .06, 1.08), (.015, .04, 1.1), (.0165, .002, 1.1)], BRASS, 32, Z, ref=Y)
    m.plane((0, -.55, .014), X, Y)
    sun_mark(m, 0, 0, .001, .046, "f3d489")
    plainly(m, 0)
    save(m, "clock_pendulum")


def bell(base, u, v, inside=0.0):
    """The flower of the lamp: six petals grown together, from the stem at u = 0 to their curled tips."""
    a = v*tau
    tip = abs(cos(3*a))**1.3
    t = u*(1-.13*(1-tip)*smooth(.6, 1, u))
    r = (.072+.075*smooth(0, .22, t)+.012*sin(pi*t)+.11*smooth(.72, 1.05, t)**1.5)*(1-.055*(1-tip)*t)-inside
    y = -.33*t+.045*smooth(.88, 1, t)*tip
    return base[0]+r*cos(a), base[1]+y, base[2]-r*sin(a)


def bluebell_lamp():
    m = Relief()
    # The stem of a bluebell as tall as a gnome, with one big flower that glows.
    first = len(m.points)
    m.profile(O, [(0, .2, .7), (.008, .215, .9), (.03, .212, 1), (.04, .195, 1.05), (.055, .1, .98), (.075, .05, .95)], OAK, 40)
    grained(m, first, "board", .3)
    first = len(m.points)
    stem = bend([(0, .04, 0), (-.03, .4, 0), (-.035, .85, 0), (.02, 1.22, 0), (.15, 1.41, .0), (.28, 1.42, .0), (.345, 1.34, 0)], 7)
    m.sweep([(p, .03-.013*i/(len(stem)-1), .86+.16*i/len(stem)) for i, p in enumerate(stem)], "5f8a4a", 14, Z)
    # Long leaves from the foot.
    for i in range(7):
        a = i*tau/7+.4
        k = (.3, .24, .33, .2)[i % 4]
        long = add((.03*cos(a), .05, .03*sin(a)), (k*cos(a), (.42, .3, .2, .5)[i % 4], k*sin(a)))
        blade(m, (.03*cos(a), .05, .03*sin(a)), long, .034, ("6f9550", "7da05c", "648a48")[i % 3], curl=.22, fold=.35, veins=0, point=1.3, rows=16)
    # Smaller buds along the bend.
    for i, (k, drop) in enumerate(((24, .085), (28, .1), (33, .115))):
        p = stem[min(k, len(stem)-1)]
        side = (-1)**i
        q = add(p, (.02, -drop*.5, .07*side))
        m.sweep([(p, .006, .9), (add(p, (.012, .012, .045*side)), .006, 1), (q, .005, 1)], "5f8a4a", 7, X)
        r = .022+.007*i
        m.profile(add(q, (0, -r*2.4, 0)), [(0, r*.4, .8), (r*.1, r*.9, .95), (r*.7, r*.95, 1), (r*1.6, r*.85, 1.03), (r*2.2, r*.5, 1), (r*2.45, r*.2, .9)], ("7a86bd", "8b94c9", "6f7bb4")[i], 16,
                  deform=lambda p_, a, j, c: (p_, mul(c, .9+.14*abs(sin(3*a)))))
        m.profile(add(q, (0, -r*.25, 0)), [(-r*.2, r*.72, .8), (0, r*.6, 1), (r*.3, r*.2, 1)], "6c9450", 12)
    top = stem[-1]
    m.profile(add(top, (0, -.055, 0)), [(-.02, .095, .8), (0, .085, .95), (.025, .05, 1), (.06, .02, 1)], "6c9450", 24)
    for i in range(6):
        a = i*tau/6
        blade(m, add(top, (.04*cos(a), -.03, .04*sin(a))), add(top, (.125*cos(a), -.1, .125*sin(a))), .024, "7da05c", curl=.15, veins=0, rows=7, columns=4)
    # A snail on the foot, a switch in the shape of a bud.
    m.sweep([((-.045, .5, .02), .004, 1), ((-.05, .43, .045), .004, 1), ((-.05, .36, .05), .0045, 1)], ROPE, 6, X)
    ball(m, (-.05, .345, .05), (.016, .022, .016), MUSTARD, 14)
    # Darker ribs and a hem over the petals, which glow.
    base = add(top, (0, -.06, 0))
    for i in range(6):
        v = i/6
        m.sweep([(bell(base, k/14, v, -.002), .006-.002*k/14, 1) for k in range(15)], "6f7bb4", 7, X)
    hoop(m, [(bell(base, 1, i/120, -.001), .006, 1) for i in range(120)], "8b94c9", 7, Y)
    plainly(m, first)
    save(m, "bluebell_lamp")

    # The flower itself, which glows. Six petals grown together, curled up at their tips.
    m = Relief()
    base = add(top, (0, -.06, 0))

    shade = lambda u, v: mul(mix(paint("c3c8ee"), paint("8d98d6"), .25+.6*(1-abs(cos(3*v*tau)))**2), .86+.22*u)
    sheet(m, 34, 96, lambda u, v: bell(base, 1-u, v), lambda u, v: shade(1-u, v))
    sheet(m, 34, 96, lambda u, v: bell(base, u, v, .008), lambda u, v: mul(paint("f6e3b4"), 1.05-.1*u))
    ball(m, add(base, (0, -.17, 0)), (.05, .06, .05), "ffe9b0", 20)
    plainly(m, 0)
    save(m, "bluebell_lamp_pane")


def floor_mirror():
    m = Relief()
    # An oval glass that tilts between two saplings.
    middle, rx, ry = (0, .86, 0), .33, .55
    lean = -.1
    for s in (-1, 1):
        path = bend([(.43*s, .03, 0), (.42*s, .35, 0), (.435*s, .75, 0), (.42*s, 1.1, 0), (.36*s, 1.34, 0)], 6)
        first = len(m.points)
        m.sweep([(p, .035-.013*i/(len(path)-1), .9+.14*i/len(path)) for i, p in enumerate(path)], OAK, 14, Z)
        grained(m, first, "upright", .3+.2*s)
        beam(m, (.43*s, .035, -.24), (.43*s, .035, .24), .075, .06, WALNUT, .3, "lengthwise", Y)
        knob(m, (.45*s, middle[1], 0), .024, BRASS, mul(X, s))
        m.cord([(.33*s, middle[1], 0), (.43*s, middle[1], 0)], .012, BRASS, 9, Y)
        first = len(m.points)
        for i in range(5):
            p = path[9+3*i]
            b = i*2.3
            blade(m, add(p, (.03*s, .01, .0)), add(p, (.13*s, .075, .06*(-1)**i)), .036, ("7a9f56", "93ad68")[i % 2], curl=.14, veins=3, rows=8, columns=5)
        plainly(m, first)
    beam(m, (-.43, .07, 0), (.43, .07, 0), .05, .04, WALNUT, .6, "board", Y)
    # The frame, carved like a wreath.
    part = Relief()
    oval = lambda a, k=0.0: ((rx+k)*cos(a), (ry+k)*sin(a), 0)
    first = 0
    hoop(part, [(oval(i*tau/90, .012), .036, 1+.03*sin(i*.9)) for i in range(90)], HONEY, 12, Z)
    plainly(part, 0)
    for i in range(36):
        a = i*tau/36+.04
        x, y, _ = oval(a, .012)
        way = atan2(ry*cos(a), -rx*sin(a))
        part.plane((0, 0, .03), X, Y)
        if abs(a % tau-pi/2) > .28:
            sprig(part, x+.012*(-1)**i*cos(a), y+.012*(-1)**i*sin(a), .0, way+.45*(-1)**i, .04, .016, (SAGE, "9db285", "7a9663")[i % 3], .014)
    for a, r, c in ((pi/2, .07, CREAM), (pi/2-.24, .046, "d98a7c"), (pi/2+.24, .046, "d98a7c"), (-pi/2, .046, CREAM), (-pi/2+.2, .034, MUSTARD), (-pi/2-.2, .034, MUSTARD)):
        x, y, _ = oval(a, .012)
        flower(part, x, y, .012, r, c)
    part.plane()
    # The glass is painted: a pale sky, a bright streak and a hint of the window across the room.
    def glass(u, v):
        a = v*tau
        return (1-u)*rx*cos(a), (1-u)*ry*sin(a), .012+.004*(1-(1-u)**2)

    def sky(u, v):
        x, y, _ = glass(u, v)
        t = (y+ry)/(2*ry)
        c = mix(paint("6f979f"), paint("a9c6c6"), smooth(0, 1, t))
        d = x*.8+y*.6
        for at, wide, k in ((.1, .05, .75), (.2, .018, .6), (-.16, .025, .3)):
            c = mix(c, paint("e4efe8"), .8*k*smooth(wide+.02, wide, abs(d-at)))
        return mul(c, 1-.16*smooth(.12, 0, u))
    sheet(part, 44, 120, glass, sky)
    n = 60
    rear = [part.point((*oval(i*tau/n)[:2], -.012), tone(WALNUT, .85)) for i in range(n)]
    hub = part.point((0, 0, -.016), tone(WALNUT, .85))
    for i in range(n):
        part.faces.append((rear[i], rear[i-1], hub))
    clean(part)
    put(m, part, middle, spin(X, lean))
    save(m, "floor_mirror")


def stone_hearth():
    m = Relief()
    # Field stones around an arched fireplace, under a mantel cut from one beam.
    tones = ("d8c3a0", "cbb291", "c3ae92", "b9a48c", "cfbd9c")
    half, deep, high = .72, .27, 1.02
    arch_w, arch_h = .36, .56
    first = len(m.points)
    # What the stones are bedded in: a dark firebox and mortar around it.
    def mouth(t):
        """The arch, from the left foot over the top to the right foot."""
        if t < .3:
            return -arch_w, .12+(arch_h-.12-.2)*t/.3
        if t > .7:
            return arch_w, .12+(arch_h-.12-.2)*(1-t)/.3
        a = pi*(1-(t-.3)/.4)
        return arch_w*cos(a), arch_h-.2+.22*sin(a)
    n = 40
    rows = []
    for z, k, c in ((.2, 1.0, "8a7462"), (.17, 1.0, "5a4840"), (-.02, .94, "42343a"), (-.12, .9, "382c33")):
        rows.append([m.point((mouth(i/n)[0]*k, .12+(mouth(i/n)[1]-.12)*k, z), paint(c)) for i in range(n+1)])
    for a, b in zip(rows, rows[1:]):
        for i in range(n):
            m.faces += [(a[i], b[i], b[i+1]), (a[i], b[i+1], a[i+1])]
    m.cap(rows[-1][::-1])
    m.cap([m.point(p, paint("6b5a52")) for p in ((-arch_w, .121, .24), (arch_w, .121, .24), (arch_w, .121, -.12), (-arch_w, .121, -.12))])
    # The mortar face with the arch cut out, then sides and back.
    outer = []
    for i in range(n+1):
        x, y = mouth(i/n)
        k = i/n
        if k < .3:
            outer.append((-half, .12+(high-.12)*k/.3))
        elif k > .7:
            outer.append((half, .12+(high-.12)*(1-k)/.3))
        else:
            outer.append((-half+2*half*(k-.3)/.4, high))
    a = [m.point((*mouth(i/n), .2), paint("a8937c", .85)) for i in range(n+1)]
    b = [m.point((x, y, .2), paint("a8937c", .9)) for x, y in outer]
    for i in range(n):
        m.faces += [(a[i], b[i+1], b[i]), (a[i], a[i+1], b[i+1])]
    for s in (-1, 1):
        q = [m.point(p, paint("a8937c", .85)) for p in ((half*s, .1, .2), (half*s, .1, -deep), (half*s, high, -deep), (half*s, high, .2))]
        m.cap(q if s > 0 else q[::-1])
    m.cap([m.point(p, paint("a8937c", .8)) for p in ((half, .1, -deep), (-half, .1, -deep), (-half, high, -deep), (half, high, -deep))])
    plainly(m, first)
    # Stones in courses, with wedge stones around the arch.
    seed = 11
    def lay(x, y, z, w, h, d, k, *turns):
        rock(m, (x, y, z), (w, h, d), seed+k, *turns, triangles=130, tones=(tones[k % 5], tones[(k*2+1) % 5]), moss=.0, square=.42, rough=.045)
    k = 0
    for i in range(9):
        t = pi*(.03+.94*i/8)
        x, y = (arch_w+.075)*cos(t), arch_h-.2+.295*sin(t)
        lay(x, y, .215, .088 if i != 4 else .1, .062, .07, k, spin(Z, t))
        k += 1
    for s in (-1, 1):
        for j, y in enumerate((.18, .29)):
            lay((arch_w+.08)*s, y, .215, .09, .062, .07, k)
            k += 1
    for j in range(8):
        y = .175+.112*j
        x = -half+.0
        while x < half-.02:
            w = .078+.026*(.5+.5*sin(5.3*k+j))
            c = min(x+w, half-w*.6)
            in_arch = abs(c) < arch_w+.12+w*.6 and y < arch_h-.12
            crown = c*c/(arch_w+.17+w*.5)**2+((y-(arch_h-.2))/(.43))**2 < 1 and y >= arch_h-.2
            if not in_arch and not crown and abs(c) > (arch_w+.13+w*.4 if y < arch_h-.12 else 0):
                lay(c, y+.006*sin(3*k), .2, w, .058, .06, k)
            x += 2*w+.004
            k += 1
        for s in (-1, 1):
            for z in (-.17, .0, .15):
                lay(half*s, y+.01*sin(k), z+.03*(-1)**j, .05, .058, .088, k)
                k += 1
    for j in range(8):
        x = -half+.05*(j % 2)
        while x < half-.04:
            w = .085+.03*(.5+.5*sin(4.1*k+j))
            c = min(x+w, half-w*.6)
            lay(c, .1+.118*j+.006*sin(3*k), -deep+.01, w, .061, .045, k)
            x += 2*w+.004
            k += 1
    first = len(m.points)
    # The hearth stone in front, worn hollow by feet.
    for i, (x, w) in enumerate(((-.5, .275), (.02, .27), (.53, .25))):
        rock(m, (x, .055, .13), (w, .065, .33), 80+i, triangles=420, tones=("b5a28c", "a89680"), moss=0, square=.6, rough=.03)
    # The mantel, with corbels.
    m.plane()
    for s in (-1, 1):
        side_on(m, .57*s)
        q = len(m.points)
        m.slab([(-.36, 1.0), (-.36, .955), (-.3, .9), (-.24, .85), (-.2, .82), (-.18, .82), (-.18, 1.0)], -.05, .05, OAK, .012, closed=True)
        grained(m, q, "upright", .3)
    q = len(m.points)
    rings = []
    for x in span(-.84, .84, 25):
        w = .335+.012*sin(5*x)
        k_ = .93 if abs(x) > .83 else 1
        rings.append([m.point((x, 1.045+.05*v*k_+.004*sin(9*x+v), .06+w*u*k_+.007*sin(7*x+2*u)), tone("9c6238", s)) for u, v, s in ((-1, -1, .8), (.9, -1, .82), (1, -.75, .95), (1.01, 0, 1), (1, .75, 1.05), (.94, 1, 1.1), (0, 1, 1.03), (-1, 1, 1))])
    for a, b in zip(rings, rings[1:]):
        m.strip(b, a)
    m.cap(rings[0])
    m.cap(rings[-1][::-1])
    grained(m, q, "board", .4)
    # Logs on iron dogs, ready for the evening.
    q = len(m.points)
    for s in (-1, 1):
        m.sweep([(p, .012, 1) for p in bend([(.17*s, .125, .17), (.17*s, .2, .165), (.17*s, .27, .17)], 4)], "4c464e", 9, X)
        ball(m, (.17*s, .285, .17), (.021, .021, .021), BRASS, 14)
        m.cord([(.17*s, .16, .165), (.17*s, .155, -.08)], .012, "4c464e", 8, X)
        m.cord([(.13*s, .125, .17), (.21*s, .125, .17)], .012, "4c464e", 8, Y)
    plainly(m, q)
    for i, (x, y, z, r, turn, long) in enumerate(((0, .205, .04, .042, .0, .27), (.02, .2, -.045, .04, .06, .26), (-.01, .278, .0, .038, -.14, .24))):
        part = Relief()
        log(part, 0, 0, r, -long, long, "8a5a3a", i*1.7+1)
        put(m, part, (x, y, z), spin(Y, pi/2+turn))
    q = len(m.points)
    for i in range(16):
        a = i*GOLDEN
        d = .13*sqrt((i+.5)/16)
        ball(m, (1.7*d*cos(a), .13, .02+d*sin(a)), (.022, .013, .02), ("5a4e50", "6b5e5c", "8a7c74")[i % 3], 8)
    # On the mantel: a jug of wheat at one end and a clay bird at the other, with room between them.
    at = (-.68, 1.095, .05)
    m.profile(at, [(0, .05, .7), (.008, .062, .92), (.06, .08, 1), (.11, .07, 1.02), (.15, .046, 1), (.18, .05, 1.07), (.183, .044, .7), (.15, .036, .4)], "5f7f93", 26, caps=False)
    from decorations_finds import ear, stalk
    for i in range(9):
        a = i*GOLDEN
        tip = add(at, (.085*cos(a), .33+.03*sin(3*i), .06*sin(a)))
        stalk(m, add(at, (.01*cos(a), .1, .01*sin(a))), tip, "d6b571", .0045)
        ear(m, tip, unit((.35*cos(a), 1, .3*sin(a))), .1, pairs=5)
    b = (.68, 1.095, .07)
    m.sweep([(add(b, (-.075, .06, 0)), .004, .9), (add(b, (-.05, .055, 0)), .03, .95), (add(b, (-.01, .05, 0)), .047, 1), (add(b, (.035, .06, 0)), .042, 1.02), (add(b, (.06, .092, 0)), .032, 1.04), (add(b, (.082, .108, 0)), .02, 1.05), (add(b, (.093, .112, 0)), .004, 1.05)], "c4604a", 18, Z, soften=True)
    m.sweep([(add(b, (.09, .108, 0)), .008, 1), (add(b, (.112, .104, 0)), .002, 1)], "e2b04c", 8, Z)
    m.profile(b, [(0, .038, .7), (.006, .042, 1), (.02, .03, 1)], "c4604a", 18)
    for s in (-1, 1):
        ball(m, add(b, (.075, .112, .021*s)), (.0055, .0055, .004), "2f2528", 8)
        plume(m, add(b, (.03, .068, .036*s)), add(b, (-.055, .06, .036*s)), .024, "e8d5ac", normal=(0, .2, s), thickness=.4)
    plainly(m, q)
    # A poker and a brush lean at the side.
    q = len(m.points)
    m.sweep([((.6, .12, .33), .009, .9), ((.6, .5, .285), .009, 1), ((.6, .72, .262), .009, 1)], "4c464e", 9, X)
    hoop(m, [((.6+.024*cos(t), .745+.024*sin(t), .26), .0065, 1) for t in (i*tau/16 for i in range(16))], BRASS, 7, Z)
    m.sweep([((-.6, .26, .315), .011, .9), ((-.6, .7, .268), .011, 1), ((-.6, .715, .266), .015, 1.05), ((-.6, .73, .265), .005, 1)], HONEY, 10, X)
    m.profile((-.6, .235, .3175), [(-.02, .03, .8), (0, .034, 1), (.03, .026, 1), (.04, .012, .9)], TEAL, 18)
    for i in range(26):
        a = i*GOLDEN
        d = .03*sqrt((i+.5)/26)
        m.cord([(-.6+d*cos(a), .225, .3175+d*sin(a)), (-.6+1.7*d*cos(a), .125, .325+1.6*d*sin(a))], .005, ("d6b571", "c49c58")[i % 2], 5)
    plainly(m, q)
    save(m, "stone_hearth")


ALL = (wardrobe, matchbox_drawers, blanket_chest, seed_cabinet, log_bookshelf, plant_ladder, harvest_rack, coat_stand, wall_shelf, washstand,
       tall_clock, bluebell_lamp, floor_mirror, stone_hearth)

if __name__ == "__main__":
    run(ALL)
