"""Pots and cups, the soil in them, and cloth lids for jars."""
from math import cos, floor, pi, sin, sqrt, tau

from .core import GOLDEN, X, Y, Z, add, cross, mul, mul_hex, paint, unit
from .palette import CLAY, EARTH
from .shapes import ball, collar


def cloth_lid(m, height, radius, color, band, n=60, check=None):
    """A square of cloth gathered over a jar, with pleats that open towards its hem."""
    def gather(p, a, i, tint):
        x, y, z = p
        loose = (1, .62, .2, .1, .04, 0)[i]
        fold = sin(15*a+.8*sin(3*a))
        k = 1+.075*loose*fold+.03*loose*sin(4*a+.5)
        if check and (floor(a*10/tau*2)+(i > 2)+(i > 3)) % 2:
            tint = mul(paint(check), sum(tint)/max(sum(paint(color)), 1e-6))
        return (x*k, y-.016*loose*cos(4*a), z*k), mul(tint, 1+.16*loose*fold)
    m.profile((0, height, 0), [(-.047, radius*1.29, .84), (-.022, radius*1.16, .95), (0, radius*.97, .8),
                               (.018, radius*1.02, 1.05), (.036, radius*.9, 1.14), (.041, radius*.45, 1.1)],
              color, n, deform=gather)
    collar(m, (0, height, 0), radius*1.05, .013, band, n=32)
    for s in (-1, 1):
        m.cord([(0, height, radius*1.04), (s*.03, height+.017, radius*1.13), (s*.05, height, radius*1.12),
                (s*.026, height-.012, radius*1.1), (0, height, radius*1.06)], .0055, band, 6, Z, True)
        m.cord([(0, height, radius*1.08), (s*.017, height-.026, radius*1.2), (s*.026, height-.055, radius*1.24)],
               .005, band, 6, Z, True)


def pot(m, at, axis, r, height, color=CLAY, trim=None, earth=True):
    """A turned pot with a thick lip. "at" is the middle of its foot."""
    axis = unit(axis)
    ref = X if abs(axis[0]) < .8 else Y
    m.profile(at, [(0, r*.55, .6), (.012, r*.62, .85), (height*.3, r*.75, .95), (height*.72, r*.9, 1), (height*.75, r*1.02, .84),
                   (height*.79, r*1.08, 1.05), (height*.95, r*1.1, 1.1), (height, r*1.04, 1.14), (height*.985, r*.92, .86), (height*.8, r*.86, .5)],
              color, 26, axis=axis, ref=ref, caps=False)
    # Closed below, with a hole for the water.
    m.profile(at, [(.0005, r*.56, .7), (.003, r*.5, .7)], color, 26, axis=axis, ref=ref)
    m.profile(at, [(-.001, r*.13, .35), (.002, r*.13, .35)], EARTH, 12, axis=axis, ref=ref)
    m.profile(at, [(height*.8, r*.87, .8), (height*.84, r*.5, 1), (height*.85, r*.02, 1.05)] if earth else [(.02, r*.6, .5), (.022, r*.02, .5)],
              EARTH, 18, axis=axis, ref=ref)
    if trim:
        collar(m, add(at, mul(axis, height*.52)), r*.845, height*.06, trim, axis, 26)


def cup(m, at, r, color, tea=True, handle=0.0):
    """A cup of tea with a handle. Without "tea" its inside is a darker shade of its own color."""
    x, y, z = at
    m.profile(at, [(0, r*.55, .7), (r*.12, r*.66, .9), (r*.6, r*.95, 1), (r*1.35, r, 1.06), (r*1.42, r*.95, 1.12), (r*1.36, r*.86, .85), (r*1.1, r*.84, .66)],
              color, 18, caps=False)
    m.profile(at, [(r*1.15, r*.87, .9), (r*1.17, r*.45, 1), (r*1.175, r*.02, 1)],
              "8a4f2c" if tea else mul_hex(color, .62), 18, caps=False)
    out = (cos(handle), 0, sin(handle))
    m.sweep([(add(at, mul(out, r*(.9+.62*sin(k*pi/6))), (0, r*(1.12-.14*k), 0)), r*.13, 1) for k in range(7)], color, 7, cross(Y, out), soften=True)


def soil(m, center, r, height=.03, color=EARTH, clods=0):
    """A domed, crumbly fill for a pot. "clods" adds that many small lumps, about 20 for a pot that is seen close."""
    x, y, z = center

    def crumbs(p, a, row, tint):
        k = 1+.03*sin(5*a+row)
        return (x+(p[0]-x)*k, p[1]+.006*sin(7*a+3*row), z+(p[2]-z)*k), mul(tint, 1+.09*sin(9*a+2*row))
    m.profile(center, [(-.01, r, .7), (height*.5, r*.72, .9), (height*.9, r*.36, 1), (height, r*.03, 1.05)], color, 18, deform=crumbs, caps=False)
    for i in range(clods):
        # The first covers the middle, the rest spread out evenly.
        q, a = .86*sqrt(i/clods), i*GOLDEN
        s = r*(.085+.05*sin(4.3*i+1))
        ball(m, (x+r*q*cos(a), y+height*(1-q*q)*.95, z+r*q*sin(a)), (s, s*.6, s*(.85+.2*sin(2.1*i))), (color, "67503f", "503c31")[i % 3], 0)
