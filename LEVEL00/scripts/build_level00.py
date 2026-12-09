import bpy, bmesh, math
from mathutils import Vector

# ============================================================
# THE RAGE — LEVEL 00 "THE CARDBOARD REFUGE"
# Spec coords: X east, Y up, Z north. Blender: (x, y, z) = (X, -Z, Y)
# ============================================================

C = bpy.context

def hx(h):
    h = h.lstrip('#')
    return (int(h[0:2], 16) / 255, int(h[2:4], 16) / 255, int(h[4:6], 16) / 255)

COL = {
    "floor_light": hx("E4BD86"), "floor_med": hx("C68F5B"),
    "wall_main": hx("C88F58"), "wall_dark": hx("855534"),
    "cap_main": hx("E8C18B"), "cap_edge": hx("A66B40"),
    "drip1": hx("B87747"), "drip2": hx("E0A365"),
    "land_main": hx("C68A50"), "land_dark": hx("815334"), "land_light": hx("E2B77F"),
    "bench_main": hx("A96F47"), "bench_seat": hx("D6A36B"),
    "lant_main": hx("BF814D"), "lant_dark": hx("845333"),
    "crate_main": hx("B87A49"), "crate_edge": hx("805033"),
    "win_frame": hx("9A643F"), "win_pane": hx("78929A"),
    "sym_dark": hx("805637"), "sym_beige": hx("F0CC91"),
    "amber": hx("FFB34F"), "orange": hx("EF6847"),
}

def clear_scene():
    bpy.ops.object.select_all(action='SELECT')
    bpy.ops.object.delete()
    for block in (bpy.data.meshes, bpy.data.materials):
        for x in list(block):
            if x.users == 0:
                block.remove(x)

def make_mat_vc():
    m = bpy.data.materials.new("CardboardVC")
    m.use_nodes = True
    nt = m.node_tree
    b = nt.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (*hx("C88F58"), 1)
    b.inputs["Roughness"].default_value = 0.9
    attr = nt.nodes.new("ShaderNodeVertexColor")
    attr.layer_name = "Col"
    nt.links.new(attr.outputs["Color"], b.inputs["Base Color"])
    return m

def make_glow_mat(name, color, strength):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (*color, 1)
    b.inputs["Emission Color"].default_value = (*color, 1)
    b.inputs["Emission Strength"].default_value = strength
    b.inputs["Roughness"].default_value = 0.6
    return m

