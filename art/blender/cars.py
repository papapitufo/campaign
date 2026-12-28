# Meridian's cars: invented shapes, built from a few curves each. Blender: Z up, front is +Y, right is +X (so -Z is forward in Godot).
# Run: Blender --background --factory-startup --python art/blender/cars.py -- <out dir> [only=sedan] [render]
import bpy, bmesh, math, sys, os
from mathutils import Vector as V, Matrix
from mathutils.bvhtree import BVHTree
OUT = sys.argv[sys.argv.index("--") + 1]
ONLY = next((a[5:] for a in sys.argv if a.startswith("only=")), "")
bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene
# material numbers, read by world/shaders/car.gdshader
MATS = ["paint", "black", "chrome", "rubber", "rim", "lens", "tail", "inside", "plate", "amber", "steel", "glass"]
COL = {"paint": (0.75, 0.40, 0.01), "black": (0.012, 0.012, 0.013), "chrome": (0.6, 0.6, 0.62), "rubber": (0.015, 0.015, 0.016), "rim": (0.42, 0.43, 0.45), "lens": (0.75, 0.80, 0.85), "tail": (0.45, 0.01, 0.01),
       "inside": (0.05, 0.045, 0.042), "plate": (0.75, 0.73, 0.62), "amber": (0.8, 0.25, 0.01), "steel": (0.12, 0.12, 0.13), "glass": (0.02, 0.03, 0.035)}
for n in MATS:
    m = bpy.data.materials.new(n); m.use_nodes = True; p = next(q for q in m.node_tree.nodes if q.type == "BSDF_PRINCIPLED")
    p.inputs["Base Color"].default_value = (*COL[n], 1); p.inputs["Metallic"].default_value = {"chrome": 1, "rim": 1, "steel": 0.8}.get(n, 0); p.inputs["Roughness"].default_value = {"paint": 0.28, "chrome": 0.12, "rim": 0.3, "glass": 0.03, "lens": 0.1, "tail": 0.15}.get(n, 0.65)
    if n == "paint": p.inputs["Coat Weight"].default_value = 1.0
    if n == "glass": p.inputs["Alpha"].default_value = 0.45
M = {n: bpy.data.materials[n] for n in MATS}

def lerp(a, b, t): return a + (b - a) * t
def curve(pts, y): # smooth line through (y, value) points
    pts = sorted(pts)
    if y <= pts[0][0]: return pts[0][1]
    for (a, u), (b, v) in zip(pts, pts[1:]):
        if y <= b:
            t = (y - a) / (b - a); return lerp(u, v, t * t * (3 - 2 * t) * 0.5 + t * 0.5)
    return pts[-1][1]
def mesh(name, verts, faces, mats, ids):
    me = bpy.data.meshes.new(name); me.from_pydata([tuple(v) for v in verts], [], faces); me.update()
    for m in mats: me.materials.append(M[m])
    for f, i in zip(me.polygons, ids): f.material_index = i
    o = bpy.data.objects.new(name, me); sc.collection.objects.link(o); return o
def apply(o):
    dg = bpy.context.evaluated_depsgraph_get(); me = bpy.data.meshes.new_from_object(o.evaluated_get(dg)); o.modifiers.clear(); o.data = me; return o
def fix(o): # faces outwards
    bm = bmesh.new(); bm.from_mesh(o.data); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.to_mesh(o.data); bm.free(); return o
def subsurf(o, n):
    if n: m = o.modifiers.new("s", "SUBSURF"); m.levels = m.render_levels = n; apply(o)
    return o
def copy(o): c = o.copy(); c.data = o.data.copy(); sc.collection.objects.link(c); return c
def kill(*os_):
    for o in os_: bpy.data.objects.remove(o, do_unlink=True)
def cut(o, tool, op="DIFFERENCE", own=False): # a cut must never make the body bigger: if the solver slips, try another way, or leave it out
    was = o.data.copy(); size = o.dimensions.copy(); limit = [max(abs(v.co[k]) for v in was.vertices) + 0.004 for k in range(3)]
    for solver, self_ in (("EXACT", own), ("EXACT", not own), ("FLOAT", False)):
        m = o.modifiers.new("b", "BOOLEAN"); m.operation = op; m.object = tool; m.solver = solver
        if solver == "EXACT": m.material_mode = "TRANSFER"; m.use_self = self_
        apply(o); vs = o.data.vertices
        if op == "INTERSECT" or (len(vs) and all(max(abs(v.co[k]) for v in vs) <= limit[k] for k in range(3))): return o
        o.data = was.copy()
    print("CUT SKIPPED", o.name); return o
def shrink(o, d):
    c = copy(o); ns = [v.normal.copy() for v in c.data.vertices]
    for v, n in zip(c.data.vertices, ns): v.co -= n * d
    return c
def prism(pts, axis, a, b, mat): # outline in the two other axes, pushed from a to b
    f = {"x": lambda p, d: (d, p[0], p[1]), "y": lambda p, d: (p[0], d, p[1]), "z": lambda p, d: (p[0], p[1], d)}[axis]
    n = len(pts); vs = [f(p, a) for p in pts] + [f(p, b) for p in pts]
    fs = [tuple(range(n))[::-1], tuple(range(n, 2 * n))] + [(i, (i + 1) % n, (i + 1) % n + n, i + n) for i in range(n)]
    return fix(mesh("prism", vs, fs, [mat], [0] * len(fs)))
def rounded(x0, z0, x1, z1, r, n=5): # rounded rectangle outline
    r = min(r, abs(x1 - x0) / 2 - 1e-4, abs(z1 - z0) / 2 - 1e-4); p = []
    for cx, cz, a in ((x1 - r, z1 - r, 0), (x0 + r, z1 - r, 90), (x0 + r, z0 + r, 180), (x1 - r, z0 + r, 270)):
        for i in range(n + 1): t = math.radians(a + 90 * i / n); p.append((cx + r * math.cos(t), cz + r * math.sin(t)))
    return p
def block(size, at, mat, r=0.02, rot=(0, 0, 0), seg=2):
    bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1); bmesh.ops.scale(bm, vec=size, verts=bm.verts)
    if r: bmesh.ops.bevel(bm, geom=bm.edges[:], offset=min(r, min(size) * 0.49), segments=seg, affect="EDGES", profile=0.6)
    me = bpy.data.meshes.new("block"); bm.to_mesh(me); bm.free(); me.materials.append(M[mat]); o = bpy.data.objects.new("block", me); sc.collection.objects.link(o)
    o.data.transform(Matrix.Translation(at) @ (Matrix.Rotation(math.radians(rot[2]), 4, "Z") @ Matrix.Rotation(math.radians(rot[1]), 4, "Y") @ Matrix.Rotation(math.radians(rot[0]), 4, "X"))); return o
def lathe(prof, n, mat, m=None): # profile (radius, x) spun about X
    vs = []; fs = []
    for i in range(n):
        a = math.tau * i / n
        for r, x in prof: vs.append((x, r * math.cos(a), r * math.sin(a)))
    k = len(prof)
    for i in range(n):
        for j in range(k - 1): a, b = i * k + j, ((i + 1) % n) * k + j; fs.append((a, a + 1, b + 1, b))
    o = fix(mesh("lathe", vs, fs, [mat], [0] * len(fs)))
    if m: o.data.transform(m)
    return o
