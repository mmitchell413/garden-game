"""Fur in broad soft locks for the companions, and the eyelids that go with it.

A lock is a leaf-shaped patch that follows the body from its root to a rounded tip. Each lies over
the roots of those behind it, like shingles, with a soft shadow under its edge. "Locks" scatters
them over a body, and then says for any place which lock is on top there and how it is lit.
"""
import random
from math import cos, pi, sin, tau

import numpy as np
from mathutils import Vector

from pets import turned
from sculpted import mix, smooth


def _unit(rows):
    return rows / np.maximum(np.linalg.norm(rows, axis=1, keepdims=True), 1e-9)


class Locks:
    def __init__(self, points, ways, lies, wides, long=2.6, seed=3):
        """"lies" is the direction of the hair at each point and "wides" half the width of a lock."""
        spots, up = np.array([tuple(p) for p in points]), _unit(np.array([tuple(n) for n in ways]))
        lies, wides = np.array([tuple(d) for d in lies], float), np.array(wides, float)
        lies = _unit(lies - up * (lies * up).sum(axis=1, keepdims=True))
        order, grid, chosen = list(range(len(spots))), {}, []
        random.Random(seed).shuffle(order)
        cell = float(wides.max()) * 1.2
        for i in order:
            p, gap = spots[i], wides[i] * 1.15
            home = tuple(int(v // cell) for v in p)
            beside = (k for a in (-1, 0, 1) for b in (-1, 0, 1) for c in (-1, 0, 1)
                      for k in grid.get((home[0] + a, home[1] + b, home[2] + c), ()))
            if all(((spots[k] - p) ** 2).sum() > gap * gap for k in beside):
                grid.setdefault(home, []).append(i)
                chosen.append(i)
        self.chosen, self.long = chosen, long
        self.root, self.up, self.lie, self.wide = spots[chosen], up[chosen], lies[chosen], wides[chosen]
        dice = np.random.default_rng(seed)
        # No two lie quite the same.
        turn = dice.uniform(-.22, .22, len(chosen))[:, None]
        self.lie = _unit(self.lie + np.cross(self.up, self.lie) * turn)
        self.long_of = self.wide * long * dice.uniform(.85, 1.2, len(chosen))
        self.tone = dice.uniform(0, 1, len(chosen))

    def lay(self, points, ways):
        """For each place: its lock, how high it lies and how it is lit from 0 to 1, and where on the
        lock it is, across and along."""
        points = np.array([tuple(p) for p in points])
        ways = np.array([tuple(n) for n in ways])
        across_of = np.cross(self.up, self.lie)
        which, height, light, spot = [], [], [], []
        for start in range(0, len(points), 1500):
            p, n = points[start:start + 1500], ways[start:start + 1500]
            away = p[:, None, :] - self.root[None]
            # Roots sit a third of the way down, so there is always a lock over each place.
            along = (away * self.lie[None]).sum(axis=2) / self.long_of + .30
            side = (away * across_of[None]).sum(axis=2) / self.wide
            off = np.abs((away * self.up[None]).sum(axis=2)) / self.wide
            t = np.clip(along, 0, 1)
            half = 1.12 * np.minimum(1, (t / .22 + .05)) ** .5 * np.maximum(0, 1 - t ** 3.2) ** .55
            bend = side + .16 * np.sin(t * 3 + self.tone[None] * 6)
            inside = half - np.abs(bend)
            allowed = (off < 1.5) & (n @ self.up.T > .15) & (along > 0) & (along < 1)
            rank = np.where(allowed & (inside > 0), along + .10 * self.tone[None], -9)
            top = rank.argmax(axis=1)
            row = np.arange(len(p))
            bare = rank[row, top] < -1
            near = np.where(n @ self.up.T > 0, (away ** 2).sum(axis=2), 99).argmin(axis=1)
            top = np.where(bare, near, top)
            edge = np.where(bare, 0, inside[row, top])
            # The shadow that the locks above throw on this one.
            over = np.where(allowed & (along > along[row, top][:, None]) & (inside > -.30), 1 + inside / .30, 0)
            over[row, top] = 0
            shade = np.clip(over.max(axis=1), 0, 1)
            round_ = np.clip(1 - (bend[row, top] / np.maximum(half[row, top], .05)) ** 2, 0, 1) ** .5
            which.append(top)
            height.append((.35 + .65 * t[row, top]) * (.35 + .65 * round_))
            light.append(np.clip((.62 + .38 * np.clip(edge / .28, 0, 1)) * (1 - .50 * shade ** 1.5) * (.82 + .18 * t[row, top]), 0, 1))
            spot.append(np.stack([bend[row, top] * self.wide[top] + self.tone[top] * 3, t[row, top] * self.long_of[top]], axis=1))
        return np.concatenate(which), np.concatenate(height), np.concatenate(light), np.concatenate(spot)


def raise_locks(points, faces, ways, height, amount):
    """Lifts each point by the lock on it. Gives the new points, and ways that show the relief."""
    p = np.array([tuple(q) for q in points])
    n = _unit(np.array([tuple(q) for q in ways]))
    p = p + n * (np.asarray(height) * np.asarray(amount))[:, None]
    f = np.array(faces)
    flat = np.cross(p[f[:, 1]] - p[f[:, 0]], p[f[:, 2]] - p[f[:, 0]])
    total = np.zeros_like(p)
    for k in range(3):
        np.add.at(total, f[:, k], flat)
    return [Vector(q) for q in p], [Vector(q) for q in _unit(_unit(total) * .8 + n * .2)]


def clump(skin, bone, root, way, out, long, wide, paint, thick=.32, bend=.25, turn=0.0, rows=12, around=14):
    """A lock that stands free of the body: broad, soft and round-tipped. It bends towards "out".

    "paint" gets how far along it is and how far across, and gives the shade and the tag."""
    root, way, out = Vector(root), Vector(way).normalized(), Vector(out)
    out = (out - way * out.dot(way)).normalized()
    side = way.cross(out)
    out, side = out * cos(turn) + side * sin(turn), side * cos(turn) - out * sin(turn)
    rings = []
    for i in range(rows + 1):
        t = i / rows
        t = t * (2 - t) * .5 + t * .5
        half = wide * (.62 + .38 * sin(pi * min(1, t * 1.25))) * max(0, 1 - t ** 3.4) ** .55 + .0008
        middle = root + way * (long * t) + out * (long * bend * t * t)
        ring = []
        for j in range(around):
            a = tau * j / around
            shade, tag = paint(t, cos(a))
            ring.append((middle + side * (half * cos(a)) + out * (half * thick * sin(a)), shade, tag, (half * cos(a), long * t)))
        rings.append(ring)
    skin.surface(rings, bone)


def clump_on(skin, bone, tree, start, ray, lie, long, wide, paint, lift=.12, **more):
    """A free lock rooted where a ray meets the body. It lies along the surface and lifts off it a little."""
    hit, up, *_ = tree.ray_cast(Vector(start), Vector(ray).normalized())
    if not hit:
        return
    if up.dot(Vector(ray)) > 0:
        up = -up
    way = Vector(lie).normalized()
    way = (way - up * way.dot(up)).normalized() + up * lift
    clump(skin, bone, hit - up * wide * .45, way, up, long, wide, paint, **more)


def eyelid(skin, bone, middle, yaw, radius, paint, lash, tag, rest, drop, face, sink, tilt=0.0, up=.24, bow=.34, thick=.045, rows=42, around=56):
    """A lid that turns down over the eye by "drop" degrees.

    "paint" gets the places and ways of the closed lid, and gives the color of each.
    The lashes are one soft curve that shows once the lid is closed. It hangs "up" above the lowest
    place where the lid still stands out of the "face", once the eye has sunk back by "sink".
    "bow" is how much its ends rise."""
    rest_at, closed, ways, line = [], [], [], []
    down = rest - drop * pi / 180
    seen = []
    for i in range(60):
        a = 1.4 - 2.8 * i / 59
        p = turned((0, radius * sin(a), sink - radius * cos(a)), middle, yaw)
        if face.ray_cast(p, turned((0, 0, -1), Vector(), yaw))[0] is None:
            seen.append(sin(a))
    low = -(min(seen or [-.7]) + up)
    print("lid shows from %.2f to %.2f" % (min(seen or [9]), max(seen or [9])))
    for i in range(rows):
        a = .5 * pi * (i / (rows - 1)) * 1.03
        # The last rows roll over into the edge.
        lip = max(0, i / (rows - 1) - .92) / .08
        r = radius * (1 + .03 * sin(pi * min(1, lip)) - .03 * (lip >= 1))
        for j in range(around):
            t = tau * j / around
            x, y, z = r * sin(a) * cos(t), r * cos(a), -r * sin(a) * sin(t)
            x, y = x * cos(tilt) + y * sin(tilt), y * cos(tilt) - x * sin(tilt)
            q = (x, y, z)
            rest_at.append(turned(q, middle, yaw, rest))
            closed.append(turned(q, middle, yaw, down))
            ways.append((closed[-1] - Vector(middle)).normalized())
            flat = turned(q, Vector(), 0, down) / radius
            off = abs(flat.y + low - bow * flat.x ** 2)
            line.append(smooth(1.5, .7, off / (thick * (1.25 - abs(flat.x)))) * (flat.z < 0) * smooth(.84, .74, abs(flat.x)))
    painted = paint(closed, ways)
    rings = []
    for i in range(rows):
        ring = []
        for j in range(around):
            k = i * around + j
            tone = mix(painted[k], lash, line[k])
            # A darker edge.
            tone = tuple(c * (1 - .28 * (1 - line[k]) * smooth(.91, .95, i / (rows - 1))) for c in tone)
            ring.append((rest_at[k], tone, tag, (0, 0)))
        rings.append(ring)
    skin.surface(rings, bone)


def smile(skin, bone, face, top, low, half, rise, thick, color, tag):
    """A small soft mouth drawn on the muzzle: down from the nose, then out and up to each side."""
    for s in (-1, 1):
        rings = []
        for i in range(16):
            t = i / 15
            x = s * half * smooth(.15, 1, t)
            y = top - (top - low) * smooth(0, .40, t) + rise * smooth(.45, 1, t) ** 1.5
            p, n, *_ = face.ray_cast(Vector((x, y, -9)), Vector((0, 0, 1)))
            if not p:
                break
            r = thick * (1 - .55 * t)
            across = Vector((0, 0, 1)).cross(Vector((s, 0, 0))) if t < .3 else Vector((0, 1, 0))
            side = Vector((1, 0, 0)) if t < .22 else across
            rings.append([(p - Vector((0, 0, 1)) * (r * .5 * cos(u)) + side * (r * sin(u)), color, tag, (0, 0)) for u in (tau * j / 8 for j in range(8))])
        # Facing out on both sides.
        skin.surface(rings, bone)
        skin.surface([ring[::-1] for ring in rings], bone)