class MB:
    """Mesh builder — geometry given in SPEC coords (X east, Y up, Z north)."""

    def __init__(self, name):
        self.name = name
        self.bm = bmesh.new()
        self.clay = self.bm.loops.layers.color.new("Col")

    def _face(self, vs, col):
        f = self.bm.faces.new(vs)
        for loop in f.loops:
            loop[self.clay] = (*col, 1.0)
        return f

    def _V(self, x, y, z):
        return self.bm.verts.new((x, -z, y))

    def box(self, x0, x1, y0, y1, z0, z1, col):
        bx0, bx1 = min(x0, x1), max(x0, x1)
        by0, by1 = min(y0, y1), max(y0, y1)
        bz0, bz1 = min(z0, z1), max(z0, z1)
        v = [self._V(bx0, by0, bz0), self._V(bx1, by0, bz0), self._V(bx1, by1, bz0),
             self._V(bx0, by1, bz0), self._V(bx0, by0, bz1), self._V(bx1, by0, bz1),
             self._V(bx1, by1, bz1), self._V(bx0, by1, bz1)]
        self._face([v[0], v[3], v[2], v[1]], col)
        self._face([v[4], v[5], v[6], v[7]], col)
        self._face([v[0], v[1], v[5], v[4]], col)
        self._face([v[1], v[2], v[6], v[5]], col)
        self._face([v[2], v[3], v[7], v[6]], col)
        self._face([v[3], v[0], v[4], v[7]], col)
        return v

    def cyl(self, cx, cy, y0, y1, r0, r1, seg, col):
        rings = []
        for yy, rr in ((y0, r0), (y1, r1)):
            ring = []
            for s in range(seg):
                a = 2 * math.pi * s / seg + math.pi / seg
                ring.append(self._V(cx + rr * math.cos(a), yy, cy + rr * math.sin(a)))
            rings.append(ring)
        for s in range(seg):
            t = (s + 1) % seg
            self._face([rings[0][s], rings[0][t], rings[1][t], rings[1][s]], col)
        self._face(list(reversed(rings[0])), col)
        self._face(rings[1], col)

    def ring(self, cx, cy, y0, y1, r_out, r_in, seg, col):
        lo_o, hi_o, lo_i, hi_i = [], [], [], []
        for s in range(seg):
            a = 2 * math.pi * s / seg
            lo_o.append(self._V(cx + r_out * math.cos(a), y0, cy + r_out * math.sin(a)))
            hi_o.append(self._V(cx + r_out * math.cos(a), y1, cy + r_out * math.sin(a)))
            lo_i.append(self._V(cx + r_in * math.cos(a), y0, cy + r_in * math.sin(a)))
            hi_i.append(self._V(cx + r_in * math.cos(a), y1, cy + r_in * math.sin(a)))
        for s2 in range(seg):
            t = (s2 + 1) % seg
            self._face([lo_o[s2], lo_o[t], hi_o[t], hi_o[s2]], col)
            self._face([lo_i[t], lo_i[s2], hi_i[s2], hi_i[t]], col)
            self._face([hi_o[s2], hi_o[t], hi_i[t], hi_i[s2]], col)
            self._face([lo_o[t], lo_o[s2], lo_i[s2], lo_i[t]], col)

    def prism_flat(self, pts_xz, y0, y1, col):
        """Extrude polygon (X, Z) vertically, spec Y up."""
        vs0 = [self._V(p[0], y0, p[1]) for p in pts_xz]
        vs1 = [self._V(p[0], y1, p[1]) for p in pts_xz]
        n = len(pts_xz)
        for i in range(n):
            j = (i + 1) % n
            self._face([vs0[i], vs0[j], vs1[j], vs1[i]], col)
        self._face(list(reversed(vs0)), col)
        self._face(vs1, col)

    def prism_vert(self, pts_xy, z0, z1, col):
        """Extrude polygon (X, Y-up) along Z (vertical wall disc)."""
        vs0 = [self._V(p[0], p[1], z0) for p in pts_xy]
        vs1 = [self._V(p[0], p[1], z1) for p in pts_xy]
        n = len(pts_xy)
        for i in range(n):
            j = (i + 1) % n
            self._face([vs0[i], vs0[j], vs1[j], vs1[i]], col)
        self._face(list(reversed(vs0)), col)
        self._face(vs1, col)

    def slab(self, p0, p1, p2, p3, t, col):
        A, Bv, D = Vector(p0), Vector(p1), Vector(p3)
        n = (Bv - A).cross(D - A)
        if n.length < 1e-9:
            return
        n.normalize()
        off = n * (t / 2)
        Vp = lambda p: self._V(p[0], p[1], p[2])
        q0 = [Vp(Vector(p) - off) for p in (p0, p1, p2, p3)]
        q1 = [Vp(Vector(p) + off) for p in (p0, p1, p2, p3)]
        for i in range(4):
            j = (i + 1) % 4
            self._face([q0[i], q0[j], q1[j], q1[i]], col)
        self._face(q0, col)
        self._face(list(reversed(q1)), col)

    def finish(self, mat=None):
        me = bpy.data.meshes.new(self.name)
        self.bm.to_mesh(me)
        self.bm.free()
        ob = bpy.data.objects.new(self.name, me)
        C.collection.objects.link(ob)
        if mat:
            me.materials.append(mat)
        return ob

# ------------------------------------------------------------------
clear_scene()
mat_vc = make_mat_vc()
mat_amber = make_glow_mat("GlowAmber", COL["amber"], 2.2)
mat_orange = make_glow_mat("GlowOrange", COL["orange"], 2.2)

builders = {}
def B(name):
    builders[name] = MB(name)
    return builders[name]

# ---------------- FLOOR: closed shell, checker top at Y=0 ----------------
fb = B("Floor")
bm = fb.bm
def fq(x0, x1, z0, z1, y, col, flip=False):
    a, b, c, d = fb._V(x0, y, z0), fb._V(x1, y, z0), fb._V(x1, y, z1), fb._V(x0, y, z1)
    fb._face([d, c, b, a] if flip else [a, b, c, d], col)
for i in range(-16, 16):
    for j in range(-14, 14):
        col = COL["floor_light"] if (i + j) % 2 == 0 else COL["floor_med"]
        fq(i * 5, (i + 1) * 5, j * 5, (j + 1) * 5, 0, col)