def tube(p, q, r, mat, n=8):
    p, q = V(p), V(q); d = q - p; o = lathe([(0.0001, 0), (r, 0), (r, d.length), (0.0001, d.length)], n, mat); o.data.transform(Matrix.Translation(p) @ V((1, 0, 0)).rotation_difference(d).to_matrix().to_4x4()); return o

# ---------- lower body ----------
def plan(c, y): # half width along the length
    L = c["L"]; t = max(0.0, (abs(y) - (L - 0.62)) / 0.62); w = c["W"] * (1 - 0.13 * t ** 2.4 * (1.0 if y > 0 else 0.75))
    return w
def section(c, y):
    w = plan(c, y); zb = curve(c["under"], y); zd = curve(c["deck"], y); zs = zd - curve(c["drop"], y); fl = sum(math.exp(-((y - a) / 0.46) ** 2) for a in c["axles"]) * c["flare"]
    crease = lerp(zb, zs, 0.72); mid = lerp(zb, zs, 0.34); h = zs - zb # pairs of lines close together keep an edge crisp when the surface is smoothed
    return [(0, zb), (0.55 * w, zb), (0.87 * w, zb + 0.004), (0.935 * w + fl * 0.5, zb + 0.022), (0.962 * w + fl, zb + 0.075), (0.966 * w + fl, zb + 0.16 * h), (0.955 * w + fl, mid - 0.03 * h), (0.960 * w + fl, mid + 0.05 * h), (0.984 * w + fl * 0.8, crease - 0.10 * h), (0.998 * w + fl * 0.6, crease - 0.018),
            (1.0 * w + fl * 0.6, crease + 0.002), (0.982 * w + fl * 0.45, crease + 0.022), (0.966 * w + fl * 0.2, lerp(crease, zs, 0.72)), (0.957 * w, zs - 0.020), (0.946 * w, zs - 0.002), (0.905 * w, zs + 0.010), (0.70 * w, lerp(zs, zd, 0.66)), (0.655 * w, lerp(zs, zd, 0.86)), (0.62 * w, lerp(zs, zd, 0.88)), (0.36 * w, lerp(zs, zd, 0.98)), (0, zd)]
def lower(c, sub):
    L = c["L"]; ys = [-L + 0.05 + (2 * L - 0.10) * i / 30 for i in range(31)]; rings = []
    for y in ys: rings.append([(x, y, z) for x, z in section(c, y)])
    for sgn in (-1, 1): # rounded ends
        base = section(c, sgn * (L - 0.05)); mid = lerp(base[0][1], base[-1][1], 0.5); ends = []
        for k, dy in ((0.965, 0.022), (0.88, 0.043), (0.55, 0.050), (0.02, 0.052)): ends.append([(x * k, sgn * (L - 0.05 + dy + c["nose"] * (1 - k) * 0.12), mid + (z - mid) * k) for x, z in base])
        rings = ends[::-1] + rings if sgn < 0 else rings + ends
    n = len(rings[0]); full = []
    for r in rings: full.append(r + [(-x, y, z) for x, y, z in r[-2:0:-1]])
    k = len(full[0]); vs = [p for r in full for p in r]; fs = []
    for i in range(len(full) - 1):
        for j in range(k): a, b = i * k + j, i * k + (j + 1) % k; fs.append((a, b, b + k, a + k))
    fs += [tuple(range(k)), tuple(range((len(full) - 1) * k, len(full) * k))[::-1]]
    return subsurf(fix(mesh("low", vs, fs, ["paint"], [0] * len(fs))), sub)

# ---------- cabin: a ring of columns from the belt to the roof ----------
def cabin(c, sub):
    g = c["cabin"]; cols = [] # (base xy, roof xy, label of the strip that follows)
    wb, wr, fb, fr, rb, rr = g["wb"], g["wr"], g["fb"], g["fr"], g["rb"], g["rr"]; bow = g.get("bow", 0.10)
    for x in (0.0, 0.45, 0.80): cols.append(((x * wb, fb - bow * x * x), (x * wr, fr - bow * 0.7 * x * x), "glass"))
    cols.append(((0.90 * wb, fb - bow * 0.95), (0.90 * wr, fr - bow * 0.68), "seal"))
    cols.append(((0.935 * wb, fb - bow * 1.05), (0.935 * wr, fr - bow * 0.75), "paint"))
    for yb, yt, lab in g["side"]: cols.append(((wb, yb), (wr, yt), lab))
    cols.append(((0.93 * wb, rb + bow * 0.7), (0.93 * wr, rr + bow * 0.5), "seal")); cols.append(((0.89 * wb, rb + bow * 0.55), (0.89 * wr, rr + bow * 0.4), "back"))
    for x in (0.75, 0.40): cols.append(((x * wb, rb + bow * 0.5 * x * x), (x * wr, rr + bow * 0.4 * x * x), "back"))
    cols.append(((0, rb), (0, rr), "back"))
    n = len(cols); ring = [(a, b, l) for a, b, l in cols] + [((-a[0], a[1]), (-b[0], b[1]), cols[n - 2 - i][2] if True else 0) for i, (a, b, l) in enumerate(cols[-2:0:-1])]
    labs = [cols[i][2] for i in range(n - 1)]; labs = labs + labs[::-1]
    k = len(ring); vrows = [(-0.10, "paint"), (0.0, "paint"), (0.045, "seal"), (0.085, "glass"), (0.32, "glass"), (0.60, "glass"), (0.86, "seal"), (0.905, "paint"), (1.0, "paint")]
    vs = []; fs = []; ids = []; names = ["paint", "black", "glass"]
    for v, _ in vrows:
        for a, b, _l in ring:
            t = max(v, 0); s = 1 + g["bulge"] * math.sin(math.pi * t); z = lerp(g["z"], g["roof"], t ** 0.96) + min(v, 0) * 1.0
            vs.append((lerp(a[0], b[0], t) * s, lerp(a[1], b[1], t), z))
    for i in range(len(vrows) - 1):
        for j in range(k):
            a, b = i * k + j, i * k + (j + 1) % k; fs.append((a, b, b + k, a + k)); h, w = vrows[i][1], labs[j]
            if w == "back": w = "glass" if g.get("rear", True) else "paint"
            if w == "blank": w = "paint"
            pane = w == "glass" and h == "glass"; edge = (h == "seal" and w in ("glass", "seal", "pillar")) or (w == "seal" and h in ("glass", "seal")) or (w == "pillar" and h in ("glass", "seal"))
            ids.append(2 if pane else (1 if edge else 0))
    top = (len(vrows) - 1) * k; cy = (fr + rr) / 2
    for s, up in ((0.965, 0.35), (0.88, 0.62), (0.65, 0.86), (0.33, 0.97), (0.03, 1.0)):
        st = len(vs)
        for j in range(k): x, y, z = vs[top + j]; vs.append((x * s, cy + (y - cy) * s, g["roof"] + g["crown"] * 1.5 * up))
        for j in range(k): fs.append((st - k + j, st - k + (j + 1) % k, st + (j + 1) % k, st + j)); ids.append(0)
    fs.append(tuple(range(len(vs) - k, len(vs)))); ids.append(0)
    return subsurf(fix(mesh("cabin", vs, fs, names, ids)), sub)
