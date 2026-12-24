# Longshore: original Slack Tide robot, a dock-labour machine turned mercenary.
# Every part is rigid and hangs off a named joint, so the game can pose it. Blender: Z up, faces -Y; its right is -X.
import bpy, bmesh, math, sys, os
from mathutils import Vector as V, Matrix
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
bpy.ops.wm.read_factory_settings(use_empty=True)
from surfaces import *
OUT = sys.argv[sys.argv.index("--") + 1]
QUICK = "quick" in sys.argv
sc = bpy.context.scene
PAINT = material("paint", (0.30, 0.315, 0.295), 0.50, 0.0, wear=(0.10, 0.10, 0.105), bump=0.08, grit=0.6)
SULPH = material("sulphur", (0.50, 0.33, 0.025), 0.50, wear=(0.09, 0.09, 0.09), bump=0.08, grit=0.5)
GRAPH = material("graphite", (0.040, 0.043, 0.048), 0.48, 0.35, wear=(0.30, 0.29, 0.28), bump=0.1)
STEEL = material("steel", (0.22, 0.22, 0.225), 0.34, 1.0, wear=(0.55, 0.53, 0.50), bump=0.05)
CHROME = material("chrome", (0.55, 0.55, 0.56), 0.14, 1.0, bump=0.0)
RUBBER = material("rubber", (0.018, 0.018, 0.020), 0.66)
GLASS = material("glass", (0.008, 0.010, 0.014), 0.06)
MARK = material("marking", (0.035, 0.037, 0.04), 0.6)
WHITE = material("stencil", (0.55, 0.55, 0.52), 0.6)
RED = material("wire_red", (0.30, 0.03, 0.02), 0.5)
AMBER = emit("amber", (1.0, 0.33, 0.04), 6.0)

# ---------- joints (rest pose: standing, arms down) ----------
HIP, KNEE, ANK, SH, EL, WR = 1.06, 0.60, 0.135, 1.585, 1.275, 0.965
HX, SX = 0.135, 0.325
J = {"root": (None, V((0, 0, 0))), "pelvis": ("root", V((0, 0, HIP))), "chest": ("pelvis", V((0, 0.02, 1.20))), "head": ("chest", V((0, -0.01, 1.765)))}
for s, n in ((1, "l"), (-1, "r")):
    J["thigh_" + n] = ("pelvis", V((HX * s, 0, HIP))); J["shin_" + n] = ("thigh_" + n, V((HX * s, 0, KNEE))); J["foot_" + n] = ("shin_" + n, V((HX * s, 0, ANK)))
    J["arm_" + n] = ("chest", V((SX * s, 0.01, SH))); J["fore_" + n] = ("arm_" + n, V((SX * s, 0.01, EL))); J["hand_" + n] = ("fore_" + n, V((SX * s, 0.01, WR)))
J["gun"] = ("root", V((0, 0, 0)))
parts = {k: [] for k in J}

# ---------- builders ----------
def obj(name, bm):
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces); me = bpy.data.meshes.new(name); bm.to_mesh(me); bm.free()
    o = bpy.data.objects.new(name, me); sc.collection.objects.link(o); return o
def add(j, o, mat, bevel=0.004, seg=2, cuts=(), smooth=True):
    o.data.materials.append(mat); o.data.materials.append(mat)
    if cuts:
        for c in cuts:
            c.hide_render = True
            m = o.modifiers.new("cut", "BOOLEAN"); m.object = c; m.operation = "DIFFERENCE"; m.solver = "EXACT"
    if bevel:
        m = o.modifiers.new("bev", "BEVEL"); m.width = bevel * 0.62; m.segments = seg; m.limit_method = "ANGLE"; m.angle_limit = math.radians(28); m.material = 1; m.harden_normals = True; m.use_clamp_overlap = True
    if smooth:
        for p in o.data.polygons: p.use_smooth = True
    parts[j].append(o); return o
AX = {"side": lambda a, b, d: V((d, a, b)), "front": lambda a, b, d: V((a, d, b)), "top": lambda a, b, d: V((a, b, d))}
def prism(plane, pts, d0, d1, grow=0.0):
    bm = bmesh.new(); f = AX[plane]; cx = sum(p[0] for p in pts) / len(pts); cy = sum(p[1] for p in pts) / len(pts)
    A = [bm.verts.new(f(a, b, d0)) for a, b in pts]; B = [bm.verts.new(f(cx + (a - cx) * (1 - grow), cy + (b - cy) * (1 - grow), d1)) for a, b in pts]
    n = len(pts); bm.faces.new(A); bm.faces.new(B[::-1])
    for i in range(n): bm.faces.new((A[i], A[(i + 1) % n], B[(i + 1) % n], B[i]))
    return obj("prism", bm)
def loft(rings):
    bm = bmesh.new(); R = [[bm.verts.new(p) for p in r] for r in rings]; n = len(R[0])
    for A, B in zip(R, R[1:]):
        for i in range(n): bm.faces.new((A[i], A[(i + 1) % n], B[(i + 1) % n], B[i]))
    bm.faces.new(R[0]); bm.faces.new(R[-1][::-1]); return obj("loft", bm)
def octo(cx, z, hw, yf, yb, c, tilt=0.0): # eight-sided ring, tilt lifts the front edge
    p = [(-hw + c, yf), (hw - c, yf), (hw, yf + c), (hw, yb - c), (hw - c, yb), (-hw + c, yb), (-hw, yb - c), (-hw, yf + c)]
    return [V((cx + x, y, z - tilt * (y - yf) / max(1e-6, yb - yf))) for x, y in p]
def boxo(size, at, rot=None):
    bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1); bmesh.ops.scale(bm, vec=size, verts=bm.verts)
    if rot: bmesh.ops.transform(bm, matrix=Matrix.Rotation(math.radians(rot[1]), 4, rot[0]), verts=bm.verts)
    bmesh.ops.translate(bm, vec=at, verts=bm.verts); return obj("box", bm)
def box(j, size, at, mat, bevel=0.004, rot=None, cuts=()): return add(j, boxo(size, at, rot), mat, bevel, cuts=cuts)
def rodo(a, b, r1, r2=None, n=28):
    a, b = V(a), V(b); d = b - a; bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, segments=n, radius1=r1, radius2=r1 if r2 is None else r2, depth=d.length)
    bmesh.ops.transform(bm, matrix=Matrix.Translation((a + b) / 2) @ d.to_track_quat("Z", "Y").to_matrix().to_4x4(), verts=bm.verts); return obj("rod", bm)
def rod(j, a, b, r, mat, r2=None, bevel=0.002, n=28, cuts=()): return add(j, rodo(a, b, r, r2, n), mat, bevel, cuts=cuts)
def bolt(j, at, nrm, r=0.0065, mat=None):
    at, nrm = V(at), V(nrm).normalized(); rod(j, at - nrm * 0.003, at + nrm * 0.0035, r, mat or STEEL, bevel=0.0012, n=6)