fq(-80, 80, -70, 70, -4, COL["wall_dark"], flip=True)                       # bottom
# side quads
fb._face([fb._V(-80, 0, -70), fb._V(80, 0, -70), fb._V(80, -4, -70), fb._V(-80, -4, -70)], COL["wall_dark"])
fb._face([fb._V(80, 0, 70), fb._V(-80, 0, 70), fb._V(-80, -4, 70), fb._V(80, -4, 70)], COL["wall_dark"])
fb._face([fb._V(-80, 0, 70), fb._V(-80, 0, -70), fb._V(-80, -4, -70), fb._V(-80, -4, 70)], COL["wall_dark"])
fb._face([fb._V(80, 0, -70), fb._V(80, 0, 70), fb._V(80, -4, 70), fb._V(80, -4, -70)], COL["wall_dark"])

# ---------------- WALL HELPERS ----------------
def sub_rects(z0, z1, y0, y1, wins):
    """Split pillar box (z-range, y-range) around window rects (wz0,wz1,wy0,wy1)."""
    pieces = [(z0, z1, y0, y1)]
    for (wz0, wz1, wy0, wy1) in wins:
        nxt = []
        for (a, b, c, d) in pieces:
            if b <= wz0 or a >= wz1 or d <= wy0 or c >= wy1:
                nxt.append((a, b, c, d)); continue
            if c < wy0: nxt.append((a, b, c, wy0))
            if d > wy1: nxt.append((a, b, wy1, d))
            if a < wz0: nxt.append((a, wz0, max(c, wy0), min(d, wy1)))
            if b > wz1: nxt.append((wz1, b, max(c, wy0), min(d, wy1)))
        pieces = [p for p in nxt if p[1] - p[0] > 0.01 and p[3] - p[2] > 0.01]
    return pieces

def drips_for(i):
    w = 0.5 + ((i * 7) % 5) * 0.1
    L = 2 + ((i * 13) % 7)
    f = 0.2 + ((i * 11) % 6) * 0.1
    return w, L, f

W_WIDTHS = [13, 9, 14, 11, 15, 8, 12, 14, 10, 13, 11, 10]
W_HEIGHTS = [38, 34, 41, 38, 44, 36, 38, 32, 38, 41, 36, 38]
W_OFFS = [0, 0, 1, 0, 0, -1, 0, 0, -2, 0, 0, 1]
SIDE_WINS = [(-25, -11, 16, 26), (15, 29, 16, 26)]

def build_side_wall(sign, wall_name, caps_name):
    wl, cl = B(wall_name), B(caps_name)
    z = -70.0
    for i, w in enumerate(W_WIDTHS):
        z0, z1 = z, z + w
        z = z1
        h = W_HEIGHTS[i]
        off = W_OFFS[i] * sign
        inner = (75 + off) * sign
        outer = 85 * sign
        lo, hi = min(inner, outer), max(inner, outer)
        for (a, b, c, d) in sub_rects(z0, z1, 0, h, SIDE_WINS):
            wl.box(lo, hi, c, d, a, b, COL["wall_main"])
        cl.box(lo - 0.6, hi + 0.6, h + 0.05, h + 1.05, z0 - 0.6, z1 + 0.6, COL["cap_main"])
        cl.box(lo - 0.6, hi + 0.6, h + 0.90, h + 1.05, z0 - 0.6, z1 + 0.6, COL["cap_edge"])
        w_, L, f = drips_for(i)
        cbot = h + 0.05
        zc = z0 + f * (z1 - z0)
        if sign < 0:
            cl.box(inner - 0.45, inner - 0.05, cbot - L, cbot, zc - w_/2, zc + w_/2,
                   COL["drip1"] if i % 2 == 0 else COL["drip2"])
            cl.box(outer + 0.05, outer + 0.45, cbot - L*0.8, cbot, zc + 1.0 - w_/2, zc + 1.0 + w_/2,
                   COL["drip2"] if i % 2 == 0 else COL["drip1"])
        else:
            cl.box(inner + 0.05, inner + 0.45, cbot - L, cbot, zc - w_/2, zc + w_/2,
                   COL["drip1"] if i % 2 == 0 else COL["drip2"])
            cl.box(outer - 0.45, outer - 0.05, cbot - L*0.8, cbot, zc + 1.0 - w_/2, zc + 1.0 + w_/2,
                   COL["drip2"] if i % 2 == 0 else COL["drip1"])

