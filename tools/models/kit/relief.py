"""The mesh that nearly every model is made with. It adds boards, tiles and a plane to work on."""
from math import hypot, sin

from .core import MARKINGS, Model, O, X, Y, add, cross, mul, paint, sub, unit


class Relief(Model):
    """Work in a wall or roof plane. Depth runs towards the viewer."""
    def __init__(self):
        super().__init__()
        self.normals = {}
        # Where each slab begins, and how thick it is.
        self.boards = []
        self.plane()

    def plane(self, origin=O, u=X, v=Y):
        """Work on the plane through "origin". It faces u cross v. plane() alone is the front."""
        self.origin, self.u, self.v, self.n = origin, u, v, cross(u, v)

    def pos(self, x, y, z):
        """A place on the current plane, as a point in the model."""
        return add(self.origin, mul(self.u, x), mul(self.v, y), mul(self.n, z))

    def surface_uv(self, first, region, x, y, width, height):
        """Map a whole part in its own plane, including the rounded edges."""
        for i in range(first,len(self.points)):
            p = add(self.points[i],mul(self.origin,-1))
            u = sum(a*b for a,b in zip(p,self.u))
            v = sum(a*b for a,b in zip(p,self.v))
            # Store a stable per-board offset in the vertical coordinate.
            # The shader unpacks it before mapping knots onto each plank.
            seed = round((x+1.3)*17) if region in (32,36) else 0
            self.regions[i] = (region+(u-x)/width,(v-y)/height+4*seed)

    def slab(self, outline, back, front, color, bevel=.02, closed=False, tilt=0, exposed=None):
        """A board with a painted face, softly rolled at its rim and, when closed, at its back."""
        count = len(outline)
        cx, cy = (sum(c)/count for c in zip(*outline))
        if exposed is None:
            outline = self.softened(outline, bevel)
        deep = min(bevel, .42*(front-back))
        # Depth, how far inside the outline, and its shade.
        rows = [(back, 0, .63), (front, bevel, 1)] if exposed is not None else [
            (back, bevel*.8 if closed else 0, .7), (back+deep*.7, 0, .8), (front-deep, 0, .93),
            (front-deep*.3, bevel*.32, 1.04), (front, bevel, 1)]
        self.boards.append((len(self.points), front-back))
        rings = []
        for depth, inset, shade in rows:
            ring = []
            for x, y in outline:
                dx, dy = x-cx, y-cy
                edge = add(mul(self.u, dx), mul(self.v, dy))
                length = max((dx*dx+dy*dy)**.5, 1e-6)
                p = self.pos(x, y, depth-(tilt*dy if depth > front-deep*.5 else 0))
                i = self.point(add(p, mul(edge, -min(inset, .45*length)/length)), paint(color, shade+(.11*dy/length if shade >= 1 else 0)))
                if depth == front:
                    self.normals[i] = add(self.n, mul(edge, .44/length))
                ring.append(i)
            rings.append(ring)
        if exposed is None:
            for low, high in zip(rings, rings[1:]):
                self.strip(low, high)
        else:
            rear, face = rings
            for i in exposed:
                self.faces.extend([(rear[i-1],rear[i],face[i]),(face[i],face[i-1],rear[i-1])])
            # Discarded sides do not contribute a normal.
            for i in rear:
                self.normals[i] = mul(self.n,-1)
        if closed:
            self.cap(rings[0][::-1])
        self.cap(rings[-1])

    @staticmethod
    def softened(outline, bevel):
        """Round off each sharp corner. Outlines with many points are curves already."""
        if len(outline) > 11:
            return outline
        out = []
        for i, p in enumerate(outline):
            a, b = outline[i-1], outline[(i+1) % len(outline)]
            la, lb = hypot(a[0]-p[0], a[1]-p[1]), hypot(b[0]-p[0], b[1]-p[1])
            if min(la, lb) < 1e-6:
                out.append(p)
                continue
            u, v = ((a[0]-p[0])/la, (a[1]-p[1])/la), ((b[0]-p[0])/lb, (b[1]-p[1])/lb)
            if u[0]*v[0]+u[1]*v[1] < -.85:
                out.append(p)
                continue
            r = min(1.3*bevel, .33*la, .33*lb)
            for k in (0, .5, 1):
                f, g = r*(1-k)**2, r*k*k
                out.append((p[0]+u[0]*f+v[0]*g, p[1]+u[1]*f+v[1]*g))
        return out

    def tile(self, p, slope, up, half, length, tint, thick=.012):
        """One shingle with a rounded foot at p. It lies up the slope from there."""
        across = unit(cross(slope, up))
        outline = [(-half*.94, -length), (half*.94, -length), (half*.96, -length*.2), (half*.72, -length*.04), (0, .004),
                   (-half*.72, -length*.04), (-half*.96, -length*.2)]
        low, high = [], []
        for x, y in outline:
            q = add(p, mul(across, x), mul(slope, y))
            lift = thick*(1+y/length)
            low.append(self.point(add(q, mul(up, lift-thick)), mul(tint, .55)))
            high.append(self.point(add(q, mul(up, lift+thick), mul(slope, -.003)), mul(tint, .86+.24*(1+y/length))))
        self.strip(low, high)
        self.cap(high)

    def tiles(self, eave, head, rows, count, colors, thick=.011):
        """Shingles over one side of a roof, from its eave to its head. Both are pairs of corners,
        left to right as seen from outside, and a hip narrows them towards the head."""
        def at(u, v):
            low = add(mul(eave[0], 1-u), mul(eave[1], u))
            return add(mul(low, 1-v), mul(add(mul(head[0], 1-u), mul(head[1], u)), v))
        slope = unit(sub(at(.5, 0), at(.5, 1)))
        up = unit(cross(sub(eave[1], eave[0]), mul(slope, -1)))
        tall = hypot(*sub(at(.5, 0), at(.5, 1)))
        wide = hypot(*sub(eave[1], eave[0]))
        for j in range(rows):
            v = j/rows
            here = hypot(*sub(at(1, v), at(0, v)))
            n = max(1, round(count*here/wide))
            edges = [0]+[(i+(.5 if j % 2 else 0)+.12*sin(i*5.1+j*2.3))/n for i in range(0 if j % 2 else 1, n)]+[1]
            for i, (a, b) in enumerate(zip(edges, edges[1:])):
                k = i*4.1+j*2.7+rows
                tint = mul(paint(colors[(i*2+j) % len(colors)]), .94+.12*sin(k*2.3))
                self.tile(add(at((a+b)/2, v), mul(slope, .014+.006*sin(k))), slope, up, here*(b-a)/2*1.01,
                          tall/rows*1.42, tint, thick)

    def plain(self):
        """Nothing so far is wood, whatever its color says."""
        for i in range(len(self.points)):
            self.regions.setdefault(i, (0, 0))

    def grain(self):
        """Mark every wooden part that has no mark yet with the way its grain should run: along it."""
        parent = list(range(len(self.points)))

        def find(i):
            while parent[i] != i:
                parent[i] = parent[parent[i]]
                i = parent[i]
            return i
        for a, b, c in self.faces:
            parent[find(a)] = find(b)
            parent[find(b)] = find(c)
        parts = {}
        for i in range(len(self.points)):
            if i not in self.regions:
                parts.setdefault(find(i), []).append(i)
        thick = dict(self.boards)
        for part in parts.values():
            if len(part) < 8:
                continue
            size = [max(self.points[i][k] for i in part)-min(self.points[i][k] for i in part) for k in range(3)]
            order = sorted(size)
            r, g, b = (sum(self.colors[i][k] for i in part)/len(part) for k in range(3))
            brown = r > g > b and .1 < (g-b)/max(r-b, .001) < .74 and .28 < (r-b)/r < .88 and r < .9
            board = thick.get(part[0], 0) > .02
            if order[2] < .11 or order[2] < 1.45*order[1] or order[1] < .03 or not (brown or board):
                continue
            middle = [sum(self.points[i][k] for i in part)/len(part) for k in range(3)]
            seed = (middle[0]*1.7+middle[1]*2.3+middle[2]*3.1) % 1
            for i in part:
                self.regions[i] = (MARKINGS[("board", "upright", "lengthwise")[size.index(order[2])]], seed)

    def block(self, x, y, w, h, back, front, color, r=.035, **kw):
        """A board with rounded corners around x, y on the current plane, from "back" to "front". See wood.board."""
        a, b = w/2, h/2
        if min(w,h) < .135:
            self.slab([(x-a,y-b),(x+a,y-b),(x+a,y+b),(x-a,y+b)],back,front,color,r*.36,**kw)
            return
        r = min(r, a*.8, b*.8)
        shape = [(-a+r,-b),(a-r,-b),(a,-b+r),(a,b-r),
                 (a-r,b),(-a+r,b),(-a,b-r),(-a,-b+r)]
        self.slab([(x+i,y+j) for i,j in shape], back, front, color, r*.48, **kw)

    def mound(self, outline, rim, center, peak, color, shade=.78):
        """A low hump over an outline on the current plane, highest at "center"."""
        # Bias normals towards the crown to soften the silhouette in sunlight.
        x, y = center
        tip = self.point(self.pos(x,y,peak), paint(color,1.07))
        self.normals[tip] = self.n
        ring = []
        for a,b in outline:
            i = self.point(self.pos(a,b,rim), paint(color,shade+.09*(b-y)))
            self.normals[i] = add(self.n,mul(unit(add(mul(self.u,a-x),mul(self.v,b-y))),.68))
            ring.append(i)
        for i in range(len(ring)):
            self.faces.append((ring[i-1],ring[i],tip))

    def finish(self, name):
        """Save a part of the cottage house."""
        self.save("cottage/"+name, normal_overrides=self.normals)