def cable(j, pts, r, mat):
    c = bpy.data.curves.new("cable", "CURVE"); c.dimensions = "3D"; c.bevel_depth = r; c.bevel_resolution = 3; c.resolution_u = 8
    s = c.splines.new("BEZIER"); s.bezier_points.add(len(pts) - 1)
    for p, q in zip(s.bezier_points, pts): p.co = q; p.handle_left_type = p.handle_right_type = "AUTO"
    o = bpy.data.objects.new("cable", c); sc.collection.objects.link(o); c.materials.append(mat); parts[j].append(o)
def ram(j, a, b, r, t=0.52): # hydraulic cylinder: body, polished rod, end eyes
    a, b = V(a), V(b); m = a.lerp(b, t); u = (b - a).normalized()
    rod(j, a, m, r, GRAPH); rod(j, m - u * 0.012, m + u * 0.004, r * 1.18, STEEL, bevel=0.0015); rod(j, m, b, r * 0.52, CHROME, bevel=0.0)
    for q in (a, b): rod(j, q - V((r * 1.0, 0, 0)), q + V((r * 1.0, 0, 0)), r * 1.05, STEEL)
def hub(j, at, ax, r, w, face=1): # rotary joint with bolted cap
    at, ax = V(at), V(ax); rod(j, at - ax * w / 2, at + ax * w / 2, r, GRAPH, bevel=0.004, n=40)
    q = at + ax * (w / 2) * face; rod(j, q - ax * 0.004 * face, q + ax * 0.007 * face, r * 0.80, STEEL, bevel=0.002, n=40); rod(j, q, q + ax * 0.012 * face, r * 0.42, GRAPH, bevel=0.002, n=6)
    u = ax.orthogonal().normalized(); w_ = ax.cross(u)
    for i in range(8): t = i * math.tau / 8 + 0.2; bolt(j, q + ax * 0.007 * face + (u * math.cos(t) + w_ * math.sin(t)) * r * 0.62, ax * face, r * 0.075, GRAPH)
def text(j, s, at, right, up, size, mat): # painted stencil
    if s == "07" and "game" in sys.argv: return # the game paints each player's own number
    c = bpy.data.curves.new("t", "FONT"); c.body = s; c.size = size; c.align_x = "CENTER"; c.align_y = "CENTER"; c.offset = size * 0.018; c.materials.append(mat)
    r, u = V(right).normalized(), V(up).normalized(); u = (u - r * u.dot(r)).normalized(); n = r.cross(u); m = Matrix((r, u, n)).transposed().to_4x4(); m.translation = V(at) + n * 0.0012
    o = bpy.data.objects.new("t", c); sc.collection.objects.link(o); o.matrix_world = m; parts[j].append(o)
def hazard(j, plane, d0, d1, a, b, w, h, n, lean=0.6): # diagonal stripes on a panel, in plane coordinates
    st = w / n
    for i in range(n): x = a - w / 2 + i * st; add(j, prism(plane, [(x, b - h / 2), (x + st * 0.5, b - h / 2), (x + st * 0.5 + h * lean, b + h / 2), (x + h * lean, b + h / 2)], d0, d1), MARK, 0)
def socket(j, at, ax, r): # recessed service port with ring
    at, ax = V(at), V(ax); rod(j, at - ax * 0.004, at + ax * 0.004, r, STEEL, bevel=0.0015, n=30); rod(j, at, at + ax * 0.0048, r * 0.70, RUBBER, bevel=0, n=24); rod(j, at, at + ax * 0.0056, r * 0.26, STEEL, bevel=0, n=12)

# ---------- pelvis and waist ----------
add("pelvis", loft([octo(0, 0.965, 0.050, -0.070, 0.070, 0.018), octo(0, 1.015, 0.072, -0.092, 0.090, 0.022), octo(0, 1.085, 0.088, -0.100, 0.098, 0.024), octo(0, 1.120, 0.080, -0.082, 0.085, 0.024)]), GRAPH, 0.004)
add("pelvis", prism("front", [(-0.058, 1.105), (0.058, 1.105), (0.070, 1.070), (0.036, 0.950), (-0.036, 0.950), (-0.070, 1.070)], -0.090, -0.118, 0.10), PAINT, 0.005, cuts=[boxo((0.050, 0.02, 0.012), (0, -0.118, 1.075)), boxo((0.050, 0.02, 0.012), (0, -0.118, 1.050))])
for x in (-0.026, 0.026): bolt("pelvis", (x, -0.114, 0.985), (0, -1, 0))
rod("pelvis", (-0.150, 0, HIP), (0.150, 0, HIP), 0.036, STEEL)
for i in range(4): rod("pelvis", (0, 0.015, 1.112 + i * 0.024), (0, 0.015, 1.128 + i * 0.024), 0.066 - 0.006 * (i % 2), [GRAPH, STEEL][i % 2], bevel=0.003, n=36)
rod("chest", (0, 0.02, 1.19), (0, 0.02, 1.34), 0.052, GRAPH, n=36)
for i in range(5): rod("chest", (0, 0.02, 1.205 + i * 0.024), (0, 0.02, 1.217 + i * 0.024), 0.064, STEEL, bevel=0.002, n=36)
for s in (-1, 1):
    ram("chest", (0.120 * s, -0.030, 1.345), (0.072 * s, -0.045, 1.100), 0.0175, 0.55); ram("chest", (0.105 * s, 0.095, 1.345), (0.062 * s, 0.075, 1.100), 0.0150, 0.55)
rod("chest", (-0.052, -0.072, 1.235), (0.030, -0.072, 1.235), 0.034, SULPH, bevel=0.003, n=36) # small winch drum
for x in (-0.056, 0.030): rod("chest", (x, -0.072, 1.235), (x + 0.007, -0.072, 1.235), 0.046, GRAPH, n=36)
for i in range(9): rod("chest", (-0.044 + i * 0.0085, -0.072, 1.235), (-0.038 + i * 0.0085, -0.072, 1.235), 0.0375, STEEL, bevel=0.002, n=30)
box("chest", (0.024, 0.060, 0.120), (0.050, -0.055, 1.275), GRAPH); box("chest", (0.024, 0.060, 0.120), (-0.074, -0.055, 1.275), GRAPH)
for k, (m, r) in enumerate(((RUBBER, 0.0075), (RED, 0.0045), (RUBBER, 0.0060), (SULPH, 0.0045))):
    x = 0.070 + k * 0.011; cable("chest", [V((x + 0.02, 0.02, 1.36)), V((x + 0.030, -0.015 + 0.01 * k, 1.25)), V((x - 0.015, 0.01, 1.105))], r, m)
    if k < 3: cable("chest", [V((-x - 0.02, 0.03, 1.36)), V((-x - 0.035, 0.005 + 0.012 * k, 1.23)), V((-x + 0.012, 0.02, 1.105))], r, m)