build_side_wall(-1, "Wall_West", "WallCaps_West")
build_side_wall(1, "Wall_East", "WallCaps_East")

NS_W = [12, 12, 13, 12.95]
NS_H_W = [38, 42, 34, 38]
NS_O_W = [0, -1, 0, 0]
NS_H_E = [38, 36, 40, 38]

def near_gate(x0, x1):
    return (x0 < 34 and x1 > 24) or (x0 < -24 and x1 > -34)

def build_ns_wall(name, caps_name, z_in, z_out, sections, heights, offs):
    wl, cl = B(name), B(caps_name)
    north = z_in > 0
    for (x_start, widths), hs, os_ in zip(sections, heights, offs):
        x = x_start
        for i, w in enumerate(widths):
            x0, x1 = x, x + w
            x = x1
            h = hs[i]
            inner = z_in + os_[i]
            lo_z, hi_z = min(z_out, inner), max(z_out, inner)
            wl.box(x0, x1, 0, h, lo_z, hi_z, COL["wall_main"])
            cap_in = inner + (0.02 if near_gate(x0, x1) else 0.6)
            cl.box(x0 - 0.6, x1 + 0.6, h + 0.05, h + 1.05,
                   min(z_out - 0.6, cap_in - 0.02), max(z_out + 0.6, cap_in), COL["cap_main"])
            cl.box(x0 - 0.6, x1 + 0.6, h + 0.90, h + 1.05,
                   min(z_out - 0.6, cap_in - 0.02), max(z_out + 0.6, cap_in), COL["cap_edge"])
            if near_gate(x0, x1):
                continue
            w_, L, f = drips_for(i + 3)
            xc = x0 + f * (x1 - x0)
            cbot = h + 0.05
            if north:
                cl.box(xc - w_/2, xc + w_/2, cbot - L, cbot, inner - 0.45, inner - 0.05,
                       COL["drip1"] if i % 2 == 0 else COL["drip2"])
                cl.box(xc + 1.0 - w_/2, xc + 1.0 + w_/2, cbot - L*0.8, cbot, z_out - 0.45, z_out - 0.05,
                       COL["drip2"] if i % 2 == 0 else COL["drip1"])
            else:
                cl.box(xc - w_/2, xc + w_/2, cbot - L, cbot, inner + 0.05, inner + 0.45,
                       COL["drip1"] if i % 2 == 0 else COL["drip2"])
                cl.box(xc + 1.0 - w_/2, xc + 1.0 + w_/2, cbot - L*0.8, cbot, z_out + 0.05, z_out + 0.45,
                       COL["drip2"] if i % 2 == 0 else COL["drip1"])
    wl.box(-25, 25, 35, 38, min(z_in, z_out), max(z_in, z_out), COL["wall_main"])

build_ns_wall("Wall_South", "WallCaps_South", -65, -70,
              [(-74.95, NS_W), (25, list(reversed(NS_W)))],
              [NS_H_W, list(reversed(NS_H_E))],
              [NS_O_W, list(reversed([0, -1, -1, 0]))])
build_ns_wall("Wall_North", "WallCaps_North", 65, 70,
              [(-74.95, NS_W), (25, list(reversed(NS_W)))],
              [NS_H_W, NS_H_E],
              [NS_O_W, [0, 0, 0, 0]])

# ---------------- GATES (beam fitted through notched pillars) ----------------
def build_gate(name, sign):
    g = B(name)
    za = 65 * sign - 0.05 * sign          # face 0.05 from wall inner face
    zb = za - 6 * sign
    zl, zh = min(za, zb), max(za, zb)
    bz0, bz1 = zl + 0.05, zh - 0.05       # beam depth (inside pillar depth)
    for xs in (-29, 29):
        g.box(xs - 3, xs + 3, 0, 30.95, zl, zh, COL["wall_main"])   # below notch
        g.box(xs - 3, xs + 3, 35.05, 44, zl, zh, COL["wall_main"])  # above notch
        g.box(xs - 4, xs + 4, 44.05, 45.55, zl - 1, zh + 1, COL["cap_main"])
        g.box(xs - 4, xs + 4, 45.30, 45.55, zl - 1, zh + 1, COL["cap_edge"])
    g.box(-31.95, 31.95, 31, 35, bz0, bz1, COL["wall_main"])
    g.box(-31.95, 31.95, 31, 31.45, bz0, bz1, COL["wall_dark"])