def split(o): # glass on its own, a finger's width inside; the frame gets a thickness
    pane = copy(o)
    for q, want in ((pane, True), (o, False)):
        bm = bmesh.new(); bm.from_mesh(q.data); bmesh.ops.delete(bm, geom=[f for f in bm.faces if (f.material_index == 2) != want], context="FACES"); bm.to_mesh(q.data); bm.free()
    m = o.modifiers.new("t", "SOLIDIFY"); m.thickness = 0.022; m.offset = -1; m.use_rim = True; m.material_offset = 1; m.material_offset_rim = 1; apply(o)
    ns = [v.normal.copy() for v in pane.data.vertices]
    for v, nn in zip(pane.data.vertices, ns): v.co -= nn * 0.010
    return o, pane

# ---------- finishing ----------
def normals(o, src): # paint keeps the shading of the uncut body, so cuts leave no dents
    me = src.data; tree = BVHTree.FromPolygons([v.co[:] for v in me.vertices], [p.vertices[:] for p in me.polygons]); out = []
    d = o.data; paint = {i for i, m in enumerate(d.materials) if m and m.name in ("paint", "lens", "tail")}
    for p in d.polygons:
        for li in p.loop_indices:
            n = p.normal.copy()
            if p.material_index in paint:
                hit, _, f, dist = tree.find_nearest(d.vertices[d.loops[li].vertex_index].co)
                if f is not None and dist < 0.03 and me.polygons[f].normal.dot(p.normal) > 0.75:
                    q = me.polygons[f]; w = [1 / max((me.vertices[i].co - hit).length, 1e-5) for i in q.vertices]; n = sum((me.vertices[i].normal * a for i, a in zip(q.vertices, w)), V()).normalized()
            out.append(n)
    d.polygons.foreach_set("use_smooth", [True] * len(d.polygons)); d.normals_split_custom_set(out)
def smooth(o, deg=35):
    bm = bmesh.new(); bm.from_mesh(o.data)
    for f in bm.faces: f.smooth = True
    for e in bm.edges: e.smooth = not (len(e.link_faces) == 2 and e.calc_face_angle(0) > math.radians(deg)) and len(e.link_faces) == 2
    bm.to_mesh(o.data); bm.free()
def side_x(tree, y, z): h = tree.ray_cast(V((3, y, z)), V((-1, 0, 0))); return h[0].x if h[0] else 0.9
def front_y(tree, x, z, s): h = tree.ray_cast(V((x, 5.5 * s, z)), V((0, -s, 0))); return h[0].y if h[0] else 2.2 * s

def seam(pts, r=0.0035): # thin strip along a line of points in the side view
    out = []
    for (y0, z0), (y1, z1) in zip(pts, pts[1:]):
        d = V((y1 - y0, z1 - z0)); l = d.length; d /= l; n = V((-d.y, d.x)) * r; e = d * r; a, b = V((y0, z0)) - e, V((y1, z1)) + e
        out.append([tuple(a - n), tuple(b - n), tuple(b + n), tuple(a + n)])
    return out