# ---------- chest ----------
core = add("chest", loft([octo(0, 1.325, 0.125, -0.085, 0.110, 0.030), octo(0, 1.400, 0.185, -0.125, 0.130, 0.040), octo(0, 1.600, 0.215, -0.120, 0.130, 0.045), octo(0, 1.690, 0.165, -0.070, 0.115, 0.040)]), GRAPH, 0.006)
# front armour: two unequal plates with a stepped seam between them
R_ = [(-0.232, 1.455), (-0.150, 1.385), (0.018, 1.385), (0.018, 1.470), (0.052, 1.505), (0.052, 1.668), (-0.150, 1.668), (-0.232, 1.610)]
L_ = [(0.060, 1.668), (0.150, 1.668), (0.232, 1.610), (0.232, 1.455), (0.150, 1.385), (0.026, 1.385), (0.026, 1.467), (0.060, 1.502)]
hatch = V((-0.108, -0.188, 1.545))
add("chest", prism("front", R_, -0.100, -0.176, 0.07), PAINT, 0.006, cuts=[rodo(hatch + V((0, -0.05, 0)), hatch + V((0, 0.030, 0)), 0.066, n=48), boxo((0.110, 0.012, 0.004), (-0.070, -0.176, 1.440)), boxo((0.004, 0.012, 0.080), (-0.016, -0.176, 1.440))])
rod("chest", hatch + V((0, 0.032, 0)), hatch + V((0, 0.006, 0)), 0.060, GRAPH, n=48); rod("chest", hatch + V((0, 0.02, 0)), hatch + V((0, -0.002, 0)), 0.046, SULPH, bevel=0.004, n=8)
rod("chest", hatch + V((0, 0.01, 0)), hatch + V((0, -0.006, 0)), 0.024, STEEL, n=36); box("chest", (0.070, 0.012, 0.014), hatch + V((0, -0.008, 0)), GRAPH, 0.003, ("Y", 28))
add("chest", prism("front", L_, -0.100, -0.170, 0.07), PAINT, 0.006, cuts=[boxo((0.092, 0.030, 0.010), (0.142, -0.170, 1.455 + i * 0.020)) for i in range(4)])
box("chest", (0.105, 0.02, 0.085), (0.142, -0.140, 1.485), RUBBER, 0.0)
text("chest", "07", (0.140, -0.170, 1.592), (1, 0, 0), (0, 0, 1), 0.082, MARK); text("chest", "SV LONGSHORE", (-0.072, -0.176, 1.424), (1, 0, 0), (0, 0, 1), 0.0145, MARK); text("chest", "MAX LIFT 900", (-0.072, -0.176, 1.406), (1, 0, 0), (0, 0, 1), 0.0095, MARK)
for p in ((-0.205, 1.600), (-0.205, 1.470), (-0.140, 1.405), (0.000, 1.402), (0.030, 1.650), (-0.140, 1.650)): bolt("chest", (p[0] * 0.95, -0.174, 1.53 + (p[1] - 1.53) * 0.95), (0, -1, 0))
for p in ((0.205, 1.600), (0.205, 1.470), (0.140, 1.405), (0.045, 1.402), (0.078, 1.650), (0.142, 1.650)): bolt("chest", (0.142 + (p[0] - 0.142) * 0.92, -0.168, 1.53 + (p[1] - 1.53) * 0.95), (0, -1, 0))
add("chest", prism("front", [(-0.115, 1.378), (0.115, 1.378), (0.085, 1.318), (-0.085, 1.318)], -0.080, -0.135, 0.12), GRAPH, 0.004, cuts=[boxo((0.02, 0.03, 0.040), (-0.05 + i * 0.033, -0.135, 1.348)) for i in range(4)])
for s in (-1, 1): # flank plates and collar walls
    add("chest", prism("side", [(-0.085, 1.44), (0.085, 1.42), (0.105, 1.50), (-0.09, 1.50)], 0.195 * s, 0.226 * s, 0.10), PAINT, 0.004)
    add("chest", prism("side", [(-0.130, 1.665), (0.090, 1.665), (0.075, 1.765), (-0.040, 1.755), (-0.115, 1.705)], 0.112 * s, 0.140 * s, 0.05), PAINT if s < 0 else SULPH, 0.005)
    for y in (-0.085, 0.045): bolt("chest", (0.139 * s, y, 1.700), (s, 0, 0))
    rod("chest", (0.17 * s, 0.01, SH), (0.262 * s, 0.01, SH), 0.060, STEEL, n=40)
    cable("chest", [V((0.075 * s, 0.03, 1.66)), V((0.090 * s, 0.035, 1.735)), V((0.045 * s, 0.045, 1.80))], 0.0075, RUBBER)
add("chest", prism("front", [(-0.105, 1.668), (0.105, 1.668), (0.080, 1.728), (-0.080, 1.728)], -0.118, -0.142, 0.05), GRAPH, 0.005)
for i in range(3): rod("chest", (0, 0.0, 1.690 + i * 0.026), (0, 0.0, 1.706 + i * 0.026), 0.056 - i * 0.004, [STEEL, GRAPH][i % 2], n=36)

# ---------- back: power pack ----------
add("chest", loft([octo(0, 1.370, 0.120, 0.110, 0.200, 0.022), octo(0, 1.420, 0.150, 0.110, 0.235, 0.028), octo(0, 1.640, 0.150, 0.110, 0.235, 0.028), octo(0, 1.700, 0.115, 0.100, 0.190, 0.022)]), PAINT, 0.006, cuts=[boxo((0.150, 0.05, 0.150), (-0.040, 0.240, 1.530))])
box("chest", (0.146, 0.02, 0.146), (-0.040, 0.212, 1.530), RUBBER, 0.0)
for i in range(9): box("chest", (0.142, 0.034, 0.006), (-0.040, 0.222, 1.466 + i * 0.016), STEEL, 0.001)
for z in (0.0, -0.075): rod("chest", (0.075, 0.262, 1.585 + z), (0.140, 0.262, 1.585 + z), 0.032, SULPH, bevel=0.007, n=36); box("chest", (0.020, 0.075, 0.075), (0.107, 0.245, 1.585 + z), GRAPH)
text("chest", "NO STEP", (-0.020, 0.2345, 1.632), (-1, 0, 0), (0, 0, 1), 0.017, MARK)
for s in (-1, 1): # lifting eyes
    box("chest", (0.022, 0.050, 0.030), (0.105 * s, 0.150, 1.705), GRAPH)
    bpy.ops.mesh.primitive_torus_add(major_radius=0.026, minor_radius=0.007, major_segments=32, minor_segments=10, location=(0.105 * s, 0.150, 1.740), rotation=(0, math.pi / 2, 0)); add("chest", bpy.context.object, STEEL, 0)
rod("chest", (0.150, 0.185, 1.42), (0.150, 0.185, 1.30), 0.016, GRAPH); rod("chest", (0.150, 0.185, 1.31), (0.150, 0.185, 1.285), 0.021, STEEL)