build_gate("Gate", -1)
build_gate("ExitGate", 1)

# ---------------- GLOW builders ----------------
ga, go = MB("GlowAmber"), MB("GlowOrange")

for xs in (-29, 29):   # exit gate strips on pillar faces flanking the opening
    face = xs + 3 if xs < 0 else xs - 3
    d = 0.05 if xs < 0 else -0.05
    ga.box(min(face, face + d), max(face, face + d), 2, 28, 58.95, 64.95, COL["amber"])
go.box(-30, 30, 31.3, 31.9, 58.90, 58.95, COL["orange"])
go.box(-30, 30, 34.1, 34.7, 58.90, 58.95, COL["orange"])

# ---------------- LANDMARK TOWER ----------------
lm = B("Landmark")
lm.box(38, 58, 0, 10, 47, 64.95, COL["land_main"])
lm.box(37.7, 58.3, 10, 10.6, 46.7, 64.95, COL["land_light"])
lm.box(39.5, 56.5, 10.6, 18, 48.5, 64.95, COL["land_main"])
lm.box(39.2, 56.8, 18, 18.6, 48.2, 64.95, COL["land_dark"])
lm.box(41, 55, 18.6, 24, 50, 64.95, COL["land_main"])
lm.slab((40, 24, 49.2), (56, 24, 49.2), (56, 27.5, 57.0), (40, 27.5, 57.0), 0.5, COL["land_dark"])
lm.slab((56, 24, 64.75), (40, 24, 64.75), (40, 27.5, 57.0), (56, 27.5, 57.0), 0.5, COL["land_dark"])
lm.slab((42.5, 0.2, 47.2), (44.5, 0.2, 47.2), (44.5, 8.5, 48.9), (42.5, 8.5, 48.9), 0.4, COL["land_light"])
lm.slab((51.5, 0.2, 47.2), (53.5, 0.2, 47.2), (53.5, 8.5, 48.9), (51.5, 8.5, 48.9), 0.4, COL["land_light"])
seg = 16
pts_out = [(48 + 4.0 * math.cos(2 * math.pi * s / seg), 14 + 4.0 * math.sin(2 * math.pi * s / seg)) for s in range(seg)]
pts_in = [(48 + 3.1 * math.cos(2 * math.pi * s / seg), 14 + 3.1 * math.sin(2 * math.pi * s / seg)) for s in range(seg)]
lm.prism_vert(pts_out, 46.7, 47.3, COL["land_dark"])
ga.prism_vert(pts_in, 46.75, 47.05, COL["amber"])

# ---------------- BENCHES ----------------
bn = B("Benches")
for sign in (-1, 1):
    cx = 68 * sign
    xa, xb = cx - 2.5, cx + 2.5
    prof = [(-2.1, 0.0), (2.1, 0.0), (2.1, 3.2), (-1.3, 3.5)]
    if sign < 0:
        prof = [(-px, py) for (px, py) in prof]
    for zz in (-35, -25):
        pts = [(cx + px, py) for (px, py) in prof]
        bn.prism_vert(pts, zz - 0.8, zz + 0.8, COL["bench_main"])
    bn.box(xa, xb, 3.2, 4.0, -38, -22, COL["bench_seat"])
    bn.box(xa + 0.4, xb - 0.4, 3.05, 3.2, -37.5, -22.5, COL["bench_main"])
    ax = (xa, xa + 0.35) if sign > 0 else (xb - 0.35, xb)
    bn.box(ax[0], ax[1], 1.8, 3.2, -37.2, -22.8, COL["bench_main"])

# ---------------- LANTERN SCULPTURES (open slot shows glow core) ----------------
la = B("CardboardLanterns")
for xs in (-68, 68):
    la.box(xs - 2.5, xs + 2.5, 0, 1, 9.5, 14.5, COL["lant_dark"])
    la.cyl(xs, 12, 1, 4.2, 2.3, 2.1, 6, COL["lant_main"])
    la.cyl(xs, 12, 6.3, 9, 2.1, 1.6, 6, COL["lant_main"])
    la.cyl(xs, 12, 9, 12, 2.4, 0.25, 4, COL["lant_dark"])
    ga.cyl(xs, 12, 4.2, 6.3, 1.5, 1.5, 6, COL["amber"])