def wheel(detail, r, w):
    n = [44, 26, 12][detail]; ps = []
    ps.append(lathe([(r * 0.66, -w / 2 + 0.01), (r * 0.72, -w / 2), (r * 0.93, -w / 2 + 0.004), (r * 0.985, -w / 2 + 0.03), (r, -w * 0.2), (r, w * 0.2), (r * 0.985, w / 2 - 0.03), (r * 0.93, w / 2 - 0.004), (r * 0.72, w / 2), (r * 0.66, w / 2 - 0.01)], n, "rubber"))
    if detail == 2:
        ps.append(lathe([(r * 0.68, w / 2 - 0.02), (r * 0.3, w / 2 - 0.05), (0.001, w / 2 - 0.045)], n, "rim")); return ps
    for x in (-0.05, 0.05):
        ps.append(lathe([(r * 0.995 + 0.002, x - 0.006), (r * 0.985, x - 0.004), (r * 0.985, x + 0.004), (r * 0.995 + 0.002, x + 0.006)], n, "black")) if detail == 0 else None
    ps.append(lathe([(r * 0.60, -w / 2 + 0.02), (r * 0.665, -w / 2 + 0.012), (r * 0.60, -w * 0.2), (r * 0.60, w * 0.28), (r * 0.675, w / 2 - 0.008), (r * 0.655, w / 2 + 0.002), (r * 0.625, w / 2 - 0.004), (r * 0.60, w / 2 - 0.03)], n, "rim"))
    ps.append(lathe([(0.001, w / 2 - 0.022), (0.030, w / 2 - 0.022), (0.036, w / 2 - 0.030), (0.075, w / 2 - 0.045), (0.080, w / 2 - 0.08)], 20, "rim"))
    ps.append(lathe([(0.001, 0.01), (r * 0.50, 0.01), (r * 0.50, -0.012), (0.001, -0.012)], n, "steel"))
    ps.append(lathe([(0.001, -0.03), (r * 0.6, -0.03)], n, "black"))
    for i in range(10): # five pairs of spokes
        a = math.tau * (i // 2) / 5 + (0.17 if i % 2 else -0.17); o = block((0.030, r * 0.56, 0.034), (w / 2 - 0.040, r * 0.345, 0), "rim", 0.008, (0, 0, 5), 1 if detail else 2); o.data.transform(Matrix.Rotation(a, 4, "X")); ps.append(o)
    ps.append(block((0.05, 0.10, 0.07), (0.0, 0.10, r * 0.40), "tail", 0.01, (0, 0, 0), 1))
    if detail == 0:
        for i in range(5): a = math.tau * i / 5; ps.append(lathe([(0.001, w / 2 - 0.028), (0.008, w / 2 - 0.028), (0.008, w / 2 - 0.05)], 8, "steel", Matrix.Translation((0, 0.052 * math.cos(a), 0.052 * math.sin(a)))))
    return ps

def car(name, c, detail):
    sub = [2, 1, 0][detail]; L = c["L"]; W = c["W"]; low = lower(c, [1, 0, 0][detail]); whole = copy(low); inner = shrink(low, 0.016); parts = []; r = c["r"]
    tree = BVHTree.FromPolygons([v.co[:] for v in low.data.vertices], [p.vertices[:] for p in low.data.polygons])
    # wheel arches
    for a in c["axles"]:
        for s in (-1, 1):
            t = lathe([(0.0001, 0), (r + 0.036, 0), (r + 0.036, 0.42), (0.0001, 0.42)], [40, 24, 16][detail], "black", Matrix.Translation((s * (W + 0.12) - (0.42 if s > 0 else 0), a, r))); cut(low, t); cut(inner, t); kill(t)
    # room inside
    g = c["cabin"]; hole = prism(rounded(-g["wb"] + 0.07, g["rb"] + 0.22, g["wb"] - 0.07, g["fb"] - 0.16, 0.08), "z", 0.33 if c["L"] < 4 else 0.55, 3.5, "inside")
    if detail < 2: cut(low, hole)
    kill(hole)
    # lamps, grilles and plates: openings filled with the same surface a little further in
    for pts, end, mat, mirror in c["faces"]:
        for s in ((1, -1) if mirror else (1,)):
            q = [(x * s, z) for x, z in pts]; t = prism(q, "y", end * (L - 0.45), end * (L + 0.3), "black")
            if detail < 2: cut(low, t)
            fill = copy(inner if detail < 2 else whole)
            if detail == 2:
                for v in fill.data.vertices: v.co += v.normal * 0.006
            fill.data.materials.clear(); fill.data.materials.append(M[mat]); cut(fill, t, "INTERSECT", True); fill.data.materials.clear(); fill.data.materials.append(M[mat])
            for p in fill.data.polygons: p.material_index = 0
            parts.append(fill); kill(t)
    # panel gaps: slits only as deep as the skin
    if detail == 0:
        for pts, axis in c["seams"]:
            for q in seam(pts):
                for s in ((-1, 1) if axis == "x" else (1,)):
                    t = prism(q, "x", s * W * 0.72, s * (W + 0.2), "black") if axis == "x" else prism(q, "z", 0.5, 2.6, "black")
                    k = copy(t); cut(k, inner); kill(t)
                    if len(k.data.polygons): cut(low, k)
                    kill(k)
    normals(low, whole); parts.append(low)
    cab = cabin(c, sub); cab, pane = split(cab); smooth(cab, 40); smooth(pane, 60); parts.append(cab)
    if detail < 2: # trim round the glass comes with the cabin; now handles, mirrors, wipers, lamps
        for y, z in c["handles"]:
            for s in (-1, 1): x = side_x(tree, y, z); parts.append(block((0.022, 0.17, 0.024), (s * (x + 0.012), y, z), c.get("handle", "paint"), 0.009)); parts.append(block((0.012, 0.11, 0.05), (s * (x - 0.002), y, z - 0.004), "black", 0.005))
        my, mz = c["mirror"]; mx = c["mx"]
        for s in (-1, 1):
            parts.append(block((0.19, 0.10, 0.125), (s * (mx + 0.10), my, mz), "paint", 0.045, (0, 0, s * 12), 3)); parts.append(block((0.15, 0.012, 0.095), (s * (mx + 0.10), my - 0.050, mz), "chrome", 0.005, (0, 0, s * 12))); parts.append(block((0.12, 0.045, 0.030), (s * (mx + 0.0), my + 0.01, mz - 0.055), "black", 0.012))
        parts.append(block((2 * W * 0.90, 2 * L * 0.52, 0.05), (0, 0, curve(c["under"], 0) + 0.02), "black", 0.01))
        for s in (-1, 1): parts.append(block((0.05, abs(c["axles"][0] - c["axles"][1]) - 2 * r - 0.22, 0.09), (s * (W * 0.955), sum(c["axles"]) / 2, curve(c["under"], 0) + 0.055), "black", 0.02))
        for s, x in ((1, 0.34), (-1, -0.28)): z = g["z"] + 0.05; parts.append(tube((x, g["fb"] - 0.02, z), (x - 0.50, g["fb"] - 0.13, z + 0.035), 0.008, "black", 5))
        # inside
        if c.get("seats", True):
            fz = 0.36 if L < 4 else 0.58; sy, sz = c["seat"]
            for x in (-0.38, 0.38):
                parts.append(block((0.50, 0.50, 0.17), (x, sy, sz), "inside", 0.05, (4, 0, 0), 3)); parts.append(block((0.48, 0.15, 0.60), (x, sy - 0.29, sz + 0.33), "inside", 0.06, (14, 0, 0), 3)); parts.append(block((0.26, 0.09, 0.17), (x, sy - 0.39, sz + 0.72), "inside", 0.04, (10, 0, 0), 3))
            if c["back"] is not None: parts.append(block((1.30, 0.50, 0.18), (0, c["back"], sz), "inside", 0.05, (4, 0, 0), 3)); parts.append(block((1.28, 0.14, 0.56), (0, c["back"] - 0.29, sz + 0.31), "inside", 0.06, (16, 0, 0), 3))
        dash = g["fb"] - 0.42; parts.append(block((2 * g["wb"] - 0.20, 0.46, 0.24), (0, dash + 0.02, g["z"] - 0.075), "inside", 0.07, (0, 0, 0), 3)); parts.append(block((0.30, 0.02, 0.14), (0.02, dash - 0.22, g["z"] - 0.01), "lens", 0.01, (-14, 0, 0)))
        hub = V((-0.38, dash - 0.30, g["z"] - 0.02)); m = Matrix.Translation(hub) @ Matrix.Rotation(math.radians(-90 - 24), 4, "X").to_3x3().to_4x4()
        ringp = [(0.175 + 0.014 * math.cos(math.tau * i / 8), 0.014 * math.sin(math.tau * i / 8)) for i in range(9)]; w = lathe(ringp, 28, "black"); w.data.transform(Matrix.Rotation(math.radians(-90), 4, "Z")); w.data.transform(Matrix.Translation(hub) @ Matrix.Rotation(math.radians(-24), 4, "X")); parts.append(w)
        parts.append(block((0.34, 0.02, 0.05), tuple(hub), "black", 0.008, (-24, 0, 0))); parts.append(tube(tuple(hub), (hub.x, dash + 0.1, hub.z - 0.12), 0.03, "black"))
        # what makes it look assembled: arch lips, bumpers, trim under the windows, gutters in the roof, lamps on the corners
        u = curve(c["under"], 0); bus = L > 4
        for a in c["axles"]: parts += lip(tree, a, r, W, c.get("arch", "paint"), detail)
        gl = [q for q in g["side"] if q[2] in ("glass", "pillar", "seal")]
        if not bus and gl:
            y0, y1 = gl[0][0], gl[-1][0]
            for s in (-1, 1):
                parts.append(block((0.020, y0 - y1, 0.018), (s * (g["wb"] + 0.010), (y0 + y1) / 2, g["z"] + 0.030), c.get("trim", "chrome"), 0.006, seg=1))
                parts.append(block((0.012, (g["fr"] - g["rr"]) * 0.94, 0.010), (s * g["wr"] * 0.955, (g["fr"] + g["rr"]) / 2, g["roof"] + g["crown"] * 0.45), "black", 0.003, seg=1))
            parts.append(block((0.030, 0.13, 0.055), (0, g["rr"] + 0.16, g["roof"] + g["crown"] + 0.035), "black", 0.012, (-16, 0, 0)))
            parts.append(block((0.34, 0.02, 0.022), (0, g["rr"] - 0.035, g["roof"] + 0.004), "tail", 0.006, seg=1))
            parts.append(block((1.3 * g["wb"], 0.10, 0.018), (0, g["fb"] - 0.005, g["z"] + 0.022), "black", 0.006, seg=1)) # cowl under the windscreen
        for end, z, h, mat in c.get("strips", []): parts += across(tree, z, h, end, W * 0.80, mat)
        for z, h, y0, y1, mat in c.get("rubs", []): parts += along(tree, z, h, y0, y1, mat)
        for y, z, mat in c.get("marks", []):
            x = side_x(tree, y, z)
            for s in (-1, 1): parts.append(block((0.016, 0.10, 0.030), (s * (x + 0.002), y, z), mat, 0.005, seg=1))
        for s, z in c.get("badge", []): y = front_y(tree, 0, z, s); parts.append(block((0.13, 0.016, 0.050), (0, y + s * 0.008, z), "chrome", 0.007))
        # number plates and badge
        for s, z in ((1, c["plates"][0]), (-1, c["plates"][1])): y = front_y(tree, 0.0, z, s); parts.append(block((0.34, 0.014, 0.17), (0, y + s * 0.010, z), "plate", 0.008)); parts.append(block((0.36, 0.010, 0.19), (0, y + s * 0.004, z), "black", 0.008))
        for f in c.get("extra", []): parts += f(tree, detail)
    fixr = c["wheel_w"]
    wh = [o for o in wheel(detail, r, fixr) if o]
    for o in parts:
        if o not in (low, cab): smooth(o)
    for o in wh: smooth(o)
    kill(whole, inner); return join(f"{name}_L{detail}", parts), join(f"{name}_glass_L{detail}", [pane]), join(f"{name}_wheel_L{detail}", wh)

def across(tree, z, h, end, half, mat, out=0.010, deep=0.03, n=10): # a strip round the nose or the tail
    ps = []; pts = [(x, front_y(tree, x, z, end)) for x in (lerp(-half, half, i / n) for i in range(n + 1))]
    for (a, b), (c_, d) in zip(pts, pts[1:]):
        m = math.degrees(math.atan2(d - b, c_ - a)); l = math.hypot(c_ - a, d - b); ps.append(block((l + 0.004, deep, h), ((a + c_) / 2, (b + d) / 2 + end * (out - deep / 2), z), mat, 0.005, (0, 0, m), 1))
    return ps
def along(tree, z, h, y0, y1, mat, out=0.006, deep=0.02, n=8): # a strip down both sides
    ps = []; pts = [(y, side_x(tree, y, z)) for y in (lerp(y0, y1, i / n) for i in range(n + 1))]
    for (a, b), (c_, d) in zip(pts, pts[1:]):
        for s in (-1, 1): ps.append(block((deep, math.hypot(c_ - a, d - b) + 0.004, h), (s * ((b + d) / 2 + out - deep / 2), (a + c_) / 2, z), mat, 0.004, (0, 0, -s * math.degrees(math.atan2(d - b, c_ - a))), 1))
    return ps
def lip(tree, y, r, W, mat, detail): # the rolled edge round a wheel
    vs = []; fs = []; n = [30, 16, 8][detail]; prof = ((-0.004, -0.05), (-0.004, 0.010), (0.010, 0.016), (0.026, 0.010), (0.040, -0.006))
    for i in range(n + 1):
        a = math.radians(lerp(-12, 192, i / n)); cy, cz = math.cos(a), math.sin(a); x = side_x(tree, y + cy * (r + 0.05), max(r + cz * (r + 0.05), 0.24))
        x = x if x > W * 0.8 else W * 0.95
        for dr, dx in prof: vs.append((x + dx, y + cy * (r + 0.036 + dr), r + cz * (r + 0.036 + dr)))
    k = len(prof)
    for i in range(n):
        for j in range(k - 1): a = i * k + j; fs.append((a, a + 1, a + k + 1, a + k))
    o = mesh("lip", vs, fs, [mat], [0] * len(fs)); q = copy(o); q.data.transform(Matrix.Scale(-1, 4, (1, 0, 0))); q.data.flip_normals(); return [o, q]

def join(name, objs):
    for o in objs: # material number into the vertex colour, so a whole car is one surface
        me = o.data; at = me.color_attributes.new("Color", "FLOAT_COLOR", "CORNER"); ids = [MATS.index(m.name) for m in me.materials]
        for p in me.polygons:
            for li in p.loop_indices: at.data[li].color = (0, ids[p.material_index] / 16.0, 0, 1)
        me.color_attributes.active_color = at
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs: o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    if len(objs) > 1: bpy.ops.object.join()
    o = objs[0]; o.name = o.data.name = name; return o

def bars(z0, z1, n, half, end, mat="black"): # grille slats
    def f(tree, detail):
        out = []
        for i in range(n):
            z = lerp(z0, z1, (i + 0.5) / n); y = front_y(tree, 0, z, end)
            out.append(block((2 * half, 0.03, (z1 - z0) / n * 0.38), (0, y - end * 0.012, z), mat, 0.004, seg=1))
        return out
    return f
def rails(y0, y1, x, z):
    def f(tree, detail): return [tube((s * x, y0, z), (s * x, y1, z), 0.016, "black") for s in (-1, 1)] + [block((0.03, 0.07, 0.05), (s * x, y, z - 0.025), "black", 0.008) for s in (-1, 1) for y in (y0 + 0.05, y1 - 0.05)]
    return f
def pipes(y, z, xs):
    def f(tree, detail): return [lathe([(0.030, 0), (0.036, 0), (0.036, 0.12), (0.028, 0.12), (0.028, 0.02)], 16, "chrome", Matrix.Translation((x, y + 0.12, z)) @ Matrix.Rotation(math.radians(-90), 4, "Z")) for x in xs]
    return f

def cargo(tree, d): # the box, its frame, the shutter at the back, lamps on the corners
    y0, y1, z0, z1, w = -2.98, 0.78, 1.02, 3.02, 1.07; cy, cz = (y0 + y1) / 2, (z0 + z1) / 2; out = [block((2 * w, y1 - y0, z1 - z0), (0, cy, cz), "paint", 0.02, seg=1)]
    for s in (-1, 1):
        for y in (y0, y1): out.append(block((0.07, 0.07, z1 - z0 + 0.02), (s * (w - 0.02), y + (0.02 if y < 0 else -0.02), cz), "chrome", 0.015, seg=1))
        for z in (z0, z1): out.append(block((0.06, y1 - y0, 0.07), (s * (w - 0.015), cy, z), "chrome", 0.015, seg=1))
        for y in (y0 + 0.2, y1 - 0.2): out.append(block((0.02, 0.10, 0.035), (s * (w + 0.012), y, z1 - 0.10), "amber" if y > 0 else "tail", 0.006, seg=1))
        out.append(block((0.30, 0.03, 0.05), (s * 0.7, y0 - 0.012, z1 - 0.06), "tail", 0.008, seg=1))
    for i in range(9): z = lerp(z0 + 0.12, z1 - 0.22, i / 8); out.append(block((2 * w - 0.22, 0.03, 0.195), (0, y0 - 0.012, z), "plate", 0.012, seg=1))
    out.append(block((0.16, 0.04, 0.05), (0, y0 - 0.04, z0 + 0.16), "steel", 0.01)); out.append(block((1.7, 0.30, 0.05), (0, y0 - 0.10, 0.50), "steel", 0.01)); return out

CARS = {
 "sedan": {"L": 2.36, "W": 0.93, "r": 0.335, "wheel_w": 0.225, "axles": (1.42, -1.38), "flare": 0.018, "nose": 0.5,
  "under": [(-2.36, 0.34), (-1.9, 0.24), (0, 0.20), (1.9, 0.20), (2.36, 0.24)],
  "deck": [(-2.36, 0.90), (-2.25, 0.985), (-1.6, 0.985), (-1.0, 0.95), (0.8, 0.94), (1.1, 0.925), (1.7, 0.86), (2.1, 0.78), (2.27, 0.71), (2.36, 0.64)],
  "drop": [(-2.36, 0.05), (-1.6, 0.055), (0, 0.03), (1.2, 0.05), (2.0, 0.055), (2.36, 0.04)],
  "cabin": {"wb": 0.805, "wr": 0.585, "z": 0.915, "roof": 1.435, "crown": 0.03, "fb": 1.16, "fr": 0.30, "rb": -1.86, "rr": -1.02, "bulge": 0.030, "bow": 0.13,
   "side": [(0.86, 0.10, "paint"), (0.74, 0.05, "seal"), (0.68, 0.02, "glass"), (0.10, -0.16, "glass"), (-0.27, -0.29, "pillar"), (-0.39, -0.39, "glass"), (-0.90, -0.70, "glass"), (-1.17, -0.84, "seal"), (-1.22, -0.87, "paint"), (-1.62, -0.98, "paint")]},
  "faces": [([(0.50, 0.585), (0.86, 0.615), (0.88, 0.700), (0.80, 0.715), (0.50, 0.660)], 1, "lens", True), (rounded(-0.44, 0.515, 0.44, 0.655, 0.03), 1, "black", False), (rounded(-0.62, 0.275, 0.62, 0.375, 0.03), 1, "black", False),
   ([(0.46, 0.745), (0.90, 0.755), (0.90, 0.865), (0.60, 0.850), (0.46, 0.815)], -1, "tail", True), (rounded(-0.44, 0.768, 0.44, 0.792, 0.008), -1, "tail", False), (rounded(-0.60, 0.36, 0.60, 0.42, 0.02), -1, "black", False)],
  "seams": [([(0.90, 0.90), (0.93, 0.62), (0.88, 0.32)], "x"), ([(-0.33, 0.92), (-0.33, 0.32)], "x"), ([(-1.30, 0.92), (-1.20, 0.72), (-0.98, 0.52), (-0.94, 0.32)], "x"), ([(0.88, 0.305), (-0.94, 0.305)], "x"), ([(-0.76, 1.12), (-0.79, 2.02), (-0.62, 2.20), (0.62, 2.20), (0.79, 2.02), (0.76, 1.12)], "z"), ([(-0.70, -1.80), (-0.74, -2.6)], "z"), ([(0.70, -1.80), (0.74, -2.6)], "z")],
  "strips": [(1, 0.44, 0.030, "black"), (1, 0.225, 0.045, "black"), (1, 0.676, 0.014, "chrome"), (-1, 0.50, 0.050, "black"), (-1, 0.29, 0.050, "black")], "rubs": [(0.50, 0.050, 0.93, -0.92, "black")], "marks": [(1.98, 0.56, "amber"), (-1.98, 0.60, "tail")], "badge": [(-1, 0.875)],
  "handles": [(-0.16, 0.795), (-1.10, 0.805)], "mirror": (0.70, 1.00), "mx": 0.80, "seat": (0.08, 0.47), "back": -0.86, "plates": (0.445, 0.62), "extra": [bars(0.52, 0.65, 5, 0.43, 1, "chrome"), pipes(-2.36, 0.32, (-0.52, 0.52))]},
 "suv": {"L": 2.38, "W": 0.98, "r": 0.385, "wheel_w": 0.25, "axles": (1.45, -1.42), "flare": 0.028, "nose": 0.3,
  "under": [(-2.38, 0.42), (-1.9, 0.33), (0, 0.30), (1.9, 0.31), (2.38, 0.36)],
  "deck": [(-2.38, 0.98), (-2.28, 1.08), (-1.0, 1.10), (0.8, 1.10), (1.15, 1.09), (1.8, 1.05), (2.18, 0.99), (2.30, 0.92), (2.38, 0.83)],
  "drop": [(-2.38, 0.04), (0, 0.03), (1.2, 0.045), (2.38, 0.04)],
  "cabin": {"wb": 0.865, "wr": 0.700, "z": 1.075, "roof": 1.70, "crown": 0.035, "fb": 1.20, "fr": 0.52, "rb": -2.27, "rr": -1.98, "bulge": 0.022, "bow": 0.12,
   "side": [(0.92, 0.36, "paint"), (0.80, 0.30, "seal"), (0.74, 0.27, "glass"), (0.20, 0.0, "glass"), (-0.22, -0.24, "pillar"), (-0.34, -0.34, "glass"), (-0.95, -0.92, "glass"), (-1.18, -1.14, "pillar"), (-1.32, -1.28, "glass"), (-1.95, -1.72, "seal"), (-2.00, -1.76, "paint"), (-2.16, -1.90, "paint")]},
  "faces": [([(0.56, 0.80), (0.90, 0.83), (0.91, 0.93), (0.56, 0.895)], 1, "lens", True), (rounded(-0.50, 0.70, 0.50, 0.895, 0.03), 1, "black", False), (rounded(-0.70, 0.42, 0.70, 0.55, 0.03), 1, "black", False), ([(0.74, 0.48), (0.86, 0.50), (0.86, 0.60), (0.74, 0.58)], 1, "amber", True),
   ([(0.70, 0.72), (0.93, 0.74), (0.93, 1.03), (0.78, 1.03), (0.70, 0.90)], -1, "tail", True), (rounded(-0.72, 0.42, 0.72, 0.56, 0.03), -1, "black", False)],
  "seams": [([(0.95, 1.06), (0.98, 0.74), (0.92, 0.42)], "x"), ([(-0.28, 1.08), (-0.28, 0.42)], "x"), ([(-1.25, 1.08), (-1.22, 0.92), (-0.98, 0.66), (-0.94, 0.42)], "x"), ([(0.92, 0.41), (-0.94, 0.41)], "x"), ([(-0.80, 1.16), (-0.83, 2.05), (-0.70, 2.24), (0.70, 2.24), (0.83, 2.05), (0.80, 1.16)], "z")],
  "arch": "black", "strips": [(1, 0.62, 0.030, "black"), (1, 0.375, 0.060, "black"), (-1, 0.62, 0.060, "black"), (-1, 0.40, 0.070, "black")], "rubs": [(0.50, 0.11, 0.98, -0.95, "black")], "marks": [(2.02, 0.76, "amber"), (-2.02, 0.80, "tail")], "badge": [(-1, 0.96)],
  "handles": [(-0.12, 0.945), (-1.05, 0.955)], "mirror": (0.76, 1.19), "mx": 0.86, "seat": (0.12, 0.62), "back": -0.80, "plates": (0.60, 0.80), "extra": [bars(0.71, 0.885, 4, 0.49, 1, "chrome"), rails(-1.7, 0.25, 0.60, 1.775), pipes(-2.37, 0.38, (0.55,))]},
 "coupe": {"L": 2.22, "W": 0.94, "r": 0.345, "wheel_w": 0.265, "axles": (1.32, -1.28), "flare": 0.036, "nose": 0.5,
  "under": [(-2.22, 0.30), (-1.8, 0.19), (0, 0.15), (1.8, 0.15), (2.22, 0.19)],
  "deck": [(-2.22, 0.84), (-2.10, 0.93), (-1.5, 0.925), (-0.8, 0.89), (0.6, 0.86), (1.0, 0.84), (1.35, 0.81), (1.75, 0.71), (2.05, 0.60), (2.22, 0.48)],
  "drop": [(-2.22, 0.05), (-1.3, 0.03), (0, 0.03), (1.32, 0.012), (1.8, 0.02), (2.22, 0.03)],
  "cabin": {"wb": 0.775, "wr": 0.530, "z": 0.845, "roof": 1.245, "crown": 0.028, "fb": 1.02, "fr": 0.10, "rb": -1.72, "rr": -0.62, "bulge": 0.035, "bow": 0.16,
   "side": [(0.68, -0.08, "paint"), (0.56, -0.12, "seal"), (0.50, -0.14, "glass"), (0.0, -0.26, "glass"), (-0.42, -0.40, "seal"), (-0.47, -0.42, "pillar"), (-0.56, -0.45, "glass"), (-0.86, -0.53, "seal"), (-0.91, -0.545, "paint"), (-1.40, -0.60, "paint")]},
  "faces": [([(0.46, 0.500), (0.84, 0.580), (0.86, 0.625), (0.76, 0.622), (0.46, 0.530)], 1, "lens", True), (rounded(-0.70, 0.22, 0.70, 0.36, 0.05), 1, "black", False),
   (rounded(-0.84, 0.735, 0.84, 0.775, 0.015), -1, "tail", False), (rounded(-0.60, 0.29, 0.60, 0.42, 0.03), -1, "black", False)],
  "seams": [([(0.72, 0.83), (0.76, 0.55), (0.70, 0.27)], "x"), ([(-0.62, 0.86), (-0.62, 0.55), (-0.72, 0.27)], "x"), ([(0.70, 0.255), (-0.72, 0.255)], "x"), ([(-0.66, 1.05), (-0.62, 1.95), (0.62, 1.95), (0.66, 1.05)], "z"), ([(-0.70, -1.66), (-0.74, -2.6)], "z"), ([(0.70, -1.66), (0.74, -2.6)], "z")],
  "trim": "black", "strips": [(1, 0.185, 0.030, "black"), (-1, 0.24, 0.060, "black")], "marks": [(1.90, 0.44, "amber"), (-1.90, 0.52, "tail")], "badge": [(-1, 0.68)],
  "handles": [(-0.44, 0.735)], "handle": "black", "mirror": (0.50, 0.93), "mx": 0.78, "seat": (-0.10, 0.27), "back": None, "plates": (0.415, 0.58), "extra": [bars(0.225, 0.355, 3, 0.68, 1), pipes(-2.24, 0.27, (-0.30, -0.20, 0.20, 0.30)),
   lambda tree, d: [block((1.62, 0.24, 0.026), (0, -2.02, 1.075), "paint", 0.010, (-7, 0, 0)), block((0.03, 0.14, 0.15), (-0.62, -2.0, 0.995), "black", 0.008), block((0.03, 0.14, 0.15), (0.62, -2.0, 0.995), "black", 0.008)]]},
 "van": {"L": 2.62, "W": 1.00, "r": 0.365, "wheel_w": 0.235, "axles": (1.66, -1.54), "flare": 0.012, "nose": 0.3,
  "under": [(-2.62, 0.36), (0, 0.28), (2.0, 0.28), (2.62, 0.32)],
  "deck": [(-2.62, 1.05), (-2.55, 1.12), (0, 1.12), (1.75, 1.12), (2.1, 1.05), (2.45, 0.93), (2.55, 0.86), (2.62, 0.76)],
  "drop": [(-2.62, 0.03), (0, 0.03), (1.75, 0.04), (2.62, 0.04)],
  "cabin": {"wb": 0.945, "wr": 0.860, "z": 1.09, "roof": 2.02, "crown": 0.03, "fb": 1.98, "fr": 0.92, "rb": -2.56, "rr": -2.50, "bulge": 0.010, "bow": 0.14, "rear": True,
   "side": [(1.66, 0.76, "paint"), (1.50, 0.72, "seal"), (1.44, 0.69, "glass"), (0.95, 0.55, "glass"), (0.42, 0.40, "seal"), (0.36, 0.34, "paint"), (0.0, 0.0, "blank"), (-1.2, -1.2, "blank"), (-2.35, -2.32, "paint"), (-2.46, -2.40, "paint")]},
  "faces": [([(0.58, 0.70), (0.90, 0.74), (0.90, 0.88), (0.66, 0.86)], 1, "lens", True), (rounded(-0.52, 0.66, 0.52, 0.80, 0.03), 1, "black", False), (rounded(-0.76, 0.36, 0.76, 0.52, 0.03), 1, "black", False),
   ([(0.84, 0.66), (0.95, 0.66), (0.95, 1.06), (0.84, 1.06)], -1, "tail", True), (rounded(-0.80, 0.38, 0.80, 0.52, 0.03), -1, "black", False)],
  "seams": [([(1.42, 1.09), (1.36, 0.80), (1.22, 0.62), (1.20, 0.38)], "x"), ([(0.40, 1.10), (0.40, 0.38)], "x"), ([(1.20, 0.37), (0.40, 0.37)], "x"), ([(-0.95, 1.10), (-0.95, 0.38)], "x"), ([(0.32, 1.10), (0.32, 0.38)], "x")],
  "arch": "black", "trim": "black", "strips": [(1, 0.56, 0.060, "black"), (1, 0.33, 0.060, "black"), (-1, 0.55, 0.080, "black"), (-1, 0.36, 0.060, "black")], "rubs": [(0.56, 0.085, 1.16, -1.08, "black")], "marks": [(2.25, 0.66, "amber"), (-2.30, 0.66, "tail")],
  "handles": [(0.54, 0.95), (0.18, 0.95)], "handle": "black", "mirror": (1.42, 1.26), "mx": 0.96, "seat": (0.80, 0.68), "back": None, "plates": (0.585, 0.74), "extra": [bars(0.665, 0.795, 3, 0.51, 1, "chrome")]},
 "truck": {"L": 2.95, "W": 1.04, "r": 0.41, "wheel_w": 0.235, "axles": (2.02, -1.72), "flare": 0.006, "nose": 0.3,
  "under": [(-2.95, 0.52), (0, 0.44), (2.3, 0.42), (2.95, 0.44)],
  "deck": [(-2.95, 1.02), (0.6, 1.04), (0.8, 1.24), (2.20, 1.24), (2.55, 1.18), (2.80, 1.10), (2.90, 1.02), (2.95, 0.92)],
  "drop": [(-2.95, 0.03), (0, 0.03), (2.1, 0.04), (2.95, 0.04)],
  "cabin": {"wb": 0.955, "wr": 0.850, "z": 1.21, "roof": 2.12, "crown": 0.03, "fb": 2.42, "fr": 1.62, "rb": 0.86, "rr": 0.92, "bulge": 0.010, "bow": 0.14, "rear": False,
   "side": [(2.12, 1.48, "paint"), (1.98, 1.44, "seal"), (1.92, 1.42, "glass"), (1.60, 1.34, "glass"), (1.24, 1.18, "seal"), (1.18, 1.14, "paint"), (1.10, 1.08, "blank"), (1.00, 1.02, "blank")]},
  "faces": [([(0.60, 0.82), (0.92, 0.84), (0.92, 1.00), (0.68, 0.99)], 1, "lens", True), (rounded(-0.54, 0.76, 0.54, 0.98, 0.03), 1, "black", False), (rounded(-0.80, 0.48, 0.80, 0.62, 0.03), 1, "black", False),
   ([(0.74, 0.62), (0.92, 0.62), (0.92, 0.76), (0.74, 0.76)], -1, "tail", True)],
  "seams": [([(1.94, 1.20), (1.90, 0.92), (1.62, 0.76), (1.56, 0.56)], "x"), ([(1.16, 1.20), (1.16, 0.56)], "x"), ([(1.56, 0.55), (1.16, 0.55)], "x")],
  "arch": "black", "trim": "black", "strips": [(1, 0.68, 0.10, "black"), (1, 0.47, 0.07, "black"), (-1, 0.54, 0.09, "black")], "marks": [(2.55, 0.80, "amber")],
  "handles": [(1.30, 1.06)], "handle": "black", "mirror": (1.98, 1.46), "mx": 0.98, "seat": (1.28, 0.78), "back": None, "plates": (0.70, 0.68), "extra": [bars(0.77, 0.97, 4, 0.53, 1, "chrome"), cargo]},
 "bus": {"L": 4.85, "W": 1.24, "r": 0.48, "wheel_w": 0.30, "axles": (3.05, -2.95), "flare": 0.0, "nose": 0.2,
  "under": [(-4.85, 0.36), (0, 0.30), (4.85, 0.34)], "deck": [(-4.85, 1.24), (-4.75, 1.30), (4.75, 1.30), (4.85, 1.24)], "drop": [(-4.85, 0.02), (4.85, 0.02)],
  "cabin": {"wb": 1.185, "wr": 1.135, "z": 1.27, "roof": 2.88, "crown": 0.04, "fb": 4.80, "fr": 4.62, "rb": -4.80, "rr": -4.74, "bulge": 0.006, "bow": 0.16,
   "side": [(4.55, 4.40, "paint"), (4.42, 4.28, "seal"), (4.36, 4.22, "glass"), (3.6, 3.6, "seal"), (3.5, 3.5, "glass"), (2.2, 2.2, "seal"), (2.1, 2.1, "glass"), (0.8, 0.8, "seal"), (0.7, 0.7, "glass"), (-0.6, -0.6, "seal"), (-0.7, -0.7, "glass"), (-2.0, -2.0, "seal"), (-2.1, -2.1, "glass"), (-3.4, -3.4, "seal"), (-3.5, -3.5, "glass"), (-4.3, -4.3, "seal"), (-4.4, -4.4, "paint"), (-4.66, -4.62, "paint")]},
  "faces": [([(0.70, 0.62), (1.08, 0.66), (1.08, 0.82), (0.70, 0.80)], 1, "lens", True), (rounded(-0.60, 0.56, 0.60, 0.70, 0.03), 1, "black", False), ([(0.90, 0.70), (1.10, 0.70), (1.10, 1.10), (0.90, 1.10)], -1, "tail", True), (rounded(-0.72, 0.60, 0.72, 1.10, 0.04), -1, "black", False)],
  "seams": [([(4.30, 1.28), (4.30, 0.42)], "x"), ([(3.62, 1.28), (3.62, 0.42)], "x"), ([(-0.60, 1.28), (-0.60, 0.42)], "x"), ([(-1.90, 1.28), (-1.90, 0.42)], "x"), ([(1.8, 0.62), (-1.8, 0.62)], "x")],
  "handles": [], "mirror": (4.72, 2.15), "mx": 1.20, "seat": (3.75, 0.95), "back": None, "plates": (0.47, 0.50), "extra": [bars(0.62, 1.08, 7, 0.70, -1), lambda tree, d: [block((0.44, 0.44, 0.10), (x, 2.4 - i * 0.95, 1.02), "inside", 0.03, seg=1) for i in range(7) for x in (-0.9, 0.9)] + [block((0.44, 0.08, 0.60), (x, 2.18 - i * 0.95, 1.34), "inside", 0.03, seg=1) for i in range(7) for x in (-0.9, 0.9)] + [tube((x, 2.6 - i * 1.9, 0.6), (x, 2.6 - i * 1.9, 2.85), 0.018, "amber") for i in range(4) for x in (-0.55, 0.55)]]}}
done = []
for name, c in CARS.items():
    if ONLY and name not in ONLY.split(","): continue
    for d in ((0,) if "render" in sys.argv else (0, 1, 2)):
        for o in car(name, c, d):
            o.data.calc_loop_triangles(); done.append((o, name)); print("CAR", o.name, len(o.data.loop_triangles), "triangles", [round(v, 2) for v in o.dimensions], flush=True)
if "render" in sys.argv:
    i = 0; names = [n for n in CARS if not ONLY or n in ONLY.split(",")]
    for o, n in done:
        x = names.index(n) * 3.4
        if "wheel" in o.name:
            c = CARS[n]
            for a in c["axles"]:
                for s in (-1, 1): q = copy(o); q.location = (x + s * (c["W"] - c["wheel_w"] / 2 - 0.02), a, c["r"]); q.rotation_euler = (0.3, 0, 0 if s > 0 else math.pi)
            kill(o)
        else: o.location.x = x
    bpy.ops.mesh.primitive_plane_add(size=200); bpy.context.object.data.materials.append(M["steel"])
    w = bpy.data.worlds.new("w"); sc.world = w; w.use_nodes = True; e = w.node_tree.nodes.new("ShaderNodeTexEnvironment"); e.image = bpy.data.images.load(os.path.abspath("assets/hdri/cloudy_vondelpark.hdr")); w.node_tree.links.new(e.outputs[0], w.node_tree.nodes["Background"].inputs[0])
    sun = bpy.data.lights.new("s", "SUN"); sun.energy = 3; so = bpy.data.objects.new("s", sun); so.rotation_euler = (0.8, 0.3, 0); sc.collection.objects.link(so)
    cam = bpy.data.objects.new("c", bpy.data.cameras.new("c")); sc.collection.objects.link(cam); sc.camera = cam
    sc.render.engine = "CYCLES"; sc.cycles.samples = 40; sc.cycles.use_denoising = True; sc.render.resolution_x, sc.render.resolution_y = 1500, 720
    try: bpy.context.preferences.addons["cycles"].preferences.compute_device_type = "METAL"; bpy.context.preferences.addons["cycles"].preferences.get_devices(); [setattr(d, "use", True) for d in bpy.context.preferences.addons["cycles"].preferences.devices]; sc.cycles.device = "GPU"
    except Exception as ex: print(ex)
    mid = (len(names) - 1) * 1.7
    for tag, at, lens in (("front", V((mid + 5 + mid, 8 + mid, 2.4)), 50), ("side", V((mid + 9.5, 0.5, 1.6)), 60), ("rear", V((mid - 5 - mid, -8 - mid, 2.6)), 50)):
        cam.location = at; cam.rotation_euler = (V((mid, 0, 0.7)) - at).to_track_quat("-Z", "Y").to_euler(); cam.data.lens = lens; sc.render.filepath = f"{OUT}/car_{tag}.png"; bpy.ops.render.render(write_still=True)
else:
    bpy.ops.object.select_all(action="DESELECT")
    for o, _ in done: o.select_set(True)
    bpy.ops.export_scene.gltf(filepath=f"{OUT}/cars.glb", use_selection=True, export_format="GLB", export_materials="PLACEHOLDER", export_vertex_color="ACTIVE", export_yup=True, export_apply=False)