# ---------- head: hooded sensor block, one big eye off to one side ----------
hz = 1.875
rod("head", (0, 0, 1.755), (0, 0, 1.80), 0.040, GRAPH, n=36); rod("head", (-0.070, 0.005, 1.802), (0.070, 0.005, 1.802), 0.024, STEEL)
sk = [(-0.098, hz - 0.052), (-0.070, hz - 0.074), (0.075, hz - 0.074), (0.118, hz - 0.030), (0.112, hz + 0.040), (0.060, hz + 0.074), (-0.060, hz + 0.074), (-0.098, hz + 0.050)]
add("head", prism("side", sk, -0.078, 0.078), GRAPH, 0.006)
hood = [(-0.150, hz + 0.036), (-0.142, hz + 0.060), (-0.060, hz + 0.092), (0.066, hz + 0.092), (0.132, hz + 0.046), (0.138, hz - 0.028), (0.100, hz - 0.044), (0.040, hz - 0.010), (-0.075, hz + 0.022)]
for s in (-1, 1): add("head", prism("side", hood, 0.003 * s, 0.102 * s, 0.06), PAINT, 0.006, cuts=[boxo((0.03, 0.050, 0.006), (0.102 * s, 0.075, hz + 0.040 - i * 0.014)) for i in range(4)])
box("head", (0.030, 0.150, 0.012), (0.040, 0.010, hz + 0.093), SULPH, 0.003)
jaw = [(-0.118, hz - 0.046), (-0.100, hz - 0.082), (0.010, hz - 0.092), (0.050, hz - 0.060), (0.020, hz - 0.036)]
for s in (-1, 1): add("head", prism("side", jaw, 0.070 * s, 0.094 * s, 0.10), PAINT, 0.004); bolt("head", (0.093 * s, -0.060, hz - 0.062), (s, 0, 0)); hub("head", (0.092 * s, 0.028, hz - 0.030), (s, 0, 0), 0.026, 0.020)
box("head", (0.140, 0.026, 0.030), (0, -0.102, hz - 0.064), GRAPH, 0.005)
for i in range(6): box("head", (0.008, 0.012, 0.020), (-0.050 + i * 0.020, -0.114, hz - 0.064), RUBBER, 0.001)
def lens(x, z, r, lit=False, y=-0.098):
    rod("head", (x, y + 0.02, z), (x, y - 0.022, z), r, GRAPH, bevel=0.003, n=40); rod("head", (x, y - 0.018, z), (x, y - 0.026, z), r * 1.02, STEEL, bevel=0.002, n=40)
    rod("head", (x, y - 0.02, z), (x, y - 0.0275, z), r * 0.80, GLASS, bevel=0.003, n=40)
    if lit: rod("head", (x, y - 0.02, z), (x, y - 0.0282, z), r * 0.30, AMBER, bevel=0.0, n=30)
lens(-0.032, hz - 0.002, 0.034, True); lens(0.036, hz + 0.012, 0.016); lens(0.036, hz - 0.024, 0.016); box("head", (0.008, 0.012, 0.050), (0.064, -0.098, hz - 0.006), AMBER, 0.002)
for s in (-1, 1): rod("head", (0.045 * s, 0.075, hz + 0.090), (0.045 * s, 0.075, hz + 0.115), 0.006, STEEL) # carry handle
rod("head", (-0.052, 0.075, hz + 0.116), (0.052, 0.075, hz + 0.116), 0.0085, RUBBER)

# ---------- legs ----------
for s, n in ((1, "l"), (-1, "r")):
    T, S, F = "thigh_" + n, "shin_" + n, "foot_" + n; X = HX * s
    hub(T, (X, 0, HIP), (s, 0, 0), 0.068, 0.115, 1)
    add(T, prism("side", [(-0.040, 1.05), (0.040, 1.05), (0.034, 0.62), (-0.030, 0.62)], X - 0.030, X + 0.030), GRAPH, 0.005, cuts=[boxo((0.2, 0.030, 0.090), (X, 0.002, 0.80)), boxo((0.2, 0.030, 0.070), (X, 0.002, 0.69))])
    prof = [(-0.082, 1.000), (-0.040, 1.022), (0.042, 0.985), (0.052, 0.930), (0.020, 0.850), (0.030, 0.740), (0.000, 0.672), (-0.074, 0.660), (-0.100, 0.700), (-0.108, 0.920)]
    add(T, prism("side", prof, X + 0.036 * s, X + 0.090 * s, 0.09), PAINT, 0.006, cuts=[prism("side", [(-0.078, 0.905), (-0.004, 0.905), (-0.030, 0.845), (-0.078, 0.845)], X + 0.082 * s, X + 0.12 * s), prism("side", [(-0.078, 0.830), (-0.034, 0.830), (-0.010, 0.735), (-0.070, 0.735)], X + 0.082 * s, X + 0.12 * s)])
    add(T, prism("side", [(-0.076, 0.970), (0.020, 0.950), (0.010, 0.70), (-0.070, 0.690), (-0.094, 0.73), (-0.100, 0.92)], X - 0.036 * s, X - 0.066 * s, 0.12), PAINT, 0.005)
    add(T, prism("front", [(X - 0.050, 0.985), (X + 0.050, 0.985), (X + 0.064, 0.93), (X + 0.056, 0.70), (X + 0.036, 0.668), (X - 0.036, 0.668), (X - 0.056, 0.70), (X - 0.064, 0.93)], -0.060, -0.124, 0.12), PAINT, 0.006, cuts=[boxo((0.2, 0.012, 0.004), (X, -0.124, 0.900)), boxo((0.040, 0.03, 0.010), (X, -0.124, 0.720)), boxo((0.040, 0.03, 0.010), (X, -0.124, 0.738))])
    if s < 0: box(T, (0.112, 0.004, 0.026), (X, -0.1235, 0.872), SULPH, 0.001); text(T, "LIFT", (X, -0.1255, 0.872), (1, 0, 0), (0, 0, 1), 0.021, MARK)
    else: text(T, "SV-07", (X, -0.124, 0.872), (1, 0, 0), (0, 0, 1), 0.026, MARK)
    for q in ((-0.036, 0.95), (0.036, 0.95), (-0.036, 0.69), (0.036, 0.69)): bolt(T, (X + q[0], -0.122, q[1]), (0, -1, 0))
    ram(T, (X, 0.066, 0.960), (X, 0.052, 0.640), 0.021, 0.55)
    cable(T, [V((X - 0.03 * s, 0.05, 1.03)), V((X - 0.045 * s, 0.075, 0.85)), V((X - 0.03 * s, 0.045, 0.64))], 0.0070, RUBBER)
    hub(S, (X, 0, KNEE), (s, 0, 0), 0.054, 0.120, 1); hub(S, (X, 0, KNEE), (-s, 0, 0), 0.050, 0.110, 1)
    add(S, prism("side", [(-0.066, 0.655), (-0.098, 0.640), (-0.112, 0.590), (-0.096, 0.535), (-0.062, 0.525), (-0.070, 0.590)], X - 0.046, X + 0.046, 0.0), SULPH if s > 0 else PAINT, 0.007, cuts=[boxo((0.050, 0.03, 0.008), (X, -0.112, 0.602)), boxo((0.050, 0.03, 0.008), (X, -0.112, 0.584))])
    add(S, prism("side", [(-0.034, 0.60), (0.034, 0.60), (0.028, 0.14), (-0.026, 0.14)], X - 0.026, X + 0.026), GRAPH, 0.005)
    add(S, loft([octo(X, 0.190, 0.074, -0.108, 0.018, 0.026, 0.0), octo(X, 0.235, 0.084, -0.122, 0.034, 0.030, 0.0), octo(X, 0.400, 0.070, -0.106, 0.036, 0.026, 0.0), octo(X, 0.505, 0.058, -0.086, 0.022, 0.022, 0.02)]), PAINT, 0.006,
        cuts=[boxo((0.3, 0.3, 0.005), (X, -0.17, 0.262)), boxo((0.05, 0.075, 0.110), (X + 0.088 * s, -0.030, 0.335)), boxo((0.046, 0.03, 0.090), (X, -0.128, 0.380), ("X", 6))])
    box(S, (0.040, 0.012, 0.084), (X, -0.0985, 0.380), RUBBER, 0.001, ("X", 6))
    for i in range(4): box(S, (0.040, 0.016, 0.006), (X, -0.104, 0.350 + i * 0.020), STEEL, 0.001)
    ram(S, (X + 0.060 * s, -0.030, 0.385), (X + 0.060 * s, -0.030, 0.290), 0.011, 0.5)
    for q in ((-0.046, 0.215), (0.046, 0.215)): bolt(S, (X + q[0], -0.116, q[1]), (0, -1, 0))
    for d in (-0.024, 0.024): ram(S, (X + d, 0.062, 0.500), (X + d, 0.060, 0.160), 0.0145, 0.55)
    hub(F, (X, 0, ANK), (s, 0, 0), 0.040, 0.100, 1)
    add(F, prism("side", [(0.060, 0.120), (0.085, 0.060), (0.085, 0.030), (-0.105, 0.030), (-0.105, 0.070), (-0.045, 0.128)], X - 0.042, X + 0.042), GRAPH, 0.006)
    add(F, prism("side", [(-0.040, 0.142), (-0.118, 0.088), (-0.118, 0.052), (-0.080, 0.052), (-0.030, 0.100)], X - 0.058, X + 0.058), PAINT, 0.006)
    for d in (-1, 1): # two broad toes and a sole that grips
        add(F, prism("side", [(-0.095, 0.078), (-0.150, 0.070), (-0.205, 0.046), (-0.212, 0.022), (-0.095, 0.022)], X + d * 0.008, X + d * 0.070, 0.0), PAINT if d * s > 0 else GRAPH, 0.007)
        box(F, (0.062, 0.115, 0.022), (X + d * 0.039, -0.152, 0.012), RUBBER, 0.004, cuts=[boxo((0.08, 0.006, 0.012), (X + d * 0.039, -0.19 + i * 0.022, 0.002)) for i in range(5)])
        rod(F, (X + d * 0.012, -0.100, 0.060), (X + d * 0.066, -0.100, 0.060), 0.020, STEEL)
    box(F, (0.104, 0.085, 0.030), (X, 0.062, 0.015), RUBBER, 0.005); add(F, prism("side", [(0.020, 0.030), (0.115, 0.030), (0.112, 0.062), (0.070, 0.085), (0.020, 0.06)], X - 0.050, X + 0.050), GRAPH, 0.006)