# ---------------- SUPPLY CRATES ----------------
cr = B("SupplyCrates")
for xs in (-64, 64):
    cr.box(xs - 4, xs + 4, 0, 7, 39, 47, COL["crate_main"])
    bmesh.ops.bevel(cr.bm, geom=list(cr.bm.edges) + list(cr.bm.verts), offset=0.35, segments=2,
                    profile=0.8, affect='EDGES', clamp_overlap=True)
    cr.box(xs - 4.05, xs + 4.05, 3.4, 3.75, 38.95, 47.05, COL["crate_edge"])
    for dx in (-4.05, 3.75):
        cr.box(xs + dx, xs + dx + 0.3, 0.3, 6.7, 38.95, 39.25, COL["crate_edge"])
        cr.box(xs + dx, xs + dx + 0.3, 0.3, 6.7, 46.75, 47.05, COL["crate_edge"])

# ---------------- WINDOWS (liner + lips + pane seal the hole) ----------------
wf, wp = B("WindowFrames"), B("WindowPanes")
for sign in (-1, 1):
    xin = 75 * sign
    for zc in (-18, 22):
        z0, z1 = zc - 7, zc + 7
        y0, y1 = 16, 26
        s = sign
        # liner bars fill the wall thickness around the glass
        lin_lo, lin_hi = (xin + 0.1 * s, xin + 9.9 * s)
        wf.box(min(lin_lo, lin_hi), max(lin_lo, lin_hi), y1 - 1.3, y1, z0, z1, COL["win_frame"])
        wf.box(min(lin_lo, lin_hi), max(lin_lo, lin_hi), y0, y0 + 1.3, z0, z1, COL["win_frame"])
        wf.box(min(lin_lo, lin_hi), max(lin_lo, lin_hi), y0 + 1.3, y1 - 1.3, z0, z0 + 1.2, COL["win_frame"])
        wf.box(min(lin_lo, lin_hi), max(lin_lo, lin_hi), y0 + 1.3, y1 - 1.3, z1 - 1.2, z1, COL["win_frame"])
        # inner lip (0.15 proud into the arena) + outer lip
        d = -s
        outer = xin + 10 * s
        lip_in = (xin + 0.15 * d, xin - 0.10 * d)
        wf.box(min(lip_in), max(lip_in), y0, y1, z0, z1, COL["win_frame"])
        lip_out = (outer + 0.15 * s, outer - 0.10 * s)
        wf.box(min(lip_out), max(lip_out), y0, y1, z0, z1, COL["win_frame"])
        # pane
        pn0, pn1 = xin + 1.2 * s, xin + 8.8 * s
        wp.box(min(pn0, pn1), max(pn0, pn1), y0 + 1.3, y1 - 1.3, z0 + 1.2, z1 - 1.2, COL["win_pane"])

# ---------------- CENTRAL FLOOR SYMBOL ----------------
cs = B("CentralFloorSymbol")
cs.box(-13, 13, 0, 0.06, -13, 13, COL["sym_beige"])
cs.ring(0, 0, 0.06, 0.09, 5.2, 3.9, 24, COL["sym_dark"])
cs.cyl(0, 0, 0.06, 0.09, 3.9, 3.9, 24, COL["amber"])

csbar = cs.prism_flat
def bar(cx, cy, ang, ln, wd):
    ca, sa = math.cos(ang), math.sin(ang)
    dx, dy = ca * ln / 2, sa * ln / 2
    px, py = -sa * wd / 2, ca * wd / 2
    pts = [(cx + dx + px, cy + dy + py), (cx - dx + px, cy - dy + py),
           (cx - dx - px, cy - dy - py), (cx + dx - px, cy + dy - py)]
    csbar(pts, 0.06, 0.10, COL["sym_dark"])

def stickman(k):
    ang = math.pi / 2 + 2 * math.pi * k / 5
    bx, by = math.cos(ang) * 9.5, math.sin(ang) * 9.5
    fa = ang + math.pi
    cs.cyl(bx, by, 0.06, 0.10, 0.55, 0.55, 8, COL["sym_dark"])
    bar(bx + math.cos(fa) * 1.15, by + math.sin(fa) * 1.15, fa + math.pi / 2, 1.6, 0.3)
    sh = fa + math.pi / 2
    bar(bx + math.cos(fa) * 1.55, by + math.sin(fa) * 1.55, sh + 0.7, 1.5, 0.24)
    bar(bx + math.cos(fa) * 1.55, by + math.sin(fa) * 1.55, sh - 0.7, 1.5, 0.24)
    hx_, hy_ = bx + math.cos(fa) * 2.1, by + math.sin(fa) * 2.1
    bar(hx_, hy_, fa + math.pi / 2 + 0.45, 1.6, 0.26)
    bar(hx_, hy_, fa + math.pi / 2 - 0.45, 1.6, 0.26)