# ---------- arms ----------
for s, n in ((1, "l"), (-1, "r")):
    A, B, H = "arm_" + n, "fore_" + n, "hand_" + n; X = SX * s; Y = 0.01
    hub(A, (X, Y, SH), (s, 0, 0), 0.070, 0.110, 1)
    if s < 0: # heavy lifting shoulder, sloped slab in two layers
        add(A, prism("front", [(X + 0.052, SH + 0.118), (X - 0.050, SH + 0.108), (X - 0.112, SH + 0.040), (X - 0.118, SH - 0.075), (X - 0.092, SH - 0.075), (X - 0.084, SH + 0.022), (X - 0.034, SH + 0.078), (X + 0.052, SH + 0.086)], Y - 0.098, Y + 0.098), PAINT, 0.007, cuts=[boxo((0.3, 0.004, 0.012), (X - 0.118, Y + d, SH - 0.02), None) for d in ()])
        add(A, prism("side", [(Y - 0.082, SH + 0.018), (Y + 0.082, SH + 0.018), (Y + 0.082, SH - 0.062), (Y + 0.050, SH - 0.100), (Y - 0.050, SH - 0.100), (Y - 0.082, SH - 0.062)], X - 0.110, X - 0.128, 0.06), SULPH, 0.005)
        text(A, "07", (X - 0.128, Y, SH - 0.032), (0, -1, 0), (0, 0, 1), 0.075, MARK)
        for y in (-0.066, 0.066): bolt(A, (X - 0.127, Y + y, SH + 0.004), (-1, 0, 0)); bolt(A, (X - 0.010, Y + y, SH + 0.113), (0, 0, 1))
    else:
        add(A, prism("front", [(X - 0.046, SH + 0.104), (X + 0.040, SH + 0.096), (X + 0.088, SH + 0.040), (X + 0.092, SH - 0.020), (X + 0.070, SH - 0.020), (X + 0.064, SH + 0.026), (X + 0.028, SH + 0.070), (X - 0.046, SH + 0.076)], Y - 0.074, Y + 0.074), PAINT, 0.006)
        box(A, (0.030, 0.050, 0.040), (X + 0.010, Y + 0.030, SH + 0.118), GRAPH); rod(A, (X + 0.010, Y + 0.004, SH + 0.120), (X + 0.010, Y - 0.010, SH + 0.120), 0.014, AMBER)
    for y in (-0.030, 0.030): box(A, (0.040, 0.020, 0.250), (X, Y + y, SH - 0.160), GRAPH, 0.004)
    ram(A, (X - 0.026 * s, Y, SH - 0.055), (X - 0.026 * s, Y - 0.004, EL + 0.020), 0.0155, 0.5)
    add(A, prism("side", [(Y - 0.050, SH - 0.085), (Y + 0.050, SH - 0.085), (Y + 0.056, SH - 0.150), (Y + 0.036, EL + 0.055), (Y - 0.036, EL + 0.055), (Y - 0.058, SH - 0.170)], X + 0.022 * s, X + 0.058 * s, 0.14), PAINT, 0.005, cuts=[boxo((0.02, 0.040, 0.008), (X + 0.058 * s, Y, SH - 0.200)), boxo((0.02, 0.040, 0.008), (X + 0.058 * s, Y, SH - 0.184))])
    bolt(A, (X + 0.057 * s, Y - 0.030, SH - 0.110), (s, 0, 0)); bolt(A, (X + 0.057 * s, Y + 0.030, SH - 0.110), (s, 0, 0))
    cable(A, [V((X - 0.02 * s, Y + 0.05, SH - 0.05)), V((X - 0.01 * s, Y + 0.075, SH - 0.17)), V((X, Y + 0.045, EL - 0.01))], 0.0068, RUBBER)
    hub(B, (X, Y, EL), (s, 0, 0), 0.047, 0.098, 1); hub(B, (X, Y, EL), (-s, 0, 0), 0.043, 0.090, 1)
    rod(B, (X, Y, EL - 0.02), (X, Y, WR + 0.02), 0.026, GRAPH)
    k = 1.14 if s < 0 else 1.0
    add(B, loft([octo(X, WR + 0.045, 0.040 * k, Y - 0.044 * k, Y + 0.040 * k, 0.016), octo(X, WR + 0.085, 0.049 * k, Y - 0.054 * k, Y + 0.048 * k, 0.018), octo(X, EL - 0.090, 0.058 * k, Y - 0.062 * k, Y + 0.060 * k, 0.022), octo(X, EL - 0.050, 0.050 * k, Y - 0.046 * k, Y + 0.056 * k, 0.020)]), PAINT, 0.005,
        cuts=[boxo((0.3, 0.3, 0.004), (X, Y, WR + 0.105)), boxo((0.030, 0.050, 0.090), (X + 0.060 * k * s, Y, EL - 0.130))])
    box(B, (0.012, 0.044, 0.084), (X + 0.044 * k * s, Y, EL - 0.130), RUBBER if s < 0 else SULPH, 0.002)
    if s < 0:
        for i in range(4): box(B, (0.014, 0.042, 0.007), (X + 0.052 * k * s, Y, EL - 0.160 + i * 0.020), STEEL, 0.001)
        ram(B, (X, Y + 0.082, EL - 0.045), (X, Y + 0.066, WR + 0.030), 0.014, 0.6)
    else: box(B, (0.050, 0.026, 0.100), (X, Y + 0.066, EL - 0.140), GRAPH, 0.005); text(B, "A2", (X + 0.0505 * s, Y, EL - 0.130), (0, 1, 0), (0, 0, 1), 0.030, MARK)
    rod(B, (X, Y, WR + 0.046), (X, Y, WR + 0.024), 0.034, STEEL, n=36)
# ---------- second layer: fittings, seams, covers ----------
for s in (-1, 1): # yoke over the shoulder axle, front and top
    add("chest", prism("front", [(0.150 * s, 1.668), (0.225 * s, 1.655), (0.262 * s, 1.630), (0.262 * s, 1.560), (0.225 * s, 1.560), (0.150 * s, 1.60)], -0.092, -0.066), GRAPH, 0.005)
    add("chest", prism("front", [(0.120 * s, 1.700), (0.222 * s, 1.676), (0.258 * s, 1.648), (0.258 * s, 1.632), (0.215 * s, 1.655), (0.120 * s, 1.678)], -0.085, 0.100), PAINT, 0.005, cuts=[boxo((0.004, 0.3, 0.06), (0.185 * s, 0, 1.70))])
    for y in (-0.06, 0.07): bolt("chest", (0.205 * s, y, 1.681), (0.25 * s, 0, 1))
    ram("chest", (0.200 * s, 0.075, 1.440), (0.245 * s, 0.065, 1.545), 0.013, 0.5)
    rod("chest", (0.232 * s, 0.01, 1.585), (0.240 * s, 0.01, 1.585), 0.066, GRAPH, n=40)
hazard("chest", "front", -0.1705, -0.1712, 0.128, 1.426, 0.080, 0.014, 6)
socket("chest", (-0.198, -0.174, 1.535), (0, -1, 0), 0.0125); socket("chest", (0.012 - 0.03, -0.1755, 1.640), (0, -1, 0), 0.0105); socket("chest", (0.012 - 0.03, -0.1755, 1.612), (0, -1, 0), 0.0105)
box("chest", (0.044, 0.008, 0.026), (-0.076, -0.176, 1.640), GRAPH, 0.003); text("chest", "DRY DOCK 3", (-0.076, -0.1802, 1.640), (1, 0, 0), (0, 0, 1), 0.0070, WHITE)
box("chest", (0.034, 0.014, 0.058), (0.214, -0.150, 1.535), GRAPH, 0.004, ("Z", 14)); box("chest", (0.012, 0.004, 0.030), (0.2155, -0.158, 1.540), AMBER, 0.001, ("Z", 14))
cable("chest", [V((-0.150, -0.120, 1.400)), V((-0.175, -0.135, 1.365)), V((-0.130, -0.120, 1.330)), V((-0.080, -0.085, 1.320))], 0.0062, RUBBER); cable("chest", [V((0.150, -0.120, 1.400)), V((0.170, -0.130, 1.360)), V((0.120, -0.115, 1.325)), V((0.080, -0.075, 1.30))], 0.0050, RED)
for x in (-0.100, 0.100): bolt("chest", (x * 0.86, -0.1405, 1.695), (0, -1, 0))
text("chest", "PROPERTY OF NOBODY", (0, -0.1420, 1.698), (1, 0, 0), (0, 0, 1), 0.0115, WHITE)
for s, n in ((1, "l"), (-1, "r")):
    T, S, A, B = "thigh_" + n, "shin_" + n, "arm_" + n, "fore_" + n; X = HX * s
    add(T, prism("side", [(-0.052, 1.045), (0.050, 1.035), (0.044, 0.985), (-0.050, 0.995)], X + 0.062 * s, X + 0.098 * s, 0.1), GRAPH, 0.004)
    for q in ((-0.088, 0.965), (0.028, 0.955), (-0.082, 0.705), (0.006, 0.715)): bolt(T, (X + 0.0885 * s, q[0], q[1]), (s, 0, 0))
    hazard(T, "side", X + 0.0888 * s, X + 0.0896 * s, -0.045, 0.935, 0.060, 0.014, 5); socket(T, (X + 0.089 * s, 0.014, 0.885), (s, 0, 0), 0.011)
    box(S, (0.030, 0.050, 0.020), (X - 0.066 * s, -0.030, 0.470), GRAPH, 0.004); cable(S, [V((X - 0.05 * s, 0.03, 0.57)), V((X - 0.078 * s, 0.02, 0.52)), V((X - 0.070 * s, -0.02, 0.475))], 0.006, RUBBER)
    text(S, "TIDE LINE", (X, -0.1165, 0.312), (1, 0, 0.0), (0, 0, 1), 0.0125, MARK) if s > 0 else hazard(S, "front", -0.1170, -0.1140, X, 0.312, 0.060, 0.014, 5)
    X = SX * s; Y = 0.01
    add(A, prism("side", [(Y - 0.040, SH - 0.095), (Y + 0.040, SH - 0.095), (Y + 0.030, EL + 0.060), (Y - 0.030, EL + 0.060)], X - 0.030 * s, X - 0.050 * s, 0.14), PAINT, 0.004)
    add(A, prism("front", [(X - 0.034, SH - 0.110), (X + 0.034, SH - 0.110), (X + 0.028, EL + 0.066), (X - 0.028, EL + 0.066)], Y - 0.040, Y - 0.066, 0.12), PAINT, 0.004, cuts=[boxo((0.036, 0.02, 0.008), (X, Y - 0.066, SH - 0.165)), boxo((0.036, 0.02, 0.008), (X, Y - 0.066, SH - 0.181))])
    k = 1.14 if s < 0 else 1.0
    box(B, (0.046, 0.012, 0.070), (X, Y - 0.056 * k, EL - 0.140), SULPH if s < 0 else GRAPH, 0.003, ("X", 3)); 
    for z in (-0.028, 0.028): bolt(B, (X, Y - 0.0635 * k, EL - 0.140 + z), (0, -1, 0), 0.005)
    box(B, (0.020, 0.030, 0.012), (X + 0.052 * k * s, Y - 0.01, WR + 0.082), STEEL, 0.002)
for s in (-1, 1): # head: seam bolts, side vents, brow light
    for y, z in ((-0.045, 0.070), (0.050, 0.074)): bolt("head", (0.096 * s, y, hz + z - 0.012), (s, 0, 0.1), 0.005)