for k in range(5):
    stickman(k)

# ---------------- SPAWN PADS / QUEUE PADS ----------------
sp = B("SpawnPads")
for xs in (-12, -6, 0, 6, 12):
    sp.cyl(xs, -34, 0, 0.09, 2.0, 2.0, 16, COL["floor_light"])
    sp.cyl(xs, -34, 0.09, 0.15, 1.3, 1.3, 16, COL["amber"])
qp = B("QueuePads")
for xs in (-20, -10, 0, 10, 20):
    qp.cyl(xs, 34, 0, 0.15, 2.5, 2.5, 16, COL["amber"])

# ---------------- FLOATING LANTERN (open frame + glow core) + PLINTH ----------------
fl = B("FloatingLantern")
fx, fz = 34, 28
for yy0, yy1, r in ((10, 10.8, 3.0), (14.2, 15.0, 2.4)):
    fl.ring(fx, fz, yy0, yy1, r, r - 0.5, 6, COL["lant_main"])
for s in range(6):
    a = 2 * math.pi * s / 6
    px, pz = fx + 2.7 * math.cos(a), fz + 2.7 * math.sin(a)
    fl.box(px - 0.25, px + 0.25, 10.8, 14.2, pz - 0.25, pz + 0.25, COL["lant_dark"])
fl.cyl(fx, fz, 15, 17, 2.6, 0.3, 4, COL["lant_dark"])
ga.cyl(fx, fz, 11.0, 14.4, 1.8, 1.8, 6, COL["amber"])
lp = B("LanternPlinths")
lp.box(fx - 2.5, fx + 2.5, 0, 3, fz - 2.5, fz + 2.5, COL["lant_dark"])
bmesh.ops.bevel(lp.bm, geom=list(lp.bm.edges) + list(lp.bm.verts), offset=0.3, segments=2,
                profile=0.8, affect='EDGES', clamp_overlap=True)

# ---------------- FINISH MESHES ----------------
for name, mb in builders.items():
    mb.finish()

ga.finish(mat_amber)
go.finish(mat_orange)
bpy.ops.object.select_all(action='DESELECT')
bpy.data.objects["GlowAmber"].select_set(True)
bpy.data.objects["GlowOrange"].select_set(True)
C.view_layer.objects.active = bpy.data.objects["GlowAmber"]
bpy.ops.object.join()
C.active_object.name = "Glow"
bpy.data.objects["Glow"].data.materials.clear()
bpy.data.objects["Glow"].data.materials.append(mat_amber)
bpy.data.objects["Glow"].data.materials.append(mat_orange)

for ob in bpy.data.objects:
    if ob.type == 'MESH' and ob.name != "Glow":
        ob.data.materials.clear()
        ob.data.materials.append(mat_vc)

# ---------------- EMPTY NODES ----------------
def empty(name, X, Y, Z):
    e = bpy.data.objects.new(name, None)
    C.collection.objects.link(e)
    e.empty_display_size = 1.5
    e.location = (X, -Z, Y)

empty("LevelCenter", 0, 0, 0)
empty("EntranceCenter", 0, 0, -67.5)
empty("ExitCenter", 0, 0, 67.5)
empty("LandmarkCenter", 48, 0, 56)
for i, xs in enumerate((-12, -6, 0, 6, 12), 1):
    empty(f"LobbySpawn_{i:02d}", xs, 0, -34)
for i, xs in enumerate((-20, -10, 0, 10, 20), 1):
    empty(f"QueuePoint_{i:02d}", xs, 0, 34)

bpy.ops.wm.save_as_mainfile(filepath="/workspace/rage/THE_RAGE_LEVEL_00_CARDBOARD_REFUGE.blend")

tris = {ob.name: sum(len(p.vertices) - 2 for p in ob.data.polygons)
        for ob in bpy.data.objects if ob.type == 'MESH'}
print("LEVEL_BUILD_OK")
for k in sorted(tris):
    print("TRIS", k, tris[k])
print("TOTAL", sum(tris.values()))