box("head", (0.012, 0.060, 0.010), (-0.060, -0.030, hz + 0.094), GRAPH, 0.002); text("head", "07", (0.0985, 0.015, hz + 0.052), (0, 1, 0), (0, 0, 1), 0.030, MARK); text("head", "07", (-0.0985, 0.015, hz + 0.052), (0, -1, 0), (0, 0, 1), 0.030, MARK)
cable("head", [V((-0.070, 0.06, hz - 0.03)), V((-0.095, 0.085, hz - 0.06)), V((-0.055, 0.06, hz - 0.105))], 0.005, RUBBER)
# hands: three thick fingers and a thumb. curl per pose, built at rest pointing down, palm facing inward (-s in X)
def hand(n, s, curl):
    H = "hand_" + n; X = SX * s; Y = 0.01
    rod(H, (X, Y, WR + 0.02), (X, Y, WR - 0.01), 0.026, GRAPH); box(H, (0.034, 0.080, 0.074), (X, Y, WR - 0.046), GRAPH, 0.007); box(H, (0.014, 0.070, 0.060), (X + 0.020 * s, Y, WR - 0.044), PAINT, 0.005)
    def chain(p, d, bend_ax, lens_, w):
        for i, l in enumerate(lens_):
            d = Matrix.Rotation(math.radians(curl[i] if w > 0.02 else curl[i] * 0.6), 3, bend_ax) @ d; q = p + d * l
            m = d.to_track_quat("-Z", "Y").to_matrix().to_4x4(); bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1); bmesh.ops.scale(bm, vec=(w * 0.92, w * 0.92, l * 0.84), verts=bm.verts); m.translation = (p + q) / 2; bmesh.ops.transform(bm, matrix=m, verts=bm.verts)
            add(H, obj("f", bm), GRAPH if i != 1 else STEEL, 0.004); rod(H, p - V(bend_ax) * w * 0.56, p + V(bend_ax) * w * 0.56, w * 0.46, STEEL, n=20); p = q
    for i in range(3): chain(V((X, Y - 0.029 + i * 0.029, WR - 0.086)), V((0, 0, -1)), V((0, s, 0)), (0.040, 0.032, 0.026), 0.0235)
    chain(V((X - 0.010 * s, Y - 0.046, WR - 0.030)), V((-0.35 * s, -0.55, -0.75)).normalized(), V((0, s, 0)), (0.036, 0.030), 0.0199)
hand("r", -1, (62, 70, 45)); hand("l", 1, (22, 26, 20) if "ready" not in sys.argv and "game" not in sys.argv else (50, 45, 35))

# ---------- carbine, built around its grip: muzzle along -Y, grip at the origin ----------
g = "gun"
add(g, prism("side", [(0.110, 0.050), (0.110, 0.108), (0.020, 0.128), (-0.210, 0.128), (-0.250, 0.108), (-0.250, 0.062), (-0.060, 0.036), (0.040, 0.036)], -0.026, 0.026), PAINT, 0.005, cuts=[boxo((0.02, 0.10, 0.030), (0.028, -0.120, 0.088)), boxo((0.2, 0.004, 0.2), (0, -0.040, 0.10))])
box(g, (0.046, 0.094, 0.026), (0, -0.120, 0.088), STEEL); add(g, prism("side", [(-0.022, 0.040), (0.026, 0.040), (0.050, -0.070), (0.008, -0.078)], -0.017, 0.017), RUBBER, 0.006)
add(g, prism("side", [(0.105, 0.105), (0.300, 0.108), (0.310, 0.000), (0.282, -0.006), (0.240, 0.052), (0.105, 0.056)], -0.019, 0.019), GRAPH, 0.006, cuts=[boxo((0.1, 0.070, 0.018), (0, 0.205, 0.083))])
add(g, prism("side", [(-0.245, 0.120), (-0.430, 0.112), (-0.430, 0.066), (-0.245, 0.058)], -0.024, 0.024), GRAPH, 0.005, cuts=[boxo((0.1, 0.028, 0.014), (0, -0.285 - i * 0.042, 0.090)) for i in range(4)])
rod(g, (0, -0.24, 0.090), (0, -0.560, 0.090), 0.0115, STEEL); rod(g, (0, -0.520, 0.090), (0, -0.590, 0.090), 0.0195, GRAPH, cuts=[boxo((0.1, 0.008, 0.012), (0, -0.540 - i * 0.018, 0.090)) for i in range(3)])
rod(g, (-0.034, -0.150, 0.020), (0.034, -0.150, 0.020), 0.052, GRAPH, bevel=0.005, n=40); rod(g, (-0.038, -0.150, 0.020), (0.038, -0.150, 0.020), 0.030, SULPH, n=8)
box(g, (0.022, 0.230, 0.012), (0, -0.120, 0.134), GRAPH, 0.002); box(g, (0.040, 0.085, 0.040), (0, -0.090, 0.162), GRAPH, 0.006); rod(g, (0, -0.130, 0.164), (0, -0.138, 0.164), 0.015, GLASS); rod(g, (0, -0.040, 0.164), (0, -0.046, 0.164), 0.013, AMBER)
text(g, "SV", (-0.026, -0.005, 0.090), (0, -1, 0), (0, 0, 1), 0.030, MARK)

if "game" in sys.argv: # in-game version instead of studio renders
    exec(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "longshore_game.py")).read()); sys.exit(0)

# ---------- poses ----------
bpy.context.view_layer.update()
def rot(ax, d): return Matrix.Rotation(math.radians(d), 4, ax)
DROP = Matrix.Translation((0, 0, -0.026))
def pose(kind):
    W = {"root": Matrix.Identity(4)}
    def fk(n, R): p, at = J[n]; W[n] = W[p] @ Matrix.Translation(at - J[p][1]) @ R
    def ik(up, lo, end, pole): # aim two bones that rest along -Z at a target; hinge stays on X
        p, at = J[up]; a = W[p] @ (at - J[p][1]); l1 = (J[lo][1] - at).length; e = "foot" + up[-2:] if up.startswith("thigh") else "hand" + up[-2:]; l2 = (J[e][1] - J[lo][1]).length
        d = V(end) - a; L = min(d.length, (l1 + l2) * 0.998); d.normalize(); c = (l1 * l1 + L * L - l2 * l2) / (2 * l1 * L); q = V(pole) - d * V(pole).dot(d); q.normalize()
        k = a + d * l1 * c + q * l1 * math.sqrt(max(0, 1 - c * c)); w = a + d * L; x = q.cross(d); x = x if x.x > 0 else -x
        for nm, f, t in ((up, a, k), (lo, k, w)):
            z = (f - t).normalized(); x_ = (x - z * x.dot(z)).normalized(); W[nm] = Matrix.Translation(f) @ Matrix((x_, z.cross(x_), z)).transposed().to_4x4()
        return w
    fk("pelvis", rot("Z", 7)); W["pelvis"].translation = V((0.012, 0.01, HIP - 0.034))
    for n, t, yaw in (("l", (0.185, -0.085, ANK), 14), ("r", (-0.165, 0.085, ANK), -22)):
        w = ik("thigh_" + n, "shin_" + n, t, (0.25 if n == "l" else -0.30, -1, 0)); W["foot_" + n] = Matrix.Translation(w) @ rot("Z", yaw)
    if kind == "idle":
        fk("chest", rot("Z", -9) @ rot("X", 5) @ rot("Y", 2)); fk("head", DROP @ rot("Z", -16) @ rot("X", -3))
        G = Matrix.Translation((-0.400, -0.300, 1.090)) @ rot("Z", 10) @ rot("X", 30)
        w = ik("arm_l", "fore_l", (0.440, -0.065, 0.985), (0.45, 1, 0)); W["hand_l"] = Matrix.Translation(w) @ rot("X", -10) @ rot("Z", 12); pole = (-0.5, 1, 0)
    else:
        fk("chest", rot("Z", -14) @ rot("X", 8)); fk("head", DROP @ rot("Z", 18) @ rot("X", -7))
        G = Matrix.Translation((-0.150, -0.265, 1.235)) @ rot("Z", 62) @ rot("X", 14)
        pole = (-0.9, 0.5, -0.3)
        h = G @ V((0, -0.335, 0.045)); w = ik("arm_l", "fore_l", h + V((0.075, 0.03, -0.02)), (0.9, 0.5, -0.5)); W["hand_l"] = Matrix.Translation(w) @ rot("Z", 25) @ rot("Y", 85)
    # trigger hand wraps the grip: fingers run along the barrel, thumb side up; the gun then follows the hand
    hold = Matrix.Translation((-0.030, 0.112, -0.015)) @ rot("X", -90)
    w = ik("arm_r", "fore_r", (G @ hold).translation, pole); W["hand_r"] = (G @ hold).copy(); W["hand_r"].translation = w; W["gun"] = W["hand_r"] @ hold.inverted()
    return W

# ---------- flatten: one mesh per joint, edge wear in vertex colour ----------
dg = bpy.context.evaluated_depsgraph_get(); em = {}; meshes = []; tris = 0
for n, (p, at) in J.items():
    e = bpy.data.objects.new(n, None); sc.collection.objects.link(e); e.empty_display_size = 0.05; em[n] = e
    if p: e.parent = em[p]
    if not parts[n]: continue
    made = []
    for o in parts[n]:
        me = bpy.data.meshes.new_from_object(o.evaluated_get(dg), depsgraph=dg); me.transform(Matrix.Translation(-at) @ o.matrix_world)
        ca = me.color_attributes.new("Wear", "BYTE_COLOR", "CORNER"); two = len(me.materials) > 1
        for f in me.polygons:
            v = 1.0 if two and f.material_index == 1 else 0.0
            for li in f.loop_indices: ca.data[li].color = (v, v, v, 1)
            f.material_index = 0
        if two: me.materials.pop(index=1)
        q = bpy.data.objects.new("m", me); sc.collection.objects.link(q); made.append(q)
    bpy.ops.object.select_all(action="DESELECT")
    for q in made: q.select_set(True)
    bpy.context.view_layer.objects.active = made[0]; bpy.ops.object.join(); q = bpy.context.object; q.name = "mesh_" + n; q.parent = e; meshes.append(q); tris += sum(len(f.vertices) - 2 for f in q.data.polygons)
keep = set(em.values()) | set(meshes)
for o in list(bpy.data.objects):
    if o not in keep: bpy.data.objects.remove(o)
print("TRIS", tris, "MESHES", len(meshes))
def strike(kind):
    W = pose(kind)
    for n, (p, at) in J.items(): em[n].matrix_basis = (W[p].inverted() @ W[n]) if p else W[n]
    bpy.context.view_layer.update()
KIND = "ready" if "ready" in sys.argv else "idle"
strike(KIND); bpy.ops.object.select_all(action="SELECT")
bpy.ops.export_scene.gltf(filepath=f"{ROOT}/assets/characters/longshore_{KIND}.glb", use_selection=True, export_apply=True, export_vertex_color="ACTIVE", export_materials="EXPORT", export_image_format="NONE", export_animations=False)

# ---------- studio ----------
w = bpy.data.worlds.new("w"); sc.world = w; w.use_nodes = True; nt = w.node_tree
bg = next(n for n in nt.nodes if n.type == "BACKGROUND"); env = nt.nodes.new("ShaderNodeTexEnvironment"); env.image = bpy.data.images.load(ROOT + "/assets/hdri/cloudy_vondelpark.hdr")
nt.links.new(env.outputs[0], bg.inputs[0]); bg.inputs[1].default_value = 0.35
bpy.ops.mesh.primitive_plane_add(size=30); bpy.context.object.data.materials.append(material("floor", (0.045, 0.047, 0.05), 0.30))
bpy.ops.mesh.primitive_plane_add(size=30, location=(0, 7, 0), rotation=(math.pi / 2, 0, 0)); bpy.context.object.data.materials.append(material("wall", (0.035, 0.040, 0.045), 0.9))
def area(at, size, power, col, aim=(0, 0, 1.1)):
    l = bpy.data.lights.new("a", "AREA"); l.size = size; l.energy = power; l.color = col; o = bpy.data.objects.new("a", l); sc.collection.objects.link(o)
    o.location = at; o.rotation_euler = (V(aim) - V(at)).to_track_quat("-Z", "Y").to_euler()
area((-2.4, -2.6, 3.0), 1.0, 260, (1.0, 0.92, 0.82)); area((2.0, -3.0, 1.4), 1.8, 60, (0.80, 0.88, 1.0)); area((2.4, 2.2, 2.6), 0.7, 300, (0.60, 0.78, 1.0)); area((-2.4, 2.2, 1.6), 0.6, 150, (1.0, 0.60, 0.32))
cam = bpy.data.objects.new("c", bpy.data.cameras.new("c")); sc.collection.objects.link(cam); sc.camera = cam
sc.render.engine = "CYCLES"; pr = bpy.context.preferences.addons["cycles"].preferences; pr.compute_device_type = "METAL"; pr.get_devices()
for d in pr.devices: d.use = True
sc.cycles.device = "GPU"; sc.cycles.samples = 32 if QUICK else 128; sc.cycles.use_denoising = True
sc.view_settings.view_transform = "AgX"; sc.view_settings.look = "AgX - Medium High Contrast"
for name, at, aim, lens_, res in (("front", (-1.35, -4.5, 1.35), (0, 0, 0.99), 62, (1000, 1400)), ("back", (1.9, 4.2, 1.6), (0, 0, 0.99), 62, (1000, 1400)), ("bust", (-0.75, -1.80, 1.78), (0, 0, 1.62), 62, (1400, 1000))):
    cam.location = at; cam.rotation_euler = (V(aim) - V(at)).to_track_quat("-Z", "Y").to_euler(); cam.data.lens = lens_
    sc.render.resolution_x, sc.render.resolution_y = res; sc.render.filepath = f"{OUT}/longshore_{KIND}_{name}.png"; bpy.ops.render.render(write_still=True)
if not QUICK: bpy.ops.wm.save_as_mainfile(filepath=f"{ROOT}/art/blender/longshore.blend")
print("DONE")
